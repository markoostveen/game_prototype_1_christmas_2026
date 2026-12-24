class_name Gnome
extends Building

func _visual() -> void:
	var lp := LP.new()
	lp.cyl(Vector3.ZERO, 0.28, 0.2, 0.55, 8, Color("3f7fc4"))
	lp.cyl(Vector3(0, 0.22, 0), 0.27, 0.26, 0.08, 8, Color("3b2a20"))
	for s: float in [-0.12, 0.12]: lp.ball(Vector3(s, 0.06, 0.2), Vector3(0.1, 0.08, 0.15), Color("5a3f2b"), 0)
	lp.ball(Vector3(0, 0.68, 0), Vector3(0.18, 0.17, 0.17), Color("f3c6a0"), 1)
	lp.ball(Vector3(0, 0.56, 0.11), Vector3(0.18, 0.2, 0.1), Color("f7f7f2"), 1)
	lp.ball(Vector3(0, 0.68, 0.18), Vector3.ONE * 0.05, Color("e79a7a"), 0)
	for s: float in [-0.07, 0.07]: lp.cbox(Vector3(s, 0.74, 0.16), Vector3(0.03, 0.04, 0.03), Color("20283a"))
	lp.cone(Vector3(0, 0.78, 0), 0.22, 0.6, 8, Color("e2463c"))
	add_child(lp.node())
	solid(Vector3.ZERO, Vector3(0.5, 1.2, 0.5))
