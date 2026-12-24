class_name FloraMeshes
extends RefCounted
## Procedural plants and natural props. COLOR.a is wind sway weight (assigned from vertex height).

const NAMES := ["oak_a", "oak_b", "oak_c", "birch_a", "birch_b", "pine_a", "pine_b", "pine_c", "snowpine", "maple_o", "maple_r", "maple_y",
	"cherry_a", "cherry_b", "palm_a", "palm_b", "willow", "apple", "apple_fruit", "bush_a", "bush_b", "bush_flower", "berry", "berry_fruit", "fern", "reeds", "lily",
	"mush_red", "mush_brown", "rock_a", "rock_b", "rock_c", "rock_moss", "rock_snow", "pebbles", "log", "stump", "daisy", "tulip", "poppy", "lavender", "sunflower",
	"shell", "starfish", "driftwood", "pumpkin", "tallgrass"]

static var _cache := {}


static func names() -> Array:
	return NAMES


static func get_mesh(id: String) -> ArrayMesh:
	if not _cache.has(id):
		var lp := LP.new()
		var y := [0.0, 1.0, 0.0]  # sway start height, full-sway height, strength
		match id:
			"oak_a": y = oak(lp, 1, Color("6fb53f"), Color("3f7f35"), Color("7b5236"), 1.0)
			"oak_b": y = oak(lp, 2, Color("7cc04a"), Color("4a8c38"), Color("80573a"), 1.18)
			"oak_c": y = oak(lp, 3, Color("5fa53c"), Color("357232"), Color("6d4a32"), 0.85)
			"apple": y = oak(lp, 9, Color("7dbb45"), Color("4b8a39"), Color("7a5138"), 0.78)
			"apple_fruit": y = apple_fruit(lp)
			"maple_o": y = oak(lp, 4, Color("f39a35"), Color("c9622a"), Color("6a4433"), 1.05)
			"maple_r": y = oak(lp, 5, Color("e65f3c"), Color("a93a34"), Color("5f3d30"), 0.95)
			"maple_y": y = oak(lp, 6, Color("f7c843"), Color("d08f2f"), Color("6a4a35"), 1.0)
			"cherry_a": y = cherry(lp, 7)
			"cherry_b": y = cherry(lp, 8)
			"birch_a": y = birch(lp, 1, Color("a5cf4e"), Color("6ea23d"))
			"birch_b": y = birch(lp, 2, Color("c6d856"), Color("8bb044"))
			"pine_a": y = pine(lp, 1, 5.6, Color("3f8a52"), Color("245c41"))
			"pine_b": y = pine(lp, 2, 7.4, Color("37804d"), Color("1f553c"))
			"pine_c": y = pine(lp, 3, 4.0, Color("4a9658"), Color("2b6846"))
			"snowpine": y = pine(lp, 4, 5.4, Color("e9f3f8"), Color("3b7a63"))
			"palm_a": y = palm(lp, 1, 5.4)
			"palm_b": y = palm(lp, 2, 4.2)
			"willow": y = willow(lp)
			"bush_a": y = bush(lp, 1, Color("6cb544"), Color("3c7c36"))
			"bush_b": y = bush(lp, 2, Color("83bf4f"), Color("4d8b3b"))
			"bush_flower": y = bush(lp, 3, Color("73b84a"), Color("41813a"), Color("ff9ec4"))
			"berry": y = bush(lp, 4, Color("5aa648"), Color("356f38"))
			"berry_fruit": y = berry_fruit(lp)
			"fern": y = fern(lp)
			"reeds": y = reeds(lp)
			"lily": y = lily(lp)
			"mush_red": y = mushrooms(lp, Color("e5452f"), Color("fff3df"))
			"mush_brown": y = mushrooms(lp, Color("c98b52"), Color("f0dcb8"))
			"rock_a": y = rock(lp, 1, Color("a9a59b"), Color("7d7a76"))
			"rock_b": y = rock(lp, 2, Color("b3ada0"), Color("85807a"))
			"rock_c": y = rock(lp, 3, Color("9d9a94"), Color("716f70"))
			"rock_moss": y = rock(lp, 4, Color("7fae52"), Color("827e77"))
			"rock_snow": y = rock(lp, 5, Color("f2f7fb"), Color("80828a"))
			"pebbles": y = pebbles(lp)
			"log": y = log_(lp)
			"stump": y = stump(lp)
			"daisy": y = flower(lp, Color("ffffff"), Color("ffcf3a"), 0.34)
			"poppy": y = flower(lp, Color("f2492f"), Color("3a2b2b"), 0.42)
			"tulip": y = tulip(lp)
			"lavender": y = lavender(lp)
			"sunflower": y = sunflower(lp)
			"shell": y = shell(lp)
			"starfish": y = starfish(lp)
			"driftwood": y = driftwood(lp)
			"pumpkin": y = pumpkin(lp)
			"tallgrass": y = tallgrass(lp)
		_sway(lp, y[0], y[1], y[2])
		_cache[id] = lp.build(Mats.flora())
	return _cache[id]


