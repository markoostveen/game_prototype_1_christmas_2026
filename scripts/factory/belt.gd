class_name Belt
extends Node3D
## One conveyor segment. items[0] is the head (nearest the exit); pos is metres along the path.

var uid := 0
var mk := 1
var from: Port
var to: Port
var path: BeltPath
var length := 0.0
var speed := 1.4
var items := PackedInt32Array()
var pos := PackedFloat32Array()
var stalled := false
var invested := 0
var aabb := AABB()
var _mesh: MeshInstance3D
var _rubber: MeshInstance3D
var _body: StaticBody3D


func setup(a: Port, b: Port, mk_: int, p: BeltPath) -> void:
	from = a
	to = b
	mk = mk_
	path = p
	length = p.length
	speed = DB.BELT_SPEED[mk]
	a.belt = self
	b.belt = self
	aabb = AABB(p.pts[0], Vector3.ZERO)
	for q in p.pts: aabb = aabb.expand(q)
	aabb = aabb.grow(0.8)


func can_insert() -> bool:
	return pos.is_empty() or pos[pos.size() - 1] >= DB.ITEM_SPACING


func insert(item: int, at := 0.0) -> void:
	if not pos.is_empty():
		# close up small gaps so tick rounding never costs throughput
		var gap := pos[pos.size() - 1] - DB.ITEM_SPACING
		at = gap if gap < 0.2 else minf(at, gap)
	items.append(item)
	pos.append(maxf(at, 0.0))
	stalled = false


func tick(dt: float) -> void:
	var n := items.size()
	if n == 0: return
	var step := speed * dt
	var p := pos[0] + step
	if p >= length:
		if to.b.accept(to, items[0], p - length):
			items.remove_at(0)
			pos.remove_at(0)
			n -= 1
			stalled = false
			if n == 0: return
	if stalled: return
	var lim := length
	var moving := false
	for i in n:
		var q := pos[i]
		var t := minf(q + step, lim)
		if t > q + 0.0001:
			pos[i] = t
			moving = true
			lim = t - DB.ITEM_SPACING
		else:
			lim = q - DB.ITEM_SPACING
	stalled = not moving


## 0..1 how full the belt is
func load_factor() -> float:
	return clampf(items.size() * DB.ITEM_SPACING / maxf(length, 0.1), 0.0, 1.0)


func set_mk(m: int) -> void:
	mk = m
	speed = DB.BELT_SPEED[m]
	if _mesh: build_visual()


func detach() -> void:
	if from and from.belt == self: from.belt = null
	if to and to.belt == self: to.belt = null


# ------------------------------------------------------------------ visuals

static var _rubber_mat: ShaderMaterial


func build_visual(ground := Callable()) -> void:
	for c in get_children(): c.queue_free()
	if ground.is_valid(): set_meta("ground", ground)
	elif has_meta("ground"): ground = get_meta("ground")
	var meshes := make_meshes(path, DB.BELT_COLOR[mk], ground)
	_mesh = MeshInstance3D.new()
	_mesh.mesh = meshes[0]
	add_child(_mesh)
	if _rubber_mat == null:
		_rubber_mat = ShaderMaterial.new()
		_rubber_mat.shader = load("res://shaders/belt.gdshader")
	_rubber = MeshInstance3D.new()
	_rubber.mesh = meshes[1]
	_rubber.material_override = _rubber_mat
	_rubber.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_rubber.set_instance_shader_parameter("belt_speed", speed)
	add_child(_rubber)
	_body = StaticBody3D.new()
	_body.collision_layer = DB.L_BELT
	_body.collision_mask = 0
	_body.set_meta("belt", self)
	_body.set_meta("surface", "metal")
	var cs := CollisionShape3D.new()
	var shp := ConcavePolygonShape3D.new()
	shp.set_faces(_hull(path))
	shp.backface_collision = true
	cs.shape = shp
	_body.add_child(cs)
	add_child(_body)


## Indices along the path where geometry is needed: dense in curves, sparse on straights.
static func _stations(p: BeltPath, max_skip := 6) -> PackedInt32Array:
	var out := PackedInt32Array([0])
	var last := 0
	for i in range(1, p.pts.size() - 1):
		var bend := p.bases[i].z.dot(p.bases[last].z)
		if bend < 0.996 or i - last >= max_skip:
			out.append(i)
			last = i
	out.append(p.pts.size() - 1)
	return out


