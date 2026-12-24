class_name FlowerBox
extends Building

func _visual() -> void:
	var lp := LP.new()
	lp.box(Vector3.ZERO, Vector3(2.2, 0.5, 0.8), Color("b98552"), 0.05)
	lp.box(Vector3(0, 0.46, 0), Vector3(2.0, 0.08, 0.62), Color("5a3f2b"))
	add_child(lp.node())
	for i in 6:
		var m := MeshInstance3D.new()
		m.mesh = FloraMeshes.get_mesh(["tulip", "daisy", "poppy", "lavender", "tulip", "daisy"][i])
		m.position = Vector3(-0.85 + i * 0.34, 0.52, 0.1 * (1 if i % 2 else -1))
		m.scale = Vector3.ONE * 1.2
		add_child(m)
	solid(Vector3.ZERO, Vector3(2.2, 0.6, 0.8))
