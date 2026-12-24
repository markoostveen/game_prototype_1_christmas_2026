class_name Barn
extends Station
## Two cows with opinions.

var cows: Array[Node3D] = []


static func cow_parts(patch: Color) -> Array[LP]:
	var b := LP.new()
	var w := Color("fbf7ef")
	b.box(Vector3(0, 0.62, 0), Vector3(0.8, 0.75, 1.45), w, 0.14)
	for q: Array in [[0.34, 0.95, 0.25, 0.2, 0.42, 0.5], [-0.34, 0.85, -0.3, 0.2, 0.42, 0.55], [0.1, 1.28, -0.35, 0.45, 0.2, 0.5]]:
		b.cbox(Vector3(q[0], q[1], q[2]), Vector3(q[3], q[4], q[5]), patch, 0.06)
	for sx: float in [-0.26, 0.26]:
		for sz: float in [-0.5, 0.5]:
			b.box(Vector3(sx, 0.14, sz), Vector3(0.2, 0.55, 0.2), w, 0.03)
			b.box(Vector3(sx, 0, sz), Vector3(0.22, 0.15, 0.22), Color("4a3b36"), 0.02)
	b.ball(Vector3(0, 0.6, -0.3), Vector3(0.22, 0.14, 0.24), Color("ffb3b8"), 0)
	b.tube([Vector3(0, 1.2, -0.72), Vector3(0, 0.95, -0.9), Vector3(0, 0.65, -0.88)], 0.035, 4, w, 0.025)
	b.ball(Vector3(0, 0.6, -0.88), Vector3.ONE * 0.08, patch, 0)
	var h := LP.new()
	h.cbox(Vector3(0, 0, 0.18), Vector3(0.46, 0.46, 0.5), w, 0.1)
	h.cbox(Vector3(0.15, 0.1, 0.2), Vector3(0.2, 0.3, 0.42), patch, 0.05)
	h.cbox(Vector3(0, -0.13, 0.46), Vector3(0.4, 0.26, 0.2), Color("ffb9b4"), 0.07)
	for s: float in [-1.0, 1.0]:
		h.cbox(Vector3(s * 0.09, -0.11, 0.565), Vector3(0.05, 0.07, 0.02), Color("c9736f"))
		h.cbox(Vector3(s * 0.15, 0.09, 0.435), Vector3(0.07, 0.1, 0.02), Color("20283a"))
		h.cbox(Vector3(s * 0.34, 0.1, 0.06), Vector3(0.26, 0.11, 0.07), patch if s > 0 else w, 0.03)
		h.cone(Vector3(s * 0.14, 0.2, 0.08), 0.05, 0.18, 5, Color("e9d9b0"))
	var out: Array[LP] = [b, h]
	return out


func _cow(p: Vector3, yaw: float, patch: Color, g: Gadget = null) -> Node3D:
	var c := Node3D.new()
	c.position = p
	c.rotation.y = yaw
	add_child(c)
	var parts := cow_parts(patch)
	var bm := parts[0].node()
	c.add_child(bm)
	var hd := Node3D.new()
	hd.name = "Head"
	hd.position = Vector3(0, 1.3, 0.72)
	c.add_child(hd)
	var hm := parts[1].node()
	hd.add_child(hm)
	if g:
		g.parts.append(bm)
		g.parts.append(hm)
	cows.append(c)
	return c


