class_name Village
extends Node3D
## A living village in the middle of an inhabited island: houses that multiply as food lands, and people with a daily rhythm.
## 6 wake up - work, kids play tag - 12 long lunch - work - 18 supper - 19 music and dancing by the fire - 21 bed.

const SLOTS := [-90.0, -58.0, -122.0, -26.0, -154.0, 6.0, 174.0, 36.0]   # degrees on the ring, in building order
const RING := 25.5
const JOBS := ["baker", "farmer", "cook", "carpenter", "porter", "musician", "elder", "gardener", "sweeper", "postie"]
const PAD := Vector2(-18.5, 17.0)
const STORE := Vector2(-8.0, 24.5)
const TABLE := Vector2(0.0, -13.0)
const POT := Vector2(9.8, 7.4)
const FIRE := Vector2(-9.6, 5.6)
const GARDEN := Vector2(12.5, 22.5)
const LANDING := Vector2(1.5, 28.0)            # where the bird sets you down

enum Rk { NONE, COMING, LANDED, LEAVING }

const AWAKE := 340.0                           # metres from the camera within which people live their lives

var isle := 0
var w: World
var awake := false
var def: Dictionary
var cold := false
var people: Array[Villager] = []
var blocks: Array[Vector3] = []                # x, z, radius
var built := 0
var rocket_state: int = Rk.NONE
var crates: Array[Node3D] = []
var spots: Array[Rect2] = []                   # for the map
var _homes: Array[Dictionary] = []
var _site: Node3D
var _rt := 0.0
var _rocket: Node3D
var _rfire: GPUParticles3D
var _rsmoke: GPUParticles3D
var _pending: Array[Dictionary] = []
var _fire_l: OmniLight3D
var _flames: GPUParticles3D
var _steam: GPUParticles3D
var _lamps: Array[OmniLight3D] = []
var _dishes: Node3D
var _goods: Node3D
var _shelf: Node3D
var _weather: GPUParticles3D
var _t := 0.0
var _slow := 0.0
var _set := ""


