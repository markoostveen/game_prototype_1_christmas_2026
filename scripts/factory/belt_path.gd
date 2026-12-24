class_name BeltPath
extends RefCounted
## Smooth conveyor route between two directed points: arc, straight, arc (a Dubins path) in plan, eased and lifted over bumps in height.

const STEP := 0.25
const LEAD := 0.45
const MAX_SLOPE := 0.78
const MAX_LEN := 64.0

var ok := false
var error := ""
var pts := PackedVector3Array()
var bases: Array[Basis] = []
var length := 0.0
var ds := STEP


## d0 = travel direction leaving p0, d1 = travel direction arriving at p1. ground(x, z) -> height, may be invalid.
static func make(p0: Vector3, d0: Vector3, p1: Vector3, d1: Vector3, ground := Callable()) -> BeltPath:
	var bp := BeltPath.new()
	var a := Vector2(p0.x, p0.z)
	var b := Vector2(p1.x, p1.z)
	var da := Vector2(d0.x, d0.z).normalized()
	var db := Vector2(d1.x, d1.z).normalized()
	var gap := a.distance_to(b)
	if gap < 0.9:
		bp.error = "Too close together"
		return bp
	if gap > MAX_LEN:
		bp.error = "Too far. Drop a pole on the way"
		return bp
	var lead := minf(LEAD, gap * 0.2)
	var a1 := a + da * lead
	var b1 := b - db * lead
	var best := {}
	var best_cost := INF
	for r: float in [2.2, 1.6, 1.1, 0.75]:
		var sol := _dubins(a1, da.angle(), b1, db.angle(), r)
		if sol.is_empty(): continue
		var direct := a1.distance_to(b1)
		if sol.len <= direct * 1.32 + 0.8:
			best = sol
			break
		var cost: float = sol.len + (2.2 - r) * 1.5
		if cost < best_cost:
			best_cost = cost
			best = sol
	if best.is_empty():
		bp.error = "No room to turn"
		return bp
	var total: float = best.len + lead * 2.0
	if total > MAX_LEN * 1.3:
		bp.error = "Too long"
		return bp
	var n := maxi(3, int(ceilf(total / STEP)))
	bp.ds = total / n
	var flat := PackedVector2Array()
	for i in n + 1:
		var s := bp.ds * i
		if s <= lead: flat.append(a + da * s)
		elif s >= total - lead: flat.append(b - db * (total - s))
		else: flat.append(_at(best, s - lead))
	# height profile
	var ys := PackedFloat32Array()
	ys.resize(n + 1)
	var soft := clampf(1.2 / total, 0.0, 0.35)
	for i in n + 1:
		var f := clampf((float(i) / n - soft * 0.4) / (1.0 - soft * 0.8), 0.0, 1.0)
		ys[i] = lerpf(p0.y, p1.y, lerpf(f, f * f * (3.0 - 2.0 * f), 0.6))
	if ground.is_valid():
		var lifted := false
		for i in range(1, n):
			var g: float = ground.call(flat[i].x, flat[i].y) + 0.45
			if g > ys[i]:
				ys[i] = g
				lifted = true
		if lifted:
			var m := MAX_SLOPE * 0.8 * bp.ds
			for i in range(1, n): ys[i] = maxf(ys[i], ys[i - 1] - m)
			for i in range(n - 1, 0, -1): ys[i] = maxf(ys[i], ys[i + 1] - m)
			for _k in 3:
				for i in range(1, n): ys[i] = maxf(ys[i], (ys[i - 1] + ys[i + 1]) * 0.5)
	ys[0] = p0.y
	ys[n] = p1.y
	for i in n:
		if absf(ys[i + 1] - ys[i]) > MAX_SLOPE * bp.ds * 1.15:
			bp.error = "Too steep"
	bp.pts.resize(n + 1)
	bp.length = 0.0
	for i in n + 1:
		bp.pts[i] = Vector3(flat[i].x, ys[i], flat[i].y)
	for i in n + 1:
		var t: Vector3
		if i == 0: t = Vector3(da.x, 0, da.y)
		elif i == n: t = Vector3(db.x, 0, db.y)
		else: t = (bp.pts[i + 1] - bp.pts[i - 1]).normalized()
		var x := t.cross(Vector3.UP).normalized()
		bp.bases.append(Basis(x, x.cross(t).normalized(), -t))
	bp.length = total
	bp.ok = bp.error == ""
	return bp