static func _sway(lp: LP, y0: float, y1: float, k: float) -> void:
	for i in lp.v.size():
		var col := lp.c[i]
		col.a = clampf((lp.v[i].y - y0) / maxf(y1 - y0, 0.01), 0.0, 1.0) * k
		lp.c[i] = col


static func _rng(s: int) -> RandomNumberGenerator:
	var r := RandomNumberGenerator.new()
	r.seed = s * 9176 + 5
	return r


static func oak(lp: LP, s: int, top: Color, low: Color, bark: Color, k: float) -> Array:
	var r := _rng(s)
	var h := 2.3 * k
	var bend := Vector3(r.randf_range(-0.3, 0.3), 0, r.randf_range(-0.3, 0.3))
	lp.cyl(Vector3.ZERO, 0.46 * k, 0.27 * k, 0.45, 7, LP.shade(bark, 0.9))
	lp.tube([Vector3(0, 0.3, 0), Vector3(0, h * 0.55, 0) + bend * 0.5, Vector3(0, h + 0.6, 0) + bend], 0.28 * k, 7, bark, 0.17 * k)
	for i in 3:
		var a := TAU * i / 3.0 + r.randf() * 1.2
		var o := Vector3(cos(a), 0.95, sin(a))
		lp.bar(Vector3(0, h * 0.72, 0) + bend * 0.7, Vector3(0, h * 0.72, 0) + bend * 0.7 + o * 1.15 * k, 0.12 * k, 5, bark, 0.06 * k)
	lp.ball(Vector3(0, h + 1.5 * k, 0) + bend, Vector3(1.65, 1.35, 1.65) * k, top, 1, low, 0.07, s)
	var m := 4 + s % 2
	for i in m:
		var a := TAU * i / m + r.randf() * 0.7
		var q := r.randf_range(0.85, 1.2) * k
		var pos := Vector3(cos(a) * 1.25 * k, h + r.randf_range(0.7, 1.25) * k, sin(a) * 1.25 * k) + bend
		lp.ball(pos, Vector3(q, q * 0.86, q), LP.shade(top, r.randf_range(0.92, 1.06)), 1, low, 0.09, s * 10 + i)
	return [0.6, h + 2.5 * k, 1.0]


static func apple_fruit(lp: LP) -> Array:
	# sits on the five canopy blobs of the "apple" tree (oak seed 9, scale 0.78)
	var r := _rng(9)
	var k := 0.78
	var h := 2.3 * k
	var bend := Vector3(r.randf_range(-0.3, 0.3), 0, r.randf_range(-0.3, 0.3))
	for i in 3: r.randf()
	var m := 5
	var f := _rng(77)
	for i in m:
		var a := TAU * i / m + r.randf() * 0.7
		var q := r.randf_range(0.85, 1.2) * k
		var pos := Vector3(cos(a) * 1.25 * k, h + r.randf_range(0.7, 1.25) * k, sin(a) * 1.25 * k) + bend
		r.randf_range(0.92, 1.06)
		for j in 4:
			var b := a + f.randf_range(-1.0, 1.0)
			var e := f.randf_range(-0.7, 0.35)
			var d := Vector3(cos(b) * cos(e), sin(e), sin(b) * cos(e))
			lp.ball(pos + d * Vector3(q, q * 0.86, q) * 0.99, Vector3.ONE * 0.14, Color("f2453a"), 0, Color("bd2727"))
	return [0.6, h + 2.5 * k, 1.0]