func _ready() -> void:
	def = Isles.LIST[isle]
	cold = def.theme.get("cold", 0.0) > 0.0
	# --- square, landmark, furniture
	var lp := LP.new()
	var stone := Color("d9cfb8") if not cold else Color("c3ccd6")
	lp.cyl(Vector3(0, -0.4, 0), 8.2, 8.1, 0.44, 20, stone, 0.03, LP.shade(stone, 1.03))
	for i in 46:
		var a := i * 2.4
		var r := 2.9 + 4.9 * fmod(i * 0.381, 1.0)
		lp.at(Vector3(cos(a) * r, 0.03, sin(a) * r), Vector3(0, i * 47, 0)).cbox(Vector3.ZERO, Vector3(0.8, 0.05, 0.6), LP.shade(stone, 0.88 + 0.12 * fmod(i * 0.618, 1.0)), 0.02).end()
	_static(lp, Vector2.ZERO)
	w.clear_area(Transform3D(Basis(), Vector3.ZERO), Vector2(8.2, 8.2), false)
	_static(VillageMeshes.landmark(isle), Vector2.ZERO)
	_solid(Vector2.ZERO, 0, Vector3(4.2, 3.0, 4.2))
	blocks.append(Vector3(0, 0, 2.7))
	_static(VillageMeshes.table(), TABLE)
	_solid(TABLE, 0, Vector3(9.4, 0.95, 1.3))
	blocks.append(Vector3(TABLE.x, TABLE.y, 5.0))     # one circle: rows of small ones trap people between them
	w.clear_area(Transform3D(Basis(), _g(TABLE)), Vector2(5.2, 2.2), false)
	var roof := Color(def.roofs[0])
	for q: Array in [[Vector2(13.0, -4.0), roof], [Vector2(-13.0, -4.0), Color(def.roofs[1])]]:
		var yaw := atan2(-q[0].x, -q[0].y)
		_static(VillageMeshes.stall(q[1]), q[0], yaw)
		_solid(q[0], yaw, Vector3(3.6, 1.1, 1.6))
		blocks.append(Vector3(q[0].x, q[0].y, 1.9))
	_static(VillageMeshes.pot(), POT)
	_solid(POT, 0, Vector3(1.7, 1.4, 1.7))
	blocks.append(Vector3(POT.x, POT.y, 1.0))
	_steam = Fx.plume(self, _g(POT) + Vector3(0, 1.4, 0), [Color(1, 1, 1, 0), Color(1, 1, 1, 0.4), Color(1, 1, 1, 0)], 10, 0.4, 1.1, 2.4)
	_static(VillageMeshes.campfire(), FIRE)
	blocks.append(Vector3(FIRE.x, FIRE.y, 1.2))
	_flames = Fx.plume(self, _g(FIRE) + Vector3(0, 0.35, 0), [Color(1, 0.9, 0.45, 1), Color(1, 0.55, 0.15, 0.9), Color(0.9, 0.25, 0.1, 0)], 26, 0.6, 2.0, 0.8, 16.0)
	_fire_l = _light(_g(FIRE) + Vector3(0, 1.3, 0), Color("ff9a45"), 17)
	# --- rocket pad and pantry
	_static(VillageMeshes.pad(), PAD)
	_solid(PAD, 0, Vector3(7.2, 0.22, 7.2))
	blocks.append(Vector3(PAD.x, PAD.y, 2.6))
	w.clear_area(Transform3D(Basis(), _g(PAD)), Vector2(5, 5), false)
	_static(VillageMeshes.store(roof), STORE, PI)
	_solid(STORE, 0, Vector3(4.6, 0.2, 3.6))
	blocks.append(Vector3(STORE.x, STORE.y, 2.5))
	_shelf = Node3D.new(); add_child(_shelf); _shelf.position = _g(STORE); _shelf.rotation.y = PI
	_dishes = Node3D.new(); add_child(_dishes); _dishes.position = _g(TABLE)
	_goods = Node3D.new(); add_child(_goods)
	# --- garden
	var gl := LP.new()
	for r in 5:
		gl.box(Vector3(-2.4 + r * 1.2, -0.15, 0), Vector3(0.8, 0.32, 5.0), Color("7a5236"), 0.08)
		for k in 6: gl.at(Vector3(-2.4 + r * 1.2, 0.16, -2.1 + k * 0.84), Vector3(0, k * 50 + r * 31, 0)).cone(Vector3.ZERO, 0.17, 0.42, 5, Color("5fae42") if (r + k) % 3 else Color("8fd05a")).end()
	for q: Array in [[-3.5, -3.0], [3.5, -3.0], [-3.5, 3.0], [3.5, 3.0], [0.0, -3.0]]: gl.box(Vector3(q[0], 0, q[1]), Vector3(0.14, 0.9, 0.14), Color("a9744a"))
	for z: float in [-3.0, 3.0]: gl.cbox(Vector3(0 if z < 0 else 2.2, 0.65, z), Vector3(7.0 if z < 0 else 2.6, 0.1, 0.07), Color("b98552"))
	for x: float in [-3.5, 3.5]: gl.cbox(Vector3(x, 0.65, 0), Vector3(0.07, 0.1, 6.0), Color("b98552"))
	_static(gl, GARDEN)
	w.clear_area(Transform3D(Basis(), _g(GARDEN)), Vector2(3.5, 3.0), false)
	# --- lamps, bench, bunting
	for i in 6:
		var p := Vector2.from_angle(deg_to_rad(12 + i * 60)) * 10.4
		_static(VillageMeshes.lamp(), p)
		_lamps.append(_light(_g(p) + Vector3(0, 3.2, 0), Color("ffd08a"), 11))
		blocks.append(Vector3(p.x, p.y, 0.3))
	var bl := LP.new()
	for i in 6:
		var a := _g(Vector2.from_angle(deg_to_rad(12 + i * 60)) * 10.4) + Vector3(0, 3.0, 0)
		var b := _g(Vector2.from_angle(deg_to_rad(72 + i * 60)) * 10.4) + Vector3(0, 3.0, 0)
		var prev := a
		for k in range(1, 11):
			var q := a.lerp(b, k / 10.0) - Vector3(0, sin(k / 10.0 * PI) * 0.75, 0)
			bl.bar(prev, q, 0.015, 3, Color("fff6e2"))
			var side := (q - prev) * 0.34
			var c := (prev + q) * 0.5
			var col: Color = VillageMeshes.TOPS[(i + k) % 7]
			bl.tri(c - side, c + side, c - Vector3(0, 0.42, 0), col)
			bl.tri(c + side, c - side, c - Vector3(0, 0.42, 0), col)
			prev = q
	add_child(bl.node(null, false))
	var be := LP.new()
	be.cbox(Vector3(0, 0.46, 0), Vector3(2.0, 0.09, 0.5), Color("b98552"), 0.02)
	be.cbox(Vector3(0, 0.85, -0.26), Vector3(2.0, 0.4, 0.07), Color("b98552"), 0.02)
	for x: float in [-0.8, 0.8]: be.box(Vector3(x, 0, 0), Vector3(0.12, 0.42, 0.44), Color("4a3a5e"))
	_static(be, Vector2(8.6, -9.0), atan2(-8.6, 9.0))
	# --- homes and people
	for i in G.houses(isle): _build_house(i, false)
	_next_site()
	_populate(false)
	_make_weather()
	w.refresh_ground()
	_restock()


