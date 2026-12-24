class_name SunflowerPanel
extends Pylon
## Solar sunflower: full power in daylight, a third at night from its battery.

var head: Node3D


func light() -> float:
	return factory.world.sky.sunlight() if factory and factory.world and factory.world.sky else 1.0


func power_gen() -> float: return def.gen * maxf(light(), 0.34)
func power_socket() -> Vector3: return global_transform * Vector3(0, 4.4, 0)


func _visual() -> void:
	var lp := LP.new()
	StationKit.base(lp, half)
	lp.cyl(Vector3(0, 0.1, 0), 0.85, 0.7, 0.5, 9, Color("c98c56"), 0.08, Color("6b4a30"))
	lp.tube([Vector3(0, 0.4, 0), Vector3(0.12, 2.2, 0), Vector3(-0.05, 4.2, 0), Vector3(0, 5.6, 0.1)], 0.2, 7, Color("5b9f42"), 0.14)
	for q: Array in [[1.6, 0.0], [2.6, 2.4], [3.5, 4.4]]:
		var d := Vector3(cos(q[1]), 0.35, sin(q[1]))
		var s := Vector3(-sin(q[1]), 0, cos(q[1])) * 0.42
		var b := Vector3(0.05, q[0], 0)
		lp.quad(b, b + d * 0.7 + s, b + d * 1.5, b + d * 0.7 - s, Color("66b04a"))
		lp.quad(b, b + d * 0.7 - s, b + d * 1.5, b + d * 0.7 + s, Color("4f9640"))
	add_child(lp.node())
	head = Node3D.new()
	head.position = Vector3(0, 5.7, 0.1)
	add_child(head)
	var h := LP.new()
	for i in 12:
		h.at(Vector3.ZERO, Vector3(0, 0, i * 30))
		h.prism(Vector3(0, 0, 0.02 * (i % 2)), PackedVector2Array([Vector2(-0.28, 1.0), Vector2(0.28, 1.0), Vector2(0.36, 1.75), Vector2(0, 2.25), Vector2(-0.36, 1.75)]), 0.06, Color("ffc928") if i % 2 == 0 else Color("ffb112"))
		h.end()
	h.prism(Vector3.ZERO, LP.circle_poly(1.15, 12), 0.24, Color("6b4326"))
	for i in 7:
		var o := Vector2.ZERO if i == 6 else Vector2.from_angle(TAU * i / 6.0) * 0.62
		h.prism(Vector3(o.x, o.y, 0.13), LP.circle_poly(0.33, 6), 0.05, Color("28477f"), Color("6fa6df"))
	head.add_child(h.node())
	solid(Vector3.ZERO, Vector3(1.4, 5.5, 1.4))


func animate(dt: float) -> void:
	if head == null or factory == null or factory.world == null: return
	var sky := factory.world.sky as SkyCycle
	var target := sky.sun_vector() if sky.is_day() else global_transform.basis.z + Vector3(0, -0.8, 0)
	var local := (global_transform.basis.inverse() * target).normalized()
	var want := Basis.looking_at(-local, Vector3.UP if absf(local.y) < 0.95 else Vector3.RIGHT)
	head.basis = head.basis.orthonormalized().slerp(want, 1.0 - exp(-dt * 0.8))


func info() -> Array:
	return [["Output", "%d kW" % power_gen()], ["Sunlight", "%d%%" % (light() * 100)]] + grid_rows()
