class_name LP
extends RefCounted
## Low-poly mesh builder. Everything in the game is modelled with this: flat shading, vertex colours.
## Triangles are given counter-clockwise as seen from outside. `p` is always the bottom centre unless noted.

var v := PackedVector3Array()
var n := PackedVector3Array()
var c := PackedColorArray()
var u := PackedVector2Array()
var t := Transform3D.IDENTITY
## 1 marks following triangles as "accent trim" that the lowpoly shader recolours per upgrade level.
var accent := 0.0
var _stack: Array[Transform3D] = []


## Push a local transform; undo with end().
func at(pos: Vector3, rot_deg := Vector3.ZERO, scl := Vector3.ONE) -> LP:
	_stack.push_back(t)
	var b := Basis.from_euler(rot_deg * (PI / 180.0)) * Basis.from_scale(scl)
	t = t * Transform3D(b, pos)
	return self


func end() -> LP:
	t = _stack.pop_back()
	return self


static func glow(col: Color, strength := 1.0) -> Color:
	return Color(col.r, col.g, col.b, 1.0 - clampf(strength, 0.0, 1.0))


static func shade(col: Color, f: float) -> Color:
	return Color(clampf(col.r * f, 0, 1), clampf(col.g * f, 0, 1), clampf(col.b * f, 0, 1), col.a)


func tri(a: Vector3, b: Vector3, d: Vector3, col: Color) -> void:
	var pa := t * a
	var pb := t * b
	var pd := t * d
	var nn := (pb - pa).cross(pd - pa)
	if nn.length_squared() < 1e-16:
		return
	nn = nn.normalized()
	v.append(pa); v.append(pd); v.append(pb)
	n.append(nn); n.append(nn); n.append(nn)
	c.append(col); c.append(col); c.append(col)
	var w := Vector2(accent, 0)
	u.append(w); u.append(w); u.append(w)


## Triangle with one colour per corner (used for gradients on foliage).
func tri3(a: Vector3, b: Vector3, d: Vector3, ca: Color, cb: Color, cd: Color) -> void:
	var pa := t * a
	var pb := t * b
	var pd := t * d
	var nn := (pb - pa).cross(pd - pa)
	if nn.length_squared() < 1e-16:
		return
	nn = nn.normalized()
	v.append(pa); v.append(pd); v.append(pb)
	n.append(nn); n.append(nn); n.append(nn)
	c.append(ca); c.append(cd); c.append(cb)
	var w := Vector2(accent, 0)
	u.append(w); u.append(w); u.append(w)


func quad(a: Vector3, b: Vector3, d: Vector3, e: Vector3, col: Color) -> void:
	tri(a, b, d, col)
	tri(a, d, e, col)


## Box standing on `p`, with chamfered edges when bevel > 0.
func box(p: Vector3, s: Vector3, col: Color, bevel := 0.0, top := Color(0, 0, 0, 0)) -> LP:
	return cbox(p + Vector3(0, s.y * 0.5, 0), s, col, bevel, top)


