class_name ItemMeshes
extends RefCounted
## Models of everything that rides a belt. Roughly 0.5 m, standing on y=0, front towards +Z.

static var _cache := {}


static func get_mesh(id: String) -> ArrayMesh:
	if not _cache.has(id):
		var lp := LP.new()
		match id:
			"carrot": carrot(lp)
			"water": water(lp)
			"soup": soup(lp)
			"wheat": wheat(lp)
			"flour": flour(lp)
			"dough": dough(lp)
			"bread": bread(lp)
			"milk": milk(lp)
			"cheese": cheese(lp)
			"tomato": tomato(lp)
			"pizza": pizza(lp)
			"feast": feast(lp)
		_cache[id] = lp.build()
	return _cache[id]


## Upright carrot, tip down, for crops and the rocket as well as the lying belt item.
static func carrot_shape(lp: LP, r: float, h: float, sides := 8) -> void:
	var o := Color("f7871e")
	var o2 := Color("e8740f")
	lp.lathe(Vector3.ZERO, [Vector2(0.0, 0), Vector2(r * 0.35, h * 0.16), Vector2(r * 0.62, h * 0.4), Vector2(r * 0.88, h * 0.68),
		Vector2(r, h * 0.88), Vector2(r * 0.8, h * 0.98), Vector2(r * 0.3, h)], sides, [o2, o, o2, o, Color("ff9a35"), Color("ffab52")])


static func carrot(lp: LP) -> void:
	lp.at(Vector3(0, 0.14, 0), Vector3(0, 28, 90))
	lp.at(Vector3(0, -0.3, 0))
	carrot_shape(lp, 0.135, 0.5)
	var g := Color("58b947")
	for k in 5:
		var a := TAU * k / 5.0
		var d := Vector3(cos(a), 0, sin(a))
		lp.tube([Vector3(0, 0.48, 0), Vector3(0, 0.58, 0) + d * 0.05, Vector3(0, 0.68 + 0.03 * (k % 2), 0) + d * 0.13], 0.028, 4, LP.shade(g, 0.88 + 0.08 * (k % 3)), 0.008)
	lp.end()
	lp.end()


static func water(lp: LP) -> void:
	var b := Color("5cc4f2")
	var d := Color("3aa5dd")
	lp.lathe(Vector3.ZERO, [Vector2(0, 0), Vector2(0.17, 0), Vector2(0.19, 0.04), Vector2(0.19, 0.15), Vector2(0.17, 0.17), Vector2(0.17, 0.2), Vector2(0.19, 0.22),
		Vector2(0.19, 0.32), Vector2(0.15, 0.4), Vector2(0.07, 0.44), Vector2(0.07, 0.48)], 9, [d, d, b, d, d, d, b, Color("86d8fb"), Color("a5e4ff"), d])
	lp.cyl(Vector3(0, 0.47, 0), 0.085, 0.085, 0.07, 9, Color("f4f7fb"), 0.015)


static func wheat_stalk(lp: LP, base: Vector3, top: Vector3, s := 1.0) -> void:
	var st := Color("dcb14a")
	lp.bar(base, top, 0.012 * s, 4, st)
	var d := (top - base).normalized()
	var ear := Color("f4c64f")
	lp.tube([top - d * 0.02, top + d * 0.05 * s, top + d * 0.13 * s, top + d * 0.2 * s], 0.036 * s, 5, ear, 0.012 * s)
	for k in 3:
		var a := TAU * k / 3.0
		var o := Vector3(cos(a), 0, sin(a))
		lp.bar(top + d * 0.12 * s, top + d * 0.26 * s + o * 0.05 * s, 0.006 * s, 3, Color("fbdc86"))


static func wheat(lp: LP) -> void:
	for k in 9:
		var a := TAU * k / 8.0
		var r := 0.0 if k == 8 else 1.0
		var b := Vector3(cos(a) * 0.09 * r, 0, sin(a) * 0.09 * r)
		var top := Vector3(cos(a) * 0.15 * r, 0.34 + 0.05 * (k % 3), sin(a) * 0.15 * r)
		var mid := Vector3(cos(a) * 0.05 * r, 0.2, sin(a) * 0.05 * r)
		lp.bar(b, mid, 0.022, 4, Color("d3a63f"))
		wheat_stalk(lp, mid, top)
	lp.cyl(Vector3(0, 0.16, 0), 0.085, 0.085, 0.06, 8, Color("d9513f"), 0.01)


