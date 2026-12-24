class_name Silo
extends Building
## First-in first-out store.

const CAP := 200
var store := PackedInt32Array()
var fill: MeshInstance3D
var _popped := 0.0


func accept(_port: Port, item: int, _over := 0.0) -> bool:
	if store.size() >= CAP: return false
	store.append(item)
	return true


func tick(_dt: float) -> void:
	if store.is_empty(): return
	var t := ports[1].belt
	if t and t.can_insert():
		t.insert(store[0])
		store.remove_at(0)


func _visual() -> void:
	var lp := LP.new()
	StationKit.base(lp, half)
	for p in ports: StationKit.port(lp, p)
	var w := Color("e9edf1")
	lp.cyl(Vector3(0, 0.1, 0), 1.45, 1.45, 5.2, 12, w, 0.0, w)
	for y: float in [0.5, 2.0, 3.5, 5.0]:
		lp.cyl(Vector3(0, y, 0), 1.52, 1.52, 0.16, 12, Color("b3bdc8"))
	lp.accent = 1.0
	lp.cyl(Vector3(0, 5.3, 0), 1.6, 0.35, 1.0, 12, Color("e2574c"))
	lp.accent = 0.0
	lp.cyl(Vector3(0, 6.25, 0), 0.3, 0.3, 0.3, 8, Color("5b6674"), 0.05)
	# ladder
	for s: float in [-0.22, 0.22]: lp.bar(Vector3(s, 0.1, -1.62), Vector3(s, 5.6, -1.62), 0.035, 4, Color("5b6674"))
	for i in 11: lp.bar(Vector3(-0.22, 0.5 + i * 0.48, -1.62), Vector3(0.22, 0.5 + i * 0.48, -1.62), 0.025, 4, Color("5b6674"))
	# level window
	lp.box(Vector3(0, 0.75, 1.42), Vector3(0.62, 4.1, 0.14), Color("39424f"), 0.04)
	add_child(lp.node())
	var g := LP.new()
	g.box(Vector3.ZERO, Vector3(0.42, 1.0, 0.06), LP.glow(Color("ffb63d"), 0.7))
	fill = g.node()
	fill.position = Vector3(0, 0.9, 1.5)
	add_child(fill)
	solid(Vector3.ZERO, Vector3(2.6, 6.2, 2.6))


func animate(dt: float) -> void:
	if fill:
		var f := float(store.size()) / CAP
		fill.scale.y = lerpf(fill.scale.y, maxf(0.02, f * 3.8), 1.0 - exp(-dt * 5.0))


func info() -> Array:
	var c := {}
	for i in store: c[i] = c.get(i, 0) + 1
	var rows := [["Stored", "%d / %d" % [store.size(), CAP]]]
	for i: int in c: rows.append([DB.ITEMS[DB.item_ids[i]].name, str(c[i])])
	return rows


func save_data() -> Dictionary:
	return {"s": Array(store).map(func(i: int) -> String: return DB.item_ids[i])}


func load_data(d: Dictionary) -> void:
	store = PackedInt32Array()
	for k: String in d.get("s", []): store.append(DB.item_idx[k])