## Everything here is in metres from the middle of the island; spot() gives scene coordinates.
func _g(p: Vector2) -> Vector3: return Vector3(p.x, w.data.height_at(p.x, p.y), p.y)
func spot(p: Vector2) -> Vector3: return to_global(_g(p))


func _static(lp: LP, p: Vector2, yaw := 0.0) -> Node3D:
	var n := lp.node()
	add_child(n)
	n.position = _g(p)
	n.rotation.y = yaw
	return n


func _solid(p: Vector2, yaw: float, s: Vector3, parent: Node3D = self) -> void:
	var b := StaticBody3D.new()
	b.collision_layer = DB.L_BUILD
	b.collision_mask = 0
	b.set_meta("surface", "stone")
	var cs := CollisionShape3D.new()
	var bx := BoxShape3D.new()
	bx.size = s
	cs.shape = bx
	cs.position.y = s.y * 0.5
	b.add_child(cs)
	parent.add_child(b)
	b.global_transform = global_transform * Transform3D(Basis(Vector3.UP, yaw), _g(p))


func _light(p: Vector3, c: Color, reach: float) -> OmniLight3D:
	var l := OmniLight3D.new()
	l.light_color = c
	l.omni_range = reach
	l.light_energy = 0.0
	l.visible = false
	add_child(l)
	l.position = p
	return l


# ------------------------------------------------------------------ houses

func slot_pos(i: int) -> Vector2: return Vector2.from_angle(deg_to_rad(SLOTS[i])) * RING
func slot_yaw(i: int) -> float:
	var p := slot_pos(i)
	return atan2(-p.x, -p.y)


func door(i: int) -> Vector3:
	var p := slot_pos(i)
	return _g(p - p.normalized() * 3.4)


func _build_house(i: int, show_off: bool) -> void:
	var p := slot_pos(i)
	var yaw := slot_yaw(i)
	var h := VillageMeshes.house(def.style, i, Color(def.walls[i % 3]), Color(def.roofs[(i + 1) % 3]))
	var n := Node3D.new()
	add_child(n)
	n.position = _g(p) + Vector3(0, 0.12, 0)
	n.rotation.y = yaw
	n.add_child((h.shell as LP).node())
	var day := (h.day as LP).node(null, false)
	var night := (h.night as LP).node(null, false)
	night.visible = false
	n.add_child(day)
	n.add_child(night)
	var smoke := Fx.plume(n, h.chimney, [Color(1, 1, 1, 0), Color(1, 1, 1, 0.5), Color(0.95, 0.96, 1, 0)], 9, 0.7, 1.1, 4.0)
	_solid(p, yaw, Vector3(h.size.x, h.size.y + 1.0, h.size.z), n)
	if blocks.all(func(b: Vector3) -> bool: return Vector2(b.x, b.y) != p): blocks.append(Vector3(p.x, p.y, 3.5))
	w.clear_area(Transform3D(Basis(Vector3.UP, yaw), _g(p)), Vector2(3.0, 3.1), show_off)
	var knock := Area3D.new()
	knock.collision_layer = DB.L_INTERACT
	knock.collision_mask = 0
	knock.monitoring = false
	var k := Door.new()
	k.village = self
	k.slot = i
	k.set_meta("prompt", "Knock")
	knock.add_child(k)
	knock.set_meta("pickup", k)
	var cs := CollisionShape3D.new()
	var bx := BoxShape3D.new()
	bx.size = Vector3(1.3, 2.2, 0.8)
	cs.shape = bx
	knock.add_child(cs)
	n.add_child(knock)
	knock.position = Vector3(0, 1.1, 2.7)
	_homes.append({"day": day, "night": night, "smoke": smoke, "node": n})
	spots.append(Rect2(p - Vector2(2.6, 2.4), Vector2(5.2, 4.8)))
	built = i + 1
	if show_off:
		n.scale = Vector3.ONE * 0.05
		create_tween().tween_property(n, "scale", Vector3.ONE, 0.8).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		Fx.burst(G.main, n.global_position + Vector3(0, 2, 0), "poof", 24, 1.8)
		Fx.burst(G.main, n.global_position + Vector3(0, 3, 0), "confetti", 50, 0.9)
		Sfx.at("upgrade", n.global_position, 0.9)
		G.toast.emit("%s built a new house!" % Isles.title(isle), "gold")