## Box centred on `p`.
func cbox(p: Vector3, s: Vector3, col: Color, bevel := 0.0, top := Color(0, 0, 0, 0)) -> LP:
	var tc := col if top == Color(0, 0, 0, 0) else top
	var h := s * 0.5
	var b := minf(bevel, minf(h.x, minf(h.y, h.z)) * 0.98)
	var i := h - Vector3(b, b, b)
	# six faces
	quad(p + Vector3(-i.x, h.y, i.z), p + Vector3(i.x, h.y, i.z), p + Vector3(i.x, h.y, -i.z), p + Vector3(-i.x, h.y, -i.z), tc)
	quad(p + Vector3(-i.x, -h.y, -i.z), p + Vector3(i.x, -h.y, -i.z), p + Vector3(i.x, -h.y, i.z), p + Vector3(-i.x, -h.y, i.z), col)
	quad(p + Vector3(-i.x, -i.y, h.z), p + Vector3(i.x, -i.y, h.z), p + Vector3(i.x, i.y, h.z), p + Vector3(-i.x, i.y, h.z), col)
	quad(p + Vector3(i.x, -i.y, -h.z), p + Vector3(-i.x, -i.y, -h.z), p + Vector3(-i.x, i.y, -h.z), p + Vector3(i.x, i.y, -h.z), col)
	quad(p + Vector3(h.x, -i.y, i.z), p + Vector3(h.x, -i.y, -i.z), p + Vector3(h.x, i.y, -i.z), p + Vector3(h.x, i.y, i.z), col)
	quad(p + Vector3(-h.x, -i.y, -i.z), p + Vector3(-h.x, -i.y, i.z), p + Vector3(-h.x, i.y, i.z), p + Vector3(-h.x, i.y, -i.z), col)
	if b <= 0.0001:
		return self
	var ec := shade(col, 1.06)
	var et := shade(tc, 1.08)
	# top and bottom rims
	for sy: float in [1.0, -1.0]:
		var e: Color = et if sy > 0 else col
		_q(p, Vector3(-i.x, sy * i.y, h.z), Vector3(i.x, sy * i.y, h.z), Vector3(i.x, sy * h.y, i.z), Vector3(-i.x, sy * h.y, i.z), e)
		_q(p, Vector3(i.x, sy * i.y, -h.z), Vector3(-i.x, sy * i.y, -h.z), Vector3(-i.x, sy * h.y, -i.z), Vector3(i.x, sy * h.y, -i.z), e)
		_q(p, Vector3(h.x, sy * i.y, i.z), Vector3(h.x, sy * i.y, -i.z), Vector3(i.x, sy * h.y, -i.z), Vector3(i.x, sy * h.y, i.z), e)
		_q(p, Vector3(-h.x, sy * i.y, -i.z), Vector3(-h.x, sy * i.y, i.z), Vector3(-i.x, sy * h.y, i.z), Vector3(-i.x, sy * h.y, -i.z), e)
	# vertical edges
	_q(p, Vector3(i.x, -i.y, h.z), Vector3(h.x, -i.y, i.z), Vector3(h.x, i.y, i.z), Vector3(i.x, i.y, h.z), ec)
	_q(p, Vector3(h.x, -i.y, -i.z), Vector3(i.x, -i.y, -h.z), Vector3(i.x, i.y, -h.z), Vector3(h.x, i.y, -i.z), ec)
	_q(p, Vector3(-i.x, -i.y, -h.z), Vector3(-h.x, -i.y, -i.z), Vector3(-h.x, i.y, -i.z), Vector3(-i.x, i.y, -h.z), ec)
	_q(p, Vector3(-h.x, -i.y, i.z), Vector3(-i.x, -i.y, h.z), Vector3(-i.x, i.y, h.z), Vector3(-h.x, i.y, i.z), ec)
	# corners
	for sx: float in [1.0, -1.0]:
		for sy2: float in [1.0, -1.0]:
			for sz: float in [1.0, -1.0]:
				_t(p, Vector3(sx * i.x, sy2 * i.y, sz * h.z), Vector3(sx * h.x, sy2 * i.y, sz * i.z), Vector3(sx * i.x, sy2 * h.y, sz * i.z), et if sy2 > 0 else col)
	return self


## Quad / tri around centre p whose winding is fixed automatically so it faces away from p.
func _q(p: Vector3, a: Vector3, b: Vector3, d: Vector3, e: Vector3, col: Color) -> void:
	if (b - a).cross(d - a).dot(a + b + d) >= 0.0:
		quad(p + a, p + b, p + d, p + e, col)
	else:
		quad(p + e, p + d, p + b, p + a, col)


func _t(p: Vector3, a: Vector3, b: Vector3, d: Vector3, col: Color) -> void:
	if (b - a).cross(d - a).dot(a + b + d) >= 0.0:
		tri(p + a, p + b, p + d, col)
	else:
		tri(p + a, p + d, p + b, col)


