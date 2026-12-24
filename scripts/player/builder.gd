class_name Builder
extends Node3D
## Free placement of machines, belt drawing with poles, copying and dismantling.

enum M { OFF, PLACE, BELT, DISMANTLE }
const REACH := 26.0

signal mode_changed

var mode: int = M.OFF
var id := ""
var yaw := 0.0
var ghost: Building
var ok := false
var why := ""
var cost := 0
var notes: Array = []           # [text, colour] lines for the HUD
var copy_cfg := {}
# belts
var start: Port = null
var hover: Port = null
var path: BeltPath
var pole_xf := Transform3D()
var pole_h := 1.0
var pole_yaw := 0.0
var pole_turned := false
var target: Object = null       # dismantle or upgrade target
var tree := {}
var _belt_mesh: MeshInstance3D
var _pole: Building
var _ring: MeshInstance3D
var _arrows := {}
var _overlays: Array[GeometryInstance3D] = []
var _good: StandardMaterial3D
var _bad: StandardMaterial3D
var _red: StandardMaterial3D
var _snap_t := 0.0
var _key := ""


func _ready() -> void:
	_good = _mat(Color(0.3, 0.72, 0.95, 0.42))
	_bad = _mat(Color(0.95, 0.25, 0.2, 0.45))
	_red = _mat(Color(1.0, 0.25, 0.2, 0.45))
	_belt_mesh = MeshInstance3D.new()
	_belt_mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_belt_mesh)
	_ring = MeshInstance3D.new()
	var t := TorusMesh.new()
	t.inner_radius = 0.985; t.outer_radius = 1.0; t.rings = 72; t.ring_segments = 4
	_ring.mesh = t
	_ring.material_override = _mat(Color(1.0, 0.85, 0.3, 0.6))
	_ring.visible = false
	add_child(_ring)