class Door extends Node3D:
	var village: Village
	var slot := 0
	func use() -> void:
		Sfx.at("knock", global_position, 0.7)
		var who := village.people.filter(func(v: Villager) -> bool: return v.home == slot)
		var in_ := who.filter(func(v: Villager) -> bool: return v.inside)
		var s := "Nobody home. They are out and about."
		if not in_.is_empty(): s = "%s, sleepily: \"Zzz... tomorrow, please...\"" % in_[0].nick
		elif not who.is_empty(): s = "%s lives here, but is out right now." % " and ".join(who.map(func(v: Villager) -> String: return v.nick))
		G.toast.emit(s, "info")


func _next_site() -> void:
	if _site: _site.queue_free()
	_site = null
	if built >= SLOTS.size(): return
	var p := slot_pos(built)
	_site = _static(VillageMeshes.site(), p, slot_yaw(built))
	_solid(p, slot_yaw(built), Vector3(5.6, 0.3, 4.8), _site)
	if blocks.all(func(b: Vector3) -> bool: return Vector2(b.x, b.y) != p): blocks.append(Vector3(p.x, p.y, 3.5))
	w.clear_area(Transform3D(Basis(Vector3.UP, slot_yaw(built)), _g(p)), Vector2(3.0, 3.1), false)


# ------------------------------------------------------------------ people

func _populate(arriving: bool) -> void:
	var want := mini(def.names.size(), int(built * 1.65 + 1.5))
	while people.size() < want:
		var i := people.size()
		var v := Villager.new()
		v.village = self
		v.index = i
		v.nick = def.names[i]
		v.kid = i % 3 == 2
		v.job = "kid" if v.kid else JOBS[(i - (i + 1) / 3) % JOBS.size()]
		v.home = i % built if not arriving else built - 1
		add_child(v)
		people.append(v)
		# start in the middle of the day's business
		var pl := plan_for(v)
		v.position = pl.p if not arriving else door(v.home)
		v.visible = awake
		v.process_mode = Node.PROCESS_MODE_INHERIT if awake else Node.PROCESS_MODE_DISABLED
	var left := 2
	for i in range(people.size() - 1, -1, -1):
		people[i].carrier = not people[i].kid and left > 0
		if people[i].carrier: left -= 1


func fed() -> bool: return G.villages[isle].food > 0.0
func hour() -> float: return w.sky.hour


func _spot(p: Vector2, look: Vector2, pose: String, k: String, extra := {}) -> Dictionary:
	var d := {"k": k, "p": _g(p), "look": _g(look), "pose": pose}
	d.merge(extra)
	return d


