class_name Slab
extends Building
## Flat floor. The shared foundation code provides the geometry.

func _visual() -> void:
	if ghost:
		var lp := LP.new()
		lp.box(Vector3(0, -0.28, 0), Vector3(6, 0.28, 6), Color("d8d2c4"), 0.05)
		add_child(lp.node())
