class_name Mixer
extends Station
## An enormous stand mixer.

var hook: Node3D
var blob: MeshInstance3D
var btns: Array[MeshInstance3D] = []


func _visual() -> void:
	var lp := LP.new()
	var mint := Color("7fd1b9")
	var steel := Color("c9d2dc")
	lp.box(Vector3(0, 0.1, -0.35), Vector3(3.0, 0.5, 2.9), mint, 0.16)
	lp.box(Vector3(0, 0.5, -1.45), Vector3(1.3, 2.9, 0.9), mint, 0.25)
	lp.cbox(Vector3(0, 3.75, -0.45), Vector3(1.45, 1.15, 3.1), LP.shade(mint, 1.06), 0.42)
	lp.cbox(Vector3(0, 3.75, -0.45), Vector3(1.5, 0.16, 2.7), Color("f6ead2"), 0.05)
	lp.prism(Vector3(0, 3.75, 1.1), LP.circle_poly(0.32, 10), 0.14, Color("ff7d8f"))
	lp.pot(Vector3(0, 0.6, 0.1), 0.72, 1.15, 1.25, 0.08, 14, steel, Color("9fabb8"))
	for p in inputs(): lp.tube([Vector3(-1.9, 1.3, p.pos.z), Vector3(-1.6, 2.4, p.pos.z * 0.7), Vector3(-0.85, 2.3, 0.1 + p.pos.z * 0.25)], 0.17, 7, StationKit.IN_COL)
	lp.box(Vector3(1.55, 0.6, 0), Vector3(0.9, 0.5, 0.9), mint, 0.08)
	finish_body(lp)
	add_lamp(Vector3(0, 4.3, -1.3))
	var d := LP.new()
	d.ball(Vector3.ZERO, Vector3(0.85, 0.4, 0.85), Color("f8e6bd"), 1, Color("e2c58c"), 0.08, 2)
	blob = d.node()
	blob.position = Vector3(0, 1.35, 0.1)
	add_child(blob)
	hook = Node3D.new()
	hook.position = Vector3(0, 0, 0.1)
	add_child(hook)
	var h := LP.new()
	h.bar(Vector3(0, 3.3, 0), Vector3(0, 2.7, 0), 0.16, 7, steel)
	h.tube([Vector3(0, 2.75, 0), Vector3(0.38, 2.3, 0), Vector3(0.42, 1.8, 0), Vector3(0, 1.45, 0), Vector3(-0.2, 1.6, 0)], 0.09, 6, steel)
	hook.add_child(h.node(Mats.metal()))
	solid(Vector3(0, 0, -0.4), Vector3(3.0, 4.3, 3.0))
	gadget = Gadget.new().setup(self, "simon", "Mixing buttons", "Mix", "Press 1, 2 or 3 to match the button that lights up.")
	gadget.position = Vector3(0, 0.1, 1.75)
	add_child(gadget)
	var c := LP.new()
	c.box(Vector3.ZERO, Vector3(1.5, 0.9, 0.5), Color("3b4452"), 0.08)
	gadget.add_part(c.node())
	for i in 3:
		var b := LP.new()
		b.cyl(Vector3.ZERO, 0.19, 0.17, 0.14, 10, LP.glow([Color("f0483a"), Color("ffc53d"), Color("4bb6ea")][i], 0.45), 0.03)
		btns.append(gadget.add_part(b.node(), Vector3(-0.46 + i * 0.46, 0.9, 0)))
	# value picks the lit button: 0 none, then thirds
	gadget.pose = func(v: float, t: float) -> void:
		for i in 3:
			var on := v > 0.0 and int(v * 3.0 - 0.01) == i
			btns[i].set_instance_shader_parameter("glow_boost", 4.0 if on else 0.4)
			btns[i].position.y = 0.84 if on and t > 0.5 else 0.9
	gadget.hit_box(Vector3(0, 0.75, 0), Vector3(1.7, 1.4, 0.8))


func _anim(dt: float) -> void:
	hook.rotation.y += dt * spin * 7.0
	blob.visible = busy
	blob.scale = Vector3.ONE * (0.55 + 0.45 * progress) + Vector3(1, -1, 1) * sin(anim_t * 9.0) * 0.05 * clampf(spin, 0, 1)
	blob.rotation.y -= dt * spin * 3.0
	if not gadget.in_use:
		for b in btns: b.set_instance_shader_parameter("glow_boost", 1.0)
