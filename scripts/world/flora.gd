class_name Flora
extends Node3D
## Instanced plants and rocks per chunk, their colliders, wild food picking and clearing.

## trunk/boulder colliders: [radius, height]
const COLLIDE := {
	"oak_a": [0.36, 3.0], "oak_b": [0.4, 3.0], "oak_c": [0.32, 2.6], "apple": [0.3, 2.4], "maple_o": [0.36, 3.0], "maple_r": [0.34, 3.0], "maple_y": [0.36, 3.0],
	"cherry_a": [0.32, 2.4], "cherry_b": [0.32, 2.4], "birch_a": [0.22, 3.6], "birch_b": [0.22, 3.6], "pine_a": [0.3, 3.4], "pine_b": [0.34, 4.0], "pine_c": [0.26, 2.6],
	"snowpine": [0.3, 3.2], "palm_a": [0.24, 3.0], "palm_b": [0.24, 3.0], "willow": [0.42, 3.0],
	"rock_a": [0.75, 0.9], "rock_b": [0.6, 1.2], "rock_c": [1.25, 1.65], "rock_moss": [0.9, 1.0], "rock_snow": [0.95, 1.15], "stump": [0.4, 0.55], "log": [0.42, 0.6],
}
## Wild food the player can pick. fruit = overlay species that vanishes until it regrows.
const PICK := {
	"apple": {"name": "Wild apples", "verb": "Pick", "hearts": 4, "fruit": "apple_fruit", "r": 1.9, "y": 2.3, "regrow": 240.0},
	"berry": {"name": "Wild berries", "verb": "Pick", "hearts": 3, "fruit": "berry_fruit", "r": 0.8, "y": 0.5, "regrow": 180.0},
	"mush_red": {"name": "Toadstool", "verb": "Admire", "hearts": 1, "fruit": "", "r": 0.35, "y": 0.2, "regrow": 200.0},
	"mush_brown": {"name": "Mushrooms", "verb": "Pick", "hearts": 2, "fruit": "", "r": 0.35, "y": 0.2, "regrow": 200.0},
	"pumpkin": {"name": "Wild pumpkin", "verb": "Pick", "hearts": 5, "fruit": "", "r": 0.45, "y": 0.25, "regrow": 260.0},
}
const FAR := {"bush_a": 150.0, "bush_b": 150.0, "bush_flower": 150.0, "berry": 150.0, "berry_fruit": 110.0, "rock_a": 0.0, "rock_b": 0.0, "rock_c": 0.0,
	"rock_moss": 0.0, "rock_snow": 0.0, "log": 170.0, "stump": 150.0, "reeds": 120.0, "driftwood": 160.0, "apple_fruit": 130.0, "sunflower": 110.0}

const TREES := ["oak_a", "oak_b", "oak_c", "apple", "maple_o", "maple_r", "maple_y", "cherry_a", "cherry_b", "birch_a", "birch_b", "pine_a", "pine_b", "pine_c", "snowpine", "palm_a", "palm_b", "willow"]


class Patch:
	var id: String
	var chunk: int
	var mm: MultiMesh
	var node: MultiMeshInstance3D
	var xf: Array
	var tint: PackedColorArray
	var alive := PackedByteArray()
	var shape := PackedInt32Array()
	var pick_shape := PackedInt32Array()


var chunks: Array[Dictionary] = []      # species id -> Patch
var bodies: Array[RID] = []
var picks: Array[RID] = []
var body_ref: Array = []                # per chunk: shape index -> [Patch, instance]
var pick_ref: Array = []
var chunk_of := {}                      # body RID -> chunk
var regrow: Array = []                  # [time_left, Patch, index]
var removed := []                       # player-cleared plants, for saving
var _shapes := {}
var _far_scale := 1.0
var _far: Array[MultiMeshInstance3D] = []
var _far_old := true                    # trees changed since the stand-ins were made
var _near := true


