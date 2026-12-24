class_name Launchpad
extends Building
## Takes anything edible and flings it at hungry people in a carrot.

enum Ph { LOADING, COUNTDOWN, LIFTOFF, AWAY, ARRIVE }
const T := {Ph.COUNTDOWN: 2.4, Ph.LIFTOFF: 4.5, Ph.AWAY: 1.2, Ph.ARRIVE: 3.4}
const QUEUE := 24
const GRACE := 8.0

signal lifted(batch: Dictionary)

var phase: int = Ph.LOADING
var pt := 0.0
var cargo := {}
var cargo_n := 0
var queue := PackedInt32Array()
var bonus := 0.0
var full_t := 0.0
var wrong_item := -1
var gadget: Gadget
var rocket: Node3D
var arm: Node3D
var fire: GPUParticles3D
var smoke: GPUParticles3D
var bar: MeshInstance3D
var _lever: Node3D
var _light: OmniLight3D
var _pulse := 0.0


func _ports() -> void:
	for s: float in [-1.0, 1.0]:
		for z: float in [-2.2, 2.2]:
			add_port(true, Vector3(s * half.x, 1, z), Vector3(s, 0, 0))


func capacity() -> int: return G.cargo_size()


func accept(_port: Port, item: int, _over := 0.0) -> bool:
	if DB.ITEMS[DB.item_ids[item]].food <= 0:
		wrong_item = item
		return false
	wrong_item = -1
	if phase == Ph.LOADING and cargo_n < capacity(): _load(item)
	elif queue.size() < QUEUE: queue.append(item)
	else: return false
	return true


func _load(item: int) -> void:
	cargo[item] = cargo.get(item, 0) + 1
	cargo_n += 1
	_pulse = 1.0


func tick(dt: float) -> void:
	if phase == Ph.LOADING:
		while not queue.is_empty() and cargo_n < capacity():
			_load(queue[0])
			queue.remove_at(0)
		if cargo_n >= capacity():
			full_t += dt
			# wait for a hand on the lever, then go anyway
			if full_t >= GRACE and not (gadget and gadget.in_use): launch(0.0)
		return
	pt += dt
	if pt < T[phase]: return
	pt = 0.0
	match phase:
		Ph.COUNTDOWN:
			phase = Ph.LIFTOFF
			var batch := cargo.duplicate()
			cargo = {}
			cargo_n = 0
			G.deliver(batch, bonus)
			lifted.emit(batch)
		Ph.LIFTOFF: phase = Ph.AWAY
		Ph.AWAY: phase = Ph.ARRIVE
		Ph.ARRIVE: phase = Ph.LOADING


func launch(b: float) -> void:
	if phase != Ph.LOADING or cargo_n == 0: return
	bonus = b
	full_t = 0.0
	pt = 0.0
	phase = Ph.COUNTDOWN


