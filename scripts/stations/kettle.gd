class_name Kettle
extends Station
## Big bubbling soup pot.

var ladle: Node3D
var bubbles: Array[MeshInstance3D] = []
var steam: GPUParticles3D
var soup: MeshInstance3D


func _visual() -> void:
	set_meta("at_bot", Vector3(1.6, 2.5, 1.5))
	var lp := LP.new()
	var red := Color("d9463e")
	for k in 12:
		lp.at(Vector3(0, 0.1, 0), Vector3(0, k * 30, 0))
		lp.box(Vector3(1.35, 0, 0), Vector3(0.42, 0.34, 0.62), Color("a8988a") if k % 2 else Color("94867b"), 0.06)
		lp.end()
	for k in 7:
		lp.ball(Vector3(cos(k * 2.4) * 0.7, 0.2, sin(k * 2.4) * 0.7), Vector3(0.28, 0.16, 0.28), LP.glow(Color("ff7a2e") if k % 2 else Color("ffb040"), 0.9), 0)
	lp.lathe(Vector3(0, 0.42, 0), [Vector2(0, 0), Vector2(0.95, 0), Vector2(1.4, 0.45), Vector2(1.45, 0.95), Vector2(1.3, 1.25), Vector2(1.42, 1.34), Vector2(1.22, 1.36), Vector2(1.18, 1.0)], 14,
		[red, red, red, LP.shade(red, 1.08), LP.shade(red, 1.15), Color("f6ead2"), Color("8f2f2a")])
	for s: float in [-1.0, 1.0]:
		lp.tube([Vector3(s * 1.35, 1.35, -0.35), Vector3(s * 1.72, 1.45, 0), Vector3(s * 1.35, 1.35, 0.35)], 0.09, 6, Color("3b4452"))
	# hood and chimney
	var cop := Color("d88a55")
	for x: float in [-1.75, 1.75]: lp.box(Vector3(x, 0.1, -1.75), Vector3(0.18, 3.1, 0.18), Color("5b6674"), 0.03)
	lp.box(Vector3(0, 3.1, -1.75), Vector3(3.7, 0.16, 0.18), Color("5b6674"), 0.03)
	lp.cyl(Vector3(0, 3.0, -0.6), 1.35, 0.35, 0.9, 10, cop)
	lp.tube([Vector3(0, 3.8, -0.6), Vector3(0, 4.5, -0.6), Vector3(0.2, 4.9, -0.9)], 0.3, 8, cop)
	# feed chutes and bowl stand
	for p in inputs(): lp.tube([Vector3(-1.9, 1.2, p.pos.z), Vector3(-1.7, 1.9, p.pos.z * 0.8), Vector3(-1.0, 1.95, p.pos.z * 0.4)], 0.2, 7, StationKit.IN_COL)
	finish_body(lp)
	add_lamp(Vector3(1.75, 3.2, -1.75))
	var so := LP.new()
	so.cyl(Vector3.ZERO, 1.2, 1.2, 0.05, 14, Color("ff9a2e"))
	for k in 8:
		so.cyl(Vector3(cos(k * 2.1) * (0.3 + 0.1 * k), 0.03, sin(k * 2.1) * (0.3 + 0.1 * k)), 0.1, 0.09, 0.05, 6, Color("ffcf73") if k % 3 else Color("5fc04c"))
	soup = so.node()
	soup.position.y = 1.52
	add_child(soup)
	for k in 5:
		var b := LP.new()
		b.ball(Vector3.ZERO, Vector3.ONE * 0.12, Color("ffb760"), 0)
		var m := b.node(null, false)
		m.position = Vector3(cos(k * 2.6) * 0.65, 1.55, sin(k * 2.6) * 0.65)
		add_child(m)
		bubbles.append(m)
	if not ghost: steam = Fx.plume(self, Vector3(0, 1.8, 0), [Color(1, 1, 1, 0), Color(1, 1, 1, 0.45), Color(1, 1, 1, 0)], 12, 0.6, 1.0, 2.4, 18.0)
	solid(Vector3.ZERO, Vector3(2.9, 1.7, 2.9))
	gadget = Gadget.new().setup(self, "stir", "Giant ladle", "Stir", "Hold E and draw circles with the mouse. Steady wins.")
	gadget.position = Vector3(0, 0, 0)
	gadget.eye = Vector3(0, 3.0, 2.3)
	gadget.look = Vector3(0, 1.5, 0)
	add_child(gadget)
	ladle = Node3D.new()
	ladle.position.y = 1.5
	gadget.add_child(ladle)
	var la := LP.new()
	la.bar(Vector3(0.75, -0.3, 0), Vector3(1.55, 1.25, 0), 0.06, 6, Color("c39257"))
	la.ball(Vector3(1.57, 1.3, 0), Vector3.ONE * 0.11, Color("e2463c"), 0)
	la.ball(Vector3(0.75, -0.3, 0), Vector3(0.28, 0.16, 0.28), Color("a87842"), 1)
	gadget.add_part(la.node(), Vector3.ZERO, ladle)
	ladle.rotation.y = -PI / 2
	gadget.pose = func(_v: float, t: float) -> void:
		ladle.rotation.y = -PI / 2 - t
		soup.rotation.y = -t * 0.6
	gadget.idle_pose = func(dt: float) -> void: ladle.rotation.y -= dt * spin * 0.8
	gadget.hit_box(Vector3(0, 1.4, 1.2), Vector3(2.4, 1.8, 1.0))


func _anim(dt: float) -> void:
	soup.rotation.y -= dt * spin * 0.4
	for k in bubbles.size():
		var f := fmod(anim_t * (0.7 + 0.1 * k) + k * 0.37, 1.0)
		bubbles[k].scale = Vector3.ONE * maxf(sin(f * PI) * clampf(spin, 0, 1.4), 0.01)
	if steam: steam.emitting = spin > 0.1