func build(results: Array) -> void:
	var space := get_world_3d().space
	for idx in results.size():
		var res: Dictionary = results[idx]
		var reg := {}
		var body := PhysicsServer3D.body_create()
		PhysicsServer3D.body_set_mode(body, PhysicsServer3D.BODY_MODE_STATIC)
		PhysicsServer3D.body_set_collision_layer(body, DB.L_WORLD)
		PhysicsServer3D.body_set_collision_mask(body, 0)
		var pick := PhysicsServer3D.body_create()
		PhysicsServer3D.body_set_mode(pick, PhysicsServer3D.BODY_MODE_STATIC)
		PhysicsServer3D.body_set_collision_layer(pick, DB.L_INTERACT)
		PhysicsServer3D.body_set_collision_mask(pick, 0)
		var refs := []
		var prefs := []
		var origin := Vector3((idx % WorldData.CHUNKS) * WorldData.CHUNK_M - WorldData.HALF, -10, (idx / WorldData.CHUNKS) * WorldData.CHUNK_M - WorldData.HALF)
		for id: String in res:
			var p := Patch.new()
			p.id = id
			p.chunk = idx
			p.xf = res[id][0]
			p.tint = res[id][1]
			var cols: PackedColorArray = res[id][1]
			var n := p.xf.size()
			p.alive.resize(n); p.alive.fill(1)
			p.shape.resize(n); p.shape.fill(-1)
			p.pick_shape.resize(n); p.pick_shape.fill(-1)
			var mm := MultiMesh.new()
			mm.transform_format = MultiMesh.TRANSFORM_3D
			mm.use_colors = true
			mm.mesh = FloraMeshes.get_mesh(id)
			mm.instance_count = n
			for i in n:
				mm.set_instance_transform(i, p.xf[i])
				mm.set_instance_color(i, cols[i])
			p.mm = mm
			var mi := MultiMeshInstance3D.new()
			mi.multimesh = mm
			mi.custom_aabb = AABB(origin - Vector3(4, 0, 4), Vector3(WorldData.CHUNK_M + 8, 75, WorldData.CHUNK_M + 8))
			p.node = mi
			_apply_range(p)
			add_child(mi)
			reg[id] = p
			if COLLIDE.has(id):
				for i in n:
					var t: Transform3D = p.xf[i]
					var s := t.basis.get_scale().y
					var dim: Array = COLLIDE[id]
					var shp := _shape(dim[0] * s, dim[1] * s)
					var pos := t.origin + Vector3(0, dim[1] * s * 0.5, 0)
					PhysicsServer3D.body_add_shape(body, shp, Transform3D(Basis.IDENTITY, pos))
					p.shape[i] = refs.size()
					refs.append([p, i])
			if PICK.has(id):
				for i in n:
					var t: Transform3D = p.xf[i]
					var s := t.basis.get_scale().y
					PhysicsServer3D.body_add_shape(pick, _sphere(PICK[id].r * s), Transform3D(Basis.IDENTITY, t.origin + Vector3(0, PICK[id].y * s, 0)))
					p.pick_shape[i] = prefs.size()
					prefs.append([p, i])
		for b in [body, pick]: PhysicsServer3D.body_set_state(b, PhysicsServer3D.BODY_STATE_TRANSFORM, global_transform)
		PhysicsServer3D.body_set_space(body, space)
		PhysicsServer3D.body_set_space(pick, space)
		chunks.append(reg)
		bodies.append(body)
		picks.append(pick)
		chunk_of[body] = idx
		chunk_of[pick] = idx
		body_ref.append(refs)
		pick_ref.append(prefs)


func _apply_range(p: Patch) -> void:
	var tree := p.id in TREES
	var end: float = 0.0 if tree else FAR.get(p.id, 78.0)
	if end > 0.0:
		end *= _far_scale
		p.node.visibility_range_end = end + 46.0
		p.node.set_instance_shader_parameter("fade_end", end)
		if end < 100.0 or p.id in ["reeds", "berry_fruit"]:
			p.node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func set_detail(k: float) -> void:
	_far_scale = k
	for c in chunks:
		for id: String in c:
			_apply_range(c[id])


func _shape(r: float, h: float) -> RID:
	var key := Vector2(snappedf(r, 0.08), snappedf(h, 0.3))
	if not _shapes.has(key):
		var s := PhysicsServer3D.cylinder_shape_create()
		PhysicsServer3D.shape_set_data(s, {"radius": maxf(key.x, 0.08), "height": maxf(key.y, 0.3)})
		_shapes[key] = s
	return _shapes[key]


func _sphere(r: float) -> RID:
	var key := "s%.1f" % r
	if not _shapes.has(key):
		var s := PhysicsServer3D.sphere_shape_create()
		PhysicsServer3D.shape_set_data(s, maxf(snappedf(r, 0.1), 0.2))
		_shapes[key] = s
	return _shapes[key]


## Seen from another island every tree is a plain cone or ball, two draw calls for the whole forest.
func set_near(on: bool) -> void:
	_near = on
	for c in chunks:
		for id: String in c: (c[id] as Patch).node.visible = on
	if not on and _far_old: _make_far()
	for n in _far: n.visible = not on


