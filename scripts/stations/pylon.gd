class_name Pylon
extends Building
## Extends the power network.

func is_power_node() -> bool: return true
func power_socket() -> Vector3: return global_transform * Vector3(0, 6.6, 0)


func _visual() -> void:
	var lp := LP.new()
	var wood := Color("a8764a")
	lp.box(Vector3.ZERO, Vector3(1.1, 0.2, 1.1), Color("8e98a5"), 0.05)
	lp.cyl(Vector3(0, 0.1, 0), 0.2, 0.13, 6.6, 7, wood)
	lp.cbox(Vector3(0, 5.9, 0), Vector3(1.9, 0.17, 0.2), LP.shade(wood, 0.85), 0.03)
	lp.cbox(Vector3(0, 5.2, 0), Vector3(1.3, 0.14, 0.18), LP.shade(wood, 0.85), 0.03)
	for x: float in [-0.8, 0.8]:
		lp.bar(Vector3(x * 0.88, 5.85, 0), Vector3(0, 5.3, 0), 0.045, 4, LP.shade(wood, 0.8))
		lp.cyl(Vector3(x, 5.98, 0), 0.09, 0.06, 0.2, 7, Color("7fd3e6"))
	lp.cyl(Vector3(0, 6.6, 0), 0.12, 0.08, 0.16, 7, Color("7fd3e6"))
	lp.ball(Vector3(0, 6.86, 0), Vector3.ONE * 0.1, LP.glow(Color("ffd76b")), 0)
	lp.box(Vector3(0, 1.3, 0.16), Vector3(0.42, 0.5, 0.14), Color("f3c94b"), 0.03)
	lp.prism(Vector3(0, 1.56, 0.24), PackedVector2Array([Vector2(0.03, 0.17), Vector2(-0.09, -0.02), Vector2(-0.01, -0.02), Vector2(-0.03, -0.17), Vector2(0.09, 0.02), Vector2(0.01, 0.02)]), 0.03, Color("3b4452"))
	add_child(lp.node())
	solid(Vector3.ZERO, Vector3(0.45, 6.5, 0.45))


func info() -> Array:
	return grid_rows()


func grid_rows() -> Array:
	var net: PowerGrid.Net = factory.grid.net_of.get(self)
	if net == null: return []
	return [["Network supply", "%d kW" % net.supply], ["Network demand", "%d kW" % net.demand], ["Machines served", str(net.members)]]
