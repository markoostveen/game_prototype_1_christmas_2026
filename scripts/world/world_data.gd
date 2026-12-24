class_name WorldData
extends RefCounted
## Seeded island: heights, biomes, colours and plant positions. Pure data; heavy loops run on worker threads.

const SIZE := 512.0
const HALF := 256.0
const CELL := 2.0
const N := 256
const V := N + 1
const CH := 32
const CHUNKS := 8
const CHUNK_M := 64.0
const TEX := 1024
const TEXEL := 0.5
const CTEX := 128
const YARD_H := 4.0
const YARD_R := 37.0

enum B { MEADOW, FOREST, PINE, AUTUMN, BLOSSOM, BEACH, WETLAND, HIGHLAND, SNOW, YARD, SEABED }
const BIOME_NAMES := ["Sunny Meadow", "Whispering Woods", "Pine Hollow", "Amber Grove", "Blossom Vale", "Shell Beach", "Reedbank", "Highlands", "Frosting Peak", "The Old Cannery", "The Shallows"]

var seed_value := 0
# per-island character: bias shifts the biome noise, cold lowers the snow line, sandy widens the beaches
var bias := 0.0
var cold := 0.0
var sandy := 0.0
var yard_a := Color("9cc24e")
var yard_b := Color("b9b46a")
var yard_name := "The Old Cannery"
var mtn := Vector2.ZERO
var hill2 := Vector2.ZERO
var river: PackedVector2Array
var bridges: Array[Dictionary] = []       # {pos: Vector2, dir: Vector2 (across the river)}
var lakes: Array[Vector3] = []            # x, z, radius
var seeds: Array[Vector3] = []            # golden seed positions
var crates: Array[Vector3] = []           # crashed supply pods

var gx := PackedFloat32Array()            # jittered grid
var gz := PackedFloat32Array()
var gh := PackedFloat32Array()
var gc := PackedFloat32Array()            # distance inside the coastline
var gw := PackedFloat32Array()            # distance to river / lake edge
var gp := PackedFloat32Array()            # distance to a footpath
var hmap := PackedFloat32Array()          # baked 0.5 m heights, exactly on the mesh
var cimg: Image                           # rgb = ground colour, a = grass density
var himg: Image
var bio := PackedByteArray()              # biome per cell

var _n_coast := FastNoiseLite.new()
var _n_hill := FastNoiseLite.new()
var _n_med := FastNoiseLite.new()
var _n_det := FastNoiseLite.new()
var _n_ridge := FastNoiseLite.new()
var _n_biome := FastNoiseLite.new()
var _n_tone := FastNoiseLite.new()
var _n_patch := FastNoiseLite.new()
var _n_fert := FastNoiseLite.new()


func _noise(n: FastNoiseLite, off: int, freq: float, oct := 1) -> void:
	n.seed = seed_value + off * 101
	n.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	n.frequency = freq
	n.fractal_type = FastNoiseLite.FRACTAL_FBM if oct > 1 else FastNoiseLite.FRACTAL_NONE
	n.fractal_octaves = oct


func style(t: Dictionary) -> void:
	bias = t.get("bias", 0.0)
	cold = t.get("cold", 0.0)
	sandy = t.get("sandy", 0.0)
	yard_name = t.get("name", yard_name)
	if t.has("yard"):
		yard_a = Color(t.yard[0])
		yard_b = Color(t.yard[1])


func place_name(x: float, z: float) -> String:
	var b := biome_at(x, z)
	return yard_name if b == B.YARD else BIOME_NAMES[b]


