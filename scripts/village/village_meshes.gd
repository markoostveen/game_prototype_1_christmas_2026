class_name VillageMeshes
extends RefCounted
## Houses, landmarks, props and people of the inhabited islands. Fronts face +Z.

const GLASS := Color("5f86a3")
const LIT := Color("ffd06a")


## One house. Returns the shell, its windows by day and by night, the chimney top and the footprint.
static func house(style: int, k: int, wall: Color, roof: Color) -> Dictionary:
	var lp := LP.new()
	var win: Array[Transform3D] = []
	var chim := Vector3(1.5, 5.2, -0.8)
	var foot := Vector3(5.4, 3.0, 4.6)
	var wood := Color("7a5236")
	var trim := Color("fff6e2")
	var st := style if style < 5 else k % 5
	lp.box(Vector3(0, -0.6, 0), Vector3(foot.x + 0.4, 0.75, foot.z + 0.4), Color("a9a292"), 0.06)
	match st:
		0:  # seaside cottage
			lp.box(Vector3(0, 0.1, 0), Vector3(5.2, 2.7, 4.4), wall, 0.08)
			_gable(lp, 2.78, 6.0, 5.2, 2.2, roof)
			lp.prism(Vector3(0, 2.78, 0), PackedVector2Array([Vector2(-2.6, 0), Vector2(2.6, 0), Vector2(0, 1.85)]), 4.3, wall)
			for x: float in [-1.65, 1.65]: win.append(_w(x, 1.55, 2.22))
			win.append(_w(0, 3.55, 2.17, 0.6))
			lp.torus(Vector3(0, 3.55, 2.2), 0.42, 0.09, 10, 5, Color("e2504c"))
		1:  # narrow harbour house
			foot = Vector3(4.6, 5.2, 4.6)
			lp.box(Vector3(0, 0.1, 0), Vector3(4.4, 5.0, 4.4), wall, 0.06)
			for y: float in [2.6, 5.05]: lp.box(Vector3(0, y, 0), Vector3(4.6, 0.16, 4.6), trim, 0.03)
			_gable(lp, 5.18, 5.1, 5.0, 3.0, roof)
			lp.prism(Vector3(0, 5.18, 0), PackedVector2Array([Vector2(-2.2, 0), Vector2(2.2, 0), Vector2(0, 2.6)]), 4.3, wall)
			for y: float in [3.8]: for x: float in [-1.2, 0.0, 1.2]: win.append(_w(x, y, 2.22, 0.75))
			win.append(_w(-1.45, 1.6, 2.22, 0.8)); win.append(_w(0, 6.2, 2.17, 0.6))
			lp.at(Vector3(0, 2.45, 2.7), Vector3(18, 0, 0)).cbox(Vector3.ZERO, Vector3(3.6, 0.1, 1.2), roof, 0.03).end()
			chim = Vector3(1.4, 8.0, -0.9)
		2:  # round bakehouse
			lp.cyl(Vector3(0, 0.1, 0), 2.7, 2.55, 2.5, 12, wall, 0.08)
			lp.dome(Vector3(0, 2.5, 0), Vector3(3.15, 2.5, 3.15), 4, 12, roof, LP.shade(roof, 0.82))
			for a: float in [-38.0, 38.0]: lp.at(Vector3(0, 0, 0), Vector3(0, a, 0)).cbox(Vector3(0, 4.35, 1.65), Vector3(0.22, 0.16, 1.5), Color("ffe2ae"), 0.04).end()
			for a: float in [-0.75, 0.75]: win.append(Transform3D(Basis(Vector3.UP, a), Vector3(sin(a) * 2.68, 1.6, cos(a) * 2.68)))
			chim = Vector3(1.3, 5.3, -0.7)
		3:  # timber A-frame under snow
			lp.box(Vector3(0, 0.1, 0), Vector3(4.8, 1.2, 4.6), wall, 0.05)
			_gable(lp, 0.75, 6.6, 5.4, 5.2, roof, 0.34)
			lp.prism(Vector3(0, 1.2, 0), PackedVector2Array([Vector2(-2.6, 0), Vector2(2.6, 0), Vector2(0, 4.35)]), 4.4, wall)
			for q: Array in [[-1.0, 2.6], [1.0, 2.6]]: lp.bar(Vector3(q[0] * 2.4, 1.3, 2.25), Vector3(0, 5.4, 2.25), 0.09, 4, LP.shade(wood, 0.8))
			win.append(_w(0, 3.5, 2.24, 0.8)); win.append(_w(-1.45, 1.75, 2.34, 0.6)); win.append(_w(1.45, 1.75, 2.34, 0.6))
			chim = Vector3(1.2, 5.6, -1.0)
		4:  # stacked town house
			var fl := 2 + k % 2
			foot = Vector3(5.0, 2.5 * fl, 4.6)
			lp.box(Vector3(0, 0.1, 0), Vector3(4.9, 2.5 * fl, 4.5), wall, 0.06)
			lp.box(Vector3(0, 2.5 * fl + 0.05, 0), Vector3(5.3, 0.35, 4.9), roof, 0.06)
			for f in range(1, fl):
				lp.cbox(Vector3(0, 2.5 * f + 0.12, 2.5), Vector3(4.0, 0.12, 0.8), trim, 0.03)
				for x: float in [-1.9, -0.95, 0.0, 0.95, 1.9]: lp.cbox(Vector3(x, 2.5 * f + 0.5, 2.86), Vector3(0.07, 0.7, 0.07), wood)
				lp.cbox(Vector3(0, 2.5 * f + 0.87, 2.86), Vector3(4.0, 0.08, 0.1), wood)
				for x: float in [-1.35, 0.0, 1.35]: win.append(_w(x, 2.5 * f + 1.45, 2.27, 0.8))
			for i in 6: lp.at(Vector3(-2.0 + i * 0.8, 2.25, 2.75), Vector3(24, 0, 0)).cbox(Vector3.ZERO, Vector3(0.8, 0.08, 1.15), Color("e2504c") if i % 2 else trim).end()
			win.append(_w(-1.5, 1.35, 2.27, 0.9))
			chim = Vector3(1.4, 2.5 * fl + 1.3, -1.0)
	# door, step, chimney
	var dz := 2.62 if st == 2 else (2.36 if st == 3 else 2.24)
	lp.box(Vector3(0, 0.12, dz), Vector3(1.25, 2.1, 0.12), trim, 0.03)
	lp.box(Vector3(0, 0.12, dz + 0.05), Vector3(0.98, 1.95, 0.1), LP.shade(roof, 0.8) if st != 3 else Color("c8453a"), 0.03)
	lp.ball(Vector3(0.34, 1.05, dz + 0.13), Vector3.ONE * 0.05, Color("ffc93c"), 0)
	lp.box(Vector3(0, -0.3, dz + 0.45), Vector3(1.5, 0.45, 0.8), Color("bdb7a9"), 0.04)
	lp.box(Vector3(chim.x, chim.y - 1.9, chim.z), Vector3(0.6, 1.9, 0.6), Color("b0675a"), 0.04)
	lp.box(Vector3(chim.x, chim.y - 0.1, chim.z), Vector3(0.74, 0.16, 0.74), Color("8a5047"), 0.03)
	# flower box by the door
	lp.box(Vector3(-1.5, 0.0, dz + 0.3), Vector3(1.1, 0.34, 0.4), wood, 0.03)
	for i in 4: lp.ball(Vector3(-1.9 + i * 0.27, 0.46, dz + 0.3), Vector3.ONE * 0.12, [Color("ff6f9f"), Color("ffd84d"), Color("ffffff"), Color("a06be0")][(i + k) % 4], 0)
	var day := LP.new()
	var night := LP.new()
	for x in win:
		for q: Array in [[day, GLASS], [night, LP.glow(LIT, 0.75)]]:
			var l: LP = q[0]
			l._stack.push_back(l.t)
			l.t = x
			l.cbox(Vector3(0, 0, 0), Vector3(0.95, 0.95, 0.1), trim, 0.02)
			l.cbox(Vector3(0, 0, 0.035), Vector3(0.76, 0.76, 0.08), q[1])
			l.cbox(Vector3(0, 0, 0.06), Vector3(0.06, 0.78, 0.07), trim)
			l.cbox(Vector3(0, 0, 0.06), Vector3(0.78, 0.06, 0.07), trim)
			l.end()
	return {"shell": lp, "day": day, "night": night, "chimney": chim, "size": foot}