## Where should this villager be right now, and doing what?
func plan_for(v: Villager) -> Dictionary:
	var h := hour() + (v.index * 7 % 10) * 0.05
	var night := h >= (20.2 if v.kid else 21.4) or h < 6.0
	if rocket_state != Rk.NONE and not (night and v.inside):
		if v.carrier and rocket_state == Rk.LANDED:
			if v.hold: return _spot(STORE + Vector2(v.index % 2 * 1.4 - 0.7, -3.0), STORE, "stand", "store")
			if not crates.is_empty():
				var c: Vector3 = crates[0].position
				var out := (Vector2(c.x, c.z) - PAD).normalized() * 0.7
				return _spot(Vector2(c.x, c.z) + out, PAD, "stand", "fetch%d" % crates.size())
		var a := deg_to_rad(-75.0 + v.index * 15.0)
		return _spot(PAD + Vector2.from_angle(a) * (7.0 + v.index % 2), PAD, "cheer" if rocket_state == Rk.LANDED else "watch", "rocket", {"v": 1.7})
	if night:
		var d := door(v.home)
		return {"k": "home", "p": d, "look": _g(slot_pos(v.home)), "pose": "inside"}
	if h < 7.3: return _stroll(v)
	if (h >= 12.0 and h < 13.6) or (h >= 18.0 and h < 19.2):
		var seat := v.index
		var side := 1.0 if seat % 2 == 0 else -1.0
		var x := -4.2 + (seat / 2) * 1.4
		var at := TABLE + Vector2(x, side * 1.2)
		return _spot(at, TABLE + Vector2(x, 0), "eat" if fed() else "mope", "table")
	if h >= 17.4:
		if v.job == "musician": return _spot(FIRE + Vector2(-2.9, -1.6), FIRE, "music", "music")
		var a := v.index * TAU / maxf(people.size(), 1) + (_t * 0.22 if fed() else 0.0)
		var r := 3.3 if fed() else 2.7
		return _spot(FIRE + Vector2.from_angle(a) * r, FIRE, "dance" if fed() else "sad", "fire", {"live": fed(), "v": 1.0})
	return _work(v)


func _stroll(v: Villager) -> Dictionary:
	var n := int(_t / 11.0 + v.index * 0.37)
	var a := fmod(n * 2.399 + v.index * 1.7, TAU)
	var p := Vector2.from_angle(a) * (5.0 + fmod(n * 1.7 + v.index, 5.0))
	return _spot(p, Vector2.ZERO, "stand" if fed() else "sad", "stroll%d" % n)


func _work(v: Villager) -> Dictionary:
	var n := int(_t / 9.0 + v.index * 0.4)
	match v.job:
		"kid":
			if not fed(): return _stroll(v)
			# tag: a chase that swings around the square, first one way, then the other
			var a := sin(_t * 0.11) * 9.0 + v.index * 0.16
			return _spot(Vector2.from_angle(a) * (5.4 + sin(_t * 0.7 + v.index) * 1.3), Vector2.ZERO, "stand", "tag", {"live": true, "v": 1.35})
		"baker": return _spot(Vector2(14.0, -4.3), Vector2.ZERO, "serve", "stall")
		"farmer": return _spot(GARDEN + Vector2(-1.8 + n % 4 * 1.2, -1.6 + n % 3 * 1.5), GARDEN + Vector2(-1.8 + n % 4 * 1.2, 4), "hoe", "hoe%d" % n)
		"cook": return _spot(POT + Vector2(0.4, 1.35), POT, "stir", "stir")
		"carpenter":
			var s := mini(built, SLOTS.size() - 1)
			var p := slot_pos(s)
			var side := p.normalized().orthogonal() * (1.6 if n % 2 else -1.4)
			return _spot(p - p.normalized() * 3.5 + side, p + side, "hammer", "site%d" % (n % 2))
		"gardener", "sweeper":
			if v.job == "gardener":
				var d := slot_pos(n % built)
				var q := d - d.normalized() * 4.0 + d.normalized().orthogonal() * 1.5
				return _spot(q, d + d.normalized().orthogonal() * 1.5, "water", "water%d" % n)
			var a := fmod(n * 2.399, TAU)
			return _spot(Vector2.from_angle(a) * 6.8, Vector2.ZERO, "sweep", "sweep%d" % n)
		"postie":
			var i := n % built
			return {"k": "post%d" % n, "p": door(i), "look": _g(slot_pos(i)), "pose": "knock"}
		"elder": return _spot(Vector2(8.6, -9.0), Vector2.ZERO, "sit", "bench")
		"musician": return _spot(Vector2(-9.0, -8.2), Vector2.ZERO, "music", "practice")
		"porter": return _spot(STORE + Vector2(0.4 if n % 2 else -0.9, -3.0), STORE, "serve", "shelf%d" % (n % 2))
	return _stroll(v)


## Called every frame while someone stands at their goal.
func arrived(v: Villager) -> void:
	if not v.carrier: return
	if v.plan.k == "store" and v.hold:
		v.hold.queue_free()
		v.hold = null
		Sfx.at("land", v.global_position, 0.4)
		_restock()
	elif (v.plan.k as String).begins_with("fetch") and not v.hold and not crates.is_empty():
		var c: Node3D = crates.pop_front()
		c.get_parent().remove_child(c)
		v.add_child(c)
		c.position = Vector3(0, 0.85, 0.42)
		c.rotation = Vector3.ZERO
		v.hold = c
		Sfx.at("pick", v.global_position, 0.4)