func setup(s: int) -> void:
	seed_value = s
	_noise(_n_coast, 1, 0.01)
	_noise(_n_hill, 2, 0.0105)
	_noise(_n_med, 3, 0.03)
	_noise(_n_det, 4, 0.085)
	_noise(_n_ridge, 5, 0.016, 2)
	_noise(_n_biome, 6, 0.0085, 2)
	_noise(_n_tone, 7, 0.035, 2)
	_noise(_n_patch, 8, 0.05)
	_noise(_n_fert, 9, 0.014)
	var rng := RandomNumberGenerator.new()
	rng.seed = s
	# The mountain always rises behind the cannery (north, -Z) so the first view is a postcard.
	var ma := -PI / 2 + rng.randf_range(-0.55, 0.55)
	var side := 1.0 if rng.randf() < 0.5 else -1.0
	mtn = Vector2(cos(ma), sin(ma)) * rng.randf_range(128, 142)
	var ha := ma + side * -2.1 + rng.randf_range(-0.3, 0.3)
	hill2 = Vector2(cos(ha), sin(ha)) * rng.randf_range(125, 145)
	var ctrl := PackedVector2Array()
	for q: Array in [[0.3, 114.0], [0.62, 100.0], [0.95, 82.0], [1.3, 80.0], [1.65, 78.0], [2.0, 92.0], [2.3, 112.0], [2.5, 145.0], [2.6, 180.0], [2.68, 220.0], [2.7, 300.0]]:
		var a: float = ma + side * q[0]
		var wig := 13.0 if ctrl.size() % 2 == 0 else -13.0
		ctrl.append(Vector2(cos(a), sin(a)) * (q[1] + wig * rng.randf_range(0.5, 1.1)) + Vector2(rng.randf_range(-5, 5), rng.randf_range(-5, 5)))
	river = catmull(ctrl, 10)
	for q: Array in [[-1.15, 108.0, 21.0], [-2.75, 128.0, 16.0]]:
		var a: float = ma + side * q[0] + rng.randf_range(-0.15, 0.15)
		lakes.append(Vector3(cos(a) * q[1], sin(a) * q[1], q[2] + rng.randf_range(-2, 4)))
	for f: float in [0.33, 0.62]:
		var i := int(river.size() * f)
		var d := (river[i + 1] - river[i - 1]).normalized()
		bridges.append({"pos": river[i], "dir": Vector2(-d.y, d.x)})


static func catmull(p: PackedVector2Array, sub: int) -> PackedVector2Array:
	var out := PackedVector2Array()
	for i in p.size() - 1:
		var a := p[maxi(i - 1, 0)]
		var b := p[i]
		var c := p[i + 1]
		var d := p[mini(i + 2, p.size() - 1)]
		for k in sub:
			out.append(b.cubic_interpolate(c, a, d, float(k) / sub))
	out.append(p[p.size() - 1])
	return out


# ---------------------------------------------------------------- heights

func build_heights() -> void:
	gx.resize(V * V); gz.resize(V * V); gh.resize(V * V); gc.resize(V * V)
	gw.resize(V * V); gp.resize(V * V)
	gw.fill(999.0); gp.fill(999.0)
	for i in river.size():
		var w := lerpf(2.2, 5.0, float(i) / river.size())
		_stamp(gw, river[i], w, 22.0)
	for l in lakes:
		_stamp(gw, Vector2(l.x, l.y), l.z, 22.0, true)
	_paths()
	var rows := []
	rows.resize(V)
	var tid := WorkerThreadPool.add_group_task(_row.bind(rows), V, -1, true)
	WorkerThreadPool.wait_for_group_task_completion(tid)
	for j in V:
		var r: Array = rows[j]
		for i in V:
			var k := j * V + i
			gx[k] = r[0][i]; gz[k] = r[1][i]; gh[k] = r[2][i]; gc[k] = r[3][i]


func _stamp(arr: PackedFloat32Array, p: Vector2, w: float, reach: float, wobble := false) -> void:
	var r := w + reach
	var i0 := clampi(int((p.x - r + HALF) / CELL), 0, N)
	var i1 := clampi(int((p.x + r + HALF) / CELL) + 1, 0, N)
	var j0 := clampi(int((p.y - r + HALF) / CELL), 0, N)
	var j1 := clampi(int((p.y + r + HALF) / CELL) + 1, 0, N)
	for j in range(j0, j1 + 1):
		for i in range(i0, i1 + 1):
			var x := i * CELL - HALF
			var z := j * CELL - HALF
			var d := Vector2(x, z).distance_to(p) - w
			if wobble:
				d += _n_med.get_noise_2d(x * 1.2, z * 1.2) * w * 0.35
			var k := j * V + i
			if d < arr[k]:
				arr[k] = d


func _paths() -> void:
	var lines: Array[PackedVector2Array] = []
	for b in bridges:
		var p: Vector2 = b.pos
		var side: Vector2 = b.dir * (1.0 if (b.dir as Vector2).dot(-p) > 0 else -1.0)
		var near := p + side * 11.0
		var far := p - side * 11.0
		var start := near.normalized() * 30.0
		lines.append(catmull(PackedVector2Array([start, start.lerp(near, 0.5) + side.rotated(PI / 2) * 6.0, near, p]), 14))
		lines.append(catmull(PackedVector2Array([p, far, far + far.normalized() * 26.0 + side.rotated(PI / 2) * 9.0, far + far.normalized() * 52.0]), 14))
	for q: Array in [[0.0, 34.0]]:
		var a := PI / 2 + _n_coast.get_noise_1d(900.0) * 0.6
		var pts := PackedVector2Array()
		for k in 6:
			pts.append(Vector2.from_angle(a + sin(k * 1.7) * 0.07) * (30.0 + k * q[1]))
		lines.append(catmull(pts, 14))
	for l in lines:
		for p in l:
			_stamp(gp, p, 0.0, 5.0)