static func cherry(lp: LP, s: int) -> Array:
	var r := _rng(s)
	var bark := Color("5b3a3a")
	lp.cyl(Vector3.ZERO, 0.42, 0.25, 0.4, 7, bark)
	var top := Vector3(r.randf_range(-0.5, 0.5), 2.2, r.randf_range(-0.5, 0.5))
	lp.tube([Vector3(0, 0.25, 0), Vector3(-top.x * 0.6, 1.1, top.z * 0.4), top], 0.25, 6, bark, 0.15)
	var pinks := [Color("ffb7d2"), Color("ff9dc3"), Color("ffc9dc"), Color("f98db6")]
	for i in 6:
		var a := TAU * i / 6.0 + r.randf() * 0.5
		var rad := r.randf_range(1.1, 1.75)
		var pos := top + Vector3(cos(a) * rad, r.randf_range(0.5, 1.3), sin(a) * rad)
		lp.bar(top, pos, 0.1, 4, bark, 0.05)
		var q := r.randf_range(0.75, 1.1)
		lp.ball(pos, Vector3(q * 1.15, q * 0.75, q * 1.15), pinks[i % 4], 1, Color("d9709f"), 0.09, s * 20 + i)
	lp.ball(top + Vector3(0, 1.35, 0), Vector3(1.35, 0.95, 1.35), pinks[2], 1, Color("e07ba8"), 0.08, s * 31)
	return [0.6, 4.4, 1.0]


static func birch(lp: LP, s: int, top: Color, low: Color) -> Array:
	var r := _rng(s + 40)
	var w := Color("f1ede2")
	var h := 4.6
	var b := Vector3(r.randf_range(-0.25, 0.25), 0, r.randf_range(-0.25, 0.25))
	lp.tube([Vector3.ZERO, Vector3(0, h * 0.5, 0) + b, Vector3(0, h, 0) + b * 1.6], 0.17, 6, w, 0.08)
	for i in 7:
		var y := 0.35 + i * 0.42
		var a := r.randf() * TAU
		var o := b * clampf(y / (h * 0.5), 0, 1)
		lp.at(Vector3(0, y, 0) + o + Vector3(cos(a), 0, sin(a)) * lerpf(0.16, 0.115, y / h), Vector3(0, -rad_to_deg(a), 0))
		lp.cbox(Vector3.ZERO, Vector3(0.03, 0.07, 0.16), Color("4b4744"))
		lp.end()
	for i in 4:
		var y2 := h * 0.62 + i * 0.75
		var q: float = [0.95, 1.12, 0.92, 0.6][i]
		lp.ball(Vector3(r.randf_range(-0.3, 0.3), y2, r.randf_range(-0.3, 0.3)) + b * 1.3, Vector3(q, q * 0.85, q), LP.shade(top, 0.95 + 0.04 * i), 1, low, 0.08, s * 50 + i)
	return [0.5, 5.6, 1.15]


static func pine(lp: LP, s: int, h: float, top: Color, low: Color) -> Array:
	var r := _rng(s + 70)
	lp.cyl(Vector3.ZERO, 0.24, 0.14, h * 0.4, 6, Color("6d4a35"))
	var tiers := 4 if h > 5 else 3
	var n := 7
	for i in tiers:
		var f := float(i) / tiers
		var y0 := h * (0.2 + 0.62 * f)
		var th := h * 0.36 * (1.0 - f * 0.25)
		var rad := h * 0.27 * (1.0 - f * 0.72)
		var spin := r.randf() * TAU
		var snowy := s == 4
		var ctop := top.lerp(Color.WHITE, 0.06 * i)
		for k in n * 2:
			var a0 := spin + TAU * k / (n * 2)
			var a1 := spin + TAU * (k + 1) / (n * 2)
			var r0 := rad * (1.0 if k % 2 == 0 else 0.8)
			var r1 := rad * (0.8 if k % 2 == 0 else 1.0)
			var p0 := Vector3(cos(a0) * r0, y0 - (0.12 if k % 2 == 0 else 0.0) * rad, -sin(a0) * r0)
			var p1 := Vector3(cos(a1) * r1, y0 - (0.0 if k % 2 == 0 else 0.12) * rad, -sin(a1) * r1)
			var tip := Vector3(0, y0 + th, 0)
			var edge := low.lerp(top, 0.25 + 0.12 * i)
			lp.tri3(p0, p1, tip, ctop if snowy else edge, ctop if snowy else edge, ctop)
			lp.tri(p1, p0, Vector3(0, y0 + th * 0.12, 0), LP.shade(low, 0.8))
	return [0.6, h, 0.75]


