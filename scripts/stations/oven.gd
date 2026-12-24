class_name Oven
extends Station
## Brick dome with a very hungry fire.

var ndl: MeshInstance3D
var bel: Node3D
var item: MeshInstance3D
var smoke: GPUParticles3D
var _heat := 0.4
var _light: OmniLight3D


func _visual() -> void:
	var lp := LP.new()
	var brick := Color("cf7350")
	lp.box(Vector3(0, 0.1, -0.4), Vector3(4.3, 0.75, 3.7), Color("a8988a"), 0.08)
	lp.dome(Vector3(0, 0.85, -0.4), Vector3(2.05, 2.1, 1.75), 5, 12, LP.shade(brick, 1.1), LP.shade(brick, 0.85))
	for k in 9:
		var a := PI * k / 8.0
		lp.at(Vector3(cos(a) * 1.0, 0.95 + sin(a) * 1.05, 1.18), Vector3(0, 0, rad_to_deg(a) - 90))
		lp.cbox(Vector3.ZERO, Vector3(0.4, 0.34, 0.5), Color("f0d9b8") if k % 2 else Color("dcbf98"), 0.05)
		lp.end()
	var mouth := PackedVector2Array([Vector2(-0.85, 0)])
	for k in 9: mouth.append(Vector2(-cos(PI * k / 8.0) * 0.85, 0.1 + sin(PI * k / 8.0) * 0.9))
	mouth.append(Vector2(0.85, 0))
	mouth.reverse()
	lp.prism(Vector3(0, 0.86, 1.2), mouth, 0.1, LP.glow(Color("ff8a2e"), 0.55), Color("5a2a1c"))
	lp.cyl(Vector3(0, 2.6, -1.2), 0.48, 0.4, 2.2, 8, brick)
	lp.cyl(Vector3(0, 4.7, -1.2), 0.55, 0.55, 0.25, 8, Color("8a4a35"), 0.05, Color("2a2020"))
	for s: float in [-1.0, 1.0]: lp.box(Vector3(s * 2.15, 0.7, 0), Vector3(0.9, 1.1, 1.15), Color("8a4a35"), 0.08)
	StationKit.dial(lp, Vector3(-1.55, 1.75, 1.25), 0.32)
	lp.bar(Vector3(-1.55, 0.6, 1.2), Vector3(-1.55, 1.5, 1.25), 0.06, 5, StationKit.STEEL)
	finish_body(lp)
	add_lamp(Vector3(0, 2.95, -0.3))
	ndl = StationKit.needle(0.32)
	ndl.position = Vector3(-1.55, 1.75, 1.38)
	add_child(ndl)
	item = MeshInstance3D.new()
	item.position = Vector3(0, 0.98, 1.3)
	item.scale = Vector3.ONE * 1.3
	add_child(item)
	if not ghost:
		smoke = Fx.plume(self, Vector3(0, 5.0, -1.2), [Color(0.95, 0.95, 0.95, 0), Color(0.93, 0.93, 0.95, 0.55), Color(0.95, 0.95, 1, 0)], 10, 0.7, 1.3, 3.0, 10.0)
		_light = OmniLight3D.new()
		_light.position = Vector3(0, 1.4, 1.9)
		_light.light_color = Color("ff9a45")
		_light.omni_range = 5
		add_child(_light)
	solid(Vector3(0, 0, -0.4), Vector3(4.3, 2.6, 3.4))
	gadget = Gadget.new().setup(self, "balance", "Bellows", "Squeeze", "Hold E to heat, release to cool. Keep the needle in the green.")
	gadget.position = Vector3(1.65, 0.1, 1.95)
	add_child(gadget)
	var b0 := LP.new()
	b0.box(Vector3.ZERO, Vector3(0.9, 0.55, 0.6), Color("8a5c38"), 0.05)
	b0.bar(Vector3(-0.45, 0.65, -0.1), Vector3(-0.95, 0.85, -0.6), 0.07, 6, StationKit.STEEL, 0.05)
	gadget.add_part(b0.node())
	bel = Node3D.new()
	bel.position = Vector3(0, 0.55, 0)
	gadget.add_child(bel)
	var bl := LP.new()
	for i in 3: bl.box(Vector3(0, i * 0.14, 0), Vector3(0.78 - 0.1 * (i % 2), 0.14, 0.5 - 0.08 * (i % 2)), Color("a8443a") if i % 2 else Color("c4574a"), 0.03)
	bl.box(Vector3(0, 0.42, 0), Vector3(0.95, 0.1, 0.6), Color("c39257"), 0.03)
	bl.bar(Vector3(0, 0.52, 0), Vector3(0, 0.72, 0), 0.05, 5, Color("c39257"))
	bl.bar(Vector3(-0.2, 0.74, 0), Vector3(0.2, 0.74, 0), 0.05, 5, Color("e2463c"))
	gadget.add_part(bl.node(), Vector3.ZERO, bel)
	gadget.pose = func(v: float, t: float) -> void:
		_heat = v
		bel.scale.y = 0.6 + 0.45 * absf(cos(t * 3.0))
	gadget.idle_pose = func(dt: float) -> void:
		bel.scale.y = 0.85 + 0.15 * sin(anim_t * (1.0 + spin * 2.0))
		_heat = lerpf(_heat, 0.35 + 0.3 * zest + 0.03 * sin(anim_t * 2.0), 1.0 - exp(-dt * 2.0))
	gadget.hit_box(Vector3(0, 0.75, 0), Vector3(1.1, 1.5, 0.9))


func _anim(_dt: float) -> void:
	ndl.rotation.z = StationKit.dial_angle(_heat)
	item.visible = busy
	item.mesh = ItemMeshes.get_mesh("dough" if progress < 0.55 else "bread")
	if smoke: smoke.emitting = spin > 0.1
	if _light: _light.light_energy = (0.5 + spin * 0.7) * (1.0 + 0.2 * sin(anim_t * 13.0) + 0.12 * sin(anim_t * 29.0))