func _row(j: int, rows: Array) -> void:
	var ax := PackedFloat32Array(); ax.resize(V)
	var az := PackedFloat32Array(); az.resize(V)
	var ah := PackedFloat32Array(); ah.resize(V)
	var ac := PackedFloat32Array(); ac.resize(V)
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value * 31 + j * 7
	var out := PackedFloat32Array([0.0, 0.0])
	for i in V:
		var edge := i == 0 or j == 0 or i == N or j == N
		var x := i * CELL - HALF + (0.0 if edge else rng.randf_range(-0.32, 0.32) * CELL)
		var z := j * CELL - HALF + (0.0 if edge else rng.randf_range(-0.32, 0.32) * CELL)
		_height(x, z, gw[j * V + i], out)
		ax[i] = x; az[i] = z
		ah[i] = out[0]; ac[i] = out[1]
	rows[j] = [ax, az, ah, ac]


func _height(x: float, z: float, wd: float, out: PackedFloat32Array) -> void:
	var d := sqrt(x * x + z * z)
	var dx := x / maxf(d, 0.001)
	var dz := z / maxf(d, 0.001)
	var radius := 200.0 + 40.0 * _n_coast.get_noise_2d(dx * 70.0, dz * 70.0) + 16.0 * _n_coast.get_noise_2d(dx * 210.0 + 500.0, dz * 210.0)
	var wob := _n_med.get_noise_2d(x * 0.8 + 77.0, z * 0.8)
	var c := radius - d + wob * 7.0
	var hill := _n_hill.get_noise_2d(x, z)
	var med := _n_med.get_noise_2d(x, z)
	var det := _n_det.get_noise_2d(x, z)
	var wild := smoothstep(48.0, 135.0, d)
	var h := 4.4 + hill * lerpf(1.4, 5.6, wild) + med * lerpf(0.45, 2.3, wild) + det * lerpf(0.12, 0.6, wild)
	h = maxf(h, 1.5 + det * 0.2)
	var md := Vector2(x, z).distance_to(mtn) + wob * 16.0
	var mm := smoothstep(92.0, 8.0, md)
	var rid := 1.0 - absf(_n_ridge.get_noise_2d(x, z)) * 1.7
	h += mm * mm * (20.0 + 26.0 * maxf(rid, 0.0)) + mm * det * 2.2
	var m2 := smoothstep(58.0, 6.0, Vector2(x, z).distance_to(hill2) + wob * 9.0)
	h += m2 * (9.0 + 4.0 * rid)
	# coast
	var ramp := smoothstep(5.0, 44.0, c)
	h = lerpf(0.12 + c * (0.05 if c > 0 else 0.085), h, ramp)
	# the yard is flat
	h = lerpf(YARD_H, h, smoothstep(YARD_R, YARD_R + 26.0, d))
	# river and lakes
	if wd < 40.0:
		var bed := -0.8 - 1.3 * clampf(-wd / 4.0, 0.0, 1.0)
		h = minf(h, lerpf(bed, h, smoothstep(-1.0, 17.0, wd)))
	out[0] = maxf(h, -9.0)
	out[1] = c


# ---------------------------------------------------------------- lookups

func height_at(x: float, z: float) -> float:
	var fx := clampf((x + HALF) / TEXEL - 0.5, 0.0, TEX - 1.001)
	var fz := clampf((z + HALF) / TEXEL - 0.5, 0.0, TEX - 1.001)
	var i := int(fx)
	var j := int(fz)
	fx -= i; fz -= j
	var k := j * TEX + i
	return lerpf(lerpf(hmap[k], hmap[k + 1], fx), lerpf(hmap[k + TEX], hmap[k + TEX + 1], fx), fz)


func normal_at(x: float, z: float, e := 0.8) -> Vector3:
	return Vector3(height_at(x - e, z) - height_at(x + e, z), 2.0 * e, height_at(x, z - e) - height_at(x, z + e)).normalized()


func _grid(arr: PackedFloat32Array, x: float, z: float) -> float:
	var fx := clampf((x + HALF) / CELL, 0.0, N - 0.001)
	var fz := clampf((z + HALF) / CELL, 0.0, N - 0.001)
	var i := int(fx)
	var j := int(fz)
	fx -= i; fz -= j
	var k := j * V + i
	return lerpf(lerpf(arr[k], arr[k + 1], fx), lerpf(arr[k + V], arr[k + V + 1], fx), fz)


