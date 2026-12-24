class_name ItemRenderer
extends Node3D
## Draws everything riding on belts: one MultiMesh per item kind, refilled every frame.

const RANGE := 130.0
var factory: Factory
var _mm: Array[MultiMesh] = []
var _buf: Array[PackedFloat32Array] = []
var _cnt := PackedInt32Array()


func setup(f: Factory) -> void:
	factory = f
	for id in DB.item_ids:
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = ItemMeshes.get_mesh(id)
		mm.instance_count = 64
		mm.visible_instance_count = 0
		var n := MultiMeshInstance3D.new()
		n.multimesh = mm
		n.custom_aabb = AABB(Vector3(-300, -20, -300), Vector3(600, 200, 600))
		add_child(n)
		_mm.append(mm)
		var b := PackedFloat32Array()
		b.resize(64 * 12)
		_buf.append(b)
	_cnt.resize(_mm.size())


func draw(cam: Camera3D, frac: float) -> void:
	_cnt.fill(0)
	var eye := cam.global_position
	var fwd := -cam.global_transform.basis.z
	var lead := frac / Engine.physics_ticks_per_second
	for t in factory.belts:
		var n := t.items.size()
		if n == 0: continue
		var c := t.aabb.get_center() - eye
		var r := t.aabb.size.length() * 0.5
		if c.length() - r > RANGE or c.dot(fwd) < -r - 4.0: continue
		var ext := 0.0 if t.stalled else t.speed * lead
		var pts := t.path.pts
		var bases := t.path.bases
		var ds := t.path.ds
		var last := pts.size() - 1.001
		for k in n:
			var f := minf((t.pos[k] + ext) / ds, last)
			var i := int(f)
			var p := pts[i].lerp(pts[i + 1], f - i)
			var b := bases[i]
			var it := t.items[k]
			var m := _cnt[it]
			if m * 12 >= _buf[it].size(): _buf[it].resize(_buf[it].size() * 2)
			var a := _buf[it]
			var o := m * 12
			a[o] = b.x.x; a[o + 1] = b.y.x; a[o + 2] = b.z.x; a[o + 3] = p.x
			a[o + 4] = b.x.y; a[o + 5] = b.y.y; a[o + 6] = b.z.y; a[o + 7] = p.y
			a[o + 8] = b.x.z; a[o + 9] = b.y.z; a[o + 10] = b.z.z; a[o + 11] = p.z
			_buf[it] = a
			_cnt[it] = m + 1
	for i in _mm.size():
		var mm := _mm[i]
		if _cnt[i] > 0:
			if mm.instance_count * 12 != _buf[i].size(): mm.instance_count = _buf[i].size() / 12
			mm.buffer = _buf[i]
		mm.visible_instance_count = _cnt[i]