func line(v: Villager) -> String:
	if rocket_state != Rk.NONE: return ["Look! LOOK! It is a CARROT!", "Stand back, dinner is landing!", "I will never get tired of this."].pick_random()
	if not fed(): return (Isles.HUNGRY + def.local.slice(0, 1)).pick_random()
	var last: Dictionary = G.villages[isle].last
	var food := DB.item_name(last.keys().pick_random()).to_lower() if not last.is_empty() else "dinner"
	var pool: Array = Isles.JOB_LINES[v.job] + def.local
	if not v.kid: pool += Isles.FED
	if v.plan.get("pose", "") == "eat": return "Mmf! %s!" % food.capitalize()
	if v.plan.get("pose", "") == "dance": return "Dance with us!"
	var s: String = pool.pick_random()
	return s % food if "%s" in s else s


# ------------------------------------------------------------------ food on show

func _items_node(parent: Node3D, places: Array[Vector3]) -> void:
	for c in parent.get_children(): c.queue_free()
	var last: Dictionary = G.villages[isle].last
	if not fed() or last.is_empty(): return
	var ks := last.keys()
	for i in places.size():
		var m := MeshInstance3D.new()
		m.mesh = ItemMeshes.get_mesh(ks[i % ks.size()])
		m.position = places[i]
		m.rotation.y = i * 1.9
		parent.add_child(m)


func _restock() -> void:
	# goods on both stalls and crates in the pantry follow how much food is left
	var full := clampf(G.minutes_left(isle) / 8.0, 0.0, 1.0)
	var at: Array[Vector3] = []
	for q in [Vector2(13, -4), Vector2(-13, -4)]:
		var b := Basis(Vector3.UP, atan2(-q.x, -q.y))
		for i in int(ceilf(full * 6)): at.append(_g(q) + b * Vector3(-1.4 + (i % 3) * 1.4, 1.03, 0.3 + (i / 3) * 0.42))
	_items_node(_goods, at)
	for c in _shelf.get_children(): c.queue_free()
	var ks: Array = G.villages[isle].last.keys()
	for i in int(ceilf(full * 10)):
		var c := VillageMeshes.crate(ks[i % ks.size()] if i >= 5 and not ks.is_empty() else "")
		c.position = Vector3(-1.5 + (i % 5) * 0.75, 0.2 + (i / 5) * 0.44, -0.8 + (i / 5) * 0.1)
		_shelf.add_child(c)


func _serve(on: bool) -> void:
	var at: Array[Vector3] = []
	if on: for i in 9: at.append(Vector3(-4.0 + i, 0.96, sin(i * 2.0) * 0.12))
	_items_node(_dishes, at)


# ------------------------------------------------------------------ rockets

## A rocket from home is on its way down with this cargo {item id: count}.
func incoming(cargo: Dictionary) -> void:
	if not awake: return                       # nobody is there to see it
	_pending.append(cargo)


