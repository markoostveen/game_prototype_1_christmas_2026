class_name StationKit
extends RefCounted
## Shared look: bases, port mouths, upgrade add-ons and the helper bot.

const IN_COL := Color("2f9bd8")
const OUT_COL := Color("f58a1f")
const STEEL := Color("7d8896")
const DARK := Color("3b4452")
const CREAM := Color("f6ead2")


static func base(lp: LP, half: Vector2) -> void:
	lp.box(Vector3.ZERO, Vector3(half.x * 2 - 0.3, 0.12, half.y * 2 - 0.3), Color("8e98a5"), 0.03, Color("a2acb8"))
	lp.accent = 1.0
	for s: float in [-1.0, 1.0]:
		lp.box(Vector3(0, 0.02, s * (half.y - 0.2)), Vector3(half.x * 2 - 0.36, 0.14, 0.16), Color("f3c94b"), 0.03)
		lp.box(Vector3(s * (half.x - 0.2), 0.02, 0), Vector3(0.16, 0.14, half.y * 2 - 0.36), Color("f3c94b"), 0.03)
	lp.accent = 0.0
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			lp.cyl(Vector3(sx * (half.x - 0.42), 0.1, sz * (half.y - 0.42)), 0.09, 0.08, 0.07, 6, Color("5d6673"))


## Port housing: blue mouths swallow, orange mouths serve. Same shape everywhere so players learn it once.
static func port(lp: LP, p: Port) -> void:
	var ang := rad_to_deg(atan2(-p.dir.z, p.dir.x))
	var col := IN_COL if p.is_input else OUT_COL
	lp.at(Vector3(p.pos.x, p.pos.y - 1.0, p.pos.z), Vector3(0, ang, 0))
	for s: float in [-0.66, 0.66]:
		lp.box(Vector3(-0.38, 0, s), Vector3(0.7, 1.72, 0.18), col, 0.04)
	lp.box(Vector3(-0.38, 1.62, 0), Vector3(0.78, 0.26, 1.56), LP.shade(col, 1.08), 0.06)
	lp.box(Vector3(-0.38, 0, 0), Vector3(0.7, 0.84, 1.2), DARK, 0.02)
	lp.box(Vector3(-0.66, 0.8, 0), Vector3(0.08, 0.86, 1.2), Color("1b2029"))
	for i in 4:
		lp.box(Vector3(-0.14, 1.36 + 0.02 * (i % 2), -0.42 + 0.28 * i), Vector3(0.03, 0.28, 0.24), Color("2a303b"))
	lp.at(Vector3(-0.38, 1.885, 0), Vector3(0, 180 if p.is_input else 0, 0))
	lp.chevron(Vector3(-0.1, 0, 0), 0.6, 0.22, 0.14, Color("fff8e8"))
	lp.chevron(Vector3(0.12, 0, 0), 0.6, 0.22, 0.14, Color("fff8e8"))
	lp.end()
	lp.end()


## Compact 4-way block for splitters, mergers and sorters.
static func hub(b: Building, col: Color) -> void:
	var lp := LP.new()
	var h := b.half.x
	lp.box(Vector3.ZERO, Vector3(h * 2 - 0.5, 0.86, h * 2 - 0.5), DARK, 0.06)
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			lp.box(Vector3(sx * (h - 0.17), 0, sz * (h - 0.17)), Vector3(0.32, 1.7, 0.32), col, 0.05)
	lp.box(Vector3(0, 1.6, 0), Vector3(h * 2 - 0.02, 0.28, h * 2 - 0.02), LP.shade(col, 1.06), 0.07)
	lp.box(Vector3(0, 0.84, 0), Vector3(h * 2 - 0.62, 0.05, h * 2 - 0.62), Color("232933"))
	lp.cyl(Vector3(0, 1.86, 0), 0.5, 0.46, 0.08, 10, DARK, 0.02)
	for p in b.ports:
		var c := IN_COL if p.is_input else OUT_COL
		lp.at(Vector3(p.pos.x, 0, p.pos.z), Vector3(0, rad_to_deg(atan2(-p.dir.z, p.dir.x)), 0))
		lp.box(Vector3(-0.05, 1.56, 0), Vector3(0.1, 0.3, 1.1), c, 0.03)
		lp.box(Vector3(-0.05, 0.56, 0), Vector3(0.1, 0.3, 1.1), c, 0.03)
		lp.at(Vector3(-0.3, 1.885, 0), Vector3(0, 180 if p.is_input else 0, 0))
		lp.chevron(Vector3.ZERO, 0.4, 0.16, 0.11, Color("fff8e8"))
		lp.end()
		lp.end()
	b.add_child(lp.node())
	b.solid(Vector3.ZERO, Vector3(h * 2 - 0.1, 1.86, h * 2 - 0.1))


static func spin_arrow(col: Color) -> Node3D:
	var lp := LP.new()
	lp.at(Vector3.ZERO, Vector3(-90, 0, 0))
	lp.prism(Vector3(0, 0, 0.06), PackedVector2Array([Vector2(-0.36, -0.12), Vector2(0.02, -0.12), Vector2(0.02, -0.3), Vector2(0.42, 0), Vector2(0.02, 0.3), Vector2(0.02, 0.12), Vector2(-0.36, 0.12)]), 0.12, col)
	lp.end()
	return lp.node()


