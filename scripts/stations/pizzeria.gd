class_name Pizzeria
extends Station
## The Pizzatron: a turntable under three nozzles and a glorious spinning sign.

var table: Node3D
var pies: Array[MeshInstance3D] = []
var sign_: Node3D
var nozzles: Array[Node3D] = []
var hatch: MeshInstance3D


func _visual() -> void:
	set_meta("at_yield", Vector3(1.4, 0, -1.9))
	var lp := LP.new()
	var red := Color("e2504c")
	var cream := Color("f6ead2")
	lp.cyl(Vector3(0, 0.1, 0), 1.75, 1.6, 0.8, 16, cream, 0.08)
	lp.cyl(Vector3(0, 0.35, 0), 1.72, 1.7, 0.2, 16, red)
	lp.box(Vector3(0, 0.1, -1.75), Vector3(4.4, 3.2, 0.7), red, 0.12)
	lp.box(Vector3(0, 2.9, -0.8), Vector3(4.6, 0.5, 2.5), cream, 0.12)
	for i in 9:
		lp.at(Vector3(-2.0 + i * 0.5, 2.98, 0.72), Vector3(38, 0, 0))
		lp.cbox(Vector3.ZERO, Vector3(0.5, 0.07, 0.8), [Color("4fae3f"), Color.WHITE, red][i % 3])
		lp.end()
	for i in 3: lp.cyl(Vector3(-1.4 + i * 1.4, 3.4, -1.0), 0.45, 0.45, 0.8, 10, [Color("e8402f"), Color("ffcf3f"), Color("f1d9a7")][i], 0.1)
	for p in ports: lp.box(Vector3(signf(p.pos.x) * 2.35, 0.1, p.pos.z), Vector3(0.9, 0.95, 0.9), Color("5b6674"), 0.06)
	lp.box(Vector3(2.35, 1.0, -1.0), Vector3(0.9, 1.5, 1.3), Color("cf7350"), 0.1)
	lp.box(Vector3(2.0, 0.1, -1.95), Vector3(0.16, 4.0, 0.16), Color("5b6674"))
	finish_body(lp)
	add_lamp(Vector3(-2.0, 3.4, -1.7))
	table = Node3D.new()
	table.position.y = 0.92
	add_child(table)
	var t := LP.new()
	t.cyl(Vector3.ZERO, 1.5, 1.5, 0.07, 16, Color("c9d2dc"))
	table.add_child(t.node())
	for k in 4:
		var m := MeshInstance3D.new()
		m.mesh = ItemMeshes.get_mesh("pizza" if k > 1 else "dough")
		m.position = Vector3(cos(k * PI / 2) * 0.95, 0.08, -sin(k * PI / 2) * 0.95)
		m.scale = Vector3.ONE * 1.2
		table.add_child(m)
		pies.append(m)
	for i in 3:
		var n := Node3D.new()
		n.position = Vector3(-1.0 + i, 2.3, -0.5)
		add_child(n)
		var l := LP.new()
		l.cyl(Vector3.ZERO, 0.08, 0.2, 0.65, 8, [Color("e8402f"), Color("ffcf3f"), Color("4fae3f")][i])
		n.add_child(l.node())
		nozzles.append(n)
	sign_ = Node3D.new()
	sign_.position = Vector3(2.0, 4.6, -1.95)
	add_child(sign_)
	var s := LP.new()
	s.prism(Vector3.ZERO, PackedVector2Array([Vector2(0, -0.95), Vector2(0.75, 0.6), Vector2(-0.75, 0.6)]), 0.22, LP.glow(Color("ffd65c"), 0.35))
	s.cbox(Vector3(0, 0.7, 0), Vector3(1.75, 0.32, 0.36), Color("e2a14b"), 0.1)
	for q: Array in [[0.0, 0.2], [-0.32, 0.36], [0.3, 0.4], [0.05, -0.35]]: s.prism(Vector3(q[0], q[1], 0), LP.circle_poly(0.15, 8), 0.3, LP.glow(Color("f0483a"), 0.3))
	sign_.add_child(s.node())
	solid(Vector3.ZERO, Vector3(3.0, 1.1, 3.0))
	solid(Vector3(0, 0, -1.75), Vector3(4.6, 3.6, 0.9))
	gadget = Gadget.new().setup(self, "timing", "Topping dropper", "Drop", "Tap E as each pizza slides under the hatch.")
	gadget.position = Vector3(0, 0.1, 1.95)
	gadget.eye = Vector3(0, 2.1, 1.7)
	gadget.look = Vector3(0, 1.0, -0.6)
	add_child(gadget)
	var c := LP.new()
	c.box(Vector3(-0.75, 0, 0), Vector3(0.24, 1.7, 0.24), Color("3b4452"), 0.04)
	c.box(Vector3(-0.3, 1.6, 0), Vector3(1.15, 0.2, 0.26), Color("3b4452"), 0.04)
	gadget.add_part(c.node())
	var h := LP.new()
	h.cyl(Vector3.ZERO, 0.2, 0.32, 0.4, 8, Color("4fae3f"), 0.04)
	hatch = gadget.add_part(h.node(), Vector3(0.1, 1.2, 0))
	gadget.pose = func(_v: float, tt: float) -> void: hatch.position.y = 1.2 + 0.12 * absf(sin(tt))
	gadget.idle_pose = func(dt: float) -> void: hatch.position.y = lerpf(hatch.position.y, 1.2, dt * 5.0)
	gadget.hit_box(Vector3(-0.2, 0.95, 0), Vector3(1.5, 1.9, 0.7))


func _anim(dt: float) -> void:
	table.rotation.y += dt * spin * 0.9
	sign_.rotation.y += dt * 1.1
	for i in 3: nozzles[i].position.y = 2.2 + 0.18 * sin(anim_t * 5.0 + i * 2.1) * clampf(spin, 0, 1)
	for m in pies: m.visible = busy or out_buf > 0
