class_name Fx
extends RefCounted
## Low-poly particle effects and floating text.

static var _meshes := {}


static func _mesh(kind: String) -> Mesh:
	if _meshes.has(kind): return _meshes[kind]
	var lp := LP.new()
	match kind:
		"puff": lp.ball(Vector3.ZERO, Vector3.ONE * 0.5, Color.WHITE, 0)
		"star": lp.prism(Vector3.ZERO, LP.star_poly(4, 0.5, 0.16), 0.08, Color.WHITE)
		"heart": lp.prism(Vector3.ZERO, LP.heart_poly(0.42), 0.14, Color.WHITE)
		"leaf": lp.quad(Vector3(-0.5, 0, 0), Vector3(0, -0.2, 0), Vector3(0.5, 0, 0), Vector3(0, 0.2, 0), Color.WHITE)
		"card": lp.quad(Vector3(-0.5, -0.32, 0), Vector3(0.5, -0.32, 0), Vector3(0.5, 0.32, 0), Vector3(-0.5, 0.32, 0), Color.WHITE)
	var m: Material = Mats.puff()
	if kind != "puff":
		var sm := StandardMaterial3D.new()
		sm.vertex_color_use_as_albedo = true
		sm.vertex_color_is_srgb = true
		sm.cull_mode = BaseMaterial3D.CULL_DISABLED
		sm.emission_enabled = true
		sm.emission = Color(0.25, 0.25, 0.25)
		m = sm
	_meshes[kind] = lp.build(m)
	return _meshes[kind]


static func _curve(a: float, b: float, c: float) -> CurveTexture:
	var cv := Curve.new()
	cv.max_value = 2.0
	cv.add_point(Vector2(0, a)); cv.add_point(Vector2(0.3, b)); cv.add_point(Vector2(1, c))
	var t := CurveTexture.new()
	t.curve = cv
	return t


static func _ramp(cols: Array) -> GradientTexture1D:
	var g := Gradient.new()
	var off := PackedFloat32Array()
	for i in cols.size(): off.append(float(i) / maxf(cols.size() - 1, 1))
	g.offsets = off
	g.colors = PackedColorArray(cols)
	var t := GradientTexture1D.new()
	t.gradient = g
	return t


## Continuous plume: steam, smoke, sparkles. Starts switched off.
static func plume(parent: Node3D, pos: Vector3, cols: Array, amount := 12, size := 0.4, up := 1.4, life := 2.0, spread := 14.0, kind := "puff") -> GPUParticles3D:
	var p := GPUParticles3D.new()
	var m := ParticleProcessMaterial.new()
	m.direction = Vector3.UP
	m.spread = spread
	m.initial_velocity_min = up * 0.7
	m.initial_velocity_max = up * 1.2
	m.gravity = Vector3(0.25, 0.1, 0.0)
	m.scale_min = size * 0.6
	m.scale_max = size * 1.25
	m.scale_curve = _curve(0.35, 1.0, 1.5 if kind == "puff" else 0.0)
	m.color_ramp = _ramp(cols)
	m.angle_min = -180; m.angle_max = 180
	m.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	m.emission_sphere_radius = size * 0.3
	p.process_material = m
	p.draw_pass_1 = _mesh(kind)
	p.amount = amount
	p.lifetime = life
	p.position = pos
	p.emitting = false
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	p.visibility_aabb = AABB(Vector3(-4, -2, -4), Vector3(8, 12, 8))
	parent.add_child(p)
	return p


