class_name Farm
extends Station
## Plants grow in place; a gantry picks the ripest one each cycle. Water is optional and gives +50%.

const COLS := 7
const ROWS := 3
var water := 0.0                 # seconds of irrigation left
var crops: MultiMeshInstance3D
var gantry: Node3D
var claw: Node3D
var flying: MeshInstance3D
var spray: Array[GPUParticles3D] = []
var _grow := PackedFloat32Array()
var _last_made := 0
var _from := Vector3.ZERO
var _fly := 1.0
var _spray_t := 0.0


func on_placed() -> void:
	if factory.world: site = factory.world.data.fertility(global_position.x, global_position.z)


func accept(_port: Port, item: int, _over := 0.0) -> bool:
	if DB.item_ids[item] != "water":
		wrong_item = item
		return false
	if water > 25.0: return false
	water += 10.0
	factory.stat_used(item, 1)
	return true


func tick(dt: float) -> void:
	super(dt)
	water = maxf(0.0, water - dt)


func _extra_speed() -> float:
	return 1.5 if water > 0.0 else 1.0


func info() -> Array:
	return [["Soil", "%d%%" % (site * 100)], ["Irrigation", "+50%" if water > 0 else "dry (add water)"]]


func _spot(i: int) -> Vector3:
	var row := i / COLS
	var col := i % COLS
	if row % 2: col = COLS - 1 - col
	return Vector3(-3.1 + col * 0.82, 0.56, -1.75 + row * 1.25)