static func _hull(p: BeltPath) -> PackedVector3Array:
	var st := _stations(p, 8)
	var f := PackedVector3Array()
	var prev := []
	for i in st:
		var b := p.bases[i]
		var c := p.pts[i]
		var ring := [c + b.x * -0.56 + b.y * 0.05, c + b.x * 0.56 + b.y * 0.05, c + b.x * 0.56 - b.y * 0.26, c + b.x * -0.56 - b.y * 0.26]
		if not prev.is_empty():
			for k in 4:
				var k1 := (k + 1) % 4
				f.append(prev[k]); f.append(prev[k1]); f.append(ring[k1])
				f.append(prev[k]); f.append(ring[k1]); f.append(ring[k])
		prev = ring
	return f


static func make_meshes(p: BeltPath, col: Color, ground: Callable) -> Array[ArrayMesh]:
	var lp := LP.new()
	var rub := LP.new()
	var st := _stations(p)
	var steel := Color("5b6674")
	# cross-section of one side rail and the under-tray (x, y)
	var rail := [Vector2(0.43, -0.13), Vector2(0.55, -0.13), Vector2(0.55, 0.055), Vector2(0.43, 0.055)]
	var prev := -1
	var dist := 0.0
	for i in st:
		if prev >= 0:
			var b0 := p.bases[prev]
			var b1 := p.bases[i]
			var c0 := p.pts[prev]
			var c1 := p.pts[i]
			for s: float in [1.0, -1.0]:
				for k in 4:
					var u0: Vector2 = rail[k]
					var u1: Vector2 = rail[(k + 1) % 4]
					var q0 := c0 + b0.x * u0.x * s + b0.y * u0.y
					var q1 := c0 + b0.x * u1.x * s + b0.y * u1.y
					var q2 := c1 + b1.x * u1.x * s + b1.y * u1.y
					var q3 := c1 + b1.x * u0.x * s + b1.y * u0.y
					var cc := col if k != 2 else LP.shade(col, 1.12)
					if s > 0: lp.quad(q0, q3, q2, q1, cc)
					else: lp.quad(q1, q2, q3, q0, cc)
			# tray
			lp.quad(c0 - b0.x * 0.45 - b0.y * 0.2, c1 - b1.x * 0.45 - b1.y * 0.2, c1 + b1.x * 0.45 - b1.y * 0.2, c0 + b0.x * 0.45 - b0.y * 0.2, steel)
			for s: float in [1.0, -1.0]:
				var t0 := c0 + b0.x * 0.45 * s
				var t1 := c1 + b1.x * 0.45 * s
				if s > 0: lp.quad(t0 - b0.y * 0.2, t1 - b1.y * 0.2, t1 - b1.y * 0.1, t0 - b0.y * 0.1, steel)
				else: lp.quad(t1 - b1.y * 0.2, t0 - b0.y * 0.2, t0 - b0.y * 0.1, t1 - b1.y * 0.1, steel)
			# rubber: uv.y carries distance
			var d1 := dist + (i - prev) * p.ds
			var a0 := c0 - b0.x * 0.43
			var a1 := c0 + b0.x * 0.43
			var a2 := c1 + b1.x * 0.43
			var a3 := c1 - b1.x * 0.43
			var nn := b0.y
			for q: Array in [[a0, 0.0, dist], [a3, 0.0, d1], [a2, 1.0, d1], [a0, 0.0, dist], [a2, 1.0, d1], [a1, 1.0, dist]]:
				rub.v.append(q[0]); rub.n.append(nn); rub.c.append(Color.WHITE); rub.u.append(Vector2(q[1], q[2]))
			dist = d1
		prev = i
	# legs
	var n := p.pts.size()
	var every := int(3.2 / p.ds)
	var legs := []
	if n > every:
		var cnt := maxi(1, int(round(float(n) / every)))
		for k in cnt: legs.append(int((k + 0.5) * n / cnt))
	elif n * p.ds > 1.6:
		legs.append(n / 2)
	for i: int in legs:
		var c := p.pts[i]
		var b := p.bases[i]
		var side := Vector3(b.x.x, 0, b.x.z).normalized()
		var gy: float = ground.call(c.x, c.z) if ground.is_valid() else 0.0
		if c.y - gy < 0.35: continue
		for s: float in [-0.46, 0.46]:
			var top := c + side * s - Vector3(0, 0.14, 0)
			var g2: float = ground.call(top.x, top.z) if ground.is_valid() else 0.0
			lp.bar(Vector3(top.x, minf(g2, gy) - 0.25, top.z), top, 0.06, 5, steel)
			lp.box(Vector3(top.x, g2 - 0.05, top.z), Vector3(0.22, 0.09, 0.22), LP.shade(steel, 0.85), 0.02)
		lp.bar(c - side * 0.5 - Vector3(0, 0.26, 0), c + side * 0.5 - Vector3(0, 0.26, 0), 0.055, 5, col)
	var out: Array[ArrayMesh] = [lp.build(), rub.build()]
	return out