static func _w(x: float, y: float, z: float, s := 1.0) -> Transform3D: return Transform3D(Basis.from_scale(Vector3(s, s, 1)), Vector3(x, y, z))


static func _gable(lp: LP, y: float, w: float, d: float, h: float, col: Color, th := 0.22) -> void:
	var a := atan2(h, w * 0.5)
	var l := Vector2(w * 0.5, h).length()
	for s: float in [-1.0, 1.0]:
		lp.at(Vector3(s * w * 0.25, y + h * 0.5, 0), Vector3(0, 0, -s * rad_to_deg(a))).cbox(Vector3.ZERO, Vector3(l + 0.12, th, d), col if s > 0 else LP.shade(col, 0.93), 0.05).end()
	lp.cbox(Vector3(0, y + h + 0.05, 0), Vector3(0.34, 0.2, d + 0.06), LP.shade(col, 0.85), 0.04)


## A house in progress: frame, planks and a ladder.
static func site() -> LP:
	var lp := LP.new()
	var w := Color("d8a868")
	lp.box(Vector3(0, -0.6, 0), Vector3(5.8, 0.75, 5.0), Color("a9a292"), 0.06)
	for x: float in [-2.4, 0.0, 2.4]: for z: float in [-2.0, 2.0]: lp.box(Vector3(x, 0.1, z), Vector3(0.2, 2.8, 0.2), w)
	for z: float in [-2.0, 2.0]: lp.cbox(Vector3(0, 2.9, z), Vector3(5.0, 0.2, 0.2), w)
	for i in 4: lp.cbox(Vector3(0, 0.45 + i * 0.4, -2.0), Vector3(4.8, 0.34, 0.08), LP.shade(w, 0.94 + 0.05 * (i % 2)))
	for s: float in [-0.3, 0.3]: lp.bar(Vector3(1.6 + s, 0.1, 3.1), Vector3(1.6 + s, 3.3, 2.1), 0.05, 4, Color("9a6a45"))
	for i in 6: lp.bar(Vector3(1.3, 0.5 + i * 0.5, 2.98 - i * 0.155), Vector3(1.9, 0.5 + i * 0.5, 2.98 - i * 0.155), 0.035, 4, Color("9a6a45"))
	for i in 5: lp.at(Vector3(-2.2, 0.1 + i * 0.13, 3.6), Vector3(0, i * 4, 0)).cbox(Vector3.ZERO, Vector3(2.4, 0.11, 0.5), LP.shade(w, 0.9 + 0.04 * i)).end()
	return lp