static func palm(lp: LP, s: int, h: float) -> Array:
	var r := _rng(s + 100)
	var a := r.randf() * TAU
	var lean := Vector3(cos(a), 0, sin(a)) * 1.2
	var pts := []
	for i in 7:
		var f := i / 6.0
		pts.append(Vector3(0, h * f, 0) + lean * f * f)
	for i in 6:
		lp.tube([pts[i], pts[i + 1]], 0.2 - 0.015 * i, 6, Color("a98256") if i % 2 == 0 else Color("967048"), 0.155 - 0.012 * i)
	var top: Vector3 = pts[6]
	for k in 8:
		var b := TAU * k / 8.0 + r.randf() * 0.35
		var d := Vector3(cos(b), 0, sin(b))
		var sd := Vector3(-d.z, 0, d.x)
		var col := Color("5fb04a") if k % 2 == 0 else Color("4c9a43")
		var droop := r.randf_range(0.9, 1.35)
		var prev := top
		for i in 5:
			var f0 := i / 5.0
			var f1 := (i + 1) / 5.0
			var p1 := top + d * 2.35 * f1 + Vector3(0, 0.75 * sin(f1 * 2.2) - droop * 1.35 * f1 * f1, 0)
			var w0 := 0.36 * sin(PI * clampf(f0 * 0.85 + 0.12, 0, 1))
			var w1 := 0.36 * sin(PI * clampf(f1 * 0.85 + 0.12, 0, 1)) if i < 4 else 0.02
			var dn := Vector3(0, -0.13, 0)
			lp.quad(prev + sd * w0 + dn, p1 + sd * w1 + dn, p1, prev, col)
			lp.quad(prev, p1, p1 - sd * w1 + dn, prev - sd * w0 + dn, LP.shade(col, 0.9))
			prev = p1
	for k in 3:
		var b := TAU * k / 3.0
		lp.ball(top + Vector3(cos(b) * 0.2, -0.16, sin(b) * 0.2), Vector3.ONE * 0.16, Color("7a4e2c"), 0)
	return [1.0, h + 1.0, 1.0]


static func willow(lp: LP) -> Array:
	var bark := Color("7a5f45")
	lp.cyl(Vector3.ZERO, 0.6, 0.34, 0.5, 7, bark)
	lp.tube([Vector3(0, 0.3, 0), Vector3(0.2, 1.6, 0), Vector3(0, 3.1, 0.1)], 0.34, 7, bark, 0.2)
	lp.ball(Vector3(0, 3.9, 0), Vector3(2.2, 1.25, 2.2), Color("a9cc5b"), 1, Color("73a045"), 0.07, 3)
	var r := _rng(33)
	for i in 30:
		var a := TAU * i / 30.0 + r.randf() * 0.15
		var rad := r.randf_range(1.6, 2.3)
		var d := Vector3(cos(a), 0, sin(a))
		var sd := Vector3(-d.z, 0, d.x) * 0.17
		var y := 3.9 - (rad - 1.6) * 0.7
		var ln := r.randf_range(1.5, 2.6)
		var col := Color("9dc655").lerp(Color("7fae4a"), r.randf())
		lp.quad(d * rad + Vector3(0, y - ln, 0) - sd * 0.4, d * rad + Vector3(0, y - ln, 0) + sd * 0.4, d * rad * 0.94 + Vector3(0, y, 0) + sd, d * rad * 0.94 + Vector3(0, y, 0) - sd, col)
	return [0.8, 2.6, 0.9]


