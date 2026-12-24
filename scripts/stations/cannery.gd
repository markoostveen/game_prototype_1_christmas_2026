class_name Cannery
extends Pylon
## Home base: a cheerful old factory that powers your first machines.

var smoke: Array[GPUParticles3D] = []
var fan: Node3D


func power_gen() -> float: return DB.HQ_POWER
func power_socket() -> Vector3: return global_transform * Vector3(0, 8.6, 3.0)


func _visual() -> void:
	var lp := LP.new()
	var brick := Color("c9684a")
	var trim := Color("f6ead2")
	var roof := Color("4f7f8c")
	lp.box(Vector3.ZERO, Vector3(20, 0.35, 11), Color("b9b2a3"), 0.06, Color("d0c9ba"))
	lp.box(Vector3(-2, 0.3, -1), Vector3(14, 5.4, 7.4), brick, 0.08)
	lp.box(Vector3(-2, 0.3, -1), Vector3(14.2, 0.7, 7.6), Color("8a7f78"), 0.05)
	lp.box(Vector3(-2, 5.5, -1), Vector3(14.5, 0.4, 7.9), trim, 0.08)
	# saw-tooth roof with glowing skylights
	for i in 4:
		lp.at(Vector3(-7.2 + i * 3.45, 5.9, -1), Vector3.ZERO)
		lp.prism(Vector3(0, 0, 0), PackedVector2Array([Vector2(-1.6, 0), Vector2(1.75, 0), Vector2(1.75, 1.7)]), 7.2, roof)
		lp.cbox(Vector3(1.78, 0.85, 0), Vector3(0.06, 1.2, 6.4), LP.glow(Color("ffe1a0"), 0.55))
		lp.end()
	# windows and pilasters
	for i in 5:
		var x := -7.6 + i * 2.8
		lp.box(Vector3(x + 1.4 if i < 4 else x, 0.9, 2.75), Vector3(0.4, 4.6, 0.25), LP.shade(brick, 0.86), 0.04)
		if i == 2: continue
		lp.box(Vector3(x, 2.2, 2.68), Vector3(1.75, 2.1, 0.14), trim, 0.03)
		for a in 2:
			for b in 2: lp.box(Vector3(x - 0.4 + a * 0.8, 2.35 + b * 0.95, 2.74), Vector3(0.68, 0.82, 0.08), LP.glow(Color("ffd98a"), 0.5))
	# big door, awning, sign
	lp.box(Vector3(-2, 0.35, 2.7), Vector3(2.7, 2.9, 0.16), trim, 0.03)
	for i in 6: lp.box(Vector3(-2, 0.4 + i * 0.44, 2.8), Vector3(2.3, 0.4, 0.08), Color("e9b44c") if i % 2 else Color("dca53c"))
	for i in 8:
		lp.at(Vector3(-3.4 + i * 0.4, 3.45, 3.3), Vector3(22, 0, 0))
		lp.cbox(Vector3.ZERO, Vector3(0.4, 0.07, 1.2), Color("e2504c") if i % 2 else Color.WHITE)
		lp.end()
	lp.box(Vector3(-2, 5.95, 3.0), Vector3(7.4, 1.7, 0.3), Color("2f5d50"), 0.08)
	lp.box(Vector3(-2, 5.85, 2.95), Vector3(7.7, 1.9, 0.22), Color("f3c94b"), 0.06)
	# chimneys
	for q: Array in [[-7.4, -3.2, 11.0], [-5.4, -3.6, 9.4]]:
		lp.cyl(Vector3(q[0], 0.3, q[1]), 0.85, 0.55, q[2] - 0.3, 10, LP.shade(brick, 0.95))
		lp.cyl(Vector3(q[0], q[2] - 1.4, q[1]), 0.68, 0.66, 0.5, 10, trim)
		lp.cyl(Vector3(q[0], q[2] - 0.1, q[1]), 0.7, 0.7, 0.35, 10, Color("6b4a42"), 0.08, Color("2a2424"))
	# silos and pipes on the right
	for q: Array in [[6.6, -2.4, 7.2], [6.6, 1.3, 6.0]]:
		lp.cyl(Vector3(q[0], 0.3, q[1]), 1.5, 1.5, q[2], 12, Color("e4e8ec"))
		lp.cyl(Vector3(q[0], q[2] + 0.3, q[1]), 1.6, 0.3, 1.0, 12, Color("e2574c"))
		for y in 3: lp.cyl(Vector3(q[0], 1.4 + y * 1.8, q[1]), 1.56, 1.56, 0.14, 12, Color("aeb8c4"))
	lp.tube([Vector3(6.6, 5.6, 0.2), Vector3(6.6, 6.4, 0.2), Vector3(4.4, 6.4, 0.2), Vector3(4.4, 4.6, 0.2)], 0.22, 7, Color("e9a23b"))
	# crates, barrels, sacks
	for q: Array in [[7.9, 4.2, 1.1, 12], [6.6, 4.3, 0.9, -8], [7.5, 4.25, 0.8, 30]]:
		lp.at(Vector3(q[0], 0.35 if q[3] != 30 else 1.42, q[1]), Vector3(0, q[3], 0))
		lp.box(Vector3.ZERO, Vector3.ONE * q[2], Color("c39257"), 0.05)
		for y: float in [0.12, 0.78]: lp.box(Vector3(0, q[2] * y, 0), Vector3(q[2] * 1.05, q[2] * 0.12, q[2] * 1.05), Color("9b6f3f"))
		lp.end()
	for q: Array in [[-8.8, 3.9, "4aa3c7"], [-7.9, 4.4, "e2574c"], [-8.9, 4.9, "f3c94b"]]:
		lp.cyl(Vector3(q[0], 0.35, q[1]), 0.42, 0.42, 1.1, 9, Color(q[2]), 0.04)
		lp.cyl(Vector3(q[0], 0.75, q[1]), 0.45, 0.45, 0.1, 9, LP.shade(Color(q[2]), 0.8))
	add_child(lp.node())
	if not ghost:
		var l := Label3D.new()
		l.text = "PLENTY"
		l.font = load("res://assets/fonts/LilitaOne.ttf")
		l.font_size = 220
		l.outline_size = 0
		l.pixel_size = 0.0062
		l.modulate = Color("fff1d0")
		l.position = Vector3(-2, 6.78, 3.17)
		add_child(l)
		for q: Vector3 in [Vector3(-7.4, 11.4, -3.2), Vector3(-5.4, 9.8, -3.6)]:
			var s := Fx.plume(self, q, [Color(1, 1, 1, 0.0), Color(1, 1, 1, 0.6), Color(0.95, 0.96, 1, 0.0)], 14, 1.3, 1.6, 5.0, 8.0)
			s.emitting = true
			smoke.append(s)
	fan = Node3D.new()
	fan.position = Vector3(3.4, 4.4, 2.85)
	add_child(fan)
	var f := LP.new()
	for k in 4:
		f.at(Vector3.ZERO, Vector3(0, 0, k * 90))
		f.at(Vector3(0, 0.35, 0), Vector3(0, 28, 0))
		f.cbox(Vector3.ZERO, Vector3(0.28, 0.6, 0.04), Color("5b6674"))
		f.end(); f.end()
	fan.add_child(f.node())
	solid(Vector3(-2, 0, -1), Vector3(14.2, 7.0, 7.6))
	solid(Vector3(6.6, 0, -0.6), Vector3(3.0, 7.0, 6.6))
	solid(Vector3(7.3, 0, 4.25), Vector3(2.4, 1.4, 1.0))
	solid(Vector3(0, 0, 0), Vector3(20, 0.35, 11))


func animate(dt: float) -> void:
	if fan: fan.rotation.z += dt * 2.2
