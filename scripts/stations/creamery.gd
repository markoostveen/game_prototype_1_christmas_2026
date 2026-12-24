class_name Creamery
extends Station
## Vat, churn and a shelf of cheese.

var paddle: Node3D
var plunger: Node3D
var wheel: MeshInstance3D


func _visual() -> void:
	var lp := LP.new()
	var steel := Color("dfe6ec")
	var blue := Color("7fc4ef")
	lp.pot(Vector3(-0.6, 0.35, -0.5), 1.15, 1.25, 1.75, 0.1, 14, steel, Color("b9c5cf"))
	for y: float in [0.7, 1.5]: lp.cyl(Vector3(-0.6, y, -0.5), 1.29, 1.29, 0.12, 14, blue)
	for k in 4: lp.box(Vector3(-0.6 + cos(k * PI / 2 + 0.8) * 0.95, 0.1, -0.5 + sin(k * PI / 2 + 0.8) * 0.95), Vector3(0.22, 0.4, 0.22), StationKit.STEEL)
	lp.cyl(Vector3(-0.6, 1.82, -0.5), 1.12, 1.12, 0.06, 14, Color("fffdf6"))
	lp.tube([Vector3(-2.0, 1.2, 0), Vector3(-1.9, 2.4, -0.2), Vector3(-1.2, 2.3, -0.4)], 0.16, 7, StationKit.IN_COL)
	# striped awning
	for x: float in [-2.3, 2.3]: lp.box(Vector3(x, 0.1, -2.05), Vector3(0.16, 3.7, 0.16), Color("c39257"), 0.03)
	for x: float in [-2.3, 2.3]: lp.box(Vector3(x, 0.1, 0.75), Vector3(0.14, 3.1, 0.14), Color("c39257"), 0.03)
	for i in 10:
		lp.at(Vector3(-2.25 + i * 0.5, 3.5, -0.65), Vector3(12, 0, 0))
		lp.cbox(Vector3.ZERO, Vector3(0.5, 0.09, 3.2), blue if i % 2 else Color.WHITE)
		lp.cbox(Vector3(0, -0.14, 1.6), Vector3(0.5, 0.3, 0.06), blue if i % 2 else Color.WHITE)
		lp.end()
	# cheese shelf
	for y: float in [0.5, 1.4, 2.3]: lp.box(Vector3(1.6, y, -1.5), Vector3(1.5, 0.09, 0.8), Color("a8764a"))
	for s: float in [-0.7, 0.7]: lp.box(Vector3(1.6 + s, 0.1, -1.5), Vector3(0.1, 2.5, 0.8), Color("a8764a"))
	for q: Array in [[1.3, 0.59], [1.95, 0.59], [1.3, 1.49], [1.9, 1.49], [1.6, 2.39]]:
		lp.cyl(Vector3(q[0], q[1], -1.45), 0.29, 0.29, 0.26, 10, Color("ffcb3d"), 0.04)
	lp.cyl(Vector3(1.55, 0.1, 0), 0.5, 0.5, 0.85, 10, StationKit.STEEL, 0.05)
	finish_body(lp)
	add_lamp(Vector3(2.3, 3.85, -2.05))
	paddle = Node3D.new()
	paddle.position = Vector3(-0.6, 1.9, -0.5)
	add_child(paddle)
	var p := LP.new()
	p.bar(Vector3(0, -0.2, 0), Vector3(0, 1.1, 0), 0.07, 6, StationKit.STEEL)
	for s: float in [-1.0, 1.0]: p.cbox(Vector3(s * 0.5, 0, 0), Vector3(0.9, 0.3, 0.08), Color("c39257"), 0.03)
	paddle.add_child(p.node())
	wheel = MeshInstance3D.new()
	wheel.mesh = ItemMeshes.get_mesh("cheese")
	wheel.position = Vector3(1.55, 0.97, 0)
	add_child(wheel)
	solid(Vector3(-0.6, 0, -0.5), Vector3(2.5, 2.3, 2.5))
	solid(Vector3(1.6, 0, -1.5), Vector3(1.6, 2.6, 0.9))
	gadget = Gadget.new().setup(self, "plunge", "Butter churn", "Churn", "Hold E and move the mouse up and down.")
	gadget.position = Vector3(0.6, 0.1, 1.65)
	add_child(gadget)
	var b := LP.new()
	b.cyl(Vector3.ZERO, 0.38, 0.27, 0.95, 10, Color("b98552"))
	for y: float in [0.12, 0.65]: b.cyl(Vector3(0, y, 0), 0.39 - y * 0.1, 0.385 - y * 0.1, 0.09, 10, StationKit.STEEL)
	b.cyl(Vector3(0, 0.95, 0), 0.31, 0.29, 0.07, 10, Color("a8764a"))
	gadget.add_part(b.node())
	plunger = Node3D.new()
	gadget.add_child(plunger)
	var pl := LP.new()
	pl.bar(Vector3(0, 0.6, 0), Vector3(0, 1.6, 0), 0.045, 6, Color("d9a86c"))
	pl.bar(Vector3(-0.2, 1.58, 0), Vector3(0.2, 1.58, 0), 0.05, 6, Color("e2463c"))
	gadget.add_part(pl.node(), Vector3.ZERO, plunger)
	gadget.pose = func(v: float, _t: float) -> void: plunger.position.y = lerpf(-0.35, 0.12, v)
	gadget.idle_pose = func(_dt: float) -> void: plunger.position.y = -0.12 + sin(anim_t * 3.0) * 0.16 * clampf(spin, 0, 1)
	gadget.hit_box(Vector3(0, 0.85, 0), Vector3(1.0, 1.7, 0.9))


func _anim(dt: float) -> void:
	paddle.rotation.y += dt * spin * 2.2
	wheel.visible = busy
	wheel.scale = Vector3.ONE * lerpf(0.3, 1.1, progress)
	wheel.rotation.y += dt * spin
