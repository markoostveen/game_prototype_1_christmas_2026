class_name PicnicTable
extends Building

func _visual() -> void:
	var lp := LP.new()
	var w := Color("c39257")
	for i in 4: lp.box(Vector3(0, 0.8, -0.42 + i * 0.28), Vector3(2.2, 0.08, 0.25), LP.shade(w, 0.94 + 0.05 * (i % 2)), 0.02)
	for s: float in [-0.85, 0.85]:
		lp.box(Vector3(0, 0.45, s), Vector3(2.2, 0.08, 0.32), w, 0.02)
		lp.bar(Vector3(s, 0, 0.85), Vector3(s, 0.8, -0.2), 0.06, 4, LP.shade(w, 0.8))
		lp.bar(Vector3(s, 0, -0.85), Vector3(s, 0.8, 0.2), 0.06, 4, LP.shade(w, 0.8))
	add_child(lp.node())
	var b := MeshInstance3D.new()
	b.mesh = ItemMeshes.get_mesh("bread")
	b.position = Vector3(0.3, 0.88, 0)
	add_child(b)
	solid(Vector3.ZERO, Vector3(2.2, 0.9, 1.9))