func _make_far() -> void:
	_far_old = false
	for n in _far: n.queue_free()
	_far.clear()
	for cone: bool in [true, false]:
		var xfs: Array[Transform3D] = []
		var cols: Array[Color] = []
		for c in chunks:
			for id: String in c:
				if not id in TREES or cone != (id.begins_with("pine") or id == "snowpine"): continue
				var p: Patch = c[id]
				var look := _look(id)
				var box: AABB = look[0]
				var fit := Transform3D(Basis.from_scale(Vector3(box.size.x, box.size.y * 0.8, box.size.z)), Vector3(box.get_center().x, box.position.y + box.size.y * 0.2, box.get_center().z))
				for i in p.xf.size():
					if p.alive[i] == 0: continue
					xfs.append((p.xf[i] as Transform3D) * fit)
					cols.append((look[1] as Color) * p.tint[i])
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_colors = true
		mm.mesh = _stand_in(cone)
		mm.instance_count = xfs.size()
		for i in xfs.size():
			mm.set_instance_transform(i, xfs[i])
			mm.set_instance_color(i, cols[i])
		var mi := MultiMeshInstance3D.new()
		mi.multimesh = mm
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(mi)
		_far.append(mi)


static var _looks := {}
static var _stands := {}

## Size and average leaf colour of a tree species.
static func _look(id: String) -> Array:
	if not _looks.has(id):
		var mesh: Mesh = FloraMeshes.get_mesh(id)
		var sum := Color(0, 0, 0)
		var n := 0.0
		var box := mesh.get_aabb()
		for s in mesh.get_surface_count():
			var arr := mesh.surface_get_arrays(s)
			var vs: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
			var cs: PackedColorArray = arr[Mesh.ARRAY_COLOR]
			for i in range(0, vs.size(), 3):
				if vs[i].y < box.position.y + box.size.y * 0.45: continue
				sum += cs[i]
				n += 1.0
		var c := sum / maxf(n, 1.0)
		_looks[id] = [box, Color(c.r, c.g, c.b, 1.0)]
	return _looks[id]


## Unit cone or ball standing on y = 0, alpha 0 so the wind leaves it alone.
static func _stand_in(cone: bool) -> ArrayMesh:
	if _stands.has(cone): return _stands[cone]
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(-1)
	st.set_color(Color(1, 1, 1, 0))
	var n := 6
	var rings := [[0.0, 0.5], [1.0, 0.0]] if cone else [[0.0, 0.2], [0.35, 0.5], [0.75, 0.38], [1.0, 0.0]]
	for r in rings.size() - 1:
		for i in n:
			var a := TAU * i / n
			var b := TAU * (i + 1) / n
			var lo: Array = rings[r]
			var hi: Array = rings[r + 1]
			var p0 := Vector3(cos(a) * lo[1], lo[0], sin(a) * lo[1])
			var p1 := Vector3(cos(b) * lo[1], lo[0], sin(b) * lo[1])
			var p2 := Vector3(cos(b) * hi[1], hi[0], sin(b) * hi[1])
			var p3 := Vector3(cos(a) * hi[1], hi[0], sin(a) * hi[1])
			for v: Vector3 in ([p0, p2, p1] if hi[1] == 0.0 else [p0, p2, p1, p0, p3, p2]): st.add_vertex(v)
	st.generate_normals()
	var m := st.commit()
	m.surface_set_material(0, Mats.flora())
	_stands[cone] = m
	return m


func _exit_tree() -> void:
	for r in bodies: PhysicsServer3D.free_rid(r)
	for r in picks: PhysicsServer3D.free_rid(r)
	for k: Variant in _shapes: PhysicsServer3D.free_rid(_shapes[k])
	bodies.clear(); picks.clear(); _shapes.clear()


# ------------------------------------------------------------------ picking

## What is at this ray hit? Returns {} or {name, verb, hearts, patch, index}
func pick_info(rid: RID, shape: int) -> Dictionary:
	if not chunk_of.has(rid): return {}
	var ci: int = chunk_of[rid]
	if rid != picks[ci] or shape >= pick_ref[ci].size(): return {}
	var ref: Array = pick_ref[ci][shape]
	var p: Patch = ref[0]
	if p.alive[ref[1]] != 1: return {}
	var info: Dictionary = PICK[p.id].duplicate()
	info["patch"] = p
	info["index"] = ref[1]
	info["pos"] = global_position + (p.xf[ref[1]] as Transform3D).origin + Vector3(0, info.y, 0)
	return info