func _rocket_step(dt: float) -> void:
	_rt += dt
	match rocket_state:
		Rk.NONE:
			if _pending.is_empty(): return
			if _rocket == null:
				_rocket = Node3D.new()
				add_child(_rocket)
				_rocket.add_child(Launchpad.rocket_mesh())
				_rfire = Fx.plume(_rocket, Vector3(0, -0.4, 0), [Color(1, 0.95, 0.6, 1), Color(1, 0.6, 0.2, 0.9), Color(0.9, 0.3, 0.2, 0)], 40, 1.2, -9.0, 0.5, 10.0)
				_rsmoke = Fx.plume(self, _g(PAD) + Vector3(0, 0.4, 0), [Color(1, 1, 1, 0.9), Color(0.93, 0.92, 0.9, 0.6), Color(0.9, 0.9, 0.9, 0)], 40, 2.0, 3.2, 3.0, 85.0)
			rocket_state = Rk.COMING
			_rt = 0.0
			_rocket.visible = true
			Sfx.at("rocket", spot(PAD), 0.8, 1.1, 0.02)
			G.toast.emit("A rocket from home is landing!", "good")
		Rk.COMING:
			var f := maxf(0.0, 1.0 - _rt / 7.0)
			_rocket.position = _g(PAD) + Vector3(0, 0.9 + 150.0 * f * f, 0)
			_rfire.emitting = f > 0.03
			_rsmoke.emitting = f < 0.3
			if f > 0.0: return
			_rsmoke.emitting = false
			rocket_state = Rk.LANDED
			_rt = 0.0
			Sfx.at("trip_cheer", spot(Vector2(-10, 12)), 1.0)
			Sfx.at("land", spot(PAD), 0.9)
			if G.player: (G.player as Player).shake(0.25)
			var kinds := []
			for c in _pending: kinds.append_array(c.keys())
			_pending.clear()
			for i in 6:
				var c := VillageMeshes.crate(kinds[i % kinds.size()] if not kinds.is_empty() else "")
				add_child(c)
				var a := deg_to_rad(-70.0 + i * 38.0)
				c.position = _g(PAD + Vector2.from_angle(a) * 3.2) + Vector3(0, 0.22, 0)
				c.rotation.y = a
				crates.append(c)
			for v in people: if randf() < 0.45: v.say(["Hooray!", "Food!", "It landed!", "Lunch!", "Woohoo!"].pick_random(), 2.0)
		Rk.LANDED:
			var busy := people.any(func(v: Villager) -> bool: return v.hold != null)
			if (crates.is_empty() and not busy and _rt > 9.0) or _rt > 75.0:
				rocket_state = Rk.LEAVING
				_rt = 0.0
				for c in crates: c.queue_free()
				crates.clear()
				_restock()
				Sfx.at("rocket", spot(PAD), 0.8, 1.0, 0.02)
		Rk.LEAVING:
			_rocket.position = _g(PAD) + Vector3(0, 0.9 + pow(_rt, 2.6) * 3.2, 0)
			_rfire.emitting = true
			_rsmoke.emitting = _rt < 1.6
			if _rt > 4.8:
				rocket_state = Rk.NONE
				_rocket.visible = false
				_rfire.emitting = false


# ------------------------------------------------------------------ every day

func _process(dt: float) -> void:
	if G.player == null or G.main.worlds.size() <= Isles.LIST.size(): return
	var cam := get_viewport().get_camera_3d()
	var d := cam.global_position.distance_to(global_position) if cam else 0.0
	visible = d < 1000.0
	var on := d < AWAKE + (30.0 if awake else 0.0)
	if on != awake: _wake(on)
	if awake: step(minf(dt, 0.1))
	elif visible: _daily(dt)


## People only live while somebody could see them; where they are follows from the hour.
func _wake(on: bool) -> void:
	awake = on
	for v in people:
		v.visible = on
		v.process_mode = Node.PROCESS_MODE_INHERIT if on else Node.PROCESS_MODE_DISABLED
	if _weather:
		_weather.emitting = on
		_weather.visible = on
	if on:
		for v in people: v.appear()
		_restock()
		return
	rocket_state = Rk.NONE
	_pending.clear()
	for c in crates: c.queue_free()
	crates.clear()
	if _rocket:
		_rocket.visible = false
		_rfire.emitting = false
		_rsmoke.emitting = false


func step(dt: float) -> void:
	_t += dt
	_rocket_step(dt)
	for v in people: v.step(dt)
	if _weather:
		var cam := get_viewport().get_camera_3d()
		_weather.global_position = (cam.global_position if cam else global_position) + Vector3(0, 9.5, 0)
	if _fire_l.visible: _fire_l.light_energy = 2.6 + sin(_t * 13.0) * 0.35 + sin(_t * 7.3) * 0.3
	_daily(dt)


## Lights, smoke, food on the tables and new houses: all that also shows from far away.
func _daily(dt: float) -> void:
	_slow -= dt
	if _slow > 0.0: return
	_slow = 0.4
	var h := hour()
	var ok := fed()
	var nt: float = w.sky.night
	var eve := h >= 17.0 and h < 22.0
	_flames.emitting = eve
	_fire_l.visible = eve and awake
	for l in _lamps:
		l.light_energy = 1.7 * nt
		l.visible = nt > 0.05 and awake
	_steam.emitting = ok and h > 9.0 and h < 20.0
	var cooking := ok and (h > 6.0 and h < 8.5 or h > 10.5 and h < 13.0 or h > 16.5 and h < 20.0)
	for i in _homes.size():
		var hm := _homes[i]
		(hm.smoke as GPUParticles3D).emitting = cooking or (cold and nt > 0.5)
		var lit := nt > 0.35 and h > 12.0 and h < 23.2 or h > 5.4 and h < 6.6
		(hm.night as Node3D).visible = lit
		(hm.day as Node3D).visible = not lit
	var meal := ok and ((h > 11.6 and h < 13.7) or (h > 17.7 and h < 19.4))
	var key := "%s%d" % [meal, int(G.villages[isle].got)]
	if key != _set:
		_set = key
		_serve(meal)
	if int(_t) % 20 == 0: _restock()
	if built < G.houses(isle) and rocket_state == Rk.NONE:
		_build_house(built, awake)
		_next_site()
		_populate(awake)
	if awake: _mingle()


