extends Node
## Headless simulation tests: tools/test.sh

var fails := 0
var checks := 0
var f: Factory


func ok(c: bool, msg: String) -> void:
	checks += 1
	if not c:
		fails += 1
		print("  FAIL ", msg)


func fresh() -> Factory:
	if f: f.free()
	G.reset()
	f = Factory.new()
	f.headless = true
	add_child(f)
	return f


func put(id: String, x: float, z: float, yaw := 0.0) -> Building:
	return f.place(id, Transform3D(Basis(Vector3.UP, yaw), Vector3(x, 0, z)))


func link(a: Building, ai: int, b: Building, bi: int, mk := 1) -> Belt:
	var t := f.connect_ports(a.outputs()[ai], b.inputs()[bi], mk)
	ok(t != null, "belt %s -> %s" % [a.id, b.id])
	return t


func run(sec: float, dt := 1.0 / 30.0) -> void:
	for i in int(sec / dt): f.tick(dt)


func _ready() -> void:
	for t: Callable in [paths, belt_flow, power, logistics, feast_chain, campaign, save_load, unlock_order]:
		print("- ", t.get_method())
		t.call()
	print("%d checks, %d failed" % [checks, fails])
	get_tree().quit(1 if fails else 0)


func paths() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 3
	var made := 0
	for i in 3000:
		var a := Vector3(0, 1, 0)
		var b := Vector3(rng.randf_range(-30, 30), 1 + rng.randf_range(-2, 2), rng.randf_range(-30, 30))
		var d0 := Vector3.RIGHT.rotated(Vector3.UP, rng.randf() * TAU)
		var d1 := Vector3.RIGHT.rotated(Vector3.UP, rng.randf() * TAU)
		var p := BeltPath.make(a, d0, b, d1)
		if not p.ok: continue
		made += 1
		var good := p.pts[0].distance_to(a) < 0.01 and p.pts[-1].distance_to(b) < 0.01
		for k in p.pts.size() - 1:
			if p.pts[k].distance_to(p.pts[k + 1]) > p.ds * 1.6: good = false
		if not good:
			ok(false, "path %d broken: %s %s %s" % [i, d0, b, d1])
			return
	ok(made > 2400, "most random routes work (%d/3000)" % made)
	ok(not BeltPath.make(Vector3.ZERO, Vector3.RIGHT, Vector3(4, 9, 0), Vector3.RIGHT).ok, "too steep refused")
	var bump := func(x: float, _z: float) -> float: return 2.0 if absf(x - 10) < 2 else 0.0
	var q := BeltPath.make(Vector3(0, 1, 0), Vector3.RIGHT, Vector3(20, 1, 0), Vector3.RIGHT, bump)
	ok(q.ok and q.sample(10).origin.y > 2.3, "belt climbs over a bump")


func belt_flow() -> void:
	fresh()
	var w := put("well", 0, 0)
	w.def = w.def.duplicate(); w.def.power = 0.0; w.powered = 1.0
	(w as Station).recipe = {"id": "water", "in": {}, "out": "water", "n": 1, "time": 0.05, "tier": 0}
	var s := put("silo", 30, 0)
	var t := link(w, 0, s, 0)
	run(20)
	for k in t.pos.size() - 1:
		if t.pos[k] - t.pos[k + 1] < DB.ITEM_SPACING - 0.001: ok(false, "items overlap"); break
	var n0 := (s as Silo).store.size()
	run(60)
	var rate := (s as Silo).store.size() - n0
	ok(absi(rate - 120) <= 4, "Mk1 belt carries 120/min (got %d)" % rate)
	run(120)
	ok((s as Silo).store.size() == Silo.CAP, "silo fills then blocks")
	ok(t.stalled, "belt stalls when blocked")
	ok((w as Station).made == (s as Silo).store.size() + t.items.size() + (w as Station).out_buf, "no item lost or invented")


func power() -> void:
	fresh()
	var farm := put("farm", 0, 0)
	run(1)
	ok(farm.powered == 0.0, "no network, no power")
	var c := put("cannery", 18, 0)
	run(1)
	ok(farm.powered == 1.0, "cannery powers nearby machine")
	for i in 14: put("farm", (i % 4) * 10 - 10, 10 + (i / 4) * 7)
	put("pylon", 0, 15); put("pylon", 5, 32)
	run(1)
	var net: PowerGrid.Net = f.grid.net_of[c]
	ok(net.members == 15 and is_equal_approx(farm.powered, 40.0 / 60.0), "overload slows everyone (%d, %.2f)" % [net.members, farm.powered])
	put("turbine", -14, 15); put("turbine", -14, 24)
	run(1)
	ok(farm.powered == 1.0, "turbines lift the brownout")


