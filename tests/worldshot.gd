extends Node3D
## Dev tool: generate an island and photograph it. -- <seed> <outprefix> [views]

var world: World
var cam: Camera3D
var views := []
var outp := "user://world"
var idx := -1
var wait := 0


func _ready() -> void:
	var a := OS.get_cmdline_user_args()
	var s := int(a[0]) if a.size() > 0 else 1
	if a.size() > 1: outp = a[1]
	var which := a[2].split(",") if a.size() > 2 else PackedStringArray(["yard", "top", "river", "wood"])
	world = World.new()
	add_child(world)
	await world.generate(s)
	print("flora: ", world.flora.counts())
	world.refresh_ground()
	world.sky.running = false
	cam = Camera3D.new()
	cam.fov = 72
	cam.far = 3000
	add_child(cam)
	for w in which:
		var hr := 10.0
		var nm := w
		if "@" in w:
			nm = w.split("@")[0]
			hr = float(w.split("@")[1])
		views.append([nm, hr, w])
	_next()


func eye(x: float, z: float, h := 1.7) -> Vector3:
	return Vector3(x, maxf(world.ground(x, z), 0.0) + h, z)


func _next() -> void:
	idx += 1
	if idx >= views.size():
		get_tree().quit()
		return
	var d := world.data
	world.sky.hour = views[idx][1]
	world.sky.apply()
	match views[idx][0]:
		"yard":
			cam.position = eye(0, 30); cam.look_at(Vector3(0, 9, -20))
		"top":
			cam.position = Vector3(0, 330, 210); cam.look_at(Vector3(0, 0, 5))
		"river":
			var i := int(d.river.size() * 0.33)
			var p := d.river[i]
			var q := d.river[i - 9]
			cam.position = eye(q.x, q.y, 4.0); cam.look_at(Vector3(p.x, 1.0, p.y))
		"bridge":
			var p: Vector2 = d.bridges[0].pos
			var n: Vector2 = d.bridges[0].dir
			var q := p + n * 16.0 * signf(n.dot(-p)) + Vector2(-n.y, n.x) * 9.0
			cam.position = eye(q.x, q.y, 1.9); cam.look_at(Vector3(p.x, 1.6, p.y))
		"summit":
			var s := d.seeds[0]
			cam.position = s + Vector3(0, 3, 0); cam.look_at(Vector3(0, 0, 0))
		"beach":
			for k in 200:
				var r := 230.0 - k
				if world.ground(0, r) > 1.0:
					cam.position = eye(0, r, 1.7); cam.look_at(Vector3(60, 0, r + 14)); break
		_:
			# any biome by index name: find a big patch of it
			var bi := ["meadow", "wood", "pine", "autumn", "blossom", "beach2", "wetland", "highland", "snow"].find(views[idx][0])
			var best := Vector2.ZERO
			var bs := -1
			for zz in range(-190, 191, 12):
				for xx in range(-190, 191, 12):
					var sc := 0
					for o: Vector2 in [Vector2(0, 0), Vector2(14, 0), Vector2(-14, 0), Vector2(0, 14), Vector2(0, -14), Vector2(24, 24), Vector2(-24, 24), Vector2(24, -24), Vector2(-24, -24)]:
						if d.biome_at(xx + o.x, zz + o.y) == bi: sc += 1
					if sc > bs:
						bs = sc; best = Vector2(xx, zz)
			cam.position = eye(best.x + 12, best.y + 12, 1.8)
			cam.look_at(eye(best.x - 6, best.y - 6, 1.9))
	RenderingServer.global_shader_parameter_set("player_pos", cam.position)
	wait = 0


func _process(_dt: float) -> void:
	if idx < 0 or idx >= views.size(): return
	wait += 1
	if wait == 25:
		var f := "%s_%s.png" % [outp, views[idx][2].replace("@", "_")]
		get_viewport().get_texture().get_image().save_png(f)
		print("saved ", f, "  draw calls ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME),
			"  tris ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME),
			"  gpu ms ", snappedf(RenderingServer.viewport_get_measured_render_time_gpu(get_viewport().get_viewport_rid()), 0.01), " fps ", Engine.get_frames_per_second())
		_next()
