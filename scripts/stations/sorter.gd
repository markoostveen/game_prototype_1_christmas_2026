class_name Sorter
extends Building
## 1 in, 3 out; each lane has a filter: an item id, "any" (whatever no lane asked for) or "off".

var buf := -1
var filters: Array[String] = ["any", "any", "any"]
var _next := 0
var _icons: Array[MeshInstance3D] = []
var eye: Node3D


func _ports() -> void:
	add_port(true, Vector3(-half.x, 1, 0), Vector3.LEFT)
	add_port(false, Vector3(half.x, 1, 0), Vector3.RIGHT)
	add_port(false, Vector3(0, 1, half.y), Vector3.BACK)
	add_port(false, Vector3(0, 1, -half.y), Vector3.FORWARD)


func accept(_port: Port, item: int, _over := 0.0) -> bool:
	if buf >= 0: return false
	buf = item
	return true


func tick(_dt: float) -> void:
	if buf < 0 or powered <= 0.0: return
	var want: String = DB.item_ids[buf]
	var asked := want in filters
	for k in 3:
		var i := (_next + k) % 3
		var f := filters[i]
		if f != want and (asked or f != "any"): continue
		var t := ports[1 + i].belt
		if t and t.can_insert():
			t.insert(buf)
			buf = -1
			_next = (i + 1) % 3
			return


func set_filter(lane: int, f: String) -> void:
	filters[lane] = f
	_refresh()


func _visual() -> void:
	StationKit.hub(self, Color("9a78dc"))
	var lp := LP.new()
	lp.ball(Vector3(0, 0.0, 0), Vector3(0.42, 0.42, 0.42), Color("eef2f7"), 1)
	lp.at(Vector3(0.3, 0.02, 0), Vector3(0, 0, -90))
	lp.cyl(Vector3.ZERO, 0.24, 0.2, 0.14, 10, Color("2c3550"))
	lp.cyl(Vector3(0, 0.1, 0), 0.13, 0.11, 0.08, 10, LP.glow(Color("59e0ff")))
	lp.end()
	lp.bar(Vector3(0, 0.38, 0), Vector3(0, 0.68, 0), 0.025, 4, Color("5b6674"))
	lp.ball(Vector3(0, 0.72, 0), Vector3.ONE * 0.07, LP.glow(Color("ff6b6b")), 0)
	eye = lp.node()
	eye.position = Vector3(0, 2.35, 0)
	add_child(eye)
	for i in 3:
		var m := MeshInstance3D.new()
		var d := ports[1 + i].dir
		m.position = d * (half.x - 0.35) + Vector3(0, 1.95, 0)
		m.scale = Vector3.ONE * 0.8
		add_child(m)
		_icons.append(m)
	_refresh()


func _refresh() -> void:
	for i in _icons.size():
		_icons[i].mesh = ItemMeshes.get_mesh(filters[i]) if DB.ITEMS.has(filters[i]) else null


func animate(dt: float) -> void:
	anim_t += dt
	if eye:
		eye.position.y = 2.35 + sin(anim_t * 2.0) * 0.05
		eye.rotation.y += dt * (4.0 if buf >= 0 else 0.8)
	for m in _icons: m.rotation.y += dt


func info() -> Array:
	return [["Scanning", DB.ITEMS[DB.item_ids[buf]].name if buf >= 0 else "nothing"]]


func save_data() -> Dictionary:
	return {"f": filters, "buf": DB.item_ids[buf] if buf >= 0 else ""}


func load_data(d: Dictionary) -> void:
	var f: Array = d.get("f", filters)
	for i in 3: filters[i] = str(f[i])
	buf = DB.item_idx.get(d.get("buf", ""), -1)
	_refresh()
