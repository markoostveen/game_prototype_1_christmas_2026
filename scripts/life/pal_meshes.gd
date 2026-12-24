class_name PalMeshes
extends RefCounted
## The island's little neighbours, modelled in code. They look along +Z. rig() returns the parts that Pal animates.

const INK := Color("241f33")


static func rig(kind: String) -> Dictionary:
	var root := Node3D.new()
	var body := _n(root, Vector3.ZERO)
	var b := LP.new()
	var h := LP.new()
	var t := LP.new()
	var neck := Vector3(0, 0.42, 0.1)
	var tail := Vector3(0, 0.26, -0.3)
	var eye := Vector3(0.13, 0.16, 0.25)      # half spacing, height, depth on the head
	var cheek := Color("ff9d8a")
	match kind:
		"loafling": _loafling(b, h, t)
		"leeflet":
			neck = Vector3(0, 0.36, 0.02); eye = Vector3(0.14, 0.12, 0.29)
			_leeflet(b, h, t)
		"berrimp":
			neck = Vector3(0, 0.34, 0.0); eye = Vector3(0.14, 0.14, 0.31); cheek = Color("ff8fc0")
			_berrimp(b, h, t)
		"mapluff":
			neck = Vector3(0, 0.44, 0.14); eye = Vector3(0.12, 0.13, 0.2); tail = Vector3(0, 0.3, -0.24)
			_mapluff(b, h, t)
		"petalop":
			neck = Vector3(0, 0.46, 0.14); eye = Vector3(0.11, 0.13, 0.2); cheek = Color("ff7fa8")
			_petalop(b, h, t)
		"puddlit":
			neck = Vector3(0, 0.34, 0.12); eye = Vector3(0.19, 0.17, 0.24); cheek = Color("ff9ec4")
			_puddlit(b, h, t)
		"frostuff":
			neck = Vector3(0, 0.38, 0.1); eye = Vector3(0.11, 0.1, 0.27); cheek = Color("8fc7f2")
			_frostuff(b, h, t)
	body.add_child(b.node())
	var head := _n(body, neck)
	head.add_child(h.node())
	var tl := _n(body, tail)
	tl.add_child(t.node())
	var o := LP.new()
	var s := LP.new()
	for k: float in [-1.0, 1.0]:
		var e := Vector3(eye.x * k, eye.y, eye.z)
		o.ball(e, Vector3(0.05, 0.072, 0.03), INK, 1)
		o.ball(e + Vector3(0.016, 0.026, 0.024), Vector3(0.019, 0.024, 0.012), Color.WHITE, 0)
		o.ball(e + Vector3(-0.015, -0.026, 0.024), Vector3(0.01, 0.012, 0.008), Color("cfe6ff"), 0)
		# happy closed eyes: little arches
		s.tube([e + Vector3(-0.05, -0.012, 0.012), e + Vector3(-0.025, 0.026, 0.02), e + Vector3(0.025, 0.026, 0.02), e + Vector3(0.05, -0.012, 0.012)], 0.011, 4, INK)
		for q: LP in [o, s]: q.ball(e + Vector3(0.035 * k, -0.088, -0.03), Vector3(0.042, 0.027, 0.034), cheek, 0)
	for q: LP in [o, s]:
		var m := Vector3(0, eye.y - 0.075, eye.z + 0.035)
		q.tube([m + Vector3(-0.036, 0.006, 0), m + Vector3(-0.018, -0.014, 0.004), m, m + Vector3(0.018, -0.014, 0.004), m + Vector3(0.036, 0.006, 0)], 0.008, 4, INK)
	var open := o.node(null, false)
	var shut := s.node(null, false)
	shut.visible = false
	head.add_child(open)
	head.add_child(shut)
	return {"root": root, "body": body, "head": head, "tail": tl, "open": open, "shut": shut}


static func _n(p: Node3D, at: Vector3) -> Node3D:
	var n := Node3D.new()
	n.position = at
	p.add_child(n)
	return n


static func _feet(b: LP, col: Color, x: float, zf: float, zb: float, r := 0.075) -> void:
	for s: float in [-1.0, 1.0]:
		b.ball(Vector3(s * x, r * 0.8, zf), Vector3(r, r * 0.85, r * 1.2), col, 1)
		b.ball(Vector3(s * x, r * 0.8, zb), Vector3(r, r * 0.85, r * 1.2), col, 1)