static func landmark(k: int) -> LP:
	var lp := LP.new()
	var st := Color("cfc8b8")
	lp.cyl(Vector3(0, 0, 0), 2.5, 2.4, 0.55, 12, st, 0.08)
	lp.cyl(Vector3(0, 0.5, 0), 2.05, 2.05, 0.08, 12, Color("5fc3e0"))
	lp.cyl(Vector3(0, 0.3, 0), 0.8, 0.65, 0.9, 10, st, 0.06)
	match k:
		0:  # leaping fish
			lp.at(Vector3(0, 2.3, 0), Vector3(0, 30, 32)).ball(Vector3.ZERO, Vector3(1.15, 0.5, 0.34), Color("ff8f5a"), 2, Color("ffe3c0"))
			lp.prism(Vector3(-1.3, 0, 0), PackedVector2Array([Vector2(0.3, 0), Vector2(-0.4, 0.55), Vector2(-0.2, 0), Vector2(-0.4, -0.55)]), 0.12, Color("e8705a"))
			for s: float in [-1.0, 1.0]: lp.ball(Vector3(0.72, 0.12, s * 0.27), Vector3(0.1, 0.1, 0.05), Color("20283a"), 0)
			lp.end()
		1:  # the great umbrella
			lp.bar(Vector3(0, 1, 0), Vector3(0, 4.4, 0), 0.09, 6, Color("7a5236"))
			for i in 8: _panel(lp, i)
		2:  # a very large loaf
			lp.at(Vector3(0, 1.7, 0), Vector3(0, 25, 0)).ball(Vector3.ZERO, Vector3(1.7, 0.75, 0.8), Color("d08a42"), 2, Color("ffe0a6"))
			for i in 3: lp.at(Vector3(-0.8 + i * 0.8, 0.62, 0), Vector3(0, 30, 0)).cbox(Vector3.ZERO, Vector3(0.18, 0.14, 0.9), Color("ffe9c0"), 0.03).end()
			lp.end()
		3:  # fondue fountain
			lp.pot(Vector3(0, 1.1, 0), 0.8, 1.2, 1.1, 0.14, 12, Color("c8453a"), Color("8f2f2a"))
			lp.cyl(Vector3(0, 1.95, 0), 1.06, 1.06, 0.06, 12, Color("ffcf3f"))
			for a: float in [0.4, 2.3, 4.4]: lp.bar(Vector3(cos(a) * 0.5, 1.9, sin(a) * 0.5), Vector3(cos(a) * 1.6, 3.6, sin(a) * 1.6), 0.05, 5, Color("d6dee6"))
		4:  # the slice
			lp.prism(Vector3(0, 2.6, 0), PackedVector2Array([Vector2(0, -1.4), Vector2(1.05, 1.2), Vector2(-1.05, 1.2)]), 0.28, Color("ffcf5a"))
			lp.cbox(Vector3(0, 3.9, 0), Vector3(2.4, 0.34, 0.42), Color("d08a42"), 0.1)
			for q: Array in [[0.0, 0.0], [-0.45, 0.8], [0.42, 0.75]]: lp.prism(Vector3(q[0], 2.6 + q[1], 0), LP.circle_poly(0.24, 8), 0.4, Color("e2504c"))
		5:  # one world, one table
			lp.ball(Vector3(0, 2.7, 0), Vector3.ONE * 1.25, Color("4bb6ea"), 2)
			for q: Array in [[0.6, 0.7, 0.8], [-0.7, 0.2, 0.75], [0.1, -0.6, 0.95], [-0.3, 0.8, -0.7], [0.8, -0.1, -0.7]]: lp.ball(Vector3(q[0], 2.7 + q[1], q[2]), Vector3(0.62, 0.5, 0.5), Color("6fbf4d"), 1)
			lp.at(Vector3(0, 2.7, 0), Vector3(0, 0, 20)).torus(Vector3.ZERO, 1.8, 0.07, 20, 5, Color("ffc93c")).end()
	return lp


