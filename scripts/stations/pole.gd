class_name BeltPole
extends Building
## Pass-through support between two belts.

var h := 1.0


func _ports() -> void:
	add_port(true, Vector3(0, h, 0), Vector3.LEFT)
	add_port(false, Vector3(0, h, 0), Vector3.RIGHT)


func set_height(v: float) -> void:
	h = v
	for p in ports: p.pos.y = v


func in_use() -> bool:
	return ports[0].belt != null or ports[1].belt != null


func accept(_port: Port, item: int, over := 0.0) -> bool:
	var o := ports[1].belt
	if o == null or not o.can_insert(): return false
	o.insert(item, over)
	return true


func _visual() -> void:
	var lp := LP.new()
	var col := Color("5b6674")
	var drop := 0.3
	if factory: drop = maxf(0.3, global_position.y - factory.ground(global_position.x, global_position.z) + 0.3)
	lp.bar(Vector3(0, -drop, 0), Vector3(0, h - 0.14, 0), 0.13, 6, col)
	lp.box(Vector3(0, 0, 0), Vector3(0.6, 0.1, 0.6), LP.shade(col, 0.85), 0.03)
	lp.box(Vector3(0, h - 0.34, 0), Vector3(0.7, 0.16, 1.24), Color("f4b93a"), 0.04)
	for s: float in [-0.58, 0.58]:
		lp.box(Vector3(0, h - 0.28, s), Vector3(0.34, 0.4, 0.12), Color("f4b93a"), 0.03)
	add_child(lp.node())
	solid(Vector3(0, 0, 0), Vector3(0.35, h - 0.3, 0.35))


func save_data() -> Dictionary:
	return {"h": h}


func load_data(d: Dictionary) -> void:
	set_height(d.get("h", 1.0))