## A puppy baked from bread, with a pat of butter.
static func _loafling(b: LP, h: LP, t: LP) -> void:
	var crust := Color("d08a42")
	var crumb := Color("ffe0a6")
	_feet(b, Color("a9652b"), 0.15, 0.14, -0.2)
	b.box(Vector3(0, 0.1, -0.04), Vector3(0.46, 0.26, 0.62), crumb, 0.09)
	b.dome(Vector3(0, 0.3, -0.04), Vector3(0.27, 0.2, 0.35), 3, 10, crust, Color("e0a052"))
	for k in 3: b.at(Vector3(0, 0.46 - absf(k - 1) * 0.03, -0.2 + k * 0.15), Vector3(0, 28, 0)).cbox(Vector3.ZERO, Vector3(0.26, 0.05, 0.045), crumb, 0.015).end()
	h.ball(Vector3(0, 0.12, 0.04), Vector3(0.27, 0.23, 0.23), Color("e0a052"), 2, crumb)
	h.ball(Vector3(0, 0.075, 0.21), Vector3(0.11, 0.075, 0.08), crumb, 1)
	h.ball(Vector3(0, 0.115, 0.285), Vector3(0.036, 0.026, 0.022), Color("6b3a22"), 0)
	for s: float in [-1.0, 1.0]: h.at(Vector3(s * 0.25, 0.14, 0.0), Vector3(0, 0, s * 20)).ball(Vector3(0, -0.02, 0), Vector3(0.06, 0.16, 0.1), Color("a9652b"), 1).end()
	h.at(Vector3(0.03, 0.35, 0.02), Vector3(4, 20, -6)).cbox(Vector3.ZERO, Vector3(0.17, 0.065, 0.14), Color("ffe566"), 0.02).end()
	t.tube([Vector3.ZERO, Vector3(0, 0.08, -0.09), Vector3(0, 0.19, -0.1)], 0.055, 6, crust, 0.035)


## A seedling with two big leaves on its head.
static func _leeflet(b: LP, h: LP, t: LP) -> void:
	var g := Color("a9dc6a")
	_feet(b, Color("6fae42"), 0.13, 0.08, -0.08, 0.08)
	b.ball(Vector3(0, 0.24, 0), Vector3(0.24, 0.2, 0.22), g, 2, Color("f3f7c4"))
	h.ball(Vector3(0, 0.12, 0), Vector3(0.31, 0.26, 0.28), g, 2, Color("d9f0a0"))
	h.tube([Vector3(0, 0.34, 0), Vector3(0.0, 0.46, 0)], 0.028, 5, Color("4f9a3a"))
	for s: float in [-1.0, 1.0]:
		var c := Color("5fbf4d") if s > 0 else Color("4aa843")
		h.at(Vector3(s * 0.02, 0.45, 0), Vector3(0, 0, s * -58)).ball(Vector3(0, 0.19, 0), Vector3(0.105, 0.21, 0.028), c, 1).end()
	for k in 5: h.ball(Vector3(cos(k * TAU / 5) * 0.05, 0.5 + sin(k * TAU / 5) * 0.05, 0.03), Vector3(0.036, 0.036, 0.02), Color.WHITE, 0)
	h.ball(Vector3(0, 0.5, 0.045), Vector3(0.028, 0.028, 0.02), Color("ffc93c"), 0)
	t.ball(Vector3(0, 0, 0.05), Vector3(0.05, 0.05, 0.08), Color("5fbf4d"), 0)