static func _panel(lp: LP, i: int) -> void:
	var col := Color("e2504c") if i % 2 else Color("ffc93c")
	var a0 := i * TAU / 8
	var a1 := a0 + TAU / 8
	var p := Vector3(cos(a0) * 2.3, 3.5, sin(a0) * 2.3)
	var q := Vector3(cos(a1) * 2.3, 3.5, sin(a1) * 2.3)
	lp.tri(Vector3(0, 4.55, 0), q, p, col)
	lp.tri(Vector3(0, 4.45, 0), p, q, LP.shade(col, 0.8))


static func stall(col: Color) -> LP:
	var lp := LP.new()
	var w := Color("a9744a")
	lp.box(Vector3(0, 0, 0.5), Vector3(3.4, 0.95, 0.9), w, 0.04)
	lp.box(Vector3(0, 0.95, 0.5), Vector3(3.6, 0.08, 1.1), Color("e6c08a"), 0.02)
	for x: float in [-1.7, 1.7]: for z: float in [-0.9, 1.0]: lp.box(Vector3(x, 0, z), Vector3(0.12, 2.5, 0.12), w)
	for i in 7: lp.at(Vector3(-1.62 + i * 0.54, 2.65, 0.1), Vector3(12, 0, 0)).cbox(Vector3.ZERO, Vector3(0.54, 0.09, 2.7), col if i % 2 == 0 else Color("fff6e2")).end()
	return lp


## The long table with benches; seats() gives the places.
static func table() -> LP:
	var lp := LP.new()
	var w := Color("b98552")
	lp.cbox(Vector3(0, 0.86, 0), Vector3(9.4, 0.12, 1.25), w, 0.03)
	lp.cbox(Vector3(0, 0.93, 0), Vector3(9.0, 0.03, 0.55), Color("fff3d6"))
	for x: float in [-4.0, 0.0, 4.0]: lp.box(Vector3(x, 0, 0), Vector3(0.2, 0.82, 0.9), LP.shade(w, 0.85))
	for z: float in [-1.2, 1.2]:
		lp.cbox(Vector3(0, 0.46, z), Vector3(9.2, 0.09, 0.42), LP.shade(w, 0.93), 0.02)
		for x: float in [-4.0, 0.0, 4.0]: lp.box(Vector3(x, 0, z), Vector3(0.14, 0.42, 0.34), LP.shade(w, 0.8))
	for i in 14: lp.cyl(Vector3(-4.2 + (i / 2) * 1.4, 0.93, -0.42 if i % 2 else 0.42), 0.15, 0.17, 0.03, 8, Color.WHITE)
	return lp