static func bush(lp: LP, s: int, top: Color, low: Color, dots := Color(0, 0, 0, 0), dot_r := 0.06, only_dots := false) -> Array:
	var r := _rng(s + 200)
	var f := _rng(s + 900)
	for i in 4:
		var a := TAU * i / 4.0 + r.randf()
		var q := r.randf_range(0.38, 0.6)
		var o := 0.42 if i > 0 else 0.0
		var tone := r.randf_range(0.93, 1.07)
		if not only_dots:
			lp.ball(Vector3(cos(a) * o, q * 0.72, sin(a) * o), Vector3(q, q * 0.86, q), LP.shade(top, tone), 1, low, 0.1, s * 60 + i)
		if dots.a > 0.0:
			for k in 6:
				var b := f.randf() * TAU
				var e := f.randf_range(0.05, 1.2)
				var d := Vector3(cos(b) * cos(e), sin(e), sin(b) * cos(e))
				lp.ball(Vector3(cos(a) * o, q * 0.72, sin(a) * o) + d * Vector3(q, q * 0.86, q) * 0.98, Vector3.ONE * dot_r, dots, 0, LP.shade(dots, 0.8))
	return [0.1, 1.1, 0.45]


static func berry_fruit(lp: LP) -> Array:
	return bush(lp, 4, Color.WHITE, Color.WHITE, Color("e0314f"), 0.075, true)


static func fern(lp: LP) -> Array:
	for k in 8:
		var a := TAU * k / 8.0 + 0.2 * (k % 2)
		var d := Vector3(cos(a), 0, sin(a))
		var sd := Vector3(-d.z, 0, d.x)
		var ln := 0.85 if k % 2 == 0 else 0.62
		var col := Color("5fae45") if k % 2 == 0 else Color("76bf52")
		var prev := Vector3(0, 0.05, 0)
		for i in 4:
			var f0 := i / 4.0
			var f1 := (i + 1) / 4.0
			var p1 := d * ln * f1 + Vector3(0, 0.62 * sin(f1 * 2.35) * ln, 0)
			var w0 := 0.13 * (1.0 - f0) + 0.02
			var w1 := 0.13 * (1.0 - f1)
			lp.quad(prev + sd * w0, p1 + sd * w1, p1 - sd * w1, prev - sd * w0, LP.shade(col, 0.85 + 0.22 * f1))
			prev = p1
	return [0.05, 0.6, 0.55]


static func reeds(lp: LP) -> Array:
	var r := _rng(300)
	for k in 9:
		var a := r.randf() * TAU
		var b := Vector3(cos(a), 0, sin(a)) * r.randf_range(0.03, 0.35)
		var h := r.randf_range(0.9, 1.7)
		var lean := Vector3(cos(a), 0, sin(a)) * r.randf_range(0.05, 0.3)
		var sd := Vector3(-sin(a), 0, cos(a)) * 0.035
		var col := Color("8db54a").lerp(Color("5f9a45"), r.randf())
		lp.tri(b - sd, b + sd, b + lean + Vector3(0, h, 0), col)
		if k % 3 == 0:
			var t2 := b + lean * 0.7 + Vector3(0, h + 0.25, 0)
			lp.bar(b, t2, 0.014, 4, Color("86a94a"))
			lp.cyl(t2 - Vector3(0, 0.12, 0), 0.05, 0.045, 0.32, 6, Color("8a5430"), 0.015)
			lp.bar(t2 + Vector3(0, 0.18, 0), t2 + Vector3(0, 0.32, 0), 0.01, 3, Color("caa860"))
	return [0.0, 1.6, 0.9]


static func lily(lp: LP) -> Array:
	for q: Array in [[0.0, 0.0, 0.42, 0.2], [0.55, 0.3, 0.3, 2.0], [-0.35, 0.5, 0.26, 4.0]]:
		var n := 10
		for k in n - 1:
			var a0: float = q[3] + TAU * k / n
			var a1: float = q[3] + TAU * (k + 1) / n
			lp.tri(Vector3(q[0], 0.03, q[1]), Vector3(q[0] + cos(a0) * q[2], 0.045, q[1] - sin(a0) * q[2]), Vector3(q[0] + cos(a1) * q[2], 0.045, q[1] - sin(a1) * q[2]), Color("63b355") if k % 2 == 0 else Color("56a34c"))
	for ring in 2:
		for k in 7:
			var a := TAU * k / 7.0 + ring * 0.4
			var d := Vector3(cos(a), 0, sin(a))
			var sd := Vector3(-d.z, 0, d.x) * 0.05
			var o := Vector3(0.05, 0.05, 0.02)
			lp.quad(o, o + d * 0.1 + sd + Vector3(0, 0.05 + 0.05 * ring, 0), o + d * (0.2 - 0.06 * ring) + Vector3(0, 0.1 + 0.08 * ring, 0), o + d * 0.1 - sd + Vector3(0, 0.05 + 0.05 * ring, 0), Color("ffc4de") if ring == 0 else Color("ffe3ef"))
	lp.ball(Vector3(0.05, 0.11, 0.02), Vector3.ONE * 0.04, Color("ffd24a"), 0)
	return [0.0, 1.0, 0.0]