## Half blueberry, half mischief.
static func _berrimp(b: LP, h: LP, t: LP) -> void:
	var c := Color("6d6be0")
	_feet(b, Color("4a3f9e"), 0.13, 0.08, -0.06, 0.075)
	b.ball(Vector3(0, 0.22, 0), Vector3(0.2, 0.17, 0.18), Color("8d86ee"), 2, Color("d9d4ff"))
	for s: float in [-1.0, 1.0]: b.ball(Vector3(s * 0.21, 0.27, 0.08), Vector3(0.055, 0.05, 0.075), Color("4a3f9e"), 0)
	h.ball(Vector3(0, 0.16, 0), Vector3(0.34, 0.31, 0.31), c, 2, Color("9a8cf2"))
	for k in 5:
		var a := k * TAU / 5
		h.at(Vector3(sin(a) * 0.09, 0.45, cos(a) * 0.09), Vector3(rad_to_deg(cos(a)) * 0.8, 0, -rad_to_deg(sin(a)) * 0.8)).cone(Vector3.ZERO, 0.07, 0.15, 4, Color("7ccf62")).end()
	h.tube([Vector3(0, 0.45, 0), Vector3(0.02, 0.56, 0), Vector3(0.09, 0.62, 0)], 0.022, 5, Color("7a5230"))
	t.tube([Vector3(0, 0, 0.12), Vector3(0, 0.02, -0.06), Vector3(0, 0.14, -0.15), Vector3(0, 0.25, -0.08), Vector3(0, 0.22, 0.0)], 0.026, 5, Color("7ccf62"), 0.016)


## An ember-coloured fox whose tail is an autumn leaf.
static func _mapluff(b: LP, h: LP, t: LP) -> void:
	var o := Color("f08433")
	_feet(b, Color("5e3524"), 0.12, 0.15, -0.15, 0.068)
	b.ball(Vector3(0, 0.28, -0.02), Vector3(0.2, 0.18, 0.28), o, 2, Color("ffe7c4"))
	b.ball(Vector3(0, 0.33, 0.17), Vector3(0.15, 0.15, 0.12), Color("fff3dc"), 1, Color(0, 0, 0, 0), 0.08, 3)
	h.ball(Vector3(0, 0.12, 0), Vector3(0.25, 0.2, 0.2), o, 2, Color("fff0d8"))
	h.ball(Vector3(0, 0.065, 0.18), Vector3(0.08, 0.055, 0.09), Color("fff3dc"), 1)
	h.ball(Vector3(0, 0.095, 0.262), Vector3(0.028, 0.022, 0.02), INK, 0)
	for s: float in [-1.0, 1.0]:
		h.at(Vector3(s * 0.15, 0.24, -0.02), Vector3(0, 0, s * -16)).cone(Vector3.ZERO, 0.095, 0.24, 4, Color("d9622a")).cone(Vector3(0, 0.0, 0.028), 0.06, 0.17, 4, Color("ffd9b0")).end()
	var leaf := PackedVector2Array()
	for p: Vector2 in [Vector2(0, 0), Vector2(0.17, 0.02), Vector2(0.13, 0.11), Vector2(0.31, 0.17), Vector2(0.22, 0.25), Vector2(0.27, 0.39), Vector2(0.12, 0.35), Vector2(0, 0.56), Vector2(-0.12, 0.35), Vector2(-0.27, 0.39), Vector2(-0.22, 0.25), Vector2(-0.31, 0.17), Vector2(-0.13, 0.11), Vector2(-0.17, 0.02)]: leaf.append(p)
	t.at(Vector3(0, 0, 0), Vector3(-32, 0, 0)).prism(Vector3.ZERO, leaf, 0.06, Color("e2453a"), Color("b8322e"))
	t.bar(Vector3(0, 0, 0.035), Vector3(0, 0.45, 0.035), 0.014, 4, Color("ffb35c")).end()


## A lamb in full bloom.
static func _petalop(b: LP, h: LP, t: LP) -> void:
	var w := Color("fff2f5")
	_feet(b, Color("c98aa0"), 0.12, 0.13, -0.15, 0.066)
	b.ball(Vector3(0, 0.3, -0.03), Vector3(0.25, 0.22, 0.29), w, 2, Color("ffd3e0"), 0.07, 9)
	for k in 9:
		var a := k * TAU / 9
		b.at(Vector3(sin(a) * 0.13, 0.42 + cos(a) * 0.12, 0.17), Vector3(-10, 0, -rad_to_deg(a))).ball(Vector3(0, 0.06, 0), Vector3(0.06, 0.1, 0.028), Color("ff8fb5") if k % 2 else Color("ffb3cc"), 0).end()
	h.ball(Vector3(0, 0.12, 0.02), Vector3(0.21, 0.19, 0.19), Color("ffe3d3"), 2)
	h.ball(Vector3(0, 0.26, -0.03), Vector3(0.17, 0.1, 0.15), w, 1, Color(0, 0, 0, 0), 0.1, 4)
	for s: float in [-1.0, 1.0]: h.at(Vector3(s * 0.19, 0.17, -0.02), Vector3(0, 0, s * -118)).ball(Vector3(0, 0.12, 0), Vector3(0.055, 0.15, 0.035), Color("ffa3c2"), 1).end()
	for k in 5: h.ball(Vector3(0.1 + cos(k * TAU / 5) * 0.045, 0.32 + sin(k * TAU / 5) * 0.045, 0.1), Vector3(0.034, 0.034, 0.018), Color("ff6f9f"), 0)
	h.ball(Vector3(0.1, 0.32, 0.115), Vector3(0.024, 0.024, 0.016), Color("ffe066"), 0)
	t.ball(Vector3(0, 0.04, -0.02), Vector3.ONE * 0.085, w, 1, Color("ffd3e0"), 0.1, 2)


