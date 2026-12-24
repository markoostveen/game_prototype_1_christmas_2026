class_name Well
extends Station
## Fills water bottles. Faster near open water.

var tank: MeshInstance3D
var bottle: MeshInstance3D
var _arm: Node3D
var drip: GPUParticles3D


func on_placed() -> void:
	if factory.world: site = 1.5 if factory.world.data.water_distance(global_position.x, global_position.z) < 14.0 else 1.0


func info() -> Array:
	return [["Water nearby", "+50%" if site > 1.0 else "none"]]


func _visual() -> void:
	set_meta("at_speed", Vector3(-1.3, 0, -1.5))
	set_meta("at_yield", Vector3(1.4, 0, -1.5))
	var lp := LP.new()
	var stone := Color("aaa59b")
	for r in 3:
		for k in 9:
			lp.at(Vector3(-0.5, 0.1 + r * 0.27, -0.4), Vector3(0, k * 40 + r * 20, 0))
			lp.box(Vector3(0.95, 0, 0), Vector3(0.3, 0.26, 0.64), LP.shade(stone, 0.9 + 0.05 * ((k * 3 + r) % 4)), 0.05)
			lp.end()
	lp.cyl(Vector3(-0.5, 0.3, -0.4), 0.85, 0.85, 0.3, 10, Color("3f9fd4"))
	for s: float in [-1.0, 1.0]: lp.box(Vector3(-0.5 + s * 0.95, 0.1, -0.4), Vector3(0.16, 2.8, 0.16), Color("a8764a"), 0.03)
	lp.at(Vector3(-0.5, 2.75, -0.4), Vector3(0, 90, 0))
	lp.prism(Vector3.ZERO, PackedVector2Array([Vector2(-1.2, 0), Vector2(1.2, 0), Vector2(0, 0.85)]), 2.5, Color("3f8fc9"), Color("56a8e0"))
	lp.end()
	# bottling arm on the right
	lp.tube([Vector3(-0.5, 1.0, -0.4), Vector3(-0.5, 2.3, -0.4), Vector3(0.95, 2.3, -0.4), Vector3(0.95, 1.9, 0)], 0.09, 6, Color("4bb6ea"))
	lp.cyl(Vector3(0.95, 0.1, 0), 0.42, 0.42, 0.85, 9, Color("5b6674"), 0.05)
	lp.cyl(Vector3(0.95, 1.65, 0), 0.08, 0.16, 0.25, 7, Color("f3c94b"))
	finish_body(lp)
	add_lamp(Vector3(-0.5, 3.6, -0.4))
	tank = null
	bottle = MeshInstance3D.new()
	bottle.mesh = ItemMeshes.get_mesh("water")
	bottle.position = Vector3(0.95, 0.97, 0)
	add_child(bottle)
	if not ghost: drip = Fx.plume(self, Vector3(0.95, 1.65, 0), [Color(0.6, 0.88, 1, 1), Color(0.5, 0.8, 1, 0.3)], 10, 0.09, -0.6, 0.45, 5.0)
	solid(Vector3(-0.5, 0, -0.4), Vector3(2.2, 3.0, 2.2))
	solid(Vector3(0.95, 0, 0), Vector3(0.85, 1.8, 0.85))
	gadget = Gadget.new().setup(self, "mash", "Pump handle", "Pump", "Tap E to pump, as fast as you like.")
	gadget.position = Vector3(-0.5, 0.1, 1.25)
	add_child(gadget)
	var st := LP.new()
	var gr := Color("3f8a52")
	st.cyl(Vector3.ZERO, 0.28, 0.22, 0.16, 8, gr)
	st.cyl(Vector3(0, 0.16, 0), 0.15, 0.13, 0.85, 8, gr)
	st.cyl(Vector3(0, 0.98, 0), 0.19, 0.12, 0.2, 8, LP.shade(gr, 1.15))
	st.tube([Vector3(0, 0.75, 0), Vector3(0, 0.78, 0.3), Vector3(0, 0.6, 0.38)], 0.07, 6, gr)
	gadget.add_part(st.node())
	_arm = Node3D.new()
	_arm.position = Vector3(0, 1.12, 0)
	gadget.add_child(_arm)
	var ar := LP.new()
	ar.tube([Vector3(0.05, 0, 0), Vector3(-0.35, 0.1, 0), Vector3(-0.8, -0.12, 0)], 0.045, 5, LP.shade(gr, 0.8))
	ar.ball(Vector3(-0.82, -0.13, 0), Vector3.ONE * 0.08, Color("e2463c"), 0)
	gadget.add_part(ar.node(), Vector3.ZERO, _arm)
	gadget.pose = func(_v: float, t: float) -> void: _arm.rotation.z = -0.35 + sin(t * PI) * 0.75
	gadget.idle_pose = func(dt: float) -> void: _arm.rotation.z = lerpf(_arm.rotation.z, -0.35, 1.0 - exp(-dt * 6.0))
	gadget.hit_box(Vector3(-0.2, 0.75, 0.1), Vector3(1.3, 1.5, 0.9))


func _anim(_dt: float) -> void:
	bottle.scale = Vector3.ONE * lerpf(0.35, 1.0, smoothstep(0.0, 0.7, progress))
	bottle.visible = busy
	if drip: drip.emitting = state == St.WORKING