static func flour(lp: LP) -> void:
	var s := Color("f3e6cb")
	lp.at(Vector3.ZERO, Vector3(0, 12, 0))
	lp.box(Vector3.ZERO, Vector3(0.36, 0.34, 0.26), s, 0.06, Color("fff6e2"))
	lp.box(Vector3(0, 0.31, 0), Vector3(0.28, 0.1, 0.12), Color("e6d3ac"), 0.03)
	lp.box(Vector3(0, 0.335, 0), Vector3(0.3, 0.035, 0.14), Color("d9513f"), 0.01)
	lp.prism(Vector3(0, 0.18, 0.135), LP.circle_poly(0.095, 8), 0.02, Color("d9513f"))
	lp.prism(Vector3(0, 0.18, 0.146), LP.star_poly(4, 0.07, 0.025), 0.016, Color("ffe9b0"))
	lp.end()


static func dough(lp: LP) -> void:
	lp.cyl(Vector3.ZERO, 0.24, 0.25, 0.04, 10, Color("9aa8b5"), 0.012, Color("b9c5cf"))
	lp.ball(Vector3(0, 0.14, 0), Vector3(0.2, 0.13, 0.19), Color("f8e6bd"), 1, Color("e2c58c"), 0.05, 4)
	lp.ball(Vector3(0.05, 0.23, 0.03), Vector3(0.1, 0.06, 0.1), Color("fff0cd"), 1, Color("f1d9a7"), 0.04, 9)


static func bread(lp: LP) -> void:
	var top := Color("d28a3a")
	var low := Color("a8621f")
	lp.at(Vector3(0, 0.0, 0), Vector3(0, 18, 0))
	lp.box(Vector3.ZERO, Vector3(0.5, 0.1, 0.25), low, 0.04)
	lp.ball(Vector3(0, 0.12, 0), Vector3(0.27, 0.14, 0.15), top, 1, low, 0.02, 2)
	for k in 3:
		lp.at(Vector3(-0.125 + 0.125 * k, 0.245 - absf(k - 1) * 0.03, 0), Vector3(0, 30, (1 - k) * 16))
		lp.cbox(Vector3.ZERO, Vector3(0.05, 0.05, 0.19), Color("f9dda0"), 0.02)
		lp.end()
	lp.end()


static func milk(lp: LP) -> void:
	var w := Color("fbfdff")
	lp.lathe(Vector3.ZERO, [Vector2(0, 0), Vector2(0.12, 0), Vector2(0.14, 0.03), Vector2(0.14, 0.24), Vector2(0.07, 0.36), Vector2(0.07, 0.42), Vector2(0.085, 0.44)], 9,
		[w, w, w, Color("eef4fb"), w, w])
	lp.cyl(Vector3(0, 0.42, 0), 0.09, 0.08, 0.05, 9, Color("4a90d9"), 0.012)
	lp.cyl(Vector3(0, 0.09, 0), 0.146, 0.146, 0.1, 9, Color("7fc4ef"))


static func cheese(lp: LP) -> void:
	var y := Color("ffcb3d")
	var inn := Color("ffe07a")
	var seg := 12
	var r := 0.26
	var h := 0.2
	for k in seg - 2:
		var a0 := TAU * (k + 2.4) / seg
		var a1 := TAU * (k + 3.4) / seg
		var d0 := Vector3(cos(a0), 0, -sin(a0)) * r
		var d1 := Vector3(cos(a1), 0, -sin(a1)) * r
		var up := Vector3(0, h, 0)
		lp.quad(d0, d1, d1 + up, d0 + up, Color("f2ae22"))
		lp.tri(up, d0 + up, d1 + up, y)
		lp.tri(Vector3.ZERO, d1, d0, y)
		if k == 0:
			lp.quad(Vector3.ZERO, d0, d0 + up, up, inn)
		if k == seg - 3:
			lp.quad(d1, Vector3.ZERO, up, d1 + up, inn)
	for q: Array in [[-0.1, 0.05, 0.045], [-0.02, -0.12, 0.035], [-0.15, -0.09, 0.03], [0.04, 0.14, 0.03]]:
		lp.cyl(Vector3(q[0], h - 0.012, q[1]), q[2], q[2], 0.018, 7, Color("e59a17"))