static func mushrooms(lp: LP, cap: Color, stem: Color) -> Array:
	var r := _rng(320)
	for q: Array in [[0.0, 0.0, 1.0], [0.24, 0.12, 0.65], [-0.16, 0.2, 0.5]]:
		var k: float = q[2]
		var b := Vector3(q[0], 0, q[1])
		lp.cyl(b, 0.055 * k, 0.045 * k, 0.24 * k, 6, stem)
		lp.lathe(b + Vector3(0, 0.2 * k, 0), [Vector2(0.03 * k, 0.02 * k), Vector2(0.19 * k, 0), Vector2(0.16 * k, 0.08 * k), Vector2(0.08 * k, 0.14 * k), Vector2(0, 0.155 * k)], 8, [LP.shade(stem, 0.9), cap, cap, LP.shade(cap, 1.08)])
		for i in 5:
			var a := TAU * i / 5.0 + r.randf()
			lp.ball(b + Vector3(cos(a) * 0.11 * k, 0.31 * k, sin(a) * 0.11 * k), Vector3(0.026, 0.014, 0.026) * k, Color("fffaf0"), 0)
	return [0.0, 1.0, 0.0]


static func rock(lp: LP, s: int, top: Color, low: Color) -> Array:
	var shape: Vector3 = [Vector3(0.9, 0.62, 0.75), Vector3(0.7, 0.85, 0.65), Vector3(1.5, 1.15, 1.25), Vector3(1.05, 0.7, 0.95), Vector3(1.1, 0.8, 1.0)][s - 1]
	var tmp := LP.new()
	tmp.ball(Vector3(0, shape.y * 0.45, 0), shape, top, 1, low, 0.17, s + 3)
	# crisp two-tone: upward faces take the top colour
	for i in range(0, tmp.v.size(), 3):
		var ny := tmp.n[i].y
		var col := top if ny > 0.55 else low.lerp(top, clampf(ny * 0.5 + 0.35, 0, 1) * 0.6)
		col = LP.shade(col, 0.95 + 0.1 * fmod(float(i) * 0.37, 1.0))
		tmp.c[i] = col; tmp.c[i + 1] = col; tmp.c[i + 2] = col
	lp.add(tmp)
	return [0.0, 1.0, 0.0]


static func pebbles(lp: LP) -> Array:
	var r := _rng(350)
	for i in 6:
		var q := r.randf_range(0.06, 0.15)
		lp.ball(Vector3(r.randf_range(-0.5, 0.5), q * 0.4, r.randf_range(-0.5, 0.5)), Vector3(q, q * 0.6, q), Color("bdb7aa").lerp(Color("8f8b86"), r.randf()), 0, Color("77747a"), 0.1, i)
	return [0.0, 1.0, 0.0]


static func log_(lp: LP) -> Array:
	lp.at(Vector3(-1.3, 0.3, 0), Vector3(0, 0, -90))
	lp.cyl(Vector3.ZERO, 0.33, 0.29, 2.6, 8, Color("77543a"), 0.0, Color("dcb880"))
	lp.cyl(Vector3(0, 2.6, 0), 0.19, 0.19, 0.012, 8, Color("c79c62"))
	lp.cyl(Vector3(0, 2.61, 0), 0.09, 0.09, 0.012, 8, Color("e6c790"))
	lp.end()
	lp.bar(Vector3(0.4, 0.4, 0), Vector3(0.65, 0.95, 0.2), 0.09, 5, Color("6d4c34"), 0.05)
	lp.ball(Vector3(-0.4, 0.56, 0), Vector3(0.65, 0.12, 0.3), Color("7db54e"), 1, Color("5c9440"), 0.1, 5)
	lp.at(Vector3(0.05, 0.6, 0.05), Vector3.ZERO, Vector3.ONE * 0.6)
	mushrooms(lp, Color("e08a45"), Color("f4e4c6"))
	lp.end()
	return [0.0, 1.0, 0.0]


