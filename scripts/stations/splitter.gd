class_name Splitter
extends Building
## 1 in, up to 3 out, round robin.

var buf := PackedInt32Array()
var _next := 0
var arrow: Node3D
var _kick := 0.0


func _ports() -> void:
	add_port(true, Vector3(-half.x, 1, 0), Vector3.LEFT)
	add_port(false, Vector3(half.x, 1, 0), Vector3.RIGHT)
	add_port(false, Vector3(0, 1, half.y), Vector3.BACK)
	add_port(false, Vector3(0, 1, -half.y), Vector3.FORWARD)


func accept(_port: Port, item: int, _over := 0.0) -> bool:
	if buf.size() >= 2: return false
	buf.append(item)
	return true


func tick(_dt: float) -> void:
	if buf.is_empty(): return
	for k in 3:
		var i := 1 + (_next + k) % 3
		var t := ports[i].belt
		if t and t.can_insert():
			t.insert(buf[0])
			buf.remove_at(0)
			_next = (_next + k + 1) % 3
			_kick = 1.0
			if arrow: arrow.set_meta("to", atan2(-ports[i].dir.z, ports[i].dir.x))
			if buf.is_empty(): return


func _visual() -> void:
	StationKit.hub(self, Color("f4b93a"))
	arrow = StationKit.spin_arrow(Color("ff8a2a"))
	add_child_arrow(Vector3(0, 1.98, 0))


func add_child_arrow(p: Vector3) -> void:
	arrow.position = p
	arrow.set_meta("to", 0.0)
	add_child(arrow)


func animate(dt: float) -> void:
	if arrow:
		arrow.rotation.y = lerp_angle(arrow.rotation.y, arrow.get_meta("to"), 1.0 - exp(-dt * 14.0))
		_kick = move_toward(_kick, 0.0, dt * 4.0)
		arrow.scale = Vector3.ONE * (1.0 + _kick * 0.18)


func info() -> Array:
	return [["Holding", "%d / 2" % buf.size()]]


func save_data() -> Dictionary:
	return {"buf": Array(buf).map(func(i: int) -> String: return DB.item_ids[i])}


func load_data(d: Dictionary) -> void:
	buf = PackedInt32Array()
	for k: String in d.get("buf", []): buf.append(DB.item_idx[k])
