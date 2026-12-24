class_name World
extends Node3D
## Builds and owns one island. Its data is in local metres; ground(), biome() and friends take scene coordinates.

signal progress(text: String, frac: float)

var data: WorldData
var sky: SkyCycle
var flora: Flora
var grass: Grass
var ground_tex: ImageTexture
var height_tex: ImageTexture
var ready_done := false
var near := true
var _lod_set := false
var theme := {}                   # see WorldData.style(); set on the inhabited islands


func generate(seed_value: int) -> void:
	var t0 := Time.get_ticks_msec()
	data = WorldData.new()
	data.style(theme)
	progress.emit("Raising an island from the sea", 0.05)
	await get_tree().process_frame
	data.setup(seed_value)
	data.build_heights()
	progress.emit("Rolling out the grass", 0.25)
	await get_tree().process_frame
	var res := []
	res.resize(WorldData.CHUNKS * WorldData.CHUNKS)
	# run one chunk here first, so no two threads meet a function on its very first call
	data.build_chunk(0, res)
	var tid := WorkerThreadPool.add_group_task(data.build_chunk.bind(res), res.size(), -1, true)
	while not WorkerThreadPool.is_group_task_completed(tid):
		await get_tree().process_frame
	WorkerThreadPool.wait_for_group_task_completion(tid)
	data.finish_maps(res)
	height_tex = ImageTexture.create_from_image(data.himg)
	ground_tex = ImageTexture.create_from_image(data.cimg)
	_terrain(res)
	progress.emit("Planting far too many trees", 0.5)
	await get_tree().process_frame
	var sc := []
	sc.resize(res.size())
	data.scatter_chunk(0, sc)
	tid = WorkerThreadPool.add_group_task(data.scatter_chunk.bind(sc), sc.size(), -1, true)
	while not WorkerThreadPool.is_group_task_completed(tid):
		await get_tree().process_frame
	WorkerThreadPool.wait_for_group_task_completion(tid)
	if theme.is_empty(): data.place_treasure()
	progress.emit("Waking up the bunnies", 0.75)
	await get_tree().process_frame
	flora = Flora.new()
	add_child(flora)
	flora.build(sc)
	grass = Grass.new()
	add_child(grass)
	grass.setup(height_tex, ground_tex, Vector2(position.x, position.z))
	_water()
	_bridges()
	if sky == null:
		sky = SkyCycle.new()
		add_child(sky)
	ready_done = true
	progress.emit("Tasting the soup", 0.95)
	print("[world] seed %d generated in %d ms" % [seed_value, Time.get_ticks_msec() - t0])


func _terrain(res: Array) -> void:
	var body := StaticBody3D.new()
	body.name = "Ground"
	body.collision_layer = DB.L_WORLD
	body.collision_mask = 0
	add_child(body)
	for idx in res.size():
		var r: Dictionary = res[idx]
		var arr := []
		arr.resize(Mesh.ARRAY_MAX)
		arr[Mesh.ARRAY_VERTEX] = r.v
		arr[Mesh.ARRAY_NORMAL] = r.n
		arr[Mesh.ARRAY_COLOR] = r.c
		var mesh := ArrayMesh.new()
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
		mesh.surface_set_material(0, Mats.terrain())
		var mi := MeshInstance3D.new()
		mi.mesh = mesh
		add_child(mi)
		var shp := ConcavePolygonShape3D.new()
		shp.set_faces(r.v)
		var cs := CollisionShape3D.new()
		cs.shape = shp
		body.add_child(cs)


func _water() -> void:
	var mat := ShaderMaterial.new()
	mat.shader = load("res://shaders/water.gdshader")
	mat.set_shader_parameter("height_tex", height_tex)
	mat.set_shader_parameter("world_size", WorldData.SIZE)
	mat.set_shader_parameter("origin", Vector2(position.x, position.z))
	var pm := PlaneMesh.new()
	pm.size = Vector2(WorldData.SIZE, WorldData.SIZE)
	pm.subdivide_width = 170
	pm.subdivide_depth = 170
	pm.material = mat
	var mi := MeshInstance3D.new()
	mi.mesh = pm
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)


## The open sea: one flat tile for every cell without an island.
static func ocean() -> MultiMeshInstance3D:
	var mat := ShaderMaterial.new()
	mat.shader = load("res://shaders/water.gdshader")
	mat.set_shader_parameter("world_size", WorldData.SIZE)
	mat.set_shader_parameter("origin", Vector2(1e5, 1e5))
	var pm := PlaneMesh.new()
	pm.size = Vector2(WorldData.SIZE, WorldData.SIZE)
	pm.subdivide_width = 3
	pm.subdivide_depth = 3
	pm.material = mat
	var cells: Array[Vector2i] = []
	for z in range(-Isles.SEA, Isles.SEA + 1):
		for x in range(-Isles.SEA, Isles.SEA + 1):
			var c := Vector2i(x, z)
			if c != Vector2i.ZERO and not c in Isles.CELLS: cells.append(c)
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = pm
	mm.instance_count = cells.size()
	for i in cells.size(): mm.set_instance_transform(i, Transform3D(Basis(), Vector3(cells[i].x, 0, cells[i].y) * WorldData.SIZE))
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mi


