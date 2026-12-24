class_name Ramp
extends Building
## Rises 2 m towards -Z.

func _visual() -> void:
	var lp := LP.new()
	lp.at(Vector3.ZERO, Vector3(0, 90, 0))
	lp.prism(Vector3.ZERO, PackedVector2Array([Vector2(-3, 0), Vector2(3, 0), Vector2(3, 2)]), 6.0, Color("b9b2a3"), Color("d8d2c4"))
	lp.end()
	for i in 6: lp.cbox(Vector3(0, 0.2 + i * 0.333, 2.5 - i), Vector3(5.4, 0.06, 0.14), Color("f3c94b"))
	add_child(lp.node())
	if ghost: return
	var body := StaticBody3D.new()
	body.collision_layer = DB.L_SLAB
	body.collision_mask = 0
	body.set_meta("building", self)
	body.set_meta("surface", "stone")
	var cs := CollisionShape3D.new()
	var sh := ConvexPolygonShape3D.new()
	sh.points = PackedVector3Array([Vector3(-3, 0, 3), Vector3(3, 0, 3), Vector3(-3, 0, -3), Vector3(3, 0, -3), Vector3(-3, 2, -3), Vector3(3, 2, -3)])
	cs.shape = sh
	body.add_child(cs)
	add_child(body)