func do_pick(info: Dictionary) -> void:
	var p: Patch = info.patch
	var i: int = info.index
	if p.alive[i] != 1: return
	p.alive[i] = 2
	PhysicsServer3D.body_set_shape_disabled(picks[p.chunk], p.pick_shape[i], true)
	if info.fruit != "":
		_hide(chunks[p.chunk][info.fruit], i)
	else:
		_hide(p, i)
	regrow.append([info.regrow, p, i])


func _process(delta: float) -> void:
	for k in range(regrow.size() - 1, -1, -1):
		var r: Array = regrow[k]
		r[0] -= delta
		if r[0] > 0.0: continue
		regrow.remove_at(k)
		var p: Patch = r[1]
		var i: int = r[2]
		if p.alive[i] != 2: continue
		p.alive[i] = 1
		PhysicsServer3D.body_set_shape_disabled(picks[p.chunk], p.pick_shape[i], false)
		var fr: String = PICK[p.id].fruit
		var target: Patch = chunks[p.chunk][fr] if fr != "" else p
		target.mm.set_instance_transform(i, target.xf[i])


func _hide(p: Patch, i: int) -> void:
	p.mm.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ONE * 0.0001), Vector3(p.xf[i].origin.x, -60, p.xf[i].origin.z)))


# ------------------------------------------------------------------ clearing

func _kill(p: Patch, i: int) -> void:
	p.alive[i] = 0
	if p.id in TREES: _far_old = true
	_hide(p, i)
	if p.shape[i] >= 0: PhysicsServer3D.body_set_shape_disabled(bodies[p.chunk], p.shape[i], true)
	if p.pick_shape[i] >= 0: PhysicsServer3D.body_set_shape_disabled(picks[p.chunk], p.pick_shape[i], true)
	if PICK.has(p.id) and PICK[p.id].fruit != "":
		_hide(chunks[p.chunk][PICK[p.id].fruit], i)


## Remove everything inside a rotated rectangle. Returns positions of the bigger plants for effects.
func clear_rect(xf: Transform3D, half: Vector2, margin := 0.35) -> Array[Vector3]:
	var hit: Array[Vector3] = []
	var inv := xf.affine_inverse()
	var r := half.length() + margin + 3.0
	var c := xf.origin
	for cz in range(_ci(c.z - r), _ci(c.z + r) + 1):
		for cx in range(_ci(c.x - r), _ci(c.x + r) + 1):
			var reg: Dictionary = chunks[cz * WorldData.CHUNKS + cx]
			for id: String in reg:
				if id.ends_with("_fruit"): continue
				var p: Patch = reg[id]
				var extra: float = margin + (COLLIDE[id][0] if COLLIDE.has(id) else 0.0)
				for i in p.xf.size():
					if p.alive[i] == 0: continue
					var o: Vector3 = (p.xf[i] as Transform3D).origin
					if absf(o.x - c.x) > r or absf(o.z - c.z) > r: continue
					var l := inv * o
					if absf(l.x) < half.x + extra and absf(l.z) < half.y + extra:
						_kill(p, i)
						if COLLIDE.has(id): hit.append(o)
	return hit


func _ci(v: float) -> int:
	return clampi(int((v + WorldData.HALF) / WorldData.CHUNK_M), 0, WorldData.CHUNKS - 1)


## Trees and rocks under the crosshair in clearing mode.
func solid_info(rid: RID, shape: int) -> Dictionary:
	if not chunk_of.has(rid): return {}
	var ci: int = chunk_of[rid]
	if rid != bodies[ci] or shape >= body_ref[ci].size(): return {}
	var ref: Array = body_ref[ci][shape]
	var p: Patch = ref[0]
	if p.alive[ref[1]] == 0: return {}
	return {"patch": p, "index": ref[1], "pos": global_position + (p.xf[ref[1]] as Transform3D).origin}


func remove_solid(info: Dictionary) -> void:
	var p: Patch = info.patch
	_kill(p, info.index)
	removed.append([p.chunk, p.id, info.index])


func save_data() -> Array:
	return removed


func load_data(list: Array) -> void:
	for r: Array in list:
		var c: int = int(r[0])
		if c < chunks.size() and chunks[c].has(r[1]):
			var p: Patch = chunks[c][r[1]]
			if int(r[2]) < p.xf.size():
				_kill(p, int(r[2]))
				removed.append([c, r[1], int(r[2])])


func counts() -> Dictionary:
	var out := {}
	for c in chunks:
		for id: String in c:
			out[id] = out.get(id, 0) + c[id].xf.size()
	return out
