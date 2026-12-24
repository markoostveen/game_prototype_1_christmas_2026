class_name Turbine
extends Pylon
## Wind power: more on high ground, up to +60% while the nose is held in the wind.

var wind := 1.0
var zest := 0.0
var rotor: Node3D
var head: Node3D
var gadget: Gadget
var _yaw := 0.0


func on_placed() -> void:
	if factory.world: wind = factory.world.data.wind(global_position.x, global_position.z)


func tick(dt: float) -> void: zest = maxf(0.0, zest - dt / 150.0)
func power_gen() -> float: return def.gen * wind * (1.0 + 0.6 * zest)
func power_socket() -> Vector3: return global_transform * Vector3(0, 4.2, 0)


func _visual() -> void:
	var lp := LP.new()
	StationKit.base(lp, half)
	var w := Color("f4f7fa")
	var red := Color("e2574c")
	lp.cyl(Vector3(0, 0.1, 0), 0.9, 0.75, 0.6, 10, Color("b9c3ce"), 0.06)
	lp.cyl(Vector3(0, 0.6, 0), 0.6, 0.3, 11.6, 10, w)
	lp.cyl(Vector3(0, 9.0, 0), 0.405, 0.385, 0.6, 10, red)
	lp.cbox(Vector3(0, 4.0, 0), Vector3(1.3, 0.12, 0.16), Color("5b6674"), 0.03)
	for x: float in [-0.5, 0.5]: lp.cyl(Vector3(x, 4.05, 0), 0.08, 0.06, 0.24, 6, Color("7fd3e6"))
	add_child(lp.node())
	head = Node3D.new()
	head.position = Vector3(0, 12.4, 0)
	add_child(head)
	var hd := LP.new()
	hd.cbox(Vector3(0, 0, -0.3), Vector3(0.8, 0.85, 2.0), w, 0.2)
	hd.cbox(Vector3(0, 0.62, -1.0), Vector3(0.08, 0.6, 0.7), red, 0.02)
	head.add_child(hd.node())
	rotor = Node3D.new()
	rotor.position = Vector3(0, 0, 0.85)
	head.add_child(rotor)
	var rt := LP.new()
	rt.ball(Vector3(0, 0, 0.1), Vector3(0.36, 0.36, 0.5), red, 1)
	for k in 3:
		rt.at(Vector3.ZERO, Vector3(0, 0, k * 120))
		rt.at(Vector3(0, 0.3, 0.1), Vector3(0, 24, 0))
		rt.prism(Vector3.ZERO, PackedVector2Array([Vector2(-0.16, 0), Vector2(0.16, 0), Vector2(0.42, 1.3), Vector2(0.13, 4.6), Vector2(-0.08, 4.6), Vector2(-0.2, 1.3)]), 0.07, w)
		rt.prism(Vector3.ZERO, PackedVector2Array([Vector2(-0.08, 4.6), Vector2(0.13, 4.6), Vector2(0.09, 5.2), Vector2(-0.05, 5.2)]), 0.07, red)
		rt.end(); rt.end()
	rotor.add_child(rt.node())
	solid(Vector3.ZERO, Vector3(1.2, 12, 1.2))
	gadget = Gadget.new().setup(self, "charge", "Yaw wheel", "Turn", "Hold E to swing the nose into the wind, let go in the green.")
	gadget.position = Vector3(0, 0.1, 1.15)
	add_child(gadget)
	var st := LP.new()
	st.bar(Vector3.ZERO, Vector3(0, 0.95, 0), 0.08, 6, Color("5b6674"))
	gadget.add_part(st.node())
	var wh := LP.new()
	wh.torus(Vector3.ZERO, 0.34, 0.05, 12, 5, red)
	for k in 3: wh.bar(Vector3.ZERO, Vector3(cos(TAU * k / 3.0), 0, sin(TAU * k / 3.0)) * 0.34, 0.03, 4, red)
	wh.cyl(Vector3(0, -0.05, 0), 0.08, 0.07, 0.12, 6, Color("f3c94b"))
	var wheel := gadget.add_part(wh.node(), Vector3(0, 1.0, 0))
	gadget.pose = func(v: float, _t: float) -> void:
		wheel.rotation.y = v * TAU * 1.5
		_yaw = v * 1.2
	gadget.blocker = func() -> String: return "The nose is already in the wind" if zest > 0.95 else ""
	gadget.on_result = func(score: float) -> void: zest = clampf(zest + 0.25 + 0.75 * score, 0, 1)
	gadget.hit_box(Vector3(0, 0.75, 0), Vector3(0.9, 1.5, 0.8))


func animate(dt: float) -> void:
	anim_t += dt
	if rotor:
		rotor.rotation.z -= dt * (0.7 + wind * 0.9) * (1.0 + zest * 0.8)
		head.rotation.y = lerp_angle(head.rotation.y, 0.5 + _yaw + sin(anim_t * 0.12) * 0.12, 1.0 - exp(-dt * 1.5))


func info() -> Array:
	return [["Output", "%d kW" % power_gen()], ["Wind here", "%d%%" % (wind * 100)], ["Into the wind", "+%d%%" % (zest * 60)]] + grid_rows()


func save_data() -> Dictionary: return {"z": zest}
func load_data(d: Dictionary) -> void: zest = d.get("z", 0.0)