func sample(s: float) -> Transform3D:
	var f := clampf(s / ds, 0.0, pts.size() - 1.001)
	var i := int(f)
	return Transform3D(bases[i], pts[i].lerp(pts[i + 1], f - i))


func nearest(p: Vector3) -> int:
	var best := 0
	var bd := INF
	for i in range(0, pts.size(), 2):
		var d := pts[i].distance_squared_to(p)
		if d < bd:
			bd = d
			best = i
	return best


static func _m2(a: float) -> float:
	var r := fposmod(a, TAU)
	return 0.0 if r > TAU - 0.0015 else r


static func _dubins(p0: Vector2, a0: float, p1: Vector2, a1: float, r: float) -> Dictionary:
	var d := p1 - p0
	var dd := d.length() / r
	var th := d.angle()
	var al := fposmod(a0 - th, TAU)
	var be := fposmod(a1 - th, TAU)
	var sa := sin(al)
	var sb := sin(be)
	var ca := cos(al)
	var cb := cos(be)
	var cab := cos(al - be)
	var best: Array = []
	var bl := INF
	# LSL
	var p2 := 2.0 + dd * dd - 2.0 * cab + 2.0 * dd * (sa - sb)
	if p2 >= 0.0:
		var t := atan2(cb - ca, dd + sa - sb)
		var c := [1.0, _m2(-al + t), sqrt(p2), 1.0, _m2(be - t)]
		var l: float = c[1] + c[2] + c[4]
		if l < bl: bl = l; best = c
	# RSR
	p2 = 2.0 + dd * dd - 2.0 * cab + 2.0 * dd * (sb - sa)
	if p2 >= 0.0:
		var t := atan2(ca - cb, dd - sa + sb)
		var c := [-1.0, _m2(al - t), sqrt(p2), -1.0, _m2(-be + t)]
		var l: float = c[1] + c[2] + c[4]
		if l < bl: bl = l; best = c
	# LSR
	p2 = -2.0 + dd * dd + 2.0 * cab + 2.0 * dd * (sa + sb)
	if p2 >= 0.0:
		var p := sqrt(p2)
		var t := atan2(-ca - cb, dd + sa + sb) - atan2(-2.0, p)
		var c := [1.0, _m2(-al + t), p, -1.0, _m2(-be + t)]
		var l: float = c[1] + c[2] + c[4]
		if l < bl: bl = l; best = c
	# RSL
	p2 = dd * dd - 2.0 + 2.0 * cab - 2.0 * dd * (sa + sb)
	if p2 >= 0.0:
		var p := sqrt(p2)
		var t := atan2(ca + cb, dd - sa - sb) - atan2(2.0, p)
		var c := [-1.0, _m2(al - t), p, 1.0, _m2(be - t)]
		var l: float = c[1] + c[2] + c[4]
		if l < bl: bl = l; best = c
	if best.is_empty(): return {}
	return {"p": p0, "a": a0, "r": r, "c": best, "len": bl * r}


static func _arc(p: Vector2, a: float, r: float, sgn: float, ang: float) -> Vector2:
	var cen := p + Vector2(-sin(a), cos(a)) * r * sgn
	var a2 := a + ang * sgn
	return cen + Vector2(sin(a2), -cos(a2)) * r * sgn


static func _at(sol: Dictionary, s: float) -> Vector2:
	var r: float = sol.r
	var c: Array = sol.c
	var p: Vector2 = sol.p
	var a: float = sol.a
	var l0: float = c[1] * r
	if s <= l0: return _arc(p, a, r, c[0], s / r)
	p = _arc(p, a, r, c[0], c[1])
	a += c[1] * c[0]
	s -= l0
	var l1: float = c[2] * r
	if s <= l1: return p + Vector2.from_angle(a) * s
	p += Vector2.from_angle(a) * l1
	return _arc(p, a, r, c[3], minf((s - l1) / r, c[4]))