static func pot() -> LP:
	var lp := LP.new()
	for i in 7: lp.ball(Vector3(cos(i * 0.9) * 0.95, 0.08, sin(i * 0.9) * 0.95), Vector3(0.25, 0.18, 0.22), Color("8f8a80"), 0)
	for a: float in [0.3, 1.4, 2.5]: lp.at(Vector3(0, 0.12, 0), Vector3(0, rad_to_deg(a), 0)).cbox(Vector3.ZERO, Vector3(1.4, 0.16, 0.18), Color("6b4326")).end()
	lp.cone(Vector3(0, 0.12, 0), 0.4, 0.5, 6, LP.glow(Color("ff9a35"), 0.8))
	lp.pot(Vector3(0, 0.5, 0), 0.6, 0.85, 0.9, 0.09, 12, Color("4a5260"), Color("2e3541"))
	lp.cyl(Vector3(0, 1.18, 0), 0.75, 0.75, 0.05, 12, Color("ff9f3d"))
	return lp


static func campfire() -> LP:
	var lp := LP.new()
	for i in 9: lp.ball(Vector3(cos(i * 0.7) * 1.0, 0.08, sin(i * 0.7) * 1.0), Vector3(0.24, 0.2, 0.22), Color("8f8a80"), 0)
	for i in 4: lp.at(Vector3(0, 0.2, 0), Vector3(0, i * 45, 14)).cbox(Vector3.ZERO, Vector3(1.5, 0.18, 0.2), Color("6b4326"), 0.03).end()
	return lp


static func store(roof: Color) -> LP:
	var lp := LP.new()
	lp.box(Vector3.ZERO, Vector3(4.6, 0.2, 3.6), Color("bdb7a9"), 0.04)
	for x: float in [-2.1, 2.1]: for z: float in [-1.6, 1.6]: lp.box(Vector3(x, 0.2, z), Vector3(0.22, 2.6, 0.22), Color("8a5c38"))
	for i in 4: lp.cbox(Vector3(0, 0.55 + i * 0.5, -1.6), Vector3(4.2, 0.42, 0.1), LP.shade(Color("b98552"), 0.94 + 0.05 * (i % 2)))
	_gable(lp, 2.75, 5.4, 4.4, 1.4, roof)
	return lp


static func crate(item := "") -> Node3D:
	var n := Node3D.new()
	var lp := LP.new()
	var w := Color("c99355")
	lp.box(Vector3.ZERO, Vector3(0.62, 0.42, 0.5), w, 0.03)
	for y: float in [0.1, 0.3]: lp.cbox(Vector3(0, y, 0), Vector3(0.65, 0.07, 0.53), LP.shade(w, 0.82))
	n.add_child(lp.node())
	if item != "":
		var m := MeshInstance3D.new()
		m.mesh = ItemMeshes.get_mesh(item)
		m.position.y = 0.4
		n.add_child(m)
	return n


static func pad() -> LP:
	var lp := LP.new()
	lp.cyl(Vector3(0, -0.3, 0), 5.2, 5.0, 0.5, 18, Color("bdb7a9"), 0.08, Color("d2ccbe"))
	lp.cyl(Vector3(0, 0.2, 0), 3.4, 3.4, 0.03, 18, Color("f3c94b"))
	lp.cyl(Vector3(0, 0.22, 0), 2.9, 2.9, 0.03, 18, Color("8a94a0"))
	lp.at(Vector3(0, 0.27, 0), Vector3(-90, 0, 0)).prism(Vector3.ZERO, LP.heart_poly(1.5), 0.05, Color("ff5d7d")).end()
	return lp


static func lamp() -> LP:
	var lp := LP.new()
	var c := Color("4a3a5e")
	lp.cyl(Vector3.ZERO, 0.24, 0.18, 0.25, 7, c)
	lp.cyl(Vector3(0, 0.2, 0), 0.07, 0.06, 2.9, 6, c)
	lp.ball(Vector3(0, 3.25, 0), Vector3.ONE * 0.27, LP.glow(Color("ffe2a0"), 0.5), 1)
	return lp