## Upright n-gon prism / frustum. bevel chamfers the top rim.
func cyl(p: Vector3, r0: float, r1: float, h: float, sides: int, col: Color, bevel := 0.0, top := Color(0, 0, 0, 0), spin := 0.0) -> LP:
	var tc := col if top == Color(0, 0, 0, 0) else top
	var y1 := h - bevel
	var rt := r1 - bevel
	for k in sides:
		var a0 := TAU * (k + spin) / sides
		var a1 := TAU * (k + 1 + spin) / sides
		var d0 := Vector3(cos(a0), 0, -sin(a0))
		var d1 := Vector3(cos(a1), 0, -sin(a1))
		var b0 := p + d0 * r0
		var b1 := p + d1 * r0
		var t0 := p + d0 * r1 + Vector3(0, y1, 0)
		var t1 := p + d1 * r1 + Vector3(0, y1, 0)
		quad(b0, b1, t1, t0, col)
		if r0 > 0.0:
			tri(p, b1, b0, col)
		if bevel > 0.0:
			var c0 := p + d0 * rt + Vector3(0, h, 0)
			var c1 := p + d1 * rt + Vector3(0, h, 0)
			quad(t0, t1, c1, c0, shade(tc, 1.06))
			tri(p + Vector3(0, h, 0), c0, c1, tc)
		elif r1 > 0.0:
			tri(p + Vector3(0, h, 0), t0, t1, tc)
	return self


func cone(p: Vector3, r: float, h: float, sides: int, col: Color, spin := 0.0) -> LP:
	return cyl(p, r, 0.0, h, sides, col, 0.0, Color(0, 0, 0, 0), spin)


## Surface of revolution. profile = [(radius, y), ...] from bottom to top; cols one per segment or a single colour.
func lathe(p: Vector3, profile: Array, sides: int, cols: Variant, spin := 0.0) -> LP:
	for k in sides:
		var a0 := TAU * (k + spin) / sides
		var a1 := TAU * (k + 1 + spin) / sides
		var d0 := Vector3(cos(a0), 0, -sin(a0))
		var d1 := Vector3(cos(a1), 0, -sin(a1))
		for s in profile.size() - 1:
			var q0: Vector2 = profile[s]
			var q1: Vector2 = profile[s + 1]
			var col: Color = cols if cols is Color else cols[mini(s, cols.size() - 1)]
			quad(p + d0 * q0.x + Vector3(0, q0.y, 0), p + d1 * q0.x + Vector3(0, q0.y, 0),
				p + d1 * q1.x + Vector3(0, q1.y, 0), p + d0 * q1.x + Vector3(0, q1.y, 0), col)
	return self


## Hollow open pot/bowl: outer wall, rim, inner wall, inner floor.
func pot(p: Vector3, r0: float, r1: float, h: float, wall: float, sides: int, col: Color, inner: Color) -> LP:
	lathe(p, [Vector2(0, 0), Vector2(r0, 0), Vector2(r1, h), Vector2(r1 - wall, h), Vector2(r0 - wall * 0.5, wall), Vector2(0, wall)], sides,
		[col, col, shade(col, 1.1), inner, inner])
	return self


static var _ico_cache := {}


static func _ico(detail: int) -> Array:
	if _ico_cache.has(detail):
		return _ico_cache[detail]
	var g := (1.0 + sqrt(5.0)) / 2.0
	var vs: Array[Vector3] = []
	for q: Vector3 in [Vector3(-1, g, 0), Vector3(1, g, 0), Vector3(-1, -g, 0), Vector3(1, -g, 0), Vector3(0, -1, g), Vector3(0, 1, g),
			Vector3(0, -1, -g), Vector3(0, 1, -g), Vector3(g, 0, -1), Vector3(g, 0, 1), Vector3(-g, 0, -1), Vector3(-g, 0, 1)]:
		vs.append(q.normalized())
	var fs := [[0, 11, 5], [0, 5, 1], [0, 1, 7], [0, 7, 10], [0, 10, 11], [1, 5, 9], [5, 11, 4], [11, 10, 2], [10, 7, 6], [7, 1, 8],
		[3, 9, 4], [3, 4, 2], [3, 2, 6], [3, 6, 8], [3, 8, 9], [4, 9, 5], [2, 4, 11], [6, 2, 10], [8, 6, 7], [9, 8, 1]]
	for _d in detail:
		var mid := {}
		var nf := []
		for f: Array in fs:
			var m := []
			for e in 3:
				var i0: int = f[e]
				var i1: int = f[(e + 1) % 3]
				var key := Vector2i(mini(i0, i1), maxi(i0, i1))
				if not mid.has(key):
					mid[key] = vs.size()
					vs.append(((vs[i0] + vs[i1]) * 0.5).normalized())
				m.append(mid[key])
			nf.append([f[0], m[0], m[2]])
			nf.append([f[1], m[1], m[0]])
			nf.append([f[2], m[2], m[1]])
			nf.append([m[0], m[1], m[2]])
		fs = nf
	_ico_cache[detail] = [vs, fs]
	return _ico_cache[detail]