func _visual() -> void:
	set_meta("at_speed", Vector3(2.6, 0, -2.3))
	set_meta("at_yield", Vector3(3.9, 0, -2.2))
	var lp := LP.new()
	var wood := Color("b07a48")
	lp.box(Vector3(-0.65, 0.1, -0.5), Vector3(6.0, 0.4, 4.1), Color("6b4a30"), 0.03, Color("7a5536"))
	for r in ROWS: lp.box(Vector3(-0.65, 0.46, -1.75 + r * 1.25), Vector3(5.8, 0.1, 0.55), Color("5b3d27"), 0.04)
	for s: float in [-1.0, 1.0]:
		lp.box(Vector3(-0.65, 0.1, -0.5 + s * 2.1), Vector3(6.3, 0.6, 0.18), wood, 0.04)
		lp.box(Vector3(-0.65 + s * 3.08, 0.1, -0.5), Vector3(0.18, 0.6, 4.3), wood, 0.04)
		lp.box(Vector3(-0.65, 0.72, -0.5 + s * 2.1), Vector3(6.3, 0.08, 0.1), Color("5b6674"))
	# collection hopper
	lp.box(Vector3(3.2, 0.1, 0), Vector3(1.1, 1.3, 2.0), Color("6fb53f"), 0.08)
	lp.box(Vector3(3.2, 1.38, 0), Vector3(1.4, 0.3, 2.3), Color("83c94e"), 0.08)
	lp.box(Vector3(3.2, 1.6, 0), Vector3(1.0, 0.1, 1.8), Color("2a303b"))
	# sprinkler pipework from the water inlet
	var bl := Color("4bb6ea")
	lp.tube([Vector3(-3.8, 0.8, 0), Vector3(-3.8, 0.8, 2.0), Vector3(1.2, 0.8, 2.0)], 0.08, 6, bl)
	for x: float in [-2.6, 1.2]:
		lp.bar(Vector3(x, 0.4, 1.72), Vector3(x, 1.7, 1.72), 0.06, 6, bl)
		lp.cyl(Vector3(x, 1.65, 1.72), 0.14, 0.09, 0.14, 7, Color("f3c94b"))
	# scarecrow chef
	lp.bar(Vector3(-3.2, 0.5, -2.35), Vector3(-3.2, 2.1, -2.35), 0.05, 4, wood)
	lp.bar(Vector3(-3.75, 1.6, -2.35), Vector3(-2.65, 1.6, -2.35), 0.05, 4, wood)
	lp.box(Vector3(-3.2, 1.1, -2.35), Vector3(0.45, 0.65, 0.22), Color("e2504c"), 0.04)
	lp.ball(Vector3(-3.2, 2.0, -2.35), Vector3.ONE * 0.2, Color("f0d9a0"), 1)
	lp.cyl(Vector3(-3.2, 2.13, -2.35), 0.17, 0.19, 0.16, 8, Color.WHITE)
	lp.ball(Vector3(-3.2, 2.36, -2.35), Vector3(0.24, 0.14, 0.24), Color.WHITE, 1)
	finish_body(lp)
	add_lamp(Vector3(3.2, 1.7, -0.95))
	gantry = Node3D.new()
	add_child(gantry)
	var gl := LP.new()
	for z: float in [-2.6, 1.6]:
		gl.box(Vector3(0, 0.78, z), Vector3(0.5, 0.2, 0.22), Color("3b4452"), 0.03)
		gl.bar(Vector3(0, 0.9, z), Vector3(0, 2.1, z), 0.07, 5, Color("f3c94b"))
	gl.bar(Vector3(0, 2.1, -2.65), Vector3(0, 2.1, 1.65), 0.09, 5, Color("f3c94b"))
	gantry.add_child(gl.node())
	claw = Node3D.new()
	gantry.add_child(claw)
	var cl := LP.new()
	cl.box(Vector3(0, 0.75, 0), Vector3(0.32, 0.24, 0.36), Color("e2574c"), 0.04)
	cl.bar(Vector3(0, 0, 0), Vector3(0, 0.8, 0), 0.04, 5, Color("c9d2dc"))
	for k in 3:
		var d := Vector3(cos(TAU * k / 3.0), 0, sin(TAU * k / 3.0))
		cl.tube([Vector3.ZERO, d * 0.17 + Vector3(0, -0.08, 0), d * 0.09 + Vector3(0, -0.28, 0)], 0.03, 4, Color("c9d2dc"))
	claw.add_child(cl.node())
	flying = MeshInstance3D.new()
	flying.visible = false
	add_child(flying)
	crops = MultiMeshInstance3D.new()
	add_child(crops)
	_grow.resize(COLS * ROWS)
	for i in _grow.size(): _grow[i] = 0.35 + 0.65 * (1.0 - float(i) / _grow.size())
	_recipe_changed()
	if not ghost:
		for x: float in [-2.6, 1.2]:
			spray.append(Fx.plume(self, Vector3(x, 1.8, 1.7), [Color(0.7, 0.92, 1, 0.9), Color(0.6, 0.86, 1, 0)], 22, 0.14, 2.6, 0.8, 55.0))
	solid(Vector3(-0.65, 0, -0.5), Vector3(6.3, 0.75, 4.4))
	solid(Vector3(3.2, 0, 0), Vector3(1.5, 1.7, 2.3))
	gadget = Gadget.new().setup(self, "charge", "Sprinkler valve", "Turn", "Hold E to build pressure, let go in the green.")
	gadget.position = Vector3(-0.7, 0.1, 2.35)
	add_child(gadget)
	var st := LP.new()
	st.bar(Vector3.ZERO, Vector3(0, 1.05, 0), 0.09, 7, bl)
	st.box(Vector3(0, 0.9, 0), Vector3(0.3, 0.3, 0.3), Color("3aa0d4"), 0.05)
	gadget.add_part(st.node())
	var wh := LP.new()
	wh.at(Vector3.ZERO, Vector3(90, 0, 0))
	wh.torus(Vector3.ZERO, 0.3, 0.05, 12, 5, Color("e2463c"))
	for k in 3: wh.bar(Vector3.ZERO, Vector3(cos(TAU * k / 3.0), 0, sin(TAU * k / 3.0)) * 0.3, 0.035, 4, Color("e2463c"))
	wh.cyl(Vector3(0, -0.12, 0), 0.07, 0.07, 0.2, 6, Color("c9d2dc"))
	wh.end()
	var wheel := gadget.add_part(wh.node(), Vector3(0, 1.05, 0.26))
	gadget.pose = func(v: float, _t: float) -> void:
		wheel.rotation.z = -v * TAU * 1.4
		if v > 0.05: _spray_t = 0.4 + v * 2.0
	gadget.hit_box(Vector3(0, 0.85, 0.1), Vector3(1.0, 1.5, 0.8))