func _visual() -> void:
	var lp := LP.new()
	var con := Color("bdb7a9")
	lp.box(Vector3.ZERO, Vector3(14, 0.3, 14), con, 0.06, Color("d2ccbe"))
	lp.cyl(Vector3(0, 0.28, 0), 4.3, 4.0, 0.4, 16, Color("7d8896"), 0.08, Color("949fac"))
	lp.cyl(Vector3(0, 0.66, 0), 2.3, 2.3, 0.05, 16, Color("2e3541"))
	for k in 16:
		if k % 2: continue
		lp.at(Vector3.ZERO, Vector3(0, k * 22.5, 0))
		lp.box(Vector3(3.35, 0.66, 0), Vector3(0.95, 0.05, 0.75), Color("f3c94b"))
		lp.end()
	for p in ports:
		StationKit.port(lp, p)
		var s := signf(p.pos.x)
		lp.box(Vector3(s * 4.9, 0.28, p.pos.z), Vector3(3.0, 1.1, 1.0), Color("5b6674"), 0.1)
	# gantry
	var g := Color("e2574c")
	for x: float in [-0.9, 0.9]:
		for z: float in [-5.0, -3.6]: lp.box(Vector3(x, 0.3, z), Vector3(0.22, 13.2, 0.22), g)
	for i in 7:
		var y := 1.8 + i * 1.85
		for z: float in [-5.0, -3.6]:
			lp.cbox(Vector3(0, y, z), Vector3(1.8, 0.14, 0.14), g)
			if i < 6: lp.bar(Vector3(-0.9, y, z), Vector3(0.9, y + 1.85, z), 0.05, 4, LP.shade(g, 0.85))
		for x: float in [-0.9, 0.9]: lp.cbox(Vector3(x, y, -4.3), Vector3(0.14, 0.14, 1.4), g)
	lp.box(Vector3(0, 13.4, -4.3), Vector3(2.5, 0.25, 2.1), Color("f6ead2"), 0.05)
	lp.bar(Vector3(0, 13.6, -4.3), Vector3(0, 15.6, -4.3), 0.06, 5, Color("5b6674"))
	lp.ball(Vector3(0, 15.7, -4.3), Vector3.ONE * 0.2, LP.glow(Color("ff5648")), 0)
	# cargo gauge
	lp.box(Vector3(-2.6, 0.28, 5.4), Vector3(0.9, 3.4, 0.4), Color("3b4452"), 0.08)
	add_child(lp.node())
	var b := LP.new()
	b.box(Vector3.ZERO, Vector3(0.56, 1.0, 0.08), LP.glow(Color("ff9a35"), 0.7))
	bar = b.node()
	bar.position = Vector3(-2.6, 0.5, 5.62)
	bar.scale.y = 0.01
	add_child(bar)
	arm = Node3D.new()
	arm.position = Vector3(0, 8.4, -3.6)
	add_child(arm)
	var al := LP.new()
	al.cbox(Vector3(0, 0, 0.95), Vector3(0.9, 0.3, 2.0), Color("f6ead2"), 0.05)
	arm.add_child(al.node())
	rocket = Node3D.new()
	rocket.position.y = 1.5
	add_child(rocket)
	rocket.add_child(rocket_mesh())
	if not ghost:
		fire = Fx.plume(rocket, Vector3(0, -0.4, 0), [Color(1, 0.95, 0.6, 1), Color(1, 0.6, 0.2, 0.9), Color(0.9, 0.3, 0.2, 0)], 40, 1.2, -9.0, 0.5, 10.0)
		smoke = Fx.plume(self, Vector3(0, 0.8, 0), [Color(1, 1, 1, 0.9), Color(0.93, 0.92, 0.9, 0.6), Color(0.9, 0.9, 0.9, 0)], 50, 2.0, 3.6, 3.0, 85.0)
		_light = OmniLight3D.new()
		_light.light_color = Color("ffb05a")
		_light.omni_range = 26
		_light.light_energy = 0
		rocket.add_child(_light)
	for q: Array in [[Vector3.ZERO, Vector3(14, 0.3, 14)], [Vector3(0, 0, 0), Vector3(6.8, 0.68, 6.8)], [Vector3(0, 0, 0), Vector3(2.4, 11, 2.4)], [Vector3(0, 0, -4.3), Vector3(2.1, 13.4, 1.7)], [Vector3(-2.6, 0, 5.4), Vector3(0.9, 3.7, 0.4)]]:
		solid(q[0], q[1])
	for p in ports: solid(Vector3(signf(p.pos.x) * 5.2, 0, p.pos.z), Vector3(3.6, 1.8, 1.5))
	gadget = Gadget.new().setup(self, "lever", "Launch lever", "Pull", "Press E while the marker is in the green for a perfect launch.")
	gadget.position = Vector3(0, 0.3, 5.6)
	add_child(gadget)
	var ped := LP.new()
	ped.box(Vector3.ZERO, Vector3(1.1, 0.9, 0.6), Color("3b4452"), 0.08)
	StationKit.stripes(ped, Vector3(0, 0.45, 0.31), 1.0, 0.24)
	gadget.add_part(ped.node())
	_lever = Node3D.new()
	_lever.position = Vector3(0, 0.85, 0)
	gadget.add_child(_lever)
	var lv := LP.new()
	lv.bar(Vector3.ZERO, Vector3(0, 0.75, 0), 0.055, 6, Color("d6dee6"))
	lv.ball(Vector3(0, 0.82, 0), Vector3.ONE * 0.16, Color("f0483a"), 1)
	gadget.add_part(lv.node(), Vector3.ZERO, _lever)
	gadget.pose = func(v: float, _t: float) -> void: _lever.rotation.x = lerpf(-0.6, 0.9, v)
	gadget.idle_pose = func(dt: float) -> void: _lever.rotation.x = lerpf(_lever.rotation.x, -0.6, 1.0 - exp(-dt * 6.0))
	gadget.blocker = func() -> String:
		if phase != Ph.LOADING: return "The next carrot is on its way"
		return "" if cargo_n > 0 else "Load some food first"
	gadget.on_result = func(score: float) -> void: launch(0.25 if score > 0.85 else (0.1 if score > 0.4 else 0.0))
	gadget.hit_box(Vector3(0, 0.85, 0), Vector3(1.3, 1.8, 1.0))


