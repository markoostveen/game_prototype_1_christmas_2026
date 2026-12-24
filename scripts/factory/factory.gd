class_name Factory
extends Node3D
## Owns every building and belt and advances the simulation. tick(dt) has no rendering in it.

signal changed
signal delivered(item: int, count: int)

var world: World = null
var buildings: Array[Building] = []
var belts: Array[Belt] = []
var by_uid := {}
var grid := PowerGrid.new()
var cannery: Building = null
var pad: Launchpad = null
var next_uid := 1
var headless := false
var time := 0.0
# rolling per-minute statistics: 12 buckets of 5 s
var made_b: Array[PackedInt32Array] = []
var used_b: Array[PackedInt32Array] = []
var total_made := PackedInt32Array()
var _bucket_t := 0.0
var _buckets_filled := 1
var _pow_t := 0.0


func _init() -> void:
	for a: Array in [made_b, used_b]:
		for i in 12:
			var p := PackedInt32Array()
			p.resize(DB.item_ids.size())
			a.append(p)
	total_made.resize(DB.item_ids.size())


func ground(x: float, z: float) -> float:
	return world.ground(x, z) if world else 0.0


# ------------------------------------------------------------------ building

static func create(id: String, as_ghost := false) -> Building:
	var scr: String = DB.BUILDINGS[id].get("script", "")
	var b: Building = load("res://scripts/stations/%s.gd" % scr).new()
	b.setup(id, as_ghost)
	return b


func place(id: String, xf: Transform3D, data := {}, uid := 0) -> Building:
	var b := create(id)
	b.factory = self
	b.uid = uid if uid > 0 else next_uid
	next_uid = maxi(next_uid, b.uid + 1)
	b.transform = xf
	add_child(b)
	buildings.append(b)
	by_uid[b.uid] = b
	if world:
		var c := world.clear_area(xf, b.half)
		b.set_meta("cleared", c)
	if data.has("cfg"): b.load_data(data.cfg)
	if not headless:
		b.build_visual()
		if not b.def.get("no_foundation", false): b.add_foundation(ground)
	b.on_placed()
	if data.has("cfg"): b.load_data(data.cfg)
	grid.dirty = true
	changed.emit()
	return b


func remove(b: Building) -> void:
	for p in b.ports:
		if p.belt: remove_belt(p.belt)
	b.on_removed()
	buildings.erase(b)
	by_uid.erase(b.uid)
	b.queue_free()
	grid.dirty = true
	changed.emit()


func connect_ports(a: Port, b: Port, mk: int, path: BeltPath = null) -> Belt:
	if path == null:
		path = BeltPath.make(a.gpos(), a.gdir(), b.gpos(), -b.gdir(), ground if world else Callable())
	if not path.ok: return null
	var t := Belt.new()
	t.uid = next_uid
	next_uid += 1
	add_child(t)
	t.setup(a, b, mk, path)
	belts.append(t)
	if not headless: t.build_visual(ground)
	changed.emit()
	return t


func remove_belt(t: Belt) -> void:
	t.detach()
	belts.erase(t)
	t.queue_free()
	# poles left without any belt fall over
	for p: Port in [t.from, t.to]:
		if p.b is BeltPole and not (p.b as BeltPole).in_use() and p.b in buildings:
			G.add_hearts(p.b.invested)
			remove(p.b)
	changed.emit()


# ------------------------------------------------------------------ simulation

func tick(dt: float) -> void:
	time += dt
	if grid.dirty:
		grid.rebuild(buildings)
	_pow_t += dt
	if _pow_t > 0.5:
		_pow_t = 0.0
		grid.update(buildings)
	for b in buildings: b.tick(dt)
	for t in belts: t.tick(dt)
	_bucket_t += dt
	if _bucket_t >= 5.0:
		_bucket_t -= 5.0
		_buckets_filled = mini(_buckets_filled + 1, 12)
		for a: Array in [made_b, used_b]:
			var old: PackedInt32Array = a.pop_back()
			old.fill(0)
			a.push_front(old)


func stat_made(item: int, n: int) -> void:
	made_b[0][item] += n
	total_made[item] += n


func stat_used(item: int, n: int) -> void:
	used_b[0][item] += n


func _rate(a: Array[PackedInt32Array], item: int) -> float:
	var s := 0
	for p in a: s += p[item]
	var span := maxf((_buckets_filled - 1) * 5.0 + _bucket_t, 8.0)
	return s * 60.0 / minf(span, 60.0)


func made_per_min(item: int) -> float: return _rate(made_b, item)
func used_per_min(item: int) -> float: return _rate(used_b, item)


# ------------------------------------------------------------------ saving

static func xf_to_a(x: Transform3D) -> Array:
	return [snappedf(x.origin.x, 0.001), snappedf(x.origin.y, 0.001), snappedf(x.origin.z, 0.001), snappedf(x.basis.get_euler().y, 0.0001)]


static func a_to_xf(a: Array) -> Transform3D:
	return Transform3D(Basis(Vector3.UP, a[3]), Vector3(a[0], a[1], a[2]))


func save_data() -> Dictionary:
	var bs := []
	for b in buildings:
		bs.append({"uid": b.uid, "id": b.id, "xf": xf_to_a(b.transform), "paid": b.invested, "cfg": b.save_data()})
	var ts := []
	for t in belts:
		ts.append({"a": [t.from.b.uid, t.from.idx], "b": [t.to.b.uid, t.to.idx], "mk": t.mk, "paid": t.invested,
			"items": Array(t.items).map(func(i: int) -> String: return DB.item_ids[i]), "pos": Array(t.pos).map(func(p: float) -> float: return snappedf(p, 0.01))})
	var tot := {}
	for i in total_made.size(): tot[DB.item_ids[i]] = total_made[i]
	return {"b": bs, "t": ts, "total": tot}


func load_data(d: Dictionary) -> void:
	for q: Dictionary in d.get("b", []):
		if not DB.BUILDINGS.has(q.id): continue
		var b := place(q.id, a_to_xf(q.xf), {"cfg": q.get("cfg", {})}, int(q.uid))
		b.invested = int(q.get("paid", 0))
	for q: Dictionary in d.get("t", []):
		var ba: Building = by_uid.get(int(q.a[0]))
		var bb: Building = by_uid.get(int(q.b[0]))
		if ba == null or bb == null: continue
		var t := connect_ports(ba.ports[int(q.a[1])], bb.ports[int(q.b[1])], int(q.mk))
		if t == null: continue
		t.invested = int(q.get("paid", 0))
		for i in (q["items"] as Array).size():
			if DB.item_idx.has(q["items"][i]) and q.pos[i] <= t.length:
				t.items.append(DB.item_idx[q["items"][i]])
				t.pos.append(q.pos[i])
	for k: String in d.get("total", {}):
		if DB.item_idx.has(k): total_made[DB.item_idx[k]] = int(d.total[k])