# ------------------------------------------------------------------ people

const TOPS := [Color("e2504c"), Color("2f9bd8"), Color("f0a83a"), Color("5fae42"), Color("a06be0"), Color("f27fa5"), Color("3fb0a0")]
const SKINS := [Color("f3c7a2"), Color("d9a074"), Color("a86f4a"), Color("7c4e35"), Color("ffd9bd")]
const HAIRS := [Color("5a3825"), Color("2b2430"), Color("c9803a"), Color("e6c36a"), Color("9aa0a8"), Color("8a3a2c")]


## Parts of one villager, about 1.6 m tall.
static func person(k: int, job: String, cold: bool) -> Dictionary:
	var top: Color = TOPS[(k * 3 + 1) % TOPS.size()]
	var skin: Color = SKINS[(k * 2 + k / 3) % SKINS.size()]
	var hair: Color = HAIRS[(k * 5 + 2) % HAIRS.size()] if job != "elder" else Color("e8e8ee")
	var pants: Color = [Color("4a5670"), Color("7a5a44"), Color("3d6a5a")][k % 3]
	var skirt := k % 2 == 1
	var root := Node3D.new()
	var out := {"root": root, "legs": [], "arms": []}
	for s: float in [-1.0, 1.0]:
		var l := _pivot(root, Vector3(s * 0.12, 0.62, 0))
		var lp := LP.new()
		lp.box(Vector3(0, -0.5, 0), Vector3(0.17, 0.52, 0.18), skin if skirt and not cold else pants, 0.04)
		lp.box(Vector3(0, -0.62, 0.035), Vector3(0.18, 0.15, 0.29), Color("5e3d28"), 0.04)
		l.add_child(lp.node())
		out.legs.append(l)
	var torso := _pivot(root, Vector3(0, 0.58, 0))
	var t := LP.new()
	if skirt: t.cyl(Vector3(0, -0.18, 0), 0.34, 0.22, 0.4, 8, LP.shade(top, 0.9))
	t.box(Vector3(0, 0, 0), Vector3(0.44, 0.56, 0.3), top, 0.1)
	if job in ["baker", "cook"]: t.box(Vector3(0, -0.1, 0.12), Vector3(0.34, 0.52, 0.08), Color.WHITE, 0.02)
	elif job in ["carpenter", "porter", "farmer"]: t.box(Vector3(0, -0.04, 0.03), Vector3(0.46, 0.3, 0.28), pants, 0.05)
	elif job == "postie": t.at(Vector3(0.24, 0.02, 0.05), Vector3.ZERO).box(Vector3.ZERO, Vector3(0.14, 0.26, 0.32), Color("a9652b"), 0.03).end()
	if cold: t.torus(Vector3(0, 0.55, 0), 0.17, 0.065, 9, 5, TOPS[(k + 3) % TOPS.size()])
	torso.add_child(t.node())
	out.torso = torso
	for s: float in [-1.0, 1.0]:
		var a := _pivot(torso, Vector3(s * 0.27, 0.5, 0))
		var lp := LP.new()
		lp.box(Vector3(0, -0.3, 0), Vector3(0.13, 0.34, 0.15), top, 0.035)
		lp.ball(Vector3(0, -0.38, 0), Vector3.ONE * 0.08, skin, 1)
		a.add_child(lp.node())
		out.arms.append(a)
	var head := _pivot(torso, Vector3(0, 0.6, 0))
	var h := LP.new()
	h.ball(Vector3(0, 0.2, 0), Vector3(0.23, 0.23, 0.215), skin, 2)
	h.ball(Vector3(0, 0.18, 0.21), Vector3(0.035, 0.03, 0.035), LP.shade(skin, 0.9), 0)
	for s: float in [-1.0, 1.0]:
		h.ball(Vector3(s * 0.085, 0.225, 0.195), Vector3(0.027, 0.04, 0.018), Color("241f33"), 0)
		h.ball(Vector3(s * 0.14, 0.15, 0.165), Vector3(0.036, 0.022, 0.018), Color("ff9d8a"), 0)
	h.tube([Vector3(-0.05, 0.115, 0.2), Vector3(0, 0.095, 0.208), Vector3(0.05, 0.115, 0.2)], 0.009, 4, Color("8a3f35"))
	h.dome(Vector3(0, 0.22, -0.03), Vector3(0.25, 0.24, 0.235), 3, 10, hair)
	match k % 4:
		0: h.ball(Vector3(0, 0.12, -0.14), Vector3(0.22, 0.2, 0.12), hair, 1)
		1: h.ball(Vector3(0, 0.45, -0.1), Vector3.ONE * 0.11, hair, 1)
		2: for s: float in [-1.0, 1.0]: h.ball(Vector3(s * 0.25, 0.12, -0.05), Vector3(0.07, 0.14, 0.07), hair, 1)
	if job == "elder": h.ball(Vector3(0, 0.05, 0.15), Vector3(0.13, 0.12, 0.08), hair, 1)
	match job:
		"baker", "cook":
			h.cyl(Vector3(0, 0.4, 0), 0.18, 0.19, 0.14, 9, Color.WHITE)
			h.ball(Vector3(0, 0.58, 0), Vector3(0.24, 0.12, 0.24), Color.WHITE, 1)
		"farmer", "gardener":
			h.cyl(Vector3(0, 0.35, 0), 0.42, 0.4, 0.03, 12, Color("ecc76a"))
			h.cyl(Vector3(0, 0.37, 0), 0.22, 0.17, 0.15, 9, Color("ecc76a"))
		"carpenter", "porter": h.dome(Vector3(0, 0.3, 0), Vector3(0.265, 0.2, 0.265), 2, 10, Color("ffc93c"))
		"postie", "musician":
			h.cyl(Vector3(0, 0.36, 0), 0.25, 0.22, 0.12, 9, Color("2f6fae") if job == "postie" else Color("5a3a6e"))
			h.cbox(Vector3(0, 0.37, 0.24), Vector3(0.28, 0.03, 0.16), Color("24425e"))
		_:
			if cold: h.dome(Vector3(0, 0.28, 0), Vector3(0.265, 0.26, 0.265), 3, 10, TOPS[(k + 4) % TOPS.size()])
	head.add_child(h.node())
	out.head = head
	return out