## A puddle that learned to walk.
static func _puddlit(b: LP, h: LP, t: LP) -> void:
	var a := Color("4fc3dc")
	_feet(b, Color("2f9bbd"), 0.17, 0.12, -0.14, 0.075)
	b.ball(Vector3(0, 0.22, -0.03), Vector3(0.21, 0.17, 0.28), a, 2, Color("eafcff"))
	h.ball(Vector3(0, 0.13, 0.04), Vector3(0.32, 0.22, 0.24), a, 2, Color("dff8fb"))
	for s: float in [-1.0, 1.0]:
		for k in 3: h.at(Vector3(s * 0.28, 0.17, -0.04), Vector3(0, s * 20, s * (-42 - k * 32))).ball(Vector3(0, 0.12, 0), Vector3(0.033, 0.13 - k * 0.012, 0.033), Color("ff86ae") if k != 1 else Color("ffa9c6"), 1).end()
	h.lathe(Vector3(0, 0.33, 0.02), [[0.0, 0.0], [0.055, 0.03], [0.06, 0.07], [0.0, 0.18]].map(func(q: Array) -> Vector2: return Vector2(q[0], q[1])), 7, Color("9fe8f5"))
	t.prism(Vector3(0, 0.02, -0.12), PackedVector2Array([Vector2(-0.03, -0.1), Vector2(0.03, -0.1), Vector2(0.035, 0.16), Vector2(-0.035, 0.16)]), 0.3, Color("7bdcec"), Color("5fcde2"))
	t.ball(Vector3(0, 0.02, -0.26), Vector3(0.045, 0.15, 0.11), Color("ff9fc0"), 1)


## A snowball with horns of ice.
static func _frostuff(b: LP, h: LP, t: LP) -> void:
	var w := Color("f7fbff")
	_feet(b, Color("6f8fc4"), 0.15, 0.14, -0.12, 0.085)
	b.ball(Vector3(0, 0.31, -0.02), Vector3(0.31, 0.27, 0.31), w, 2, Color("c4dcf5"), 0.09, 5)
	h.ball(Vector3(0, 0.12, 0.0), Vector3(0.28, 0.25, 0.22), w, 2, Color("d5e7fa"), 0.09, 8)
	h.ball(Vector3(0, 0.09, 0.14), Vector3(0.18, 0.145, 0.115), Color("a8cdf0"), 2)
	for s: float in [-1.0, 1.0]: h.tube([Vector3(s * 0.17, 0.27, -0.02), Vector3(s * 0.29, 0.36, -0.04), Vector3(s * 0.29, 0.5, 0.0)], 0.055, 5, LP.glow(Color("8fe0ff"), 0.2), 0.008)
	b.torus(Vector3(0, 0.29, 0.0), 0.31, 0.055, 14, 5, Color("e2504c"))
	b.at(Vector3(0.13, 0.27, 0.33), Vector3(-14, 0, 12)).cbox(Vector3(0, -0.07, 0), Vector3(0.085, 0.2, 0.04), Color("e2504c"), 0.012).cbox(Vector3(0, -0.13, 0.002), Vector3(0.088, 0.03, 0.044), Color("fff6e2")).end()
	t.ball(Vector3(0, 0, 0), Vector3.ONE * 0.1, w, 1, Color("c4dcf5"), 0.12, 6)