func _visual() -> void:
	set_meta("at_speed", Vector3(2.2, 0, -2.9))
	set_meta("at_yield", Vector3(3.6, 0, -2.7))
	set_meta("at_bot", Vector3(1.6, 2.2, 1.9))
	var lp := LP.new()
	var red := Color("c9423a")
	var w := Color("f6ead2")
	lp.box(Vector3(-1.2, 0.1, -1.7), Vector3(4.8, 2.9, 2.9), red, 0.05)
	lp.at(Vector3(-1.2, 3.0, -1.7), Vector3.ZERO)
	lp.prism(Vector3.ZERO, PackedVector2Array([Vector2(-2.4, 0), Vector2(2.4, 0), Vector2(1.7, 1.3), Vector2(0, 2.1), Vector2(-1.7, 1.3)]), 2.9, red)
	for s: float in [-1.0, 1.0]:
		lp.prism(Vector3(0, 0, 0), PackedVector2Array([Vector2(s * 2.65, -0.15), Vector2(s * 2.55, -0.02), Vector2(s * 1.78, 1.45), Vector2(s * 1.68, 1.28)] if s < 0 else [Vector2(1.68, 1.28), Vector2(2.65, -0.15), Vector2(2.75, 0.0), Vector2(1.78, 1.45)]), 3.4, Color("5b6674"))
		lp.prism(Vector3(0, 0, 0), PackedVector2Array([Vector2(s * 1.78, 1.27), Vector2(s * 1.8, 1.45), Vector2(0, 2.32), Vector2(0, 2.1)]), 3.4, Color("6b7686"))
	lp.end()
	lp.box(Vector3(-1.2, 0.1, -0.24), Vector3(2.0, 2.2, 0.08), Color("3a2420"))
	for x: float in [-1.05, 1.05]: lp.box(Vector3(-1.2 + x, 0.1, -0.2), Vector3(0.16, 2.3, 0.12), w)
	lp.box(Vector3(-1.2, 2.3, -0.2), Vector3(2.26, 0.16, 0.12), w)
	lp.box(Vector3(-1.2, 3.3, -0.22), Vector3(0.9, 0.8, 0.1), w)
	lp.box(Vector3(-1.2, 3.4, -0.18), Vector3(0.7, 0.6, 0.1), LP.glow(Color("ffd98a"), 0.4))
	# paddock floor, hay and fence
	lp.box(Vector3(-0.4, 0.1, 1.4), Vector3(6.4, 0.08, 2.8), Color("9cc757"))
	for q: Array in [[-3.0, 0.3], [-2.4, 0.15]]: lp.box(Vector3(q[0], 0.15, q[1]), Vector3(0.7, 0.5, 0.5), Color("e8c25a"), 0.06)
	for i in 7:
		if i == 4: continue
		lp.box(Vector3(-3.5 + i * 1.04, 0.1, 2.95), Vector3(0.12, 0.9, 0.12), w)
	for y: float in [0.45, 0.8]:
		lp.box(Vector3(-2.0, y, 2.95), Vector3(3.1, 0.1, 0.06), w)
		lp.box(Vector3(2.2, y, 2.95), Vector3(1.0, 0.1, 0.06), w)
	# milk tank
	lp.cyl(Vector3(3.0, 0.5, -1.2), 0.95, 0.95, 2.0, 12, Color("e4eaf0"), 0.15)
	for k in 3: lp.bar(Vector3(3.0 + cos(k * 2.1) * 0.7, 0.1, -1.2 + sin(k * 2.1) * 0.7), Vector3(3.0 + cos(k * 2.1) * 0.7, 0.6, -1.2 + sin(k * 2.1) * 0.7), 0.08, 5, StationKit.STEEL)
	lp.tube([Vector3(3.0, 0.9, -0.3), Vector3(3.3, 1.1, 0)], 0.12, 6, StationKit.STEEL)
	finish_body(lp)
	add_lamp(Vector3(-1.2, 5.2, -1.7))
	gadget = Gadget.new().setup(self, "pet", "Clover the cow", "Pet", "Hold E. Gentle strokes with the mouse.")
	gadget.position = Vector3(0.75, 0.1, 1.3)
	gadget.eye = Vector3(0.4, 1.75, 2.5)
	gadget.look = Vector3(0, 1.2, 0.7)
	add_child(gadget)
	_cow(Vector3(0.75, 0.14, 1.3), 0.0, Color("40342f"), gadget)
	_cow(Vector3(-2.0, 0.14, 1.5), 1.9, Color("a5673f"))
	gadget.pose = func(_v: float, t: float) -> void:
		var h := cows[0].get_node("Head") as Node3D
		h.rotation = Vector3(-0.18, 0, sin(t * 2.0) * 0.22)
	gadget.hit_box(Vector3(0, 0.9, 0.3), Vector3(1.1, 1.8, 2.2))
	solid(Vector3(-1.2, 0, -1.7), Vector3(4.8, 4.5, 2.9))
	solid(Vector3(3.0, 0, -1.2), Vector3(1.8, 2.5, 1.8))
	solid(Vector3(0.75, 0, 1.3), Vector3(0.8, 1.4, 1.5))


func _anim(_dt: float) -> void:
	for i in cows.size():
		if i == 0 and gadget.in_use: continue
		var h := cows[i].get_node("Head") as Node3D
		var graze := smoothstep(0.2, 0.6, sin(anim_t * 0.35 + i * 2.0))
		h.rotation = Vector3(graze * 0.9 + sin(anim_t * 5.0) * 0.04 * graze, sin(anim_t * 0.6 + i) * 0.35 * (1.0 - graze), 0)
		cows[i].scale.y = 1.0 + sin(anim_t * 2.0 + i) * 0.012 + popped * 0.05