static func tool(job: String) -> LP:
	var lp := LP.new()
	var w := Color("b98552")
	match job:
		"farmer":
			lp.bar(Vector3(0, -0.5, 0), Vector3(0, 0.9, 0), 0.025, 5, w)
			lp.cbox(Vector3(0, -0.5, 0.1), Vector3(0.2, 0.04, 0.24), Color("9aa4ae"))
		"carpenter":
			lp.bar(Vector3(0, 0, -0.05), Vector3(0, 0, 0.36), 0.025, 5, w)
			lp.cbox(Vector3(0, 0, 0.36), Vector3(0.1, 0.24, 0.1), Color("7d8896"), 0.02)
		"sweeper":
			lp.bar(Vector3(0, -0.5, 0), Vector3(0, 0.8, 0), 0.025, 5, w)
			lp.cyl(Vector3(0, -0.75, 0), 0.17, 0.06, 0.3, 7, Color("ecc76a"))
		"gardener":
			lp.cyl(Vector3(0, -0.2, 0.12), 0.13, 0.12, 0.22, 8, Color("5fae42"))
			lp.bar(Vector3(0, -0.1, 0.22), Vector3(0, 0.05, 0.46), 0.025, 5, Color("5fae42"))
		"cook":
			lp.bar(Vector3(0, -0.7, 0.1), Vector3(0, 0.25, 0), 0.025, 5, w)
			lp.ball(Vector3(0, -0.72, 0.1), Vector3(0.1, 0.07, 0.1), w, 0)
		"musician":
			lp.at(Vector3(0.1, 0.02, 0.12), Vector3(0, 0, 62)).ball(Vector3.ZERO, Vector3(0.19, 0.25, 0.08), Color("c9803a"), 1)
			lp.cbox(Vector3(0, 0.42, 0), Vector3(0.06, 0.45, 0.05), Color("6b4326"))
			lp.cyl(Vector3(0, -0.02, 0.07), 0.07, 0.07, 0.02, 8, Color("3a2418")).end()
	return lp


static func _pivot(p: Node3D, at: Vector3) -> Node3D:
	var n := Node3D.new()
	n.position = at
	p.add_child(n)
	return n