func biome_at(x: float, z: float) -> int:
	var i := clampi(int((x + HALF) / CELL), 0, N - 1)
	var j := clampi(int((z + HALF) / CELL), 0, N - 1)
	return bio[j * N + i]


## 0.75 poor ... 1.35 superb
func fertility(x: float, z: float) -> float:
	var f := 1.0 + _n_fert.get_noise_2d(x, z) * 0.42
	match biome_at(x, z):
		B.WETLAND: f += 0.15
		B.BLOSSOM, B.FOREST: f += 0.06
		B.BEACH, B.HIGHLAND: f -= 0.12
		B.SNOW, B.SEABED: f -= 0.2
	return clampf(f, 0.75, 1.35)


## distance in metres to the nearest open water, roughly
func water_distance(x: float, z: float) -> float:
	if height_at(x, z) < 0.05:
		return 0.0
	return maxf(0.0, minf(_grid(gw, x, z) - 2.0, _grid(gc, x, z)))


## wind factor for turbines: 0.7 at the shore to 1.9 on the summit
func wind(x: float, z: float) -> float:
	return clampf(0.75 + height_at(x, z) * 0.034, 0.7, 1.9)


func _biome(x: float, z: float, h: float, c: float, wd: float) -> int:
	if h < -0.15: return B.SEABED
	var d := sqrt(x * x + z * z)
	if d < YARD_R - 3.0: return B.YARD
	if c < 24.0 + sandy * 34.0 and h < 1.9 + sandy * 1.6: return B.BEACH
	if wd < 7.5 and h < 2.4: return B.WETLAND
	var j := _n_det.get_noise_2d(x * 1.7, z * 1.7) * 2.2
	if h > 30.0 - cold * 23.0 + j: return B.SNOW
	if h > 19.0 - cold * 13.5 + j: return B.HIGHLAND
	if h > 11.5 - cold * 8.5 + j: return B.PINE
	if d < 68.0 and bias == 0.0: return B.MEADOW
	var b := _n_biome.get_noise_2d(x, z) + _n_det.get_noise_2d(x, z) * 0.05 + bias
	if b < -0.26: return B.BLOSSOM
	if b < -0.05: return B.FOREST
	if b < 0.13: return B.MEADOW
	if b < 0.31: return B.AUTUMN
	return B.PINE


# ---------------------------------------------------------------- chunk meshes and baked maps