## Icosphere centred on p. Colour fades from `low` (underside) to `col` (top). jitter roughens it.
func ball(p: Vector3, r: Vector3, col: Color, detail := 1, low := Color(0, 0, 0, 0), jitter := 0.0, seed_v := 0) -> LP:
	var ico := _ico(detail)
	var vs: Array[Vector3] = ico[0]
	var lo := col if low == Color(0, 0, 0, 0) else low
	var pts: Array[Vector3] = []
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_v * 7919 + 13
	for q in vs:
		var k := 1.0 + (rng.randf() - 0.5) * 2.0 * jitter
		pts.append(p + q * r * k)
	for f: Array in ico[1]:
		var my: float = (vs[f[0]].y + vs[f[1]].y + vs[f[2]].y) / 3.0
		var col2 := lo.lerp(col, clampf(my * 0.6 + 0.55, 0, 1))
		tri(pts[f[0]], pts[f[1]], pts[f[2]], col2)
	return self


## Upper half of a ball, closed underneath.
func dome(p: Vector3, r: Vector3, rings: int, sides: int, col: Color, low := Color(0, 0, 0, 0)) -> LP:
	var lo := col if low == Color(0, 0, 0, 0) else low
	var prof := []
	var cols := []
	for k in rings + 1:
		var a := (PI / 2) * k / rings
		prof.append(Vector2(cos(a), sin(a)))
		cols.append(lo.lerp(col, float(k) / rings))
	at(p, Vector3.ZERO, r)
	lathe(Vector3.ZERO, prof, sides, cols)
	end()
	return self


func torus(p: Vector3, big: float, r: float, seg: int, sides: int, col: Color) -> LP:
	for i in seg:
		var a0 := TAU * i / seg
		var a1 := TAU * (i + 1) / seg
		for j in sides:
			var b0 := TAU * j / sides
			var b1 := TAU * (j + 1) / sides
			quad(p + _tor(a0, b0, big, r), p + _tor(a1, b0, big, r), p + _tor(a1, b1, big, r), p + _tor(a0, b1, big, r), col)
	return self


static func _tor(a: float, b: float, big: float, r: float) -> Vector3:
	var q := big + cos(b) * r
	return Vector3(cos(a) * q, sin(b) * r, -sin(a) * q)


## Round bar following points.
func tube(pts: Array, r: float, sides: int, col: Color, r_end := -1.0) -> LP:
	if pts.size() < 2:
		return self
	var r1 := r if r_end < 0 else r_end
	var up := Vector3.UP
	var rings: Array = []
	for i in pts.size():
		var d: Vector3
		if i == 0: d = pts[1] - pts[0]
		elif i == pts.size() - 1: d = pts[i] - pts[i - 1]
		else: d = (pts[i + 1] - pts[i]).normalized() + (pts[i] - pts[i - 1]).normalized()
		d = d.normalized()
		if absf(d.dot(up)) > 0.96:
			up = Vector3.RIGHT if absf(d.x) < 0.9 else Vector3.BACK
		var sx := d.cross(up).normalized()
		var sy := sx.cross(d).normalized()
		up = sy
		var rr := lerpf(r, r1, float(i) / (pts.size() - 1))
		var ring: Array[Vector3] = []
		for k in sides:
			var a := TAU * k / sides
			ring.append(pts[i] + (sx * cos(a) + sy * sin(a)) * rr)
		rings.append(ring)
	for i in pts.size() - 1:
		for k in sides:
			var k1 := (k + 1) % sides
			quad(rings[i][k1], rings[i][k], rings[i + 1][k], rings[i + 1][k1], col)
	for k in range(1, sides - 1):
		tri(rings[0][0], rings[0][k], rings[0][k + 1], col)
		var l: Array = rings[rings.size() - 1]
		tri(l[0], l[k + 1], l[k], col)
	return self


## Straight bar between two points.
func bar(a: Vector3, b: Vector3, r: float, sides: int, col: Color, r_end := -1.0) -> LP:
	return tube([a, b], r, sides, col, r_end)