func logistics() -> void:
	fresh()
	var src := put("silo", 0, 0) as Silo
	for i in 60: src.store.append(i % 3)
	var so := put("sorter", 12, 0) as Sorter
	so.def = so.def.duplicate(); so.def.power = 0.0; so.powered = 1.0
	link(src, 0, so, 0)
	var a := put("silo", 26, 0) as Silo
	var b := put("silo", 26, 12) as Silo
	var c := put("silo", 26, -12) as Silo
	link(so, 0, a, 0); link(so, 1, b, 0); link(so, 2, c, 0)
	so.set_filter(0, DB.item_ids[0]); so.set_filter(1, DB.item_ids[1]); so.set_filter(2, "any")
	run(90)
	ok(a.store.size() == 20 and b.store.size() == 20 and c.store.size() == 20, "sorter splits by kind")
	ok(a.store.count(0) == 20 and b.store.count(1) == 20 and c.store.count(2) == 20, "each lane is pure")
	fresh()
	src = put("silo", 0, 0)
	for i in 90: src.store.append(0)
	var sp := put("splitter", 10, 0)
	link(src, 0, sp, 0)
	var mg := put("merger", 22, 0)
	for i in 3: link(sp, i, mg, i)
	var out := put("silo", 34, 0) as Silo
	link(mg, 0, out, 0)
	run(100)
	ok(out.store.size() == 90, "split then merge keeps all 90 (got %d)" % out.store.size())


## wheat+water -> ... -> feast, everything belted, sandbox power
func feast_chain() -> void:
	fresh()
	G.sandbox = true
	var n := {}
	var z := 0.0
	for id: String in ["farm", "farm", "well", "mill", "mixer", "oven", "barn", "creamery", "pizzeria", "packer", "kettle"]:
		var k := id + ("2" if n.has(id) else "")
		n[k] = put(id, 0, z)
		z += 9
	(n["farm"] as Station).set_recipe("carrot")
	for b: Building in f.buildings:
		var s := b as Station
		s.def = s.def.duplicate(); s.def.power = 0.0; s.powered = 1.0
		for k: int in s.in_buf: s.in_buf[k] = s.cap(k)
	link(n.kettle, 0, n.packer, 0)
	link(n.oven, 0, n.packer, 1)
	link(n.pizzeria, 0, n.packer, 2)
	link(n.mixer, 0, n.oven, 0)
	link(n.creamery, 0, n.pizzeria, 0)
	link(n.barn, 0, n.creamery, 0)
	link(n.mill, 0, n.mixer, 0)
	run(90)
	ok((n.packer as Station).made >= 1, "a feast gets packed (made %d)" % (n.packer as Station).made)


func campaign() -> void:
	fresh()
	var pad := put("launchpad", 0, 0) as Launchpad
	var before := G.hunger()
	ok(before == 100.0, "hunger starts at 100")
	ok(not pad.accept(pad.ports[0], DB.item_idx["water"]), "pad refuses non-food")
	var guard := 0
	while not G.won and guard < 4000:
		guard += 1
		var need: Dictionary = G.region().need
		for k: String in need:
			if G.given.get(k, 0) < need[k]: for i in 5: pad.accept(pad.ports[0], DB.item_idx[k])
		run(1.0)
	ok(G.won and G.hunger() == 0.0, "feeding all regions ends hunger")
	ok(absf(G.people_fed() - 8249487240.0) < 1.0, "8.25 billion fed (%s)" % DB.fmt(G.people_fed()))
	ok(G.hearts > 10000, "hearts were earned")
	run(12)
	pad.accept(pad.ports[0], DB.item_idx["pizza"])
	pad.launch(0.25)
	run(3)
	ok(G.launches > 0 and pad.cargo_n == 0, "manual launch works after the win")


func save_load() -> void:
	fresh()
	put("cannery", 0, -14)
	var a := put("farm", 0, 0) as Station
	var p := put("pole", 12, 3, 0.5)
	(p as BeltPole).set_height(1.8)
	var pad := put("launchpad", 28, 0)
	link(a, 0, p, 0); link(p, 0, pad, 0)
	a.lv.speed = 2; a.zest = 0.7
	run(30)
	var js := JSON.stringify({"f": f.save_data(), "g": G.save_data()})
	var h := G.hearts
	fresh()
	var d: Dictionary = JSON.parse_string(js)
	G.load_data(d.g)
	f.load_data(d.f)
	ok(f.buildings.size() == 4 and f.belts.size() == 2, "everything is back")
	ok(G.hearts == h and (f.buildings[1] as Station).lv.speed == 2, "state is back")
	ok(JSON.stringify(JSON.parse_string(JSON.stringify(f.save_data().t))) == JSON.stringify(d.f.t), "belt contents identical")
	run(30)
	ok(f.next_uid > 6 and G.delivered_total.get("carrot", 0) > 0, "keeps running and delivering")


## every region must be reachable with what is unlocked when it starts
func unlock_order() -> void:
	for t in DB.REGIONS.size():
		var can := {}
		for _k in 8:
			for id: String in DB.BUILDINGS:
				if DB.BUILDINGS[id].tier > t: continue
				for r: Dictionary in DB.BUILDINGS[id].get("recipes", []):
					if r.tier <= t and r["in"].keys().all(func(x: String) -> bool: return can.has(x)): can[r.out] = true
		for k: String in DB.REGIONS[t].need: ok(can.has(k), "region %d can make %s" % [t, k])