static func stump(lp: LP) -> Array:
	lp.cyl(Vector3.ZERO, 0.52, 0.36, 0.2, 8, Color("6d4c34"))
	lp.cyl(Vector3(0, 0.2, 0), 0.36, 0.33, 0.34, 8, Color("7a563b"), 0.0, Color("dcb880"))
	lp.cyl(Vector3(0, 0.54, 0), 0.2, 0.2, 0.01, 8, Color("c79c62"))
	return [0.0, 1.0, 0.0]


static func flower(lp: LP, petal: Color, eye: Color, h: float) -> Array:
	for q: Array in [[0.0, 0.0, 1.0], [0.16, 0.1, 0.78], [-0.12, 0.13, 0.86]]:
		var k: float = q[2]
		var top := Vector3(q[0] * 1.2, h * k, q[1] * 1.2)
		lp.bar(Vector3(q[0], 0, q[1]), top, 0.009, 3, Color("5aa845"))
		for i in 6:
			var a := TAU * i / 6.0
			var d := Vector3(cos(a), 0.32, sin(a))
			var sd := Vector3(-sin(a), 0, cos(a)) * 0.042
			lp.quad(top, top + d * 0.045 + sd * 0.8, top + d * 0.095 + sd * 0.55, top + d * 0.095 - sd * 0.55, petal)
			lp.tri(top, top + d * 0.095 - sd * 0.55, top + d * 0.045 - sd * 0.8, petal)
		lp.ball(top + Vector3(0, 0.012, 0), Vector3(0.026, 0.02, 0.026), eye, 0)
	return [0.0, h, 0.4]


static func tulip(lp: LP) -> Array:
	var cols := [Color("ff6f61"), Color("ffb03b"), Color("e85d9c")]
	var i := 0
	for q: Array in [[0.0, 0.0, 0.42], [0.17, 0.06, 0.34], [-0.1, 0.15, 0.37]]:
		var top := Vector3(q[0] * 1.15, q[2], q[1] * 1.15)
		lp.bar(Vector3(q[0], 0, q[1]), top, 0.011, 3, Color("5aa845"))
		lp.lathe(top, [Vector2(0.01, -0.01), Vector2(0.05, 0.03), Vector2(0.052, 0.08), Vector2(0.03, 0.125)], 6, [cols[i], cols[i], LP.shade(cols[i], 1.15)])
		var d := Vector3(cos(i * 2.0), 0, sin(i * 2.0))
		lp.quad(Vector3(q[0], 0, q[1]), Vector3(q[0], 0.13, q[1]) + d * 0.05 + Vector3(-d.z, 0, d.x) * 0.02, Vector3(q[0], 0.24, q[1]) + d * 0.12, Vector3(q[0], 0.13, q[1]) + d * 0.05 - Vector3(-d.z, 0, d.x) * 0.02, Color("6cb84f"))
		i += 1
	return [0.0, 0.42, 0.35]


static func lavender(lp: LP) -> Array:
	var r := _rng(400)
	for k in 7:
		var a := TAU * k / 7.0
		var b := Vector3(cos(a), 0, sin(a)) * 0.05
		var top := b * 3.4 + Vector3(0, r.randf_range(0.34, 0.5), 0)
		lp.bar(b, top, 0.008, 3, Color("7da35c"))
		lp.cyl(top - Vector3(0, 0.02, 0), 0.03, 0.008, 0.17, 5, Color("9a78dc").lerp(Color("7f5fc7"), r.randf()))
	return [0.0, 0.5, 0.4]