## Runs on a worker. Returns {v, n, c, faces, h, rgba, bio}.
func build_chunk(idx: int, results: Array) -> void:
	var cx := idx % CHUNKS
	var cz := idx / CHUNKS
	var ci := cx * CH
	var cj := cz * CH
	var ox := cx * CHUNK_M - HALF
	var oz := cz * CHUNK_M - HALF
	var vs := PackedVector3Array(); vs.resize(CH * CH * 6)
	var ns := PackedVector3Array(); ns.resize(CH * CH * 6)
	var cs := PackedColorArray(); cs.resize(CH * CH * 6)
	var hm := PackedFloat32Array(); hm.resize(CTEX * CTEX)
	var rgba := PackedByteArray(); rgba.resize(CTEX * CTEX * 4)
	var bb := PackedByteArray(); bb.resize(CH * CH)
	var lx := gx; var lz := gz; var lh := gh; var lc := gc; var lw := gw; var lp := gp
	var rng := RandomNumberGenerator.new()
	var w := 0
	for j in range(cj - 1, cj + CH + 1):
		if j < 0 or j >= N: continue
		for i in range(ci - 1, ci + CH + 1):
			if i < 0 or i >= N: continue
			var own := i >= ci and i < ci + CH and j >= cj and j < cj + CH
			var ka := j * V + i
			var kb := ka + 1
			var kd := ka + V
			var kc := kd + 1
			rng.seed = seed_value + ka * 13
			var pa := Vector3(lx[ka], lh[ka], lz[ka])
			var pb := Vector3(lx[kb], lh[kb], lz[kb])
			var pc := Vector3(lx[kc], lh[kc], lz[kc])
			var pd := Vector3(lx[kd], lh[kd], lz[kd])
			var tris: Array
			var ks: Array
			if absf(pa.y - pc.y) <= absf(pb.y - pd.y):
				tris = [pa, pd, pc, pa, pc, pb]
				ks = [ka, kd, kc, ka, kc, kb]
			else:
				tris = [pa, pd, pb, pb, pd, pc]
				ks = [ka, kd, kb, kb, kd, kc]
			for q in 2:
				var a: Vector3 = tris[q * 3]
				var b: Vector3 = tris[q * 3 + 1]
				var d: Vector3 = tris[q * 3 + 2]
				var k0: int = ks[q * 3]
				var k1: int = ks[q * 3 + 1]
				var k2: int = ks[q * 3 + 2]
				var nn := (b - a).cross(d - a).normalized()
				var mid := (a + b + d) / 3.0
				var co := (lc[k0] + lc[k1] + lc[k2]) / 3.0
				var wd := (lw[k0] + lw[k1] + lw[k2]) / 3.0
				var pdist := (lp[k0] + lp[k1] + lp[k2]) / 3.0
				var bi := _biome(mid.x, mid.z, mid.y, co, wd)
				if own and q == 0:
					bb[(j - cj) * CH + (i - ci)] = bi
				var r1 := rng.randf()
				var res := _tri_colour(bi, mid, nn.y, pdist, wd, r1)
				if own:
					vs[w] = a; vs[w + 1] = d; vs[w + 2] = b
					ns[w] = nn; ns[w + 1] = nn; ns[w + 2] = nn
					var fc := Color(res.r, res.g, res.b)
					cs[w] = fc; cs[w + 1] = fc; cs[w + 2] = fc
					w += 3
				# bake into the 0.5 m maps
				var x0 := maxi(0, int(ceilf((minf(a.x, minf(b.x, d.x)) - ox) / TEXEL - 0.5)))
				var x1 := mini(CTEX - 1, int(floorf((maxf(a.x, maxf(b.x, d.x)) - ox) / TEXEL - 0.5)))
				var z0 := maxi(0, int(ceilf((minf(a.z, minf(b.z, d.z)) - oz) / TEXEL - 0.5)))
				var z1 := mini(CTEX - 1, int(floorf((maxf(a.z, maxf(b.z, d.z)) - oz) / TEXEL - 0.5)))
				if x0 > x1 or z0 > z1: continue
				var den := (b.z - d.z) * (a.x - d.x) + (d.x - b.x) * (a.z - d.z)
				if absf(den) < 1e-6: continue
				var ua := (b.z - d.z) / den
				var ub := (d.x - b.x) / den
				var va := (d.z - a.z) / den
				var vb := (a.x - d.x) / den
				var cr := int(clampf(res.r, 0, 1) * 255)
				var cg := int(clampf(res.g, 0, 1) * 255)
				var cb := int(clampf(res.b, 0, 1) * 255)
				var ca := int(clampf(res.a, 0, 1) * 255)
				for tz in range(z0, z1 + 1):
					var pz := oz + (tz + 0.5) * TEXEL - d.z
					for tx in range(x0, x1 + 1):
						var px := ox + (tx + 0.5) * TEXEL - d.x
						var w0 := ua * px + ub * pz
						var w1 := va * px + vb * pz
						var w2 := 1.0 - w0 - w1
						if w0 < -0.001 or w1 < -0.001 or w2 < -0.001: continue
						var t := tz * CTEX + tx
						hm[t] = w0 * a.y + w1 * b.y + w2 * d.y
						t *= 4
						rgba[t] = cr; rgba[t + 1] = cg; rgba[t + 2] = cb; rgba[t + 3] = ca
	results[idx] = {"v": vs, "n": ns, "c": cs, "h": hm, "rgba": rgba, "bio": bb}


