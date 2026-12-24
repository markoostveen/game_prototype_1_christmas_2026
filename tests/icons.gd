extends Node3D
## Dev tool: renders every item and building to assets/icons/*.png. Run through tools/offscreen.sh.

var list: Array[String] = []
var vp: SubViewport
var cam: Camera3D
var holder: Node3D


func _ready() -> void:
	vp = SubViewport.new()
	vp.size = Vector2i(512, 512)
	vp.transparent_bg = true
	vp.msaa_3d = Viewport.MSAA_4X
	vp.own_world_3d = true
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(vp)
	var e := Environment.new()
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color("cfe0f5")
	e.ambient_light_energy = 0.75
	e.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	e.tonemap_white = 1.6
	var we := WorldEnvironment.new()
	we.environment = e
	vp.add_child(we)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-48, 28, 0)
	sun.light_energy = 1.35
	sun.light_color = Color("fff2dc")
	sun.shadow_enabled = true
	vp.add_child(sun)
	cam = Camera3D.new()
	cam.fov = 24
	vp.add_child(cam)
	cam.make_current()
	list.append_array(DB.item_ids)
	for id: String in DB.BUILDINGS: list.append(id)
	list.append_array(["heart", "seed", "bolt", "crumb", "jetpack", "app"])
	list.append_array(Pals.KINDS.keys())
	list.append("bird")
	var only := OS.get_cmdline_user_args()          # names to render; everything when empty
	if not only.is_empty(): list.assign(Array(only))
	for id in list: await shoot(id)
	print("icons: ", list.size())
	get_tree().quit()


func shoot(id: String) -> void:
	holder = Node3D.new()
	vp.add_child(holder)
	var dir := Vector3(0.62, 0.55, 1.0)
	if DB.ITEMS.has(id):
		var m := MeshInstance3D.new()
		m.mesh = ItemMeshes.get_mesh(id)
		holder.add_child(m)
	elif DB.belt_mk(id) > 0:
		var p := BeltPath.make(Vector3(-2, 1, 0.6), Vector3.RIGHT, Vector3(2, 1, -0.6), Vector3.RIGHT)
		var ms := Belt.make_meshes(p, DB.BELT_COLOR[DB.belt_mk(id)], Callable())
		for i in 2:
			var m := MeshInstance3D.new()
			m.mesh = ms[i]
			if i == 1:
				var sm := ShaderMaterial.new()
				sm.shader = load("res://shaders/belt.gdshader")
				m.material_override = sm
			holder.add_child(m)
		for k in 4:
			var c := MeshInstance3D.new()
			c.mesh = ItemMeshes.get_mesh(["carrot", "tomato", "bread", "cheese"][k])
			c.transform = p.sample(0.5 + k * p.length / 4.3)
			holder.add_child(c)
	elif Pals.KINDS.has(id):
		holder.add_child(PalMeshes.rig(id).root)
		dir = Vector3(0.4, 0.22, 1.0)
	elif id == "bird":
		var b := Bird.new()
		holder.add_child(b)
		b.visible = true
		for i in 30: b.pose(0.05)
		dir = Vector3(0.8, 0.25, 1.0)
	elif DB.BUILDINGS.has(id):
		var b := Factory.create(id, true)
		holder.add_child(b)
		b.build_visual()
		if b is Station:
			(b as Station).busy = true
			(b as Station).progress = 0.8
			(b as Station).state = 0
			b.powered = 1.0
			for i in 20: b.animate(0.05)
	else:
		var lp := LP.new()
		dir = Vector3(0.3, 0.2, 1.0)
		match id:
			"heart": lp.prism(Vector3.ZERO, LP.heart_poly(1.0), 0.6, Color("ff5d7d"), Color("d93f62"))
			"seed":
				lp.ball(Vector3.ZERO, Vector3(0.6, 0.95, 0.4), Color("ffc52e"), 1, Color("e79a12"))
				lp.cone(Vector3(0, 0.8, 0), 0.2, 0.45, 6, Color("8bd05a"))
			"bolt": lp.prism(Vector3.ZERO, PackedVector2Array([Vector2(0.15, 1.0), Vector2(-0.55, -0.12), Vector2(-0.05, -0.12), Vector2(-0.15, -1.0), Vector2(0.55, 0.12), Vector2(0.05, 0.12)]), 0.4, Color("ffc52e"), Color("e0951a"))
			"crumb": crumb(lp)
			"jetpack":
				for s: float in [-0.5, 0.5]:
					lp.cyl(Vector3(s, -0.9, 0), 0.42, 0.42, 1.7, 12, Color("f58a1f"), 0.08)
					lp.cone(Vector3(s, 0.8, 0), 0.42, 0.55, 12, Color("5fbf4d"))
					lp.cyl(Vector3(s, -1.25, 0), 0.4, 0.22, 0.36, 12, Color("4a5260"))
				lp.cbox(Vector3(0, 0, 0.2), Vector3(0.7, 0.5, 0.5), Color("5b6674"), 0.08)
			"app":
				lp.prism(Vector3(0, 0, -0.9), LP.circle_poly(1.75, 28), 0.3, Color("ffd257"), Color("e39b22"))
				lp.prism(Vector3(0, 0, -0.72), LP.circle_poly(1.5, 28), 0.1, Color("8fd3f2"))
				lp.at(Vector3(0.62, 1.1, 0), Vector3(180, 0, 32))
				ItemMeshes.carrot_shape(lp, 0.55, 2.2, 10)
				lp.end()
				for k in 5: lp.tube([Vector3(-0.42, -0.72, 0), Vector3(-0.72 - 0.05 * k, -0.95 - 0.1 * (k % 3), 0.1 * (k - 2)), Vector3(-0.85 - 0.12 * (k % 2), -1.35 + 0.13 * k, 0.16 * (k - 2))], 0.13, 5, Color("58b947") if k % 2 else Color("79cf5e"), 0.03)
		holder.add_child(lp.node())
		if id in ["app", "crumb"]: dir = Vector3(0.12, 0.08, 1.0)
	if id in ["cannery", "launchpad"]: dir = Vector3(0.5, 0.35, 1.0)
	if holder.find_children("*", "Label3D", true, false).is_empty(): pass
	var bb := AABB()
	var first := true
	for m in holder.find_children("*", "MeshInstance3D", true, false):
		var mi := m as MeshInstance3D
		if mi.mesh == null or not mi.is_visible_in_tree(): continue
		var a := mi.global_transform * mi.mesh.get_aabb()
		bb = a if first else bb.merge(a)
		first = false
	dir = dir.normalized()
	# frame the projected corners tightly
	var right := Vector3.UP.cross(dir).normalized()
	var up := dir.cross(right)
	var ext := 0.0
	for i in 8:
		var c := bb.get_endpoint(i) - bb.get_center()
		ext = maxf(ext, maxf(absf(c.dot(right)), absf(c.dot(up))))
	var dist := ext / tan(deg_to_rad(cam.fov / 2)) + bb.size.length() * 0.35
	cam.position = bb.get_center() + dir * dist
	cam.look_at(bb.get_center())
	for i in 4: await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var img := vp.get_texture().get_image()
	img.fix_alpha_edges()
	var used := img.get_used_rect()
	# crop square around the content, small margin
	var s := int(maxf(used.size.x, used.size.y) * 1.06)
	var out := Image.create(s, s, false, img.get_format())
	out.blit_rect(img, used, Vector2i((s - used.size.x) / 2, (s - used.size.y) / 2))
	out.resize(256 if id == "app" else 192, 256 if id == "app" else 192, Image.INTERPOLATE_LANCZOS)
	out.save_png(ProjectSettings.globalize_path("res://assets/icon.png" if id == "app" else "res://assets/icons/%s.png" % id))
	holder.free()