static func plant_mesh(crop: String) -> ArrayMesh:
	var lp := LP.new()
	match crop:
		"carrot":
			lp.at(Vector3(0, -0.36, 0))
			ItemMeshes.carrot_shape(lp, 0.13, 0.46, 7)
			lp.end()
			for k in 6:
				var d := Vector3(cos(TAU * k / 6.0), 0, sin(TAU * k / 6.0))
				lp.tube([Vector3(0, 0.08, 0), d * 0.1 + Vector3(0, 0.3, 0), d * 0.26 + Vector3(0, 0.44, 0)], 0.045, 4, Color("58b947") if k % 2 else Color("6cc957"), 0.012)
		"wheat":
			for k in 5:
				var d := Vector3(cos(TAU * k / 5.0), 0, sin(TAU * k / 5.0)) * 0.11
				ItemMeshes.wheat_stalk(lp, d, d * 1.5 + Vector3(0, 0.62 + 0.06 * (k % 2), 0), 1.15)
		"tomato":
			lp.bar(Vector3.ZERO, Vector3(0, 1.0, 0), 0.025, 4, Color("b98552"))
			lp.ball(Vector3(0, 0.36, 0), Vector3(0.25, 0.3, 0.25), Color("5aa845"), 1, Color("3f7f35"), 0.1, 3)
			lp.ball(Vector3(0, 0.74, 0), Vector3(0.18, 0.22, 0.18), Color("68b850"), 1, Color("47913c"), 0.1, 4)
			for q: Array in [[0.2, 0.3, 0.12], [-0.21, 0.4, 0.05], [0.02, 0.52, 0.22], [0.1, 0.74, -0.15], [-0.08, 0.2, 0.22]]:
				lp.ball(Vector3(q[0], q[1], q[2]), Vector3.ONE * 0.085, Color("f04a35"), 0)
	return lp.build()


func _recipe_changed() -> void:
	if crops == null: return
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = plant_mesh(recipe.id)
	mm.instance_count = COLS * ROWS
	crops.multimesh = mm
	flying.mesh = ItemMeshes.get_mesh(recipe.out)
	_last_made = made
	_draw_crops()


func _draw_crops() -> void:
	for i in _grow.size():
		var g := maxf(_grow[i], 0.02)
		var b := Basis(Vector3.UP, i * 2.4).scaled(Vector3(0.5 + 0.5 * g, g, 0.5 + 0.5 * g) * 1.15)
		crops.multimesh.set_instance_transform(i, Transform3D(b, _spot(i)))


func _anim(dt: float) -> void:
	var n := COLS * ROWS
	var cur := made % n
	if made != _last_made:
		var picked := (_last_made) % n
		_last_made = made
		_grow[picked] = 0.0
		_from = _spot(picked) + Vector3(0, 0.3, 0)
		_fly = 0.0
	var rate: float = dt * spin / (recipe.time * n * 0.86)
	for i in n: _grow[i] = minf(1.0, _grow[i] + rate)
	if state == St.WORKING: _grow[cur] = maxf(_grow[cur], progress)
	_draw_crops()
	var goal := _spot(cur)
	gantry.position.x = lerpf(gantry.position.x, goal.x, 1.0 - exp(-dt * 7.0))
	var dip := smoothstep(0.55, 0.95, progress)
	claw.position = Vector3(0, lerpf(claw.position.y, lerpf(1.35, 0.85, dip), 1.0 - exp(-dt * 12.0)), lerpf(claw.position.z, goal.z, 1.0 - exp(-dt * 7.0)))
	if _fly < 1.0:
		_fly = minf(1.0, _fly + dt * 1.8)
		flying.visible = true
		flying.position = _from.lerp(Vector3(3.2, 1.7, 0), _fly) + Vector3(0, sin(_fly * PI) * 1.4, 0)
		flying.rotation.x += dt * 6.0
	else:
		flying.visible = false
	_spray_t = maxf(0.0, _spray_t - dt)
	for s in spray: s.emitting = _spray_t > 0.0 or water > 0.0 or zest > 0.3
