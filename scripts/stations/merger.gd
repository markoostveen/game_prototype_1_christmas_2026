class_name Merger
extends Building
## Up to 3 in, 1 out. Takes turns so no lane starves.

var buf := PackedInt32Array()
var _last := -1
var _wait := 0.0
var arrow: Node3D
var _kick := 0.0


func _ports() -> void:
	add_port(true, Vector3(-half.x, 1, 0), Vector3.LEFT)
	add_port(true, Vector3(0, 1, half.y), Vector3.BACK)
	add_port(true, Vector3(0, 1, -half.y), Vector3.FORWARD)
	add_port(false, Vector3(half.x, 1, 0), Vector3.RIGHT)


func accept(port: Port, item: int, _over := 0.0) -> bool:
	if buf.size() >= 2: return false
	# same lane twice in a row only if nobody else is waiting
	if port.idx == _last and _others_waiting(port): return false
	buf.append(item)
	_last = port.idx
	return true


func _others_waiting(port: Port) -> bool:
	for p in ports:
		if p.is_input and p != port and p.belt and not p.belt.items.is_empty() and p.belt.pos[0] >= p.belt.length - 0.02: return true
	return false


func tick(_dt: float) -> void:
	if buf.is_empty(): return
	var t := ports[3].belt
	if t and t.can_insert():
		t.insert(buf[0])
		buf.remove_at(0)
		_kick = 1.0


func _visual() -> void:
	StationKit.hub(self, Color("7bc74d"))
	arrow = StationKit.spin_arrow(Color("ff8a2a"))
	arrow.position = Vector3(0, 1.98, 0)
	add_child(arrow)


func animate(dt: float) -> void:
	if arrow:
		_kick = move_toward(_kick, 0.0, dt * 4.0)
		arrow.scale = Vector3(1.0 + _kick * 0.3, 1.0, 1.0)


func info() -> Array:
	return [["Holding", "%d / 2" % buf.size()]]


func save_data() -> Dictionary:
	return {"buf": Array(buf).map(func(i: int) -> String: return DB.item_ids[i])}


func load_data(d: Dictionary) -> void:
	buf = PackedInt32Array()
	for k: String in d.get("buf", []): buf.append(DB.item_idx[k])
