extends Node
## A patient bot plays the whole economy headless: no gadgets, no upgrades, no launch bonus.
## Prints when each region gets fed. Placement is abstract; belts, power, prices and recipes are real.

const PLACE_T := 14.0
const BELT_T := 7.0
var f: Factory
var rng := RandomNumberGenerator.new()
var t := 0.0
var waits := 0.0
var pad: Launchpad
var pad_used := 0
var log_t := 0.0


func _ready() -> void:
	rng.seed = 5
	G.reset()
	f = Factory.new()
	f.headless = true
	add_child(f)
	f.place("cannery", Transform3D(Basis(), Vector3(0, 0, -10)))
	pad = f.place("launchpad", Transform3D(Basis(), Vector3(22, 0, 0)))
	var plan := [["carrot", 2], ["soup", 2], ["bread", 1], ["bread", 1], ["cheese", 1], ["pizza", 1], ["feast", 1]]
	var due := [0, 1, 2, 3, 3, 4, 5]
	var start := 0.0
	var step := 0
	for r in DB.REGIONS.size():
		while step < plan.size() and due[step] <= r:
			for k in plan[step][1]: line(plan[step][0])
			step += 1
		var guard := 0
		while G.tier <= r and guard < 60 * 90:
			guard += 1
			run(1.0)
		if G.tier <= r:
			print("STUCK in %s: %s of %s, hearts %d" % [DB.REGIONS[r].name, G.given, DB.REGIONS[r].need, G.hearts])
			break
		print("%-22s fed at %5.1f min (took %4.1f)  hearts %5d  machines %d  waiting for money %.1f min" % [DB.REGIONS[r].name, t / 60, (t - start) / 60, G.hearts, f.buildings.size(), waits / 60])
		start = t
	get_tree().quit(0 if G.won else 1)


func run(s: float) -> void:
	t += s
	for i in int(s * 10): f.tick(0.1)


func pay(c: int) -> void:
	var g := 0
	while G.hearts < c and g < 7200:
		g += 1
		waits += 1.0
		run(1.0)
	G.spend(c)


func put(id: String) -> Building:
	pay(DB.BUILDINGS[id].cost)
	run(PLACE_T)
	var a := rng.randf() * TAU
	var b := f.place(id, Transform3D(Basis(), Vector3(cos(a), 0, sin(a) - 1.0) * rng.randf_range(6, 14)))
	power()
	return b


func power() -> void:
	f.grid.rebuild(f.buildings)
	var sup := 0.0
	var dem := 0.0
	for n in f.grid.nets: sup += n.supply; dem += n.demand
	if dem > sup and G.tier >= 1:
		pay(DB.BUILDINGS.turbine.cost)
		run(PLACE_T)
		f.place("turbine", Transform3D(Basis(), Vector3(rng.randf_range(-8, 8), 0, -12)))
		f.grid.dirty = true


func wire(a: Port, b: Port) -> void:
	pay(6)
	run(BELT_T)
	var tr := 0
	while f.connect_ports(a, b, 1) == null and tr < 40:
		tr += 1
		# nudge the source until a route exists
		a.b.position += Vector3(rng.randf_range(-4, 4), 0, rng.randf_range(-4, 4))
	if a.belt == null: print("no route")


func maker(item: String) -> Array:
	for id: String in DB.BUILDINGS:
		for r: Dictionary in DB.BUILDINGS[id].get("recipes", []):
			if r.out == item: return [id, r]
	return []


func line(item: String) -> void:
	# sinks share the four pad ports through mergers
	var sink: Port
	if pad_used < 3: sink = pad.ports[pad_used]
	else:
		if pad.ports[3].belt == null:
			var m := put("merger")
			wire(m.outputs()[0], pad.ports[3])
		var last: Building = pad.ports[3].belt.from.b
		while last.inputs()[0].belt and last.inputs()[1].belt: last = last.inputs()[1].belt.from.b
		if last.inputs()[1].belt == null and last.inputs()[0].belt:
			var m2 := put("merger")
			wire(m2.outputs()[0], last.inputs()[1])
			last = m2
		sink = last.inputs()[0]
	pad_used += 1
	make(item, sink)


## Build producers for `item` feeding `sink`, recursively.
func make(item: String, sink: Port) -> void:
	var q := maker(item)
	var s := put(q[0]) as Station
	s.set_recipe(q[1].id)
	wire(s.outputs()[0], sink)
	var i := 0
	for k: String in q[1]["in"]:
		var per: float = q[1]["in"][k] / q[1].time
		var src := maker(k)
		var n := int(ceilf(per / (src[1].n / src[1].time) - 0.05))
		var port := s.inputs()[mini(i, s.inputs().size() - 1)]
		i += 1
		if n <= 1: make(k, port)
		else:
			var m := put("merger")
			wire(m.outputs()[0], port)
			for j in mini(n, 3): make(k, m.inputs()[j])