## Neighbours who meet stop for a chat, and everybody waves at you.
func _mingle() -> void:
	var here := to_local(G.player.global_position)
	for i in people.size():
		var a := people[i]
		if a.inside or a.hold or a.talk_t > 0.0: continue
		if a.greeted <= 0.0 and a.position.distance_to(here) < 5.5 and rocket_state == Rk.NONE:
			a.greeted = randf_range(50, 90)
			a.wave_t = 1.6
			if a.chat_t <= 0.0: a.say(["Hello!", "Hi there!", "Oh, it's you!", "Good to see you!", "Welcome!"].pick_random() if fed() else ["Oh... hello.", "Hi. Any food?", "You came!"].pick_random(), 1.8)
		if a.chat_cd > 0.0 or a.chat_t > 0.0 or a.plan.get("pose", "") in ["eat", "mope", "dance", "inside", "music", "watch", "cheer"] or a.plan.k == "tag": continue
		for j in range(i + 1, people.size()):
			var b := people[j]
			if b.inside or b.hold or b.chat_cd > 0.0 or b.chat_t > 0.0 or b.talk_t > 0.0 or b.plan.get("k", "") == "tag": continue
			if a.global_position.distance_to(b.global_position) < 2.8:
				var s := randf_range(4.0, 7.5)
				a.start_chat(b, s)
				b.start_chat(a, s)
				break


func _make_weather() -> void:
	if def.weather == "": return
	var p := GPUParticles3D.new()
	var m := ParticleProcessMaterial.new()
	m.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	m.emission_box_extents = Vector3(20, 1, 20)
	m.direction = Vector3.DOWN
	m.spread = 4
	var lp := LP.new()
	match def.weather:
		"rain":
			lp.cbox(Vector3.ZERO, Vector3(0.012, 0.42, 0.012), Color("d6ecfa"))
			m.gravity = Vector3(1.0, -4, 0)
			m.initial_velocity_min = 15; m.initial_velocity_max = 18
			p.amount = 650; p.lifetime = 0.75
		"snow":
			lp.ball(Vector3.ZERO, Vector3.ONE * 0.045, Color.WHITE, 0)
			m.gravity = Vector3(0.3, -0.2, 0.1)
			m.initial_velocity_min = 1.3; m.initial_velocity_max = 2.2
			m.turbulence_enabled = true
			m.turbulence_noise_strength = 0.8
			p.amount = 500; p.lifetime = 7.0
		"petals":
			lp.quad(Vector3(-0.07, 0, 0), Vector3(0, -0.03, 0.05), Vector3(0.07, 0, 0), Vector3(0, 0.03, -0.05), Color("ffb3cc"))
			m.gravity = Vector3(0.5, -0.1, 0.2)
			m.initial_velocity_min = 0.9; m.initial_velocity_max = 1.6
			m.angle_min = -180; m.angle_max = 180
			m.angular_velocity_min = -120; m.angular_velocity_max = 120
			m.turbulence_enabled = true
			m.turbulence_noise_strength = 1.2
			p.amount = 90; p.lifetime = 9.0
	var sm := StandardMaterial3D.new()
	sm.vertex_color_use_as_albedo = true
	sm.vertex_color_is_srgb = true
	sm.cull_mode = BaseMaterial3D.CULL_DISABLED
	sm.emission_enabled = true
	sm.emission = Color(0.12, 0.13, 0.15)
	p.draw_pass_1 = lp.build(sm)
	p.process_material = m
	p.preprocess = p.lifetime
	p.local_coords = false
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	p.visibility_aabb = AABB(Vector3(-24, -20, -24), Vector3(48, 26, 48))
	p.emitting = false
	p.visible = false
	add_child(p)
	_weather = p