static func burst(parent: Node, at: Vector3, kind: String, amount := 16, size := 1.0) -> void:
	if parent == null or not parent.is_inside_tree() or DisplayServer.get_name() == "headless": return
	var p := GPUParticles3D.new()
	var m := ParticleProcessMaterial.new()
	var mesh := "puff"
	var life := 0.8
	m.direction = Vector3.UP
	m.spread = 180.0
	m.gravity = Vector3(0, -5, 0)
	m.initial_velocity_min = 1.5 * size; m.initial_velocity_max = 4.0 * size
	m.scale_min = 0.12 * size; m.scale_max = 0.34 * size
	m.damping_min = 1.0; m.damping_max = 2.0
	m.angle_min = -180; m.angle_max = 180
	m.scale_curve = _curve(0.6, 1.0, 0.0)
	match kind:
		"poof":
			m.color_ramp = _ramp([Color(1, 0.98, 0.93, 0.95), Color(0.93, 0.9, 0.84, 0.0)])
			m.gravity = Vector3(0, 0.6, 0); m.damping_min = 3.0; m.damping_max = 5.0
			m.scale_min = 0.4 * size; m.scale_max = 0.95 * size
			m.initial_velocity_max = 5.5 * size
		"leaf":
			mesh = "leaf"; life = 1.4
			m.color_initial_ramp = _ramp([Color("7dbb45"), Color("a6d04c"), Color("4b8a39")])
			m.angular_velocity_min = -300; m.angular_velocity_max = 300
		"spark":
			mesh = "star"; life = 0.9
			m.color_initial_ramp = _ramp([Color("ffe45c"), Color("fff6c9"), Color("ffb93d")])
			m.gravity = Vector3(0, -1.5, 0)
			m.angular_velocity_min = -200; m.angular_velocity_max = 200
		"heart":
			mesh = "heart"; life = 1.5
			m.color_initial_ramp = _ramp([Color("ff5d7d"), Color("ff8fa8")])
			m.gravity = Vector3(0, 1.4, 0); m.spread = 60
			m.initial_velocity_min = 0.7; m.initial_velocity_max = 2.0
		"confetti":
			mesh = "card"; life = 3.2
			m.color_initial_ramp = _ramp([Color("ff5d6c"), Color("ffc53d"), Color("5fbf4d"), Color("4bb6ea"), Color("a06be0"), Color("ff9ec4")])
			m.gravity = Vector3(0, -3.2, 0); m.spread = 55
			m.initial_velocity_min = 6 * size; m.initial_velocity_max = 13 * size
			m.angular_velocity_min = -500; m.angular_velocity_max = 500
		"splash":
			m.color_ramp = _ramp([Color(0.75, 0.93, 1, 0.95), Color(0.6, 0.86, 1, 0.0)])
			m.spread = 50; m.gravity = Vector3(0, -9, 0)
		"dust":
			m.color_ramp = _ramp([Color(0.85, 0.78, 0.62, 0.7), Color(0.85, 0.78, 0.62, 0.0)])
			m.gravity = Vector3(0, 0.3, 0); m.initial_velocity_max = 1.6 * size
	p.process_material = m
	p.draw_pass_1 = _mesh(mesh)
	p.amount = amount
	p.lifetime = life
	p.one_shot = true
	p.explosiveness = 0.94
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	p.visibility_aabb = AABB(Vector3(-15, -15, -15), Vector3(30, 40, 30))
	parent.add_child(p)
	p.global_position = at
	p.emitting = true
	p.finished.connect(p.queue_free)


static func text(parent: Node, at: Vector3, s: String, col := Color("fff4d6"), size := 64, rise := 1.0) -> void:
	if parent == null or not parent.is_inside_tree() or DisplayServer.get_name() == "headless": return
	var l := Label3D.new()
	l.text = s
	l.font = load("res://assets/fonts/LilitaOne.ttf")
	l.font_size = size
	l.outline_size = 18
	l.modulate = col
	l.outline_modulate = Color("3d2a20")
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	l.no_depth_test = true
	l.render_priority = 5
	l.outline_render_priority = 4
	parent.add_child(l)
	l.global_position = at
	l.scale = Vector3.ONE * 0.2
	var t := l.create_tween()
	t.tween_property(l, "scale", Vector3.ONE, 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	t.parallel().tween_property(l, "global_position", at + Vector3(0, rise, 0), 1.3).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	t.tween_property(l, "modulate:a", 0.0, 0.35)
	t.parallel().tween_property(l, "outline_modulate:a", 0.0, 0.35)
	t.tween_callback(l.queue_free)
