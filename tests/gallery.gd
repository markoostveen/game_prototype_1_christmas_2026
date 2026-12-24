extends Node3D
## Dev tool: renders models offscreen. godot res://tests/gallery.tscn -- <what> <outfile>

var what := "items"
var out := "user://gallery.png"
var frames := 0
var nodes: Array[Building] = []


func _ready() -> void:
	var a := OS.get_cmdline_user_args()
	if a.size() > 0: what = a[0]
	if a.size() > 1: out = a[1]
	var we := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color("bfe3ef")
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color("cfe3f5")
	e.ambient_light_energy = 0.55
	e.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	e.ssao_enabled = true
	we.environment = e
	add_child(we)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-48, 38, 0)
	sun.light_color = Color("fff1d8")
	sun.light_energy = 1.25
	sun.shadow_enabled = true
	add_child(sun)
	var floor_lp := LP.new()
	floor_lp.box(Vector3(0, -0.5, 0), Vector3(80, 0.5, 80), Color("9fce7a"))
	add_child(floor_lp.node())
	var cam := Camera3D.new()
	cam.fov = 40
	add_child(cam)
	match what:
		"items":
			var i := 0
			for id: String in DB.ITEMS:
				var m := MeshInstance3D.new()
				m.mesh = ItemMeshes.get_mesh(id)
				m.position = Vector3((i % 6 - 2.5) * 0.75, 0, (i / 6) * 0.85)
				add_child(m)
				i += 1
			cam.position = Vector3(0, 2.4, 4.4)
			cam.look_at(Vector3(0, 0.15, 0.35))
			cam.fov = 48
		_:
			custom(cam)


func custom(cam: Camera3D) -> void:
	var parts := what.split(":")
	if parts[0] == "st":
		# st:<id,id,...>  stations in a row, seen from the operator side
		var x := 0.0
		var ids := parts[1].split(",")
		var fac := Factory.new()
		add_child(fac)
		var tot := 0.0
		for id in ids: tot += DB.BUILDINGS[id].size.x + 2.0
		x = -tot / 2
		for id in ids:
			var w: float = DB.BUILDINGS[id].size.x + 2.0
			var b := fac.place(id, Transform3D(Basis(), Vector3(x + w / 2, 0.02, 0)))
			b.powered = 1.0
			if b is Station:
				var s := b as Station
				s.busy = true; s.progress = 0.6; s.state = Station.St.WORKING
				if parts.size() > 2: for k: String in s.lv: s.lv[k] = int(parts[2])
				s._refresh_upgrades()
			nodes.append(b)
			x += w
		cam.fov = 38
		cam.position = Vector3(tot * 0.16, 3.5 + tot * 0.3, tot * 1.02 + 6)
		cam.look_at(Vector3(0, 2.0, 0))
	if parts[0] == "flora":
		var names: Array = FloraMeshes.names()
		var i := 0
		for nm: String in names:
			var m := MeshInstance3D.new()
			m.mesh = FloraMeshes.get_mesh(nm)
			m.position = Vector3((i % 9 - 4) * 6.0, 0, (i / 9) * 7.0 - 12)
			add_child(m)
			i += 1
		cam.position = Vector3(0, 17, 34)
		cam.look_at(Vector3(0, 0, 2))
		cam.fov = 50


func _process(_d: float) -> void:
	frames += 1
	for b in nodes: b.animate(0.05)
	if frames == 40:
		get_viewport().get_texture().get_image().save_png(out)
		print("saved ", out)
		get_tree().quit()