static func tomato(lp: LP) -> void:
	lp.ball(Vector3(0, 0.17, 0), Vector3(0.21, 0.17, 0.21), Color("f04a35"), 1, Color("c22c22"), 0.02, 5)
	var g := Color("4aa53c")
	for k in 5:
		var a := TAU * k / 5.0
		var d := Vector3(cos(a), 0, sin(a))
		var s := Vector3(-d.z, 0, d.x)
		var tip := Vector3(0, 0.3, 0) + d * 0.15
		lp.tri(Vector3(0, 0.35, 0) - s * 0.035, tip, Vector3(0, 0.35, 0) + s * 0.035, g)
		lp.tri(Vector3(0, 0.35, 0) + s * 0.035, tip, Vector3(0, 0.35, 0) - s * 0.035, g)
	lp.cyl(Vector3(0, 0.33, 0), 0.022, 0.016, 0.07, 5, Color("3c8a31"))


static func soup(lp: LP) -> void:
	lp.pot(Vector3.ZERO, 0.14, 0.26, 0.2, 0.03, 10, Color("2fa79b"), Color("e8f6f2"))
	lp.cyl(Vector3(0, 0.12, 0), 0.215, 0.225, 0.035, 10, Color("ff9a2e"))
	for q: Array in [[0.07, 0.05], [-0.09, 0.03], [0.0, -0.1], [-0.03, 0.11]]:
		lp.cyl(Vector3(q[0], 0.15, q[1]), 0.036, 0.036, 0.018, 6, Color("ffd07a"))
	lp.ball(Vector3(0.05, 0.16, -0.03), Vector3(0.03, 0.015, 0.03), Color("5fc04c"), 0)
	lp.ball(Vector3(-0.05, 0.16, -0.05), Vector3(0.025, 0.015, 0.025), Color("5fc04c"), 0)
	lp.bar(Vector3(0.12, 0.15, 0.02), Vector3(0.3, 0.33, 0.1), 0.016, 4, Color("d6dee6"))


static func pizza(lp: LP) -> void:
	lp.cyl(Vector3.ZERO, 0.29, 0.31, 0.045, 12, Color("d9963f"))
	lp.at(Vector3(0, 0.05, 0))
	lp.torus(Vector3.ZERO, 0.28, 0.038, 12, 5, Color("e2a14b"))
	lp.end()
	lp.cyl(Vector3(0, 0.04, 0), 0.255, 0.255, 0.02, 12, Color("e4502e"))
	lp.cyl(Vector3(0, 0.055, 0), 0.215, 0.205, 0.014, 9, Color("ffd65c"))
	for k in 5:
		var a := TAU * k / 5.0 + 0.3
		lp.cyl(Vector3(cos(a) * 0.14, 0.066, sin(a) * 0.14), 0.05, 0.05, 0.016, 7, Color("d23a28"))
	lp.cyl(Vector3(0, 0.066, 0), 0.045, 0.045, 0.016, 7, Color("d23a28"))
	for k in 3:
		var a := TAU * k / 3.0
		lp.at(Vector3(cos(a) * 0.09, 0.08, sin(a) * 0.09), Vector3(0, k * 70, 0))
		lp.cbox(Vector3.ZERO, Vector3(0.09, 0.012, 0.04), Color("4fae3f"), 0.005)
		lp.end()


static func feast(lp: LP) -> void:
	var w := Color("fff1d6")
	var r := Color("e0405a")
	lp.box(Vector3.ZERO, Vector3(0.5, 0.3, 0.42), w, 0.03)
	lp.box(Vector3(0, 0.28, 0), Vector3(0.54, 0.07, 0.46), Color("ffe3b0"), 0.02)
	lp.box(Vector3(0, -0.002, 0), Vector3(0.1, 0.358, 0.468), r)
	lp.box(Vector3(0, -0.002, 0), Vector3(0.548, 0.357, 0.1), r)
	lp.at(Vector3(0.075, 0.4, 0), Vector3(0, 0, 24))
	lp.cbox(Vector3.ZERO, Vector3(0.16, 0.06, 0.09), Color("f0586f"), 0.02)
	lp.end()
	lp.at(Vector3(-0.075, 0.4, 0), Vector3(0, 0, -24))
	lp.cbox(Vector3.ZERO, Vector3(0.16, 0.06, 0.09), Color("f0586f"), 0.02)
	lp.end()
	lp.cbox(Vector3(0, 0.385, 0), Vector3(0.06, 0.06, 0.08), Color("b92c45"), 0.015)
	lp.prism(Vector3(-0.15, 0.15, 0.215), LP.heart_poly(0.06), 0.016, r)
