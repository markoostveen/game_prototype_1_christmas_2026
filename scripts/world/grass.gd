class_name Grass
extends Node3D
## Two wrap-around rings of grass tufts that follow the camera on the GPU.

var near_ring: MultiMeshInstance3D
var far_ring: MultiMeshInstance3D
var _mats: Array[ShaderMaterial] = []


func setup(height_tex: Texture2D, ground_tex: Texture2D, origin := Vector2.ZERO) -> void:
	near_ring = _ring(_tuft(6, 0.34, 0.055, true), 46.0, 0.36, -1.0, 23.0, 1.0, height_tex, ground_tex, 1)
	far_ring = _ring(_tuft(4, 0.42, 0.13, false), 150.0, 0.95, 21.0, 74.0, 1.05, height_tex, ground_tex, 2)

	for m in _mats: m.set_shader_parameter("origin_xz", origin)

func set_density(level: int) -> void:
	near_ring.visible = level > 0
	far_ring.visible = level > 0
	for r: MultiMeshInstance3D in [near_ring, far_ring]:
		var mm := r.multimesh
		mm.visible_instance_count = int(mm.instance_count * [0.0, 0.4, 0.7, 1.0][clampi(level, 0, 3)])


func _tuft(blades: int, h: float, w: float, fine: bool) -> ArrayMesh:
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	var v := PackedVector3Array()
	var uv := PackedVector2Array()
	for i in blades:
		var a := TAU * i / blades + rng.randf() * 0.8
		var d := Vector3(cos(a), 0, sin(a))
		var s := Vector3(-d.z, 0, d.x) * w
		var b := d * rng.randf_range(0.04, 0.17)
		var hh := h * rng.randf_range(0.7, 1.25)
		var lean := d * hh * rng.randf_range(0.15, 0.5)
		if fine:
			var m := b + lean * 0.35 + Vector3(0, hh * 0.55, 0)
			var t := b + lean + Vector3(0, hh, 0)
			for q: Array in [[b - s * 0.5, 0.0], [b + s * 0.5, 0.0], [m + s * 0.36, 0.55], [b - s * 0.5, 0.0], [m + s * 0.36, 0.55], [m - s * 0.36, 0.55], [m - s * 0.36, 0.55], [m + s * 0.36, 0.55], [t, 1.0]]:
				v.append(q[0]); uv.append(Vector2(0, q[1]))
		else:
			for q: Array in [[b - s * 0.5, 0.0], [b + s * 0.5, 0.0], [b + lean + Vector3(0, hh, 0), 1.0]]:
				v.append(q[0]); uv.append(Vector2(0, q[1]))
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = v
	arr[Mesh.ARRAY_TEX_UV] = uv
	var nn := PackedVector3Array()
	nn.resize(v.size())
	nn.fill(Vector3.UP)
	arr[Mesh.ARRAY_NORMAL] = nn
	var m2 := ArrayMesh.new()
	m2.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	return m2


func _ring(mesh: ArrayMesh, tile: float, spacing: float, inner: float, outer: float, bs: float, htex: Texture2D, gtex: Texture2D, s: int) -> MultiMeshInstance3D:
	var mat := ShaderMaterial.new()
	mat.shader = load("res://shaders/grass.gdshader")
	mat.set_shader_parameter("height_tex", htex)
	mat.set_shader_parameter("ground_tex", gtex)
	mat.set_shader_parameter("world_size", WorldData.SIZE)
	mat.set_shader_parameter("tile", tile)
	mat.set_shader_parameter("fade_in", inner)
	mat.set_shader_parameter("fade_out", outer)
	mat.set_shader_parameter("blade_scale", bs)
	_mats.append(mat)
	var n := int(tile / spacing)
	var sp := tile / n
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = mesh
	mm.instance_count = n * n
	var rng := RandomNumberGenerator.new()
	rng.seed = s
	# shuffled so that lowering visible_instance_count thins evenly
	var order := range(n * n)
	for i in range(n * n - 1, 0, -1):
		var j := rng.randi() % (i + 1)
		var tmp: int = order[i]; order[i] = order[j]; order[j] = tmp
	var buf := PackedFloat32Array()
	buf.resize(n * n * 12)
	for k in n * n:
		var c: int = order[k]
		var x := (c % n + rng.randf()) * sp - tile * 0.5
		var z := (c / n + rng.randf()) * sp - tile * 0.5
		var a := rng.randf() * TAU
		var sc := rng.randf_range(0.75, 1.3)
		var o := k * 12
		buf[o] = cos(a) * sc; buf[o + 2] = sin(a) * sc; buf[o + 3] = x
		buf[o + 5] = sc
		buf[o + 8] = -sin(a) * sc; buf[o + 10] = cos(a) * sc; buf[o + 11] = z
	mm.buffer = buf
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.top_level = true               # the shader places the tufts in scene coordinates
	mi.custom_aabb = AABB(Vector3(-3000, -50, -3000), Vector3(6000, 200, 6000))
	add_child(mi)
	return mi
