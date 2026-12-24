class_name Mill
extends Station
## Windmill grinding wheat.

var sails: Node3D
var gear: Node3D
var stone: Node3D
var dust: GPUParticles3D


func _visual() -> void:
	var lp := LP.new()
	var st := Color("d9d0bd")
	lp.cyl(Vector3(0, 0.1, -0.5), 1.85, 1.55, 3.0, 8, st, 0.0, Color(0, 0, 0, 0), 0.5)
	for q: Array in [[0.4, 0.6, 1.72], [2.0, 1.5, 1.66], [3.6, 0.9, 1.7], [4.6, 2.1, 1.6], [5.4, 0.5, 1.72]]:
		lp.at(Vector3(0, q[1], -0.5), Vector3(0, rad_to_deg(q[0]), 0))
		lp.box(Vector3(q[2], 0, 0), Vector3(0.16, 0.3, 0.5), LP.shade(st, 0.84), 0.04)
		lp.end()
	lp.cyl(Vector3(0, 3.05, -0.5), 1.72, 1.72, 0.25, 8, Color("a8764a"), 0.0, Color(0, 0, 0, 0), 0.5)
	lp.cyl(Vector3(0, 3.3, -0.5), 1.45, 1.2, 2.0, 8, Color("f6ead2"), 0.0, Color(0, 0, 0, 0), 0.5)
	lp.cyl(Vector3(0, 5.25, -0.5), 1.5, 0.12, 1.5, 8, Color("d9513f"), 0.0, Color(0, 0, 0, 0), 0.5)
	lp.box(Vector3(0, 0.5, 0.75), Vector3(1.9, 1.7, 0.5), Color("8a5c38"), 0.05)
	lp.box(Vector3(0, 0.62, 0.95), Vector3(1.5, 1.4, 0.16), Color("2a2420"))
	lp.box(Vector3(0, 3.9, 0.55), Vector3(0.6, 0.7, 0.16), LP.glow(Color("ffd98a"), 0.5), 0.02)
	for p in inputs(): lp.box(Vector3(-1.7, 0.7, p.pos.z), Vector3(0.9, 0.7, 0.9), Color("a8764a"), 0.05)
	lp.box(Vector3(1.7, 0.7, 0), Vector3(0.9, 0.7, 0.9), Color("a8764a"), 0.05)
	finish_body(lp)
	add_lamp(Vector3(0, 6.75, -0.5))
	sails = Node3D.new()
	sails.position = Vector3(0, 4.9, 1.05)
	add_child(sails)
	var sl := LP.new()
	sl.at(Vector3(0, 0, -0.7), Vector3(90, 0, 0)); sl.cyl(Vector3.ZERO, 0.12, 0.12, 0.85, 7, Color("8a5c38")); sl.end()
	sl.ball(Vector3(0, 0, 0.15), Vector3.ONE * 0.24, Color("d9513f"), 1)
	for k in 4:
		sl.at(Vector3.ZERO, Vector3(0, 0, 45 + k * 90))
		sl.bar(Vector3.ZERO, Vector3(0, 2.7, 0), 0.06, 4, Color("8a5c38"))
		for i in 4: sl.cbox(Vector3(0.3, 0.85 + i * 0.52, 0), Vector3(0.56, 0.44, 0.04), Color("fff6e2") if i % 2 else Color("ffe3b0"))
		sl.end()
	sails.add_child(sl.node())
	stone = Node3D.new()
	stone.position = Vector3(0, 1.3, 0.95)
	add_child(stone)
	var ml := LP.new()
	ml.at(Vector3.ZERO, Vector3(90, 0, 0))
	ml.cyl(Vector3.ZERO, 0.62, 0.62, 0.2, 12, Color("b8b2a6"), 0.03)
	for k in 6:
		ml.at(Vector3(0, 0.2, 0), Vector3(0, k * 60, 0)); ml.box(Vector3(0.34, 0, 0), Vector3(0.45, 0.02, 0.07), Color("8d877d")); ml.end()
	ml.end()
	stone.add_child(ml.node())
	if not ghost: dust = Fx.plume(self, Vector3(1.7, 1.5, 0), [Color(1, 0.98, 0.92, 0.7), Color(1, 0.98, 0.92, 0)], 8, 0.35, 0.7, 1.4, 40.0)
	solid(Vector3(0, 0, -0.5), Vector3(3.2, 6, 3.0))
	gadget = Gadget.new().setup(self, "timing", "Millstone ratchet", "Knock", "Tap E whenever the marker crosses the green. Five knocks.")
	gadget.position = Vector3(1.55, 0.1, 1.75)
	add_child(gadget)
	var pd := LP.new()
	pd.box(Vector3(0, 0, -0.1), Vector3(0.4, 1.0, 0.3), Color("8a5c38"), 0.04)
	gadget.add_part(pd.node())
	gear = Node3D.new()
	gear.position = Vector3(0, 1.15, 0.12)
	gadget.add_child(gear)
	var gl := LP.new()
	gl.prism(Vector3.ZERO, LP.gear_poly(12, 0.5, 0.1), 0.14, Color("f3c94b"))
	gl.prism(Vector3(0, 0, 0.05), LP.circle_poly(0.18, 8), 0.14, Color("d9513f"))
	gadget.add_part(gl.node(), Vector3.ZERO, gear)
	gadget.pose = func(_v: float, t: float) -> void: gear.rotation.z = -t
	gadget.idle_pose = func(dt: float) -> void: gear.rotation.z -= dt * spin
	gadget.hit_box(Vector3(0, 0.9, 0.05), Vector3(1.1, 1.8, 0.7))


func _anim(dt: float) -> void:
	sails.rotation.z -= dt * (0.15 + spin * 1.3)
	stone.rotation.z += dt * spin * 2.4
	if dust: dust.emitting = spin > 0.1