## Triangle colour; alpha carries grass density.
func _tri_colour(bi: int, m: Vector3, ny: float, pdist: float, wd: float, r: float) -> Color:
	var tone := _n_tone.get_noise_2d(m.x, m.z) * 0.5 + 0.5
	var c: Color
	var g := 1.0
	match bi:
		B.MEADOW: c = Color("86c440").lerp(Color("a6d04c"), tone)
		B.FOREST: c = Color("5fa43a").lerp(Color("78b540"), tone); g = 0.8
		B.PINE: c = Color("5a9a48").lerp(Color("74a84c"), tone); g = 0.65
		B.AUTUMN: c = Color("cfa93f").lerp(Color("b4b446"), tone); g = 0.9
		B.BLOSSOM:
			c = Color("8fcf62").lerp(Color("a9d977"), tone)
			if r > 0.8: c = c.lerp(Color("ffc4d8"), 0.55)
		B.BEACH: c = Color("f3dca0").lerp(Color("f9e8b8"), tone); g = 0.0
		B.WETLAND: c = Color("6fae42").lerp(Color("8abb4c"), tone); g = 1.0
		B.HIGHLAND: c = Color("8fab5c").lerp(Color("a3a878"), tone); g = 0.4
		B.SNOW: c = Color("f1f6fa").lerp(Color("dfeaf3"), tone); g = 0.0
		B.YARD: c = yard_a.lerp(yard_b, clampf(tone * 1.5 - 0.35, 0, 1)); g = 0.55
		_:
			c = Color("e6d59a").lerp(Color("4f8f8a"), clampf(-m.y / 5.0, 0, 1)); g = 0.0
	if bi == B.WETLAND and m.y < 0.5:
		c = c.lerp(Color("c9b57c"), 0.7); g = 0.15
	# rock on steep ground
	var steep := smoothstep(0.80, 0.68, ny)
	if steep > 0.0 and bi != B.SEABED:
		var rk := Color("a08c78").lerp(Color("8b817b"), tone)
		if bi == B.SNOW: rk = Color("8f939b")
		if r * 0.35 + steep > 0.45:
			c = rk; g = 0.0
	elif pdist < 1.25 and bi != B.SEABED and bi != B.SNOW:
		c = Color("d2a970").lerp(Color("c19a62"), tone); g = 0.0
	elif pdist < 2.3 and r > 0.45 and bi != B.SEABED:
		c = c.lerp(Color("cdaa6c"), 0.6); g = 0.3
	var k := 0.955 + r * 0.09
	return Color(c.r * k, c.g * k, c.b * k, g)


func finish_maps(results: Array) -> void:
	hmap.resize(TEX * TEX)
	bio.resize(N * N)
	himg = Image.create(TEX, TEX, false, Image.FORMAT_RF)
	cimg = Image.create(TEX, TEX, false, Image.FORMAT_RGBA8)
	for idx in results.size():
		var r: Dictionary = results[idx]
		var cx := idx % CHUNKS
		var cz := idx / CHUNKS
		var hs := Image.create_from_data(CTEX, CTEX, false, Image.FORMAT_RF, (r.h as PackedFloat32Array).to_byte_array())
		var cs := Image.create_from_data(CTEX, CTEX, false, Image.FORMAT_RGBA8, r.rgba)
		var at := Vector2i(cx * CTEX, cz * CTEX)
		himg.blit_rect(hs, Rect2i(0, 0, CTEX, CTEX), at)
		cimg.blit_rect(cs, Rect2i(0, 0, CTEX, CTEX), at)
		var bb: PackedByteArray = r.bio
		for j in CH:
			for i in CH:
				bio[(cz * CH + j) * N + cx * CH + i] = bb[j * CH + i]
	hmap = himg.get_data().to_float32_array()


# ---------------------------------------------------------------- plants

const SPACING_TREE := 3.7
const SPACING_BUSH := 2.2
const SPACING_FLOWER := 1.25