static func rocket_mesh() -> MeshInstance3D:
	var lp := LP.new()
	# a carrot flying tip first, greens as the exhaust collar
	lp.at(Vector3(0, 8.6, 0), Vector3(180, 0, 0))
	ItemMeshes.carrot_shape(lp, 1.5, 8.0, 12)
	lp.end()
	for k in 7:
		var a := TAU * k / 7.0
		var d := Vector3(cos(a), 0, sin(a))
		lp.tube([Vector3(0, 0.9, 0) + d * 0.6, d * 1.15 + Vector3(0, 0.3, 0), d * 1.7 + Vector3(0, -0.5, 0)], 0.24, 5, Color("58b947") if k % 2 else Color("469f3a"), 0.05)
	for k in 3:
		lp.at(Vector3.ZERO, Vector3(0, 60 + k * 120, 0))
		lp.prism(Vector3(1.75, 1.6, 0), PackedVector2Array([Vector2(-0.6, 0.9), Vector2(-0.4, -0.5), Vector2(0.75, -1.5), Vector2(0.55, -0.1)]), 0.2, Color("f6ead2"))
		lp.end()
	lp.cyl(Vector3(0, 0.0, 0), 0.75, 0.55, 0.7, 10, Color("4a5260"))
	lp.prism(Vector3(0, 4.6, 1.12), LP.circle_poly(0.52, 12), 0.35, Color("f6ead2"))
	lp.prism(Vector3(0, 4.6, 1.2), LP.circle_poly(0.38, 12), 0.3, LP.glow(Color("8fe3ff"), 0.5))
	lp.prism(Vector3(0, 2.6, 1.42), LP.heart_poly(0.42), 0.2, Color("ff5d7d"))
	return lp.node()


func animate(dt: float) -> void:
	anim_t += dt
	_pulse = move_toward(_pulse, 0.0, dt * 4.0)
	if gadget: gadget.idle(dt)
	if bar: bar.scale.y = lerpf(bar.scale.y, maxf(0.01, 2.9 * cargo_n / capacity()), 1.0 - exp(-dt * 6.0))
	if rocket == null: return
	var y := 1.5
	var burn := false
	var smk := false
	var shake := 0.0
	rocket.visible = phase != Ph.AWAY
	match phase:
		Ph.LOADING: rocket.scale = Vector3(1.0 + _pulse * 0.03, 1.0 - _pulse * 0.02, 1.0 + _pulse * 0.03)
		Ph.COUNTDOWN:
			shake = pt / T[phase] * 0.05
			smk = pt > 1.0
		Ph.LIFTOFF:
			y += pow(pt, 2.6) * 3.4
			burn = true
			smk = pt < 2.0
			shake = 0.05
		Ph.ARRIVE:
			var f: float = 1.0 - pt / T[phase]
			y += 60.0 * f * f
			burn = f > 0.08
			smk = f < 0.3
	rocket.position = Vector3(randf_range(-shake, shake), y, randf_range(-shake, shake))
	if fire: fire.emitting = burn
	if smoke: smoke.emitting = smk
	if _light: _light.light_energy = 5.0 if burn else 0.0
	arm.rotation.y = lerpf(arm.rotation.y, 0.0 if phase == Ph.LOADING else 1.5, 1.0 - exp(-dt * 3.0))


func info() -> Array:
	var rows := [["Cargo", "%d / %d" % [cargo_n, capacity()]], ["Waiting", str(queue.size())]]
	for i: int in cargo: rows.append([DB.ITEMS[DB.item_ids[i]].name, str(cargo[i])])
	return rows


func save_data() -> Dictionary:
	# a rocket caught mid-countdown goes back to loading with its cargo intact
	var c := {}
	for i: int in cargo: c[DB.item_ids[i]] = cargo[i]
	return {"cargo": c, "q": Array(queue).map(func(i: int) -> String: return DB.item_ids[i])}


func load_data(d: Dictionary) -> void:
	cargo = {}
	cargo_n = 0
	for k: String in d.get("cargo", {}):
		cargo[DB.item_idx[k]] = int(d.cargo[k])
		cargo_n += int(d.cargo[k])
	queue = PackedInt32Array()
	for k: String in d.get("q", []): queue.append(DB.item_idx[k])