## Hazard-striped panel, facing +Z.
static func stripes(lp: LP, p: Vector3, w: float, h: float) -> void:
	var n := maxi(2, int(w / 0.36))
	for i in n:
		lp.cbox(Vector3(p.x - w * 0.5 + (i + 0.5) * w / n, p.y, p.z), Vector3(w / n, h, 0.03), Color("f3c94b") if i % 2 == 0 else DARK)


## Round dial facing +Z with coloured marks. The needle is separate.
static func dial(lp: LP, p: Vector3, r: float) -> void:
	lp.at(p, Vector3(90, 0, 0))
	lp.cyl(Vector3.ZERO, r * 1.14, r * 1.14, 0.09, 12, STEEL, 0.02)
	lp.cyl(Vector3(0, 0.085, 0), r, r, 0.02, 12, Color("fffaf0"))
	lp.end()
	for i in 9:
		var a := PI * (1.12 - 1.24 * i / 8.0)
		var c := Color("e8604a") if i > 6 or i < 1 else (Color("ffc53d") if i > 5 or i < 3 else Color("5fbf4d"))
		lp.cbox(p + Vector3(cos(a), sin(a), 0) * r * 0.78 + Vector3(0, 0, 0.115), Vector3(0.05, 0.05, 0.01) * (r / 0.3), c)


static func needle(r: float) -> MeshInstance3D:
	var lp := LP.new()
	lp.box(Vector3(0, -r * 0.15, 0), Vector3(r * 0.09, r * 0.9, 0.02), Color("d43b34"))
	lp.cbox(Vector3.ZERO, Vector3(r * 0.2, r * 0.2, 0.03), DARK, 0.01)
	return lp.node()


static func dial_angle(v: float) -> float:
	return deg_to_rad(lerpf(112.0, -112.0, clampf(v, 0.0, 1.0)))


## Upgrades you can see: exhausts for speed, golden gears for precision, a hovering bot.
static func addons(s: Station, root: Node3D) -> void:
	var back := -s.half.y + 0.62
	if s.lv.speed > 0:
		var lp := LP.new()
		for i: int in s.lv.speed:
			var x := i * 0.5
			lp.tube([Vector3(x, 0.1, 0.1), Vector3(x, 1.5, 0), Vector3(x, 1.95, -0.08), Vector3(x, 2.3, -0.42)], 0.16, 7, Color("c9d2dc"), 0.2)
			lp.cyl(Vector3(x, 0.75, 0.03), 0.22, 0.22, 0.26, 7, Color("e2504c"), 0.04)
			lp.ball(Vector3(x, 2.34, -0.46), Vector3.ONE * 0.13, LP.glow(Color("ffb13d")), 0)
		var n := lp.node(Mats.metal())
		n.position = s.get_meta("at_speed", Vector3(-s.half.x + 1.3, 0, back))
		root.add_child(n)
	if s.lv.yield > 0:
		var lp := LP.new()
		lp.cyl(Vector3.ZERO, 0.28, 0.22, 1.5, 7, STEEL)
		for i: int in s.lv.yield:
			lp.prism(Vector3(0, 1.85 + i * 0.5, 0), LP.gear_poly(8, 0.42 - i * 0.06, 0.09), 0.12, Color("ffc93c"))
		var n := lp.node(Mats.metal())
		n.position = s.get_meta("at_yield", Vector3(s.half.x - 1.3, 0, back))
		root.add_child(n)
	if s.lv.bot > 0:
		var b := bot(s.lv.bot)
		var home: Vector3 = s.gadget.position if s.gadget else Vector3(0, 0, s.half.y - 0.6)
		var at: Vector3 = s.get_meta("at_bot", home + Vector3(1.0, 1.5, 0.1))
		b.position = at
		b.set_meta("y", at.y)
		root.add_child(b)
		s._bot = b


static func bot(level: int) -> Node3D:
	var lp := LP.new()
	var body: Color = [Color("eef2f7"), Color("eef2f7"), Color("9fdcf0"), Color("ffd257")][level]
	lp.ball(Vector3.ZERO, Vector3(0.26, 0.24, 0.24), body, 1)
	lp.cbox(Vector3(0, 0.02, 0.2), Vector3(0.34, 0.17, 0.1), Color("20283a"), 0.04)
	for s: float in [-0.08, 0.08]: lp.cbox(Vector3(s, 0.03, 0.255), Vector3(0.05, 0.08, 0.02), LP.glow(Color("6ff0ff")))
	lp.cyl(Vector3(0, 0.2, 0), 0.15, 0.16, 0.12, 8, Color.WHITE)
	lp.ball(Vector3(0, 0.38, 0), Vector3(0.21, 0.13, 0.21), Color.WHITE, 1, Color("e4e8ee"), 0.05, 3)
	for s: float in [-1.0, 1.0]:
		lp.bar(Vector3(s * 0.24, -0.04, 0), Vector3(s * 0.4, -0.18, 0.14), 0.04, 5, STEEL)
		lp.ball(Vector3(s * 0.42, -0.2, 0.16), Vector3.ONE * 0.07, body, 0)
	lp.cyl(Vector3(0, -0.4, 0), 0.03, 0.13, 0.16, 6, LP.glow(Color("7fe6ff"), 0.9))
	return lp.node()