static func crumb(lp: LP) -> void:
	# a slice of toast with a face, a chef's hat and tiny arms
	var crust := PackedVector2Array([Vector2(-0.72, -0.9), Vector2(0.72, -0.9), Vector2(0.78, 0.3), Vector2(0.98, 0.62), Vector2(0.72, 0.95), Vector2(-0.72, 0.95), Vector2(-0.98, 0.62), Vector2(-0.78, 0.3)])
	lp.prism(Vector3.ZERO, crust, 0.5, Color("c98440"))
	var inner := PackedVector2Array()
	for p in crust: inner.append(p * 0.84)
	lp.prism(Vector3(0, 0.0, 0.08), inner, 0.42, Color("ffe2ae"))
	for s: float in [-1.0, 1.0]:
		lp.ball(Vector3(s * 0.3, 0.16, 0.3), Vector3(0.1, 0.15, 0.05), Color("2b2233"), 1)
		lp.ball(Vector3(s * 0.3 + 0.03, 0.22, 0.35), Vector3(0.035, 0.05, 0.02), Color.WHITE, 0)
		lp.ball(Vector3(s * 0.5, -0.1, 0.28), Vector3(0.12, 0.07, 0.03), Color("ff9d8a"), 0)
		lp.tube([Vector3(s * 0.72, -0.2, 0), Vector3(s * 1.0, -0.15, 0.1), Vector3(s * 1.12, 0.12 if s > 0 else -0.45, 0.15)], 0.07, 5, Color("a5683a"))
		lp.tube([Vector3(s * 0.32, -0.85, 0), Vector3(s * 0.34, -1.2, 0), Vector3(s * 0.46, -1.24, 0.14)], 0.075, 5, Color("a5683a"))
	lp.tube([Vector3(-0.2, -0.14, 0.31), Vector3(-0.1, -0.26, 0.32), Vector3(0.1, -0.26, 0.32), Vector3(0.2, -0.14, 0.31)], 0.035, 5, Color("7a3b2c"))
	lp.cyl(Vector3(0.1, 0.9, 0), 0.42, 0.44, 0.35, 12, Color("ffffff"))
	lp.ball(Vector3(0.1, 1.42, 0), Vector3(0.62, 0.36, 0.5), Color("ffffff"), 1, Color("dfe5ec"), 0.05, 5)