## Runs on a worker. results[idx] = {species: [Array[Transform3D], PackedColorArray]}
func scatter_chunk(idx: int, results: Array) -> void:
	var cx := idx % CHUNKS
	var cz := idx / CHUNKS
	var ox := cx * CHUNK_M - HALF
	var oz := cz * CHUNK_M - HALF
	var out := {}
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value * 17 + idx * 991
	# --- trees and boulders
	var cnt := int(CHUNK_M / SPACING_TREE)
	var sp := CHUNK_M / cnt
	for j in cnt:
		for i in cnt:
			var x := ox + (i + rng.randf_range(0.12, 0.88)) * sp
			var z := oz + (j + rng.randf_range(0.12, 0.88)) * sp
			var roll := rng.randf()
			var pick := rng.randf()
			var h := height_at(x, z)
			var b := biome_at(x, z)
			if b == B.YARD or _grid(gp, x, z) < 2.6: continue
			if x * x + z * z < 44.0 * 44.0: continue
			var clump := _n_patch.get_noise_2d(x * 0.7, z * 0.7)
			var ny := normal_at(x, z).y
			var id := ""
			var s := rng.randf_range(0.82, 1.25)
			if ny < 0.74:
				if roll < 0.10 and h > 0.4: id = ["rock_a", "rock_c", "rock_b"][int(pick * 2.99)]; s *= 1.1
			else:
				match b:
					B.MEADOW:
						if roll < 0.055 + clump * 0.10: id = ["oak_a", "oak_b", "apple", "oak_c"][int(pick * 3.99)]
						elif roll > 0.985: id = "rock_moss"
					B.FOREST:
						if roll < 0.52 + clump * 0.45: id = ["oak_a", "oak_b", "oak_c", "birch_a", "birch_b"][int(pick * 4.99)]
						elif roll > 0.975: id = ["rock_moss", "log", "stump"][int(pick * 2.99)]
					B.PINE:
						if roll < 0.56 + clump * 0.45: id = ["pine_a", "pine_b", "pine_c", "pine_a"][int(pick * 3.99)]
						elif roll > 0.965: id = ["rock_moss", "log", "rock_a"][int(pick * 2.99)]
					B.AUTUMN:
						if roll < 0.42 + clump * 0.45: id = ["maple_o", "maple_r", "maple_y", "maple_o", "birch_b"][int(pick * 4.99)]
						elif roll > 0.98: id = ["log", "stump", "rock_a"][int(pick * 2.99)]
					B.BLOSSOM:
						if roll < 0.32 + clump * 0.4: id = ["cherry_a", "cherry_b"][int(pick * 1.99)]
						elif roll > 0.985: id = "rock_moss"
					B.BEACH:
						if h > 0.55 and roll < 0.1 + clump * 0.14: id = ["palm_a", "palm_b"][int(pick * 1.99)]
						elif roll > 0.985: id = ["rock_a", "driftwood"][int(pick * 1.99)]
					B.WETLAND:
						if h > 0.6 and roll < 0.13: id = "willow" if pick < 0.7 else "birch_a"
						elif roll > 0.955: id = "rock_moss"
					B.HIGHLAND:
						if roll < 0.10 + clump * 0.12: id = ["pine_c", "pine_a"][int(pick * 1.99)]
						elif roll > 0.9: id = ["rock_c", "rock_a", "rock_b"][int(pick * 2.99)]
					B.SNOW:
						if roll < 0.09: id = "snowpine"
						elif roll > 0.94: id = "rock_snow"
					B.SEABED:
						if h > -3.5 and roll > 0.985: id = ["rock_a", "rock_c"][int(pick * 1.99)]
			if id != "":
				_put(out, id, Vector3(x, h - 0.06, z), s, rng)
				if id == "apple": _put_same(out, "apple", "apple_fruit")
	# --- undergrowth
	cnt = int(CHUNK_M / SPACING_BUSH)
	sp = CHUNK_M / cnt
	for j in cnt:
		for i in cnt:
			var x := ox + (i + rng.randf()) * sp
			var z := oz + (j + rng.randf()) * sp
			var roll := rng.randf()
			var pick := rng.randf()
			if roll > 0.42: continue
			var b := biome_at(x, z)
			if b == B.YARD or _grid(gp, x, z) < 1.9: continue
			if x * x + z * z < 41.0 * 41.0: continue
			var h := height_at(x, z)
			if normal_at(x, z).y < 0.76: continue
			var clump := _n_patch.get_noise_2d(x + 300.0, z) * 0.5 + 0.5
			var id := ""
			match b:
				B.MEADOW:
					if roll < 0.035: id = ["bush_a", "bush_flower", "bush_b", "berry"][int(pick * 3.99)]
					elif roll < 0.10: id = "tallgrass"
					elif roll < 0.106: id = "pebbles"
				B.FOREST:
					if roll < 0.17 * clump * 1.6: id = "fern"
					elif roll < 0.19: id = ["bush_a", "berry", "bush_b"][int(pick * 2.99)]
					elif roll < 0.215: id = ["mush_red", "mush_brown"][int(pick * 1.99)]
				B.PINE:
					if roll < 0.10 * clump * 1.6: id = "fern"
					elif roll < 0.11: id = "berry"
					elif roll < 0.135: id = ["mush_brown", "mush_red"][int(pick * 1.99)]
					elif roll < 0.15: id = "pebbles"
				B.AUTUMN:
					if roll < 0.03: id = "bush_b"
					elif roll < 0.055: id = ["mush_brown", "pumpkin", "pumpkin"][int(pick * 2.99)]
					elif roll < 0.12: id = "tallgrass"
				B.BLOSSOM:
					if roll < 0.05: id = "bush_flower"
					elif roll < 0.10: id = "tallgrass"
				B.BEACH:
					if roll < 0.016: id = "shell"
					elif roll < 0.026: id = "starfish"
					elif roll < 0.034: id = "pebbles"
					elif h > 1.0 and roll < 0.09: id = "tallgrass"
				B.WETLAND:
					if h < 1.3 and roll < 0.34: id = "reeds"
					elif roll < 0.06: id = "fern"
					elif roll < 0.075: id = "bush_a"
				B.HIGHLAND:
					if roll < 0.05: id = "pebbles"
					elif roll < 0.10: id = "tallgrass"
				B.SEABED:
					var wd := _grid(gw, x, z)
					if wd < 6.0 and h > -1.0 and roll < 0.10:
						_put(out, "lily", Vector3(x, 0.03, z), rng.randf_range(0.9, 1.6), rng)
					elif wd < 6.0 and h > -0.5 and roll < 0.3: id = "reeds"
			if id != "":
				_put(out, id, Vector3(x, h - 0.03, z), rng.randf_range(0.8, 1.35), rng)
				if id == "berry": _put_same(out, "berry", "berry_fruit")
	# --- flowers grow in drifts
	cnt = int(CHUNK_M / SPACING_FLOWER)
	sp = CHUNK_M / cnt
	for j in cnt:
		for i in cnt:
			var x := ox + (i + rng.randf()) * sp
			var z := oz + (j + rng.randf()) * sp
			var roll := rng.randf()
			if roll > 0.55: continue
			var b := biome_at(x, z)
			if b == B.BEACH or b >= B.SNOW or b == B.PINE: continue
			if _grid(gp, x, z) < 1.6 or x * x + z * z < 40.0 * 40.0: continue
			var pn := _n_patch.get_noise_2d(x * 1.3, z * 1.3)
			var dens := clampf((pn - 0.12) * 2.4, 0.0, 1.0)
			match b:
				B.BLOSSOM: dens = clampf(dens + 0.10, 0, 1)
				B.FOREST: dens *= 0.4
				B.HIGHLAND: dens *= 0.35
				B.AUTUMN: dens *= 0.45
			if roll > dens * 0.55: continue
			if normal_at(x, z).y < 0.8: continue
			var kind := _n_tone.get_noise_2d(x * 0.35 + 900.0, z * 0.35)
			var id := "daisy"
			if kind < -0.28: id = "lavender"
			elif kind < -0.05: id = "poppy"
			elif kind < 0.12: id = "daisy"
			elif kind < 0.30: id = "tulip"
			else: id = "sunflower" if rng.randf() < 0.4 else "daisy"
			_put(out, id, Vector3(x, height_at(x, z) - 0.02, z), rng.randf_range(1.1, 1.8) if id != "sunflower" else rng.randf_range(0.8, 1.2), rng)
	results[idx] = out


