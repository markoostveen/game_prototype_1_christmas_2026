class_name GoldenCarrot
extends Building

func _visual() -> void:
	var lp := LP.new()
	lp.box(Vector3.ZERO, Vector3(2.6, 0.5, 2.6), Color("e4dfd2"), 0.08)
	lp.box(Vector3(0, 0.5, 0), Vector3(1.9, 1.1, 1.9), Color("d5cfc0"), 0.08)
	lp.prism(Vector3(0, 1.05, 0.96), LP.heart_poly(0.3), 0.08, Color("ff5d7d"))
	add_child(lp.node())
	var c := LP.new()
	ItemMeshes.carrot_shape(c, 0.8, 3.6, 10)
	for k in 6:
		var d := Vector3(cos(TAU * k / 6.0), 0, sin(TAU * k / 6.0))
		c.tube([Vector3(0, 3.5, 0), Vector3(0, 4.0, 0) + d * 0.25, Vector3(0, 4.5, 0) + d * 0.7], 0.13, 5, Color.WHITE, 0.03)
	for i in c.c.size(): c.c[i] = Color("ffc93c")
	var n := c.node(Mats.metal())
	n.position.y = 1.6
	add_child(n)
	solid(Vector3.ZERO, Vector3(2.4, 5, 2.4))
