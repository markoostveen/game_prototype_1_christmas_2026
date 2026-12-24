class_name Packer
extends Station
## Robot arms box up a feast; you get to stamp it with love.

var arms: Array[Node3D] = []
var box: MeshInstance3D
var spool: Node3D
var press: Node3D


func _visual() -> void:
	var lp := LP.new()
	var vio := Color("8b6fd6")
	lp.box(Vector3(0, 0.1, 0), Vector3(5.4, 0.8, 1.7), Color("4a5260"), 0.08)
	lp.box(Vector3(0, 0.9, 0), Vector3(5.2, 0.06, 1.2), Color("2a303b"))
	lp.box(Vector3(0, 0.1, -1.6), Vector3(5.0, 2.7, 1.0), vio, 0.14)
	lp.box(Vector3(0, 2.7, -1.2), Vector3(5.2, 0.35, 2.0), Color("f6ead2"), 0.1)
	lp.prism(Vector3(0, 1.85, -1.08), LP.heart_poly(0.5), 0.1, LP.glow(Color("ff6f8a"), 0.5))
	for x: float in [-1.7, 1.7]:
		lp.cyl(Vector3(x, 0.1, 1.05), 0.36, 0.3, 0.9, 8, Color("f3c94b"), 0.05)
	for q: Array in [[-2.0, 3.05, -1.3, 0.7, "ffe3b0"], [-1.2, 3.05, -1.1, 0.5, "9fdcf0"], [-1.75, 3.75, -1.25, 0.42, "ffc4d8"]]:
		lp.box(Vector3(q[0], q[1], q[2]), Vector3.ONE * q[3], Color(q[4]), 0.04)
		lp.box(Vector3(q[0], q[1] - 0.005, q[2]), Vector3(q[3] * 0.2, q[3] + 0.02, q[3] + 0.02), Color("e0405a"))
	finish_body(lp)
	add_lamp(Vector3(2.3, 3.05, -0.6))
	spool = Node3D.new()
	spool.position = Vector3(1.5, 3.7, -1.2)
	add_child(spool)
	var sp := LP.new()
	sp.prism(Vector3.ZERO, LP.circle_poly(0.62, 12), 0.4, Color("ff6f8a"))
	for z: float in [-0.25, 0.25]: sp.prism(Vector3(0, 0, z), LP.gear_poly(8, 0.75, 0.08), 0.08, Color("f6ead2"))
	spool.add_child(sp.node())
	for s: float in [-1.0, 1.0]:
		var a := Node3D.new()
		a.position = Vector3(s * 1.7, 1.0, 1.05)
		add_child(a)
		var l := LP.new()
		l.ball(Vector3.ZERO, Vector3.ONE * 0.28, Color("f3c94b"), 1)
		l.bar(Vector3.ZERO, Vector3(-s * 0.25, 1.1, 0), 0.13, 6, Color("f3c94b"))
		l.ball(Vector3(-s * 0.25, 1.1, 0), Vector3.ONE * 0.18, Color("3b4452"), 1)
		l.bar(Vector3(-s * 0.25, 1.1, 0), Vector3(-s * 1.05, 0.75, -0.8), 0.1, 6, Color("f3c94b"))
		l.cbox(Vector3(-s * 1.1, 0.68, -0.85), Vector3(0.12, 0.34, 0.34), Color("3b4452"), 0.03)
		a.add_child(l.node())
		arms.append(a)
	box = MeshInstance3D.new()
	box.mesh = ItemMeshes.get_mesh("feast")
	box.position.y = 0.97
	add_child(box)
	solid(Vector3(0, 0, -0.5), Vector3(5.4, 2.9, 2.9))
	gadget = Gadget.new().setup(self, "timing", "Love stamp", "Stamp", "Tap E on the beat to stamp each box with love.")
	gadget.position = Vector3(0, 0.1, 1.85)
	add_child(gadget)
	var t := LP.new()
	t.box(Vector3.ZERO, Vector3(1.1, 0.8, 0.7), Color("3b4452"), 0.08)
	t.box(Vector3(0, 0.8, 0), Vector3(0.7, 0.05, 0.5), Color("ffe3b0"), 0.01)
	gadget.add_part(t.node())
	press = Node3D.new()
	press.position.y = 1.25
	gadget.add_child(press)
	var st := LP.new()
	st.box(Vector3.ZERO, Vector3(0.5, 0.14, 0.4), Color("e0405a"), 0.04)
	st.cyl(Vector3(0, 0.14, 0), 0.08, 0.06, 0.3, 7, Color("c39257"))
	st.ball(Vector3(0, 0.5, 0), Vector3.ONE * 0.13, Color("c39257"), 1)
	gadget.add_part(st.node(), Vector3.ZERO, press)
	gadget.pose = func(_v: float, tt: float) -> void: press.position.y = 0.88 + 0.37 * absf(cos(tt))
	gadget.idle_pose = func(dt: float) -> void: press.position.y = lerpf(press.position.y, 1.25, dt * 5.0)
	gadget.hit_box(Vector3(0, 0.9, 0), Vector3(1.3, 1.8, 0.9))


func _anim(dt: float) -> void:
	spool.rotation.z -= dt * spin * 2.0
	for i in 2: arms[i].rotation.y = (0.45 * sin(anim_t * 3.5 + i * PI)) * clampf(spin, 0, 1)
	box.visible = busy
	box.position.x = lerpf(-1.8, 1.8, progress)
	box.scale = Vector3(1, clampf(progress * 2.0, 0.2, 1.0), 1) * 1.15