func _put(out: Dictionary, id: String, p: Vector3, s: float, rng: RandomNumberGenerator) -> void:
	if not out.has(id):
		out[id] = [[], PackedColorArray()]
	var b := Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * s)
	if id.begins_with("rock"):
		b = b * Basis(Vector3.RIGHT, rng.randf_range(-0.25, 0.25))
	out[id][0].append(Transform3D(b, p))
	var k := rng.randf_range(0.9, 1.08)
	out[id][1].append(Color(k * rng.randf_range(0.96, 1.05), k, k * rng.randf_range(0.94, 1.04), 1.0))


func _put_same(out: Dictionary, src: String, id: String) -> void:
	if not out.has(id):
		out[id] = [[], PackedColorArray()]
	out[id][0].append(out[src][0][-1])
	out[id][1].append(Color.WHITE)


# ---------------------------------------------------------------- treasure

func place_treasure() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value + 4242
	var tries := 0
	# one on the summit, one in the middle of each lake's shore, the rest spread out
	var best := Vector3(mtn.x, -99, mtn.y)
	for k in 300:
		var p := mtn + Vector2.from_angle(rng.randf() * TAU) * rng.randf() * 60.0
		var h := height_at(p.x, p.y)
		if h > best.y: best = Vector3(p.x, h, p.y)
	seeds.append(best)
	while seeds.size() < 16 and tries < 6000:
		tries += 1
		var p := Vector2.from_angle(rng.randf() * TAU) * rng.randf_range(62.0, 205.0)
		var h := height_at(p.x, p.y)
		if h < 0.6 or normal_at(p.x, p.y).y < 0.82: continue
		var ok := true
		for s in seeds:
			if Vector2(s.x, s.z).distance_to(p) < 46.0 - tries * 0.005: ok = false; break
		if ok: seeds.append(Vector3(p.x, h, p.y))
	tries = 0
	while crates.size() < 7 and tries < 4000:
		tries += 1
		var p := Vector2.from_angle(rng.randf() * TAU) * rng.randf_range(70.0, 195.0)
		var h := height_at(p.x, p.y)
		if h < 0.8 or normal_at(p.x, p.y).y < 0.88: continue
		var ok := true
		for s in seeds:
			if Vector2(s.x, s.z).distance_to(p) < 14.0: ok = false; break
		for s in crates:
			if Vector2(s.x, s.z).distance_to(p) < 60.0: ok = false; break
		if ok: crates.append(Vector3(p.x, h, p.y))