func _mat(c: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.shading_mode = BaseMaterial3D.SHADING_MODE_PER_PIXEL
	m.emission_enabled = true
	m.emission = Color(c.r, c.g, c.b) * 0.12
	return m


func active() -> bool: return mode != M.OFF


func choose(bid: String, cfg := {}) -> void:
	cancel()
	if not G.unlocked(bid):
		Sfx.play("error", 0.5)
		return
	id = bid
	copy_cfg = cfg
	if DB.belt_mk(bid) > 0:
		mode = M.BELT
		start = null
	else:
		mode = M.PLACE
		ghost = Factory.create(bid, true)
		ghost.factory = G.factory
		add_child(ghost)
		ghost.build_visual()
		_strip(ghost)
	Sfx.play("ui_pick", 0.5)
	mode_changed.emit()


func dismantle_mode() -> void:
	var was := mode == M.DISMANTLE
	cancel()
	if was: return
	mode = M.DISMANTLE
	Sfx.play("ui_pick", 0.5, 0.8)
	mode_changed.emit()


func cancel() -> void:
	if ghost: ghost.queue_free()
	if _pole: _pole.queue_free()
	ghost = null
	_pole = null
	start = null
	hover = null
	path = null
	target = null
	tree = {}
	notes = []
	_belt_mesh.mesh = null
	_ring.visible = false
	_key = ""
	_clear_overlay()
	_show_arrows(false)
	if mode != M.OFF:
		mode = M.OFF
		mode_changed.emit()


## Ghost parts need no shadows and share one see-through material.
func _strip(n: Node) -> void:
	for c in n.find_children("*", "GeometryInstance3D", true, false):
		(c as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_paint(n, _good)


func _paint(n: Node, m: Material) -> void:
	if n.has_meta("pm") and n.get_meta("pm") == m: return
	n.set_meta("pm", m)
	for c in n.find_children("*", "GeometryInstance3D", true, false): (c as GeometryInstance3D).material_override = m


func _overlay(n: Node, m: Material) -> void:
	for c in n.find_children("*", "GeometryInstance3D", true, false):
		(c as GeometryInstance3D).material_overlay = m
		_overlays.append(c)


func _clear_overlay() -> void:
	for o in _overlays:
		if is_instance_valid(o): o.material_overlay = null
	_overlays.clear()


# ------------------------------------------------------------------ input

func handle(e: InputEvent) -> bool:
	if mode == M.OFF: return false
	if e.is_action_pressed("cancel") or e.is_action_pressed("menu"):
		if mode == M.BELT and start:
			start = null
			_belt_mesh.mesh = null
			if _pole: _pole.visible = false
			Sfx.play("ui_click", 0.4, 0.8)
		else: cancel()
		return true
	var step := 0.0
	if e.is_action_pressed("wheel_up"): step = 1.0
	if e.is_action_pressed("wheel_down"): step = -1.0
	if step != 0.0 or e.is_action_pressed("rotate"):
		var d := step * PI / 12.0 if step != 0.0 else PI / 2.0
		if mode == M.BELT:
			if not pole_turned:
				pole_turned = true
				pole_yaw = snappedf(pole_xf.basis.get_euler().y, PI / 12.0)
			pole_yaw += d
		else: yaw = wrapf(yaw + d, -PI, PI)
		Sfx.play("ratchet", 0.3)
		return true
	if e.is_action_pressed("raise"): pole_h = minf(pole_h + 0.5, 7.0); return true
	if e.is_action_pressed("lower"): pole_h = maxf(pole_h - 0.5, 0.5); return true
	if e.is_action_pressed("place"):
		commit()
		return true
	return false


func commit() -> void:
	match mode:
		M.PLACE: _commit_place()
		M.BELT: _commit_belt()
		M.DISMANTLE: _commit_remove()


# ------------------------------------------------------------------ per frame

func _process(_dt: float) -> void:
	if mode == M.OFF or G.player == null or G.player.frozen: return
	match mode:
		M.PLACE: _aim_place()
		M.BELT: _aim_belt()
		M.DISMANTLE: _aim_remove()


func _ray(mask: int, reach := REACH) -> Dictionary:
	var pl: Player = G.player
	var from := pl.eye_pos()
	var dir := pl.aim()
	var q := PhysicsRayQueryParameters3D.create(from, from + dir * (reach + (4.0 if pl.third else 0.0)), mask, [pl.get_rid()])
	return get_world_3d().direct_space_state.intersect_ray(q)


## Where the player points: solid ground, a slab, or the water surface.
func _point() -> Dictionary:
	var h := _ray(DB.L_WORLD | DB.L_SLAB)
	var pl: Player = G.player
	var from := pl.eye_pos()
	var dir := pl.aim()
	if from.y > 0.0 and dir.y < -0.02:
		var k := -from.y / dir.y
		if k < REACH and (h.is_empty() or from.distance_to(h.position) > k): return {"pos": from + dir * k, "slab": null, "water": true}
	if h.is_empty():
		# looking up or far away: drop the point to the ground
		var p := from + Vector3(dir.x, 0, dir.z).normalized() * 14.0
		return {"pos": Vector3(p.x, maxf(G.world.ground(p.x, p.z), 0.0), p.z), "slab": null, "water": false}
	var s: Building = null
	if h.collider is Node and (h.collider as Node).has_meta("building"):
		var b: Building = (h.collider as Node).get_meta("building")
		if h.normal.y > 0.7: s = b
	return {"pos": h.position, "slab": s, "water": false}


func _aim_place() -> void:
	var hit := _point()
	var p: Vector3 = hit.pos
	var y := yaw
	var on: Building = hit.slab
	var free := Input.is_action_pressed("free")
	var structural := id in ["slab", "ramp"]
	if structural and not free:
		var s := _slab_snap(p)
		if s != Transform3D():
			_set_ghost(s, s.origin.y, true)
			return
	if on and not structural:
		# tidy half-metre grid in the slab's own axes
		if not free and on is Slab:
			var l := on.global_transform.affine_inverse() * p
			p = on.global_transform * Vector3(snappedf(l.x, 0.5), 0, snappedf(l.z, 0.5))
			y = on.global_rotation.y + snappedf(wrapf(yaw - on.global_rotation.y, -PI, PI), PI / 12.0)
		_set_ghost(Transform3D(Basis(Vector3.UP, y), p), p.y, true)
		return
	if not free and not structural: p = _align(p, y)
	var xf := Transform3D(Basis(Vector3.UP, y), p)
	# rest on the highest ground under the footprint so nothing pokes through the floor
	var top := -99.0
	var n := 5
	for i in n:
		for j in n:
			var c := xf * Vector3(lerpf(-1, 1, i / 4.0) * ghost.half.x, 0, lerpf(-1, 1, j / 4.0) * ghost.half.y)
			top = maxf(top, G.world.ground(c.x, c.z))
	_set_ghost(xf, maxf(top + 0.04, 0.5), false)


## Line a machine's ports up with a neighbour's when they nearly match.
func _align(p: Vector3, y: float) -> Vector3:
	var best := 0.9
	var out := p
	var bs := Basis(Vector3.UP, y)
	for b in G.factory.buildings:
		if b.global_position.distance_squared_to(p) > 900.0 or b is BeltPole: continue
		for q in b.ports:
			if q.belt: continue
			var d := q.gdir()
			for mine in ghost.ports:
				if mine.is_input == q.is_input: continue
				if (bs * mine.dir).dot(d) > -0.999: continue
				var gap := p + bs * mine.pos - q.gpos()
				var along := gap.dot(d)
				var side := Vector3(-d.z, 0, d.x)
				var off := gap.dot(side)
				if along > 0.5 and along < 25.0 and absf(off) < best:
					best = absf(off)
					out = p - side * off
	return out


func _slab_snap(p: Vector3) -> Transform3D:
	var best := 5.2
	var out := Transform3D()
	for b in G.factory.buildings:
		if not (b is Slab or b is Ramp): continue
		var c := b.global_position
		if c.distance_to(p) > 10.0: continue
		for k in 4:
			var d := b.global_transform.basis * [Vector3(6, 0, 0), Vector3(-6, 0, 0), Vector3(0, 0, 6), Vector3(0, 0, -6)][k] as Vector3
			var spot := c + d
			if b is Ramp and k == 3: spot.y += 2.0
			var dist := Vector2(spot.x - p.x, spot.z - p.z).length()
			if dist >= best: continue
			if _occupied(spot): continue
			best = dist
			var ry := b.global_rotation.y + snappedf(wrapf(yaw - b.global_rotation.y, -PI, PI), PI / 2.0)
			out = Transform3D(Basis(Vector3.UP, ry), spot)
	return out


func _occupied(p: Vector3) -> bool:
	for b in G.factory.buildings:
		if (b is Slab or b is Ramp) and b.global_position.distance_to(p) < 1.0: return true
	return false


func _set_ghost(xf: Transform3D, y: float, on_floor: bool) -> void:
	xf.origin.y = y
	ghost.global_transform = xf
	cost = int(ghost.def.cost)
	why = ""
	var g := G.world.ground(xf.origin.x, xf.origin.z)
	if Vector2(xf.origin.x, xf.origin.z).length() > 236.0: why = "Too far out to sea"
	elif not on_floor and _deepest(xf) > 14.0: why = "Too steep here"
	elif _overlaps(xf, on_floor): why = "Something is in the way"
	elif not G.can_afford(cost): why = "Not enough hearts"
	ok = why == ""
	_paint(ghost, _good if ok else _bad)
	notes = []
	match id:
		"farm":
			var f := G.world.data.fertility(xf.origin.x, xf.origin.z)
			notes.append(["Soil %d%%" % (f * 100), UI.GREEN if f >= 1.0 else UI.GOLD])
		"well":
			if G.world.data.water_distance(xf.origin.x, xf.origin.z) < 14.0: notes.append(["Water nearby: +50%", UI.GREEN])
			else: notes.append(["Closer to water works 50% faster", UI.GOLD])
		"turbine": notes.append(["Wind %d%%: %d kW" % [G.world.data.wind(xf.origin.x, xf.origin.z) * 100, ghost.def.gen * G.world.data.wind(xf.origin.x, xf.origin.z)], UI.GREEN])
	_ring.visible = ghost.is_power_node()
	if ghost.is_power_node():
		_ring.global_position = Vector3(xf.origin.x, maxf(xf.origin.y, g) + 0.6, xf.origin.z)
		_ring.scale = Vector3(DB.PYLON_REACH, 1.0, DB.PYLON_REACH)
		var link := false
		for b in G.factory.buildings:
			if b.is_power_node() and b.global_position.distance_to(xf.origin) <= DB.PYLON_LINK: link = true
		notes.append(["Connects to your network" if link else "Not linked to any network yet", UI.GREEN if link else UI.GOLD])
	elif ghost.needs_power():
		var nn := G.factory.grid.nearest_node(xf.origin, ghost.half.length() * 0.5)
		notes.append(["Power in reach" if nn else "No power here: place a pylon nearby", UI.GREEN if nn else UI.RED])


func _deepest(xf: Transform3D) -> float:
	var d := 0.0
	for s: Vector2 in [Vector2(1, 1), Vector2(-1, 1), Vector2(1, -1), Vector2(-1, -1)]:
		var c := xf * Vector3(s.x * ghost.half.x, 0, s.y * ghost.half.y)
		d = maxf(d, xf.origin.y - G.world.ground(c.x, c.z))
	return d


func _overlaps(xf: Transform3D, on_floor: bool) -> bool:
	var q := PhysicsShapeQueryParameters3D.new()
	var bx := BoxShape3D.new()
	var h: float = ghost.def.size.y
	bx.size = Vector3(ghost.half.x * 2 - 0.12, maxf(h - 0.3, 0.2), ghost.half.y * 2 - 0.12)
	if id == "slab":
		bx.size.y = 0.2
	q.shape = bx
	q.transform = xf * Transform3D(Basis(), Vector3(0, (0.2 + bx.size.y / 2) if id != "slab" else -0.14, 0))
	q.collision_mask = DB.L_BUILD | DB.L_BELT | DB.L_PLAYER | (0 if on_floor and id != "slab" and id != "ramp" else DB.L_SLAB)
	return not get_world_3d().direct_space_state.intersect_shape(q, 1).is_empty()


func _commit_place() -> void:
	if ghost == null: return
	if not ok:
		Sfx.play("error", 0.5)
		if why != "": G.toast.emit(why, "bad")
		return
	if not G.spend(cost): return
	var b := G.factory.place(id, ghost.global_transform, {"cfg": copy_cfg} if not copy_cfg.is_empty() else {})
	b.invested = cost
	settle(b)
	G.player.swing()
	G.progressed.emit()


## Drop-in bounce, dust and flying leaves.
func settle(b: Building) -> void:
	var c: Array = b.get_meta("cleared", [])
	for i in mini(c.size(), 6): Fx.burst(G.main, (c[i] as Vector3) + Vector3(0, 1, 0), "leaf", 14, 1.1)
	Fx.burst(G.main, b.global_position + Vector3(0, 0.3, 0), "poof", 14, 0.5 + b.half.length() * 0.22)
	Sfx.at("place", b.global_position, 0.9, clampf(1.35 - b.half.length() * 0.09, 0.7, 1.3))
	b.scale = Vector3(1.0, 0.75, 1.0)
	var t := b.create_tween()
	t.tween_property(b, "scale", Vector3.ONE, 0.4).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)


# ------------------------------------------------------------------ belts

func _near_port(want_input: int) -> Port:
	# the port closest to the crosshair ray
	var pl: Player = G.player
	var from := pl.eye_pos()
	var dir := pl.aim()
	var best: Port = null
	var bs := 0.0
	for b in G.factory.buildings:
		if b.global_position.distance_squared_to(from) > 1600.0: continue
		for p in b.ports:
			if p.belt or (want_input >= 0 and p.is_input != (want_input == 1)): continue
			if start and p.b == start.b: continue
			var v := p.gpos() - from
			var along := v.dot(dir)
			if along < 0.3 or along > REACH + 4.0: continue
			var off := (v - dir * along).length()
			var lim := 0.95 + along * 0.035
			if off > lim: continue
			var s := 1.0 / (0.3 + off + along * 0.05)
			if s > bs:
				bs = s
				best = p
	return best


func _aim_belt() -> void:
	var mk := DB.belt_mk(id)
	notes = []
	why = ""
	ok = false
	cost = 0
	target = null
	_clear_overlay()
	_show_arrows(true)
	if start and (not is_instance_valid(start.b) or start.belt): start = null
	hover = _near_port(-1 if start == null else (1 if not start.is_input else 0))
	if start == null:
		_belt_mesh.mesh = null
		if _pole: _pole.visible = false
		if hover:
			ok = true
			notes.append(["%s of %s" % ["Output" if not hover.is_input else "Input", hover.b.title()], UI.GOLD])
			return
		var h := _ray(DB.L_BELT)
		if not h.is_empty() and (h.collider as Node).has_meta("belt"):
			var t: Belt = (h.collider as Node).get_meta("belt")
			if t.mk < mk:
				target = t
				cost = _run_cost(t, mk)
				ok = G.can_afford(cost)
				why = "" if ok else "Not enough hearts"
				for r in _run(t): _overlay(r, Mats.highlight())
				notes.append(["Upgrade this line to Mk.%d" % mk, UI.GOLD])
				return
		notes.append(["Point at an orange OUT or blue IN port", UI.GOLD])
		return
	# second end: a port, or a pole on the ground
	var a := start.gpos()
	var ad := start.gdir()
	var e := Vector3.ZERO
	var ed := Vector3.ZERO
	var pole := hover == null
	if hover:
		e = hover.gpos()
		ed = hover.gdir()
	else:
		var pt := _point()
		var p: Vector3 = pt.pos
		if pt.slab == null: p.y = maxf(G.world.ground(p.x, p.z), 0.0)
		var flat := Vector3(p.x - a.x, 0, p.z - a.z)
		if flat.length() < 0.1: flat = ad
		var y := pole_yaw if pole_turned else snappedf(atan2(-flat.z, flat.x), PI / 12.0)
		# pole x axis = flow; reversed when drawing from an input
		if start.is_input and not pole_turned: y = wrapf(y + PI, -PI, PI)
		pole_xf = Transform3D(Basis(Vector3.UP, y), p)
		var flow := pole_xf.basis.x
		e = p + Vector3(0, pole_h, 0)
		ed = -flow if not start.is_input else flow
		if _pole == null:
			_pole = Factory.create("pole", true)
			_pole.factory = G.factory
			add_child(_pole)
			(_pole as BeltPole).set_height(pole_h)
			_pole.build_visual()
			_strip(_pole)
			_pole.set_meta("h", pole_h)
		if _pole.get_meta("h") != pole_h:
			for c in _pole.get_children(): c.free()
			(_pole as BeltPole).set_height(pole_h)
			_pole.build_visual()
			_strip(_pole)
			_pole.set_meta("h", pole_h)
			_pole.remove_meta("pm")
		_pole.global_transform = pole_xf
	if _pole: _pole.visible = pole
	var key := "%s%s%s%d" % [e.snappedf(0.05), ed.snappedf(0.02), a, mk]
	if key != _key or Engine.get_process_frames() % 20 == 0:
		_key = key
		# paths always run from output to input
		if start.is_input: path = BeltPath.make(e, ed, a, -ad, G.factory.ground)
		else: path = BeltPath.make(a, ad, e, -ed, G.factory.ground)
		_snap_t = 1.0 if path.ok and _blocked(path, [start.b, hover.b if hover else null]) else 0.0
		_belt_mesh.mesh = Belt.make_meshes(path, DB.BELT_COLOR[mk], G.factory.ground)[0] if path.ok else null
	if not path.ok: why = path.error
	elif _snap_t > 0.0: why = "Something is in the way"
	else:
		cost = maxi(1, int(ceilf(path.length * DB.BUILDINGS[id].cost * 0.5)))
		if not G.can_afford(cost): why = "Not enough hearts"
	ok = why == ""
	_belt_mesh.material_override = _good if ok else _bad
	if _pole and pole: _paint(_pole, _good if ok else _bad)
	if path.ok: notes.append(["%d m" % int(ceilf(path.length)), UI.CREAM])


func _blocked(p: BeltPath, skip: Array) -> bool:
	var q := PhysicsShapeQueryParameters3D.new()
	var bx := BoxShape3D.new()
	bx.size = Vector3(0.95, 0.5, 0.5)
	q.shape = bx
	q.collision_mask = DB.L_BUILD | DB.L_BELT
	var ex: Array[RID] = []
	for b: Variant in skip:
		if b == null: continue
		for c in (b as Node).find_children("*", "StaticBody3D", true, false): ex.append((c as StaticBody3D).get_rid())
		# belts already on this pole or machine may touch at the joint
		for port in (b as Building).ports:
			if port.belt and port.belt._body: ex.append(port.belt._body.get_rid())
	q.exclude = ex
	var sp := get_world_3d().direct_space_state
	for i in range(1, p.pts.size() - 1, 2):
		q.transform = Transform3D(p.bases[i], p.pts[i] + Vector3(0, 0.2, 0))
		if not sp.intersect_shape(q, 1).is_empty(): return true
	return false


func _commit_belt() -> void:
	var mk := DB.belt_mk(id)
	if start == null:
		if hover:
			start = hover
			pole_turned = false
			Sfx.play("ui_pick", 0.5, 1.2)
		elif target and ok and G.spend(cost):
			for t in _run(target as Belt):
				t.invested += int(ceilf(t.length * (DB.BUILDINGS[id].cost - DB.BUILDINGS[DB.belt_id(t.mk)].cost) * 0.5))
				t.set_mk(mk)
			Sfx.play("upgrade", 0.6)
		else: Sfx.play("error", 0.4)
		return
	if not ok:
		Sfx.play("error", 0.5)
		if why != "": G.toast.emit(why, "bad")
		return
	if not G.spend(cost): return
	var other: Port = hover
	var next: Port = null
	if other == null:
		var b := G.factory.place("pole", pole_xf, {"cfg": {"h": pole_h}}) as BeltPole
		other = b.inputs()[0] if not start.is_input else b.outputs()[0]
		next = b.outputs()[0] if not start.is_input else b.inputs()[0]
	var t := G.factory.connect_ports(other if start.is_input else start, start if start.is_input else other, mk, path)
	t.invested = cost
	Fx.burst(G.main, other.gpos(), "poof", 6, 0.5)
	Sfx.at("belt", other.gpos(), 0.8)
	G.player.swing()
	start = next
	hover = null
	pole_turned = false
	_key = ""
	G.progressed.emit()


## All belts joined end to end through poles.
func _run(t: Belt) -> Array[Belt]:
	var out: Array[Belt] = [t]
	var c := t
	while c.from.b is BeltPole and c.from.b.ports[0].belt and not c.from.b.ports[0].belt in out:
		c = c.from.b.ports[0].belt
		out.append(c)
	c = t
	while c.to.b is BeltPole and c.to.b.ports[1].belt and not c.to.b.ports[1].belt in out:
		c = c.to.b.ports[1].belt
		out.append(c)
	return out


func _run_cost(t: Belt, mk: int) -> int:
	var s := 0
	for r in _run(t):
		if r.mk < mk: s += int(ceilf(r.length * (DB.BUILDINGS[DB.belt_id(mk)].cost - DB.BUILDINGS[DB.belt_id(r.mk)].cost) * 0.5))
	return s


## Bouncing arrows over every free port nearby.
func _show_arrows(on: bool) -> void:
	var seen := {}
	if on:
		var t := Time.get_ticks_msec() * 0.005
		for b in G.factory.buildings:
			if b.global_position.distance_squared_to(G.player.global_position) > 1600.0: continue
			for p in b.ports:
				if p.belt: continue
				if start and (p.is_input == start.is_input or p.b == start.b) and p != start: continue
				var a: Node3D = _arrows.get(p)
				if a == null:
					a = Node3D.new()
					var lp := LP.new()
					var col := LP.glow(StationKit.IN_COL.lightened(0.15) if p.is_input else StationKit.OUT_COL, 0.7)
					lp.at(Vector3.ZERO, Vector3(0, 180.0 if p.is_input else 0.0, 0))
					lp.at(Vector3.ZERO, Vector3(-90, 0, 0))
					lp.prism(Vector3.ZERO, PackedVector2Array([Vector2(-0.4, -0.14), Vector2(0.05, -0.14), Vector2(0.05, -0.34), Vector2(0.5, 0), Vector2(0.05, 0.34), Vector2(0.05, 0.14), Vector2(-0.4, 0.14)]), 0.12, col)
					a.add_child(lp.node(null, false))
					add_child(a)
					_arrows[p] = a
				var d := p.gdir()
				a.global_position = p.gpos() + d * (0.7 + 0.14 * sin(t)) + Vector3(0, 0.35, 0)
				a.global_rotation = Vector3(0, atan2(-d.z, d.x), 0)
				a.scale = Vector3.ONE * (1.6 if p == hover or p == start else 1.0)
				seen[p] = true
	for p: Port in _arrows.keys():
		if not seen.has(p):
			_arrows[p].queue_free()
			_arrows.erase(p)


# ------------------------------------------------------------------ removing and copying

func _aim_remove() -> void:
	var h := _ray(DB.L_WORLD | DB.L_BUILD | DB.L_BELT | DB.L_SLAB, 12.0)
	var now: Object = null
	tree = {}
	if not h.is_empty():
		if h.collider is Node:
			var n := h.collider as Node
			if n.has_meta("building"): now = n.get_meta("building")
			elif n.has_meta("belt"): now = n.get_meta("belt")
		else: tree = G.world.flora.solid_info(h.rid, h.shape)
	if now != target:
		target = now
		_clear_overlay()
		if target: _overlay(target as Node, _red)
	notes = []
	why = ""
	ok = false
	if target is Building:
		var b := target as Building
		if b.def.get("fixed", false): why = "The %s stays right here" % b.def.name
		else:
			ok = true
			notes.append(["%s: get back %d" % [b.title(), refund(b)], UI.GOLD])
	elif target is Belt:
		ok = true
		notes.append(["Conveyor: get back %d" % (target as Belt).invested, UI.GOLD])
	elif not tree.is_empty():
		ok = true
		notes.append(["Clear this away", UI.GOLD])
	else: notes.append(["Point at something to remove it", UI.CREAM])


func refund(b: Building) -> int:
	var r := b.invested
	for p in b.ports:
		if p.belt: r += p.belt.invested
	return r


func _commit_remove() -> void:
	if not ok:
		Sfx.play("error", 0.4)
		if why != "": G.toast.emit(why, "bad")
		return
	_clear_overlay()
	G.player.swing()
	if target is Building:
		var b := target as Building
		var at := b.global_position + Vector3(0, 1.0, 0)
		var r := refund(b)
		# belts refund themselves through poles, so pay for them here only
		for p in b.ports:
			if p.belt: p.belt.invested = 0
		G.factory.remove(b)
		G.add_hearts(r)
		Fx.burst(G.main, at, "poof", 18, 0.6 + b.half.length() * 0.2)
	elif target is Belt:
		var t := target as Belt
		G.add_hearts(t.invested)
		Fx.burst(G.main, t.aabb.get_center(), "poof", 10, 0.8)
		G.factory.remove_belt(t)
	elif not tree.is_empty():
		Fx.burst(G.main, (tree.pos as Vector3) + Vector3(0, 1.5, 0), "leaf", 24, 1.4)
		G.world.flora.remove_solid(tree)
	target = null
	tree = {}
	Sfx.play("dismantle", 0.6)


## Middle mouse or C: pick up the same machine with the same recipe and rotation.
func copy_target() -> void:
	var h := _ray(DB.L_BUILD | DB.L_BELT | DB.L_SLAB)
	if h.is_empty() or not h.collider is Node: return
	var n := h.collider as Node
	if n.has_meta("belt"):
		choose(DB.belt_id((n.get_meta("belt") as Belt).mk))
	elif n.has_meta("building"):
		var b: Building = n.get_meta("building")
		if b.def.get("hidden", false): return
		var cfg := {}
		if b is Station: cfg = {"recipe": (b as Station).recipe.id}
		elif b is Sorter: cfg = {"f": (b as Sorter).filters.duplicate()}
		yaw = b.global_rotation.y
		choose(b.id, cfg)