func _bridges() -> void:
	for b in data.bridges:
		var p: Vector2 = b.pos
		var d: Vector2 = b.dir
		var span := 10.5
		var a := p - d * span
		var e := p + d * span
		var ya := maxf(data.height_at(a.x, a.y), 0.5) + 0.12
		var ye := maxf(data.height_at(e.x, e.y), 0.5) + 0.12
		var lp := LP.new()
		var wood := Color("b98552")
		var dark := Color("8a5c38")
		var side := Vector3(-d.y, 0, d.x)
		var body := StaticBody3D.new()
		body.collision_layer = DB.L_SLAB
		body.collision_mask = 0
		body.set_meta("surface", "wood")
		var pts := []
		for i in 25:
			var f := i / 24.0
			var q := a.lerp(e, f)
			pts.append(Vector3(q.x, lerpf(ya, ye, f) + sin(f * PI) * 1.35, q.y))
		for i in 24:
			var m: Vector3 = (pts[i] + pts[i + 1]) * 0.5
			var fw: Vector3 = (pts[i + 1] - pts[i])
			var basis := Basis(side, fw.normalized().cross(side).normalized() * -1.0, fw.normalized())
			if basis.determinant() < 0: basis.x = -basis.x
			if basis.y.y < 0:
				basis.y = -basis.y
				basis.x = -basis.x
			lp._stack.push_back(lp.t)
			lp.t = Transform3D(basis, m)
			lp.cbox(Vector3.ZERO, Vector3(3.1, 0.12, fw.length() * 0.9), LP.shade(wood, 0.9 + 0.16 * fmod(i * 0.618, 1.0)), 0.03)
			lp.end()
			if i % 2 == 0:
				var cs := CollisionShape3D.new()
				var bx := BoxShape3D.new()
				bx.size = Vector3(3.1, 0.3, fw.length() * 2.15)
				cs.shape = bx
				cs.transform = Transform3D(basis, m + fw * 0.5 - basis.y * 0.09)
				body.add_child(cs)
		for s: float in [-1.0, 1.0]:
			var rail := []
			for i in range(0, 25, 3):
				var q: Vector3 = pts[i] + side * s * 1.5
				lp.bar(q - Vector3(0, 0.25, 0), q + Vector3(0, 0.95, 0), 0.075, 5, dark)
				rail.append(q + Vector3(0, 0.88, 0))
			lp.tube(rail, 0.055, 5, wood)
			var beam := []
			for i in range(0, 25, 3):
				beam.append((pts[i] as Vector3) + side * s * 1.2 - Vector3(0, 0.2, 0))
			lp.tube(beam, 0.13, 5, dark)
		for f: int in [8, 16]:
			for s2: float in [-1.2, 1.2]:
				var q: Vector3 = pts[f] + side * s2
				lp.bar(Vector3(q.x, -3.0, q.z), q, 0.14, 6, dark)
		add_child(lp.node())
		add_child(body)
		var ang := atan2(-d.y, d.x)
		clear_area(Transform3D(Basis(Vector3.UP, ang), Vector3(p.x, 0, p.y)), Vector2(span + 0.5, 1.9), false)


# ------------------------------------------------------------------ queries used by gameplay

func ground(x: float, z: float) -> float:
	return data.height_at(x - position.x, z - position.z)


func biome(x: float, z: float) -> int: return data.biome_at(x - position.x, z - position.z)
func place_name(x: float, z: float) -> String: return data.place_name(x - position.x, z - position.z)
func water_distance(x: float, z: float) -> float: return data.water_distance(x - position.x, z - position.z)


## Full plants and grass up close, simple stand-ins from across the sea.
func set_near(on: bool) -> void:
	if on == near and _lod_set: return
	near = on
	_lod_set = true
	flora.set_near(on)
	grass.visible = on


## Remove plants and grass in a rotated rectangle, in local metres (building footprints, bridges).
func clear_area(xf: Transform3D, half: Vector2, upload := true) -> Array[Vector3]:
	var hit: Array[Vector3] = []
	if flora: hit = flora.clear_rect(xf, half)
	var inv := xf.affine_inverse()
	var r := half.length() + 0.5
	var x0 := clampi(int((xf.origin.x - r + WorldData.HALF) / WorldData.TEXEL), 0, WorldData.TEX - 1)
	var x1 := clampi(int((xf.origin.x + r + WorldData.HALF) / WorldData.TEXEL), 0, WorldData.TEX - 1)
	var z0 := clampi(int((xf.origin.z - r + WorldData.HALF) / WorldData.TEXEL), 0, WorldData.TEX - 1)
	var z1 := clampi(int((xf.origin.z + r + WorldData.HALF) / WorldData.TEXEL), 0, WorldData.TEX - 1)
	for tz in range(z0, z1 + 1):
		for tx in range(x0, x1 + 1):
			var l := inv * Vector3((tx + 0.5) * WorldData.TEXEL - WorldData.HALF, xf.origin.y, (tz + 0.5) * WorldData.TEXEL - WorldData.HALF)
			if absf(l.x) < half.x + 0.25 and absf(l.z) < half.y + 0.25:
				var c := data.cimg.get_pixel(tx, tz)
				if c.a > 0.0:
					c.a = 0.0
					data.cimg.set_pixel(tx, tz, c)
	if upload: refresh_ground()
	return hit


func refresh_ground() -> void:
	ground_tex.update(data.cimg)