## Extrude a counter-clockwise XY polygon along Z, centred on z=0.
func prism(p: Vector3, poly: PackedVector2Array, depth: float, col: Color, side_col := Color(0, 0, 0, 0)) -> LP:
	var sc := shade(col, 0.88) if side_col == Color(0, 0, 0, 0) else side_col
	var idx := Geometry2D.triangulate_polygon(poly)
	var z := depth * 0.5
	for i in range(0, idx.size(), 3):
		var a := poly[idx[i]]
		var b := poly[idx[i + 1]]
		var d := poly[idx[i + 2]]
		if (b - a).cross(d - a) < 0:
			var tmp := b; b = d; d = tmp
		tri(p + Vector3(a.x, a.y, z), p + Vector3(b.x, b.y, z), p + Vector3(d.x, d.y, z), col)
		tri(p + Vector3(a.x, a.y, -z), p + Vector3(d.x, d.y, -z), p + Vector3(b.x, b.y, -z), col)
	for i in poly.size():
		var a := poly[i]
		var b := poly[(i + 1) % poly.size()]
		quad(p + Vector3(a.x, a.y, z), p + Vector3(a.x, a.y, -z), p + Vector3(b.x, b.y, -z), p + Vector3(b.x, b.y, z), sc)
	return self


static func star_poly(points: int, r0: float, r1: float) -> PackedVector2Array:
	var out := PackedVector2Array()
	for i in points * 2:
		var a := PI / 2 + PI * i / points
		var r := r0 if i % 2 == 0 else r1
		out.append(Vector2(cos(a), sin(a)) * r)
	return out


static func gear_poly(teeth: int, r: float, depth: float) -> PackedVector2Array:
	var out := PackedVector2Array()
	for i in teeth:
		var a := TAU * i / teeth
		var w := TAU / teeth
		for q: Vector2 in [Vector2(-0.28, r - depth), Vector2(-0.16, r), Vector2(0.16, r), Vector2(0.28, r - depth)]:
			out.append(Vector2(cos(a + q.x * w), sin(a + q.x * w)) * q.y)
	return out


static func heart_poly(s: float) -> PackedVector2Array:
	var out := PackedVector2Array()
	for i in 20:
		var a := TAU * i / 20.0
		out.append(Vector2(16.0 * pow(sin(a), 3), 13.0 * cos(a) - 5.0 * cos(2 * a) - 2.0 * cos(3 * a) - cos(4 * a)) * (-s / 16.0) * Vector2(1, -1))
	return out


static func circle_poly(r: float, sides: int) -> PackedVector2Array:
	var out := PackedVector2Array()
	for i in sides:
		out.append(Vector2(cos(TAU * i / sides), sin(TAU * i / sides)) * r)
	return out


## Chevron pointing along +X, lying flat (used for flow arrows).
func chevron(p: Vector3, w: float, l: float, th: float, col: Color) -> LP:
	var y := Vector3(0, 0.004, 0)
	quad(p + y + Vector3(-l * 0.5, 0, w * 0.5), p + y + Vector3(-l * 0.5 + th, 0, w * 0.5), p + y + Vector3(l * 0.5 + th, 0, 0), p + y + Vector3(l * 0.5, 0, 0), col)
	quad(p + y + Vector3(l * 0.5, 0, 0), p + y + Vector3(l * 0.5 + th, 0, 0), p + y + Vector3(-l * 0.5 + th, 0, -w * 0.5), p + y + Vector3(-l * 0.5, 0, -w * 0.5), col)
	return self


## Merge raw geometry from another builder.
func add(o: LP, xf := Transform3D.IDENTITY) -> LP:
	var m := t * xf
	for i in o.v.size():
		v.append(m * o.v[i])
		n.append((m.basis * o.n[i]).normalized())
	c.append_array(o.c)
	u.append_array(o.u)
	return self


func build(mat: Material = null) -> ArrayMesh:
	var mesh := ArrayMesh.new()
	if v.is_empty():
		return mesh
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = v
	arr[Mesh.ARRAY_NORMAL] = n
	arr[Mesh.ARRAY_COLOR] = c
	arr[Mesh.ARRAY_TEX_UV] = u
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	mesh.surface_set_material(0, mat if mat else Mats.lowpoly())
	return mesh


func node(mat: Material = null, shadows := true) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = build(mat)
	if not shadows:
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mi