static func sunflower(lp: LP) -> Array:
	var top := Vector3(0.06, 1.45, 0.1)
	lp.tube([Vector3.ZERO, Vector3(0.02, 0.8, 0), top], 0.028, 5, Color("5b9f42"))
	for k in 3:
		var a := TAU * k / 3.0
		var d := Vector3(cos(a), 0.35, sin(a))
		var sd := Vector3(-sin(a), 0, cos(a)) * 0.09
		var b := Vector3(0.01, 0.4 + 0.22 * k, 0)
		lp.quad(b, b + d * 0.18 + sd, b + d * 0.36, b + d * 0.18 - sd, Color("66b04a"))
	lp.at(top, Vector3(62, 25, 0))
	for i in 12:
		var a := TAU * i / 12.0
		var d := Vector3(cos(a), 0.08, sin(a))
		var sd := Vector3(-sin(a), 0, cos(a)) * 0.055
		lp.quad(d * 0.1, d * 0.2 + sd, d * 0.31, d * 0.2 - sd, Color("ffc928") if i % 2 == 0 else Color("ffb515"))
	lp.cyl(Vector3(0, -0.01, 0), 0.13, 0.11, 0.05, 9, Color("6b4326"), 0.015, Color("855530"))
	lp.end()
	return [0.0, 1.5, 0.35]


static func shell(lp: LP) -> Array:
	for k in 6:
		var a0 := PI * k / 6.0
		var a1 := PI * (k + 1) / 6.0
		lp.tri(Vector3(0, 0.02, 0.1), Vector3(cos(a0) * 0.16, 0.05, 0.1 - sin(a0) * 0.2), Vector3(cos(a1) * 0.16, 0.05, 0.1 - sin(a1) * 0.2), Color("ffd6c9") if k % 2 == 0 else Color("f7b3a4"))
	return [0.0, 1.0, 0.0]


static func starfish(lp: LP) -> Array:
	var c0 := Vector3(0, 0.07, 0)
	for k in 5:
		var a := TAU * k / 5.0
		var b := TAU * (k + 0.5) / 5.0
		var e := TAU * (k - 0.5) / 5.0
		var tip := Vector3(cos(a) * 0.24, 0.015, -sin(a) * 0.24)
		lp.tri(c0, tip, Vector3(cos(b) * 0.085, 0.015, -sin(b) * 0.085), Color("ff8a54"))
		lp.tri(c0, Vector3(cos(e) * 0.085, 0.015, -sin(e) * 0.085), tip, Color("ff9f6b"))
	return [0.0, 1.0, 0.0]


static func driftwood(lp: LP) -> Array:
	lp.tube([Vector3(-1.0, 0.1, 0), Vector3(-0.3, 0.2, 0.12), Vector3(0.5, 0.16, -0.05), Vector3(1.1, 0.34, 0.1)], 0.13, 6, Color("c9b79c"), 0.05)
	lp.bar(Vector3(0.1, 0.18, 0), Vector3(0.45, 0.55, 0.3), 0.06, 5, Color("b9a68b"), 0.025)
	return [0.0, 1.0, 0.0]


static func pumpkin(lp: LP) -> Array:
	for k in 8:
		var a := TAU * k / 8.0
		lp.ball(Vector3(cos(a) * 0.17, 0.2, sin(a) * 0.17), Vector3(0.15, 0.2, 0.15), Color("f58b26") if k % 2 == 0 else Color("ea7a18"), 1, Color("b85710"), 0.0, k)
	lp.tube([Vector3(0, 0.34, 0), Vector3(0.02, 0.45, 0), Vector3(0.08, 0.5, 0.02)], 0.04, 5, Color("6c8a3c"), 0.025)
	return [0.0, 1.0, 0.0]


static func tallgrass(lp: LP) -> Array:
	var r := _rng(420)
	for k in 14:
		var a := r.randf() * TAU
		var b := Vector3(cos(a), 0, sin(a)) * r.randf_range(0.0, 0.22)
		var h := r.randf_range(0.5, 1.0)
		var lean := Vector3(cos(a), 0, sin(a)) * r.randf_range(0.1, 0.4)
		var sd := Vector3(-sin(a), 0, cos(a)) * 0.035
		var col := Color("a8c657").lerp(Color("7fb04a"), r.randf())
		lp.tri(b - sd, b + sd, b + lean + Vector3(0, h, 0), col)
	return [0.0, 1.0, 0.7]
