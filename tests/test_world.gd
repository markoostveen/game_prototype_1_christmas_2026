extends "res://tests/play.gd"
## Headless gameplay tests on a real island: godot --headless res://tests/test_world.tscn -- --shot /tmp x [seed]

var fails := 0
var checks := 0


func _ready() -> void:
	var a := OS.get_cmdline_user_args()
	main = load("res://scenes/main.tscn").instantiate()
	get_tree().root.add_child.call_deferred(main)
	for i in 3: await get_tree().process_frame
	var sd := int(a[3]) if a.size() > 3 else 7
	await main.build(sd, {})
	begin()
	G.sandbox = false
	for t: Callable in [layout, walking, stepping, swimming_, riding, placing, belting, removing, gadgets, creatures, islands, saving]:
		print("- ", t.get_method())
		await t.call()
	print("seed %d: %d checks, %d failed" % [sd, checks, fails])
	get_tree().quit(1 if fails else 0)


func ok(c: bool, m: String) -> void:
	checks += 1
	if not c:
		fails += 1
		print("  FAIL ", m)


func ticks(n: int) -> void:
	for i in n: await get_tree().physics_frame


func hold(act: String, n: int) -> void:
	Input.action_press(act)
	await ticks(n)
	Input.action_release(act)


func layout() -> void:
	var d := G.world.data
	ok(d.seeds.size() == 16, "16 seeds (%d)" % d.seeds.size())
	ok(d.crates.size() >= 5, "supply pods (%d)" % d.crates.size())
	ok(d.bridges.size() >= 1, "at least one bridge")
	ok(absf(d.height_at(0, 0) - 4.0) < 0.6, "flat yard")
	for s in d.seeds: ok(s.y > 0.0, "seed above water")


func walking() -> void:
	view(Vector3(-10, 4.2, 6), Vector3(-30, 5, 6))
	await ticks(20)
	var p := G.player.global_position
	ok((G.player as Player).is_on_floor(), "stands on the ground")
	await hold("fwd", 60)
	var d := p.distance_to(G.player.global_position)
	ok(d > 4.0 and d < 6.0, "walks about 5 m a second (%.1f)" % d)
	Input.action_press("sprint")
	p = G.player.global_position
	await hold("fwd", 60)
	Input.action_release("sprint")
	ok(p.distance_to(G.player.global_position) > 7.0, "sprints")
	var y := G.player.global_position.y
	var top := y
	Input.action_press("jump")
	for i in 40:
		await get_tree().physics_frame
		top = maxf(top, G.player.global_position.y)
	Input.action_release("jump")
	ok(top - y > 1.2 and top - y < 2.2, "jump height %.2f" % (top - y))


func stepping() -> void:
	var s := put("slab", -14, 14)
	view(Vector3(-14, 4.2, 21), Vector3(-14, 6, 10))
	await ticks(10)
	await hold("fwd", 75)
	ok(absf(G.player.global_position.y - s.global_position.y) < 0.12, "steps onto a slab (%.2f above)" % (G.player.global_position.y - s.global_position.y))
	G.factory.remove(s)
	await ticks(2)


func swimming_() -> void:
	var z := 200.0
	while G.world.ground(0, z) > -3.0 and z < 262.0: z += 1.0
	G.player.teleport(Vector3(0, 1.0, z), PI)
	await ticks(120)
	ok(G.player.swimming and G.player.global_position.y > -1.8 and G.player.global_position.y < -0.7, "floats at sea (%.2f)" % G.player.global_position.y)
	await hold("fwd", 150)
	ok(G.player.global_position.z > z + 5.0, "can swim")


func riding() -> void:
	var a := put("silo", -22, 12)
	var b := put("silo", -2, 12)
	var t := link(a, 0, b, 0)
	var mid := t.path.sample(3.0).origin
	G.player.teleport(mid + Vector3(0, 0.3, 0), 0)
	await ticks(90)
	ok(G.player.global_position.x - mid.x > 1.2, "a belt carries the player (%.2f m)" % (G.player.global_position.x - mid.x))
	G.factory.remove(a); G.factory.remove(b)
	await ticks(2)


func placing() -> void:
	var bd: Builder = main.builder
	G.hearts = 100
	view(Vector3(-20, 4.2, 14), Vector3(-20, 4, 4))
	await ticks(5)
	bd.choose("farm")
	await get_tree().process_frame
	await get_tree().process_frame
	ok(bd.ok, "open ground is fine: '%s'" % bd.why)
	bd.commit()
	ok(G.hearts == 70 and G.factory.buildings[-1].id == "farm", "farm placed and paid")
	await ticks(3)
	await get_tree().process_frame
	ok(not bd.ok, "cannot place on top of it")
	var n := G.factory.buildings.size()
	bd.commit()
	ok(G.factory.buildings.size() == n, "blocked click builds nothing")
	bd.choose("pizzeria")
	ok(not bd.active(), "locked machines stay locked")
	# anywhere: slope, water, forest
	G.hearts = 9999
	var spots := 0
	var rng := RandomNumberGenerator.new()
	rng.seed = 4
	for i in 30:
		var p := Vector3(rng.randf_range(-170, 170), 0, rng.randf_range(-170, 170))
		view(p, p + Vector3(8, -1, 0))
		G.player.pitch = -0.25
		await ticks(2)
		bd.choose("farm")
		await get_tree().process_frame
		await get_tree().process_frame
		if bd.ok: spots += 1
	bd.cancel()
	ok(spots >= 24, "most random spots on the island work (%d/30)" % spots)


func belting() -> void:
	var bd: Builder = main.builder
	var farm: Building = null
	for b in G.factory.buildings: if b.id == "farm": farm = b
	var pad := G.factory.pad
	# turn the farm's output towards the pad, then go by pole
	bd.choose("belt")
	bd.start = farm.outputs()[0]
	put("pylon", -13, -2)
	var h0 := G.hearts
	var mid := farm.outputs()[0].gpos().lerp(pad.ports[1].gpos(), 0.5)
	view(mid + Vector3(-2, 0, 5), Vector3(mid.x, 4.0, mid.z))
	await ticks(2)
	for i in 3: await get_tree().process_frame
	ok(bd.ok, "belt to a pole: '%s'" % bd.why)
	bd.commit()
	ok(G.factory.belts.size() == 1 and G.hearts < h0, "first belt laid")
	ok(bd.start != null and bd.start.b is BeltPole, "continues from the pole")
	var tp := pad.ports[1].gpos()
	view(tp + Vector3(-4, -1, 3), tp)
	await ticks(2)
	for i in 3: await get_tree().process_frame
	ok(bd.hover != null and bd.hover.b == pad, "finds the pad's port")
	ok(bd.ok, "belt into the pad: '%s'" % bd.why)
	bd.commit()
	bd.cancel()
	var n := pad.cargo_n + pad.queue.size()
	for i in 1800: G.factory.tick(1.0 / 30.0)
	ok(pad.cargo_n + pad.queue.size() > n or G.launches > 0, "carrots reach the rocket")


func removing() -> void:
	var bd: Builder = main.builder
	var h0 := G.hearts
	var spent := 0
	for t in G.factory.belts: spent += t.invested
	for b in G.factory.buildings: spent += b.invested
	bd.dismantle_mode()
	for id: String in ["farm"]:
		for b: Building in G.factory.buildings.duplicate():
			if b.id == id:
				bd.target = b
				bd.ok = true
				bd._commit_remove()
	while not G.factory.belts.is_empty():
		bd.target = G.factory.belts[0]
		bd.ok = true
		bd._commit_remove()
	bd.cancel()
	ok(G.hearts == h0 + spent, "full refund (%d, expected %d)" % [G.hearts - h0, spent])
	ok(G.factory.buildings.size() == 3, "poles tidy themselves away (%d left)" % G.factory.buildings.size())
	await ticks(2)


func gadgets() -> void:
	var mg: Minigame = main.hud.minigame
	var x := -34.0
	for id: String in ["farm", "well", "kettle", "mill", "mixer", "oven", "barn", "creamery", "pizzeria", "packer", "turbine"]:
		var b := put(id, x, 24)
		x += 11.0
		var g: Gadget = b.get("gadget")
		ok(g != null, id + " has a gadget")
		mg.start(g)
		mg.auto = true
		var t := 0
		while mg.active() and t < 1500:
			t += 1
			b.animate(0.016)
			await get_tree().process_frame
			if mg.active(): mg._process(0.05)
		ok(not mg.active(), "%s: %s game ends" % [id, g.kind])
		ok(b.zest > 0.3, "%s: zest went up (%.2f)" % [id, b.zest])
	mg.auto = false
	ok(not G.player.frozen, "control comes back")


var _home3 := Vector3.ZERO


## Let a creature live for a while without waiting in real time.
func live(p: Pal, secs: float, until := Callable()) -> bool:
	for i in int(secs / 0.05):
		p.step(0.05)
		if until.is_valid() and until.call(): return true
	return false


func creatures() -> void:
	var all: Array[Pal] = main.pals.all
	ok(all.size() == Pals.LIST.size(), "everyone lives here (%d)" % all.size())
	var fits := 0
	for p in all:
		ok(p.home.y > 0.5, p.nick + " lives on dry land")
		if G.world.data.biome_at(p.home.x, p.home.z) in Pals.LIST[p.index][2]: fits += 1
	ok(fits >= all.size() - 2, "nearly all live in their own biome (%d)" % fits)
	for p in all: if not G.world.data.biome_at(p.home.x, p.home.z) in Pals.LIST[p.index][2]: print("  note: %s lives in %s" % [p.nick, WorldData.BIOME_NAMES[G.world.data.biome_at(p.home.x, p.home.z)]])
	_home3 = all[3].home
	for p in all: p.set_process(false)
	var p := all[0]
	G.player.teleport(p.home + p._side(2.6) + Vector3(0, 0.4, 0), p.mat_yaw)
	await ticks(20)
	ok(live(p, 25, p.met), "it introduces itself by pressing buttons")
	ok(p.want == "HI" and p._said == ["HI", "YOU"], "it says HI YOU (%s)" % [p._said])
	p.hear("HI")
	ok(p.want == "" and p.points() == 1, "answering makes friends")
	# look at a button and press E, the way a player does
	view(G.player.global_position, (p.buttons["PLAY"] as Node3D).global_position)
	p.global_position = p.home + p._side(-3.0)
	await ticks(4)
	main.interactor.scan()
	ok(main.interactor.what == p.buttons["PLAY"], "a button can be aimed at: '%s'" % main.interactor.text)
	main.interactor.use()
	ok(not p.acts.is_empty(), "pressing it gets a reaction")
	for w: String in Pal.WORDS:
		p.hear(w)
		live(p, 0.9)
		if w == "SNACK": ok(p._snack != null, "a snack is served")
		ok(live(p, 110, func() -> bool: return p.acts.is_empty()), "%s: finishes its answer" % w)
		ok(p.global_position.y > G.world.ground(p.global_position.x, p.global_position.z) - 0.4, "%s: stays above ground" % w)
	var h := G.hearts
	for i in 12:
		p._pet_t = 0.0
		p.want = "PETS"
		p.use()
	ok(p.points() == Pal.FULL and G.hearts > h, "petting makes a best friend and earns hearts")
	for q in all:
		q.set_process(false)
		live(q, 20)
		ok(q.global_position.distance_to(q.home) < 24.0, q.nick + " stays near home")


## Let a village run for some seconds, holding the clock at an hour.
func village_time(v: Village, hour: float, secs: float) -> void:
	G.world.sky.hour = hour
	G.world.sky.apply()
	for i in int(secs / 0.1): v.step(0.1)


func share(v: Village, f: Callable) -> float: return float(v.people.filter(f).size()) / v.people.size()


func islands() -> void:
	var tr: Travel = main.travel
	var n := G.factory.buildings.size()
	G.tier = 1
	G.player.teleport(Vector3(-10, 4.3, 6), 1.0)
	await ticks(10)
	var was := G.player.global_position
	tr.whistle()
	ok(tr.bird.state == Bird.St.COMING, "the bird comes when called")
	for i in 40: tr.bird._process(0.1)
	ok(tr.bird.state == Bird.St.WAITING and tr.bird.global_position.distance_to(was) < 9.0, "it lands nearby (%.1f m)" % tr.bird.global_position.distance_to(was))
	await tr.go(4, true)
	ok(G.isle == -1, "locked islands stay locked")
	var farm := put("farm", -20, -30)
	var made: int = G.factory.total_made[0]
	G.villages[0].got = 0.0
	await tr.go(0, true)
	var v := tr.village
	ok(G.isle == 0 and v != null and G.world != main.world, "arrived on Crumb Cove")
	await ticks(30)
	ok(G.player.global_position.y > G.world.ground(G.player.global_position.x, G.player.global_position.z) - 0.2 and (G.player as Player).is_on_floor(), "standing on solid ground")
	var pad := G.factory.pad.global_position
	var q := PhysicsRayQueryParameters3D.create(pad + Vector3(0, 30, 0), pad - Vector3(0, 5, 0), DB.L_BUILD | DB.L_INTERACT)
	q.collide_with_areas = true
	var hit := G.world.get_world_3d().direct_space_state.intersect_ray(q)
	ok(not hit.is_empty() and main.worlds.size() == 7 and main.worlds.all(func(w: World) -> bool: return w.is_inside_tree()), "all islands stand in one scene, home included")
	ok(v.awake and not tr.villages[1].awake, "only the village you visit is busy")
	ok(not main.world.near and G.world.near, "far islands use stand-in trees")
	v.set_process(false)
	for p in v.people: p.set_process(false)
	G.villages[0].food = 500.0
	G.villages[0].got = 0.0
	ok(v.built == 3 and v.people.size() >= 5, "%d houses, %d people" % [v.built, v.people.size()])
	village_time(v, 10.0, 40)
	ok(share(v, func(p: Villager) -> bool: return p.there or p.kid or p.chat_t > 0.0) > 0.7, "everyone gets to work")
	village_time(v, 12.6, 40)
	ok(share(v, func(p: Villager) -> bool: return p.there and p.plan.pose == "eat") > 0.9, "lunch together")
	G.villages[0].food = 0.0
	village_time(v, 12.7, 5)
	ok(share(v, func(p: Villager) -> bool: return p.plan.pose == "mope") > 0.9, "an empty table is a sad table")
	G.villages[0].food = 500.0
	village_time(v, 20.0, 45)
	ok(share(v, func(p: Villager) -> bool: return p.plan.pose in ["dance", "music", "inside"]) > 0.9, "dancing in the evening")
	village_time(v, 23.0, 60)
	for p in v.people: if not p.inside: print("note: awake: %s %s at %s, wants %s %s there=%s chat=%.1f talk=%.1f" % [p.nick, p.job, p.global_position, p.plan.k, p.plan.p, p.there, p.chat_t, p.talk_t])
	ok(share(v, func(p: Villager) -> bool: return p.inside) > 0.95, "asleep at night (%.2f)" % share(v, func(p: Villager) -> bool: return p.inside))
	village_time(v, 9.0, 30)
	ok(share(v, func(p: Villager) -> bool: return p.inside) == 0.0, "up again in the morning")
	v.incoming({"carrot": 12})
	village_time(v, 9.1, 14)
	ok(v.rocket_state == Village.Rk.LANDED, "the rocket lands")
	village_time(v, 9.2, 45)
	ok(v.crates.is_empty(), "porters carry every crate away (%d left)" % v.crates.size())
	village_time(v, 9.3, 40)
	ok(v.rocket_state == Village.Rk.NONE, "the rocket leaves again")
	G.villages[0].got = 100.0
	village_time(v, 9.4, 3)
	ok(v.built > 3, "food makes the village grow (%d houses)" % v.built)
	G.villages[0].got = 1000.0
	village_time(v, 9.5, 12)
	ok(v.built == 8 and v.people.size() == 13, "a full village: %d houses, %d people" % [v.built, v.people.size()])
	village_time(v, 23.0, 60)
	ok(share(v, func(p: Villager) -> bool: return p.inside) > 0.95, "a bed for everybody")
	village_time(v, 10.0, 20)
	var who := v.people[0]
	var h := G.hearts
	who.use()
	ok(who._bubble.text != "" and G.hearts == h + 3, "%s talks: %s" % [who.nick, who._bubble.text])
	# rockets go where you send them
	var g0 := G.given.duplicate()
	G.dest = 0
	var food: float = G.villages[0].food
	G.deliver({DB.item_idx.carrot: 10})
	ok(G.given == g0 and G.villages[0].food == food + 10.0, "a chosen island gets the food")
	G.dest = -1
	G.deliver({DB.item_idx.carrot: 10})
	ok(G.given.get("carrot", 0) == g0.get("carrot", 0) + 10 and G.villages[1].food >= 10.0, "automatic follows the goal")
	for i in 1200: G.factory.tick(1.0 / 30.0)
	ok(G.factory.total_made[0] > made, "the farm at home kept growing (%d)" % (G.factory.total_made[0] - made))
	main.hud.screens.open_travel()
	ok(main.hud.screens.is_open(), "travel screen opens")
	main.hud.screens.close()
	for tab: String in ["isles", "map", "pals", "world"]:
		main.hud.screens.open_tablet(tab)
		await get_tree().process_frame
		main.hud.screens.close()
	G.tier = 5
	for i: int in [1, 3, 5]:
		await tr.go(i, true)
		ok(G.isle == i and tr.village.people.size() >= 5, "island to island: %s" % Isles.title(i))
		tr.village.set_process(false)
		village_time(tr.village, 11.0, 25)
	G.tier = 1
	await tr.go(-1, true)
	await ticks(20)
	ok(G.isle == -1 and G.world == main.world and main.world.near, "home again")
	# every route stays clear of the ground, from anywhere to anywhere
	var low := 1e9
	for a in range(-1, 6):
		for b in range(-1, 6):
			if a == b: continue
			var pa := Isles.centre(a) + Vector3(1.5, 4.0, 28)
			var pb := Isles.centre(b) + Vector3(1.5, 4.0, 28)
			var c := tr.route(pa, pb, Vector3(0, 0, -1))
			var l := c.get_baked_length()
			for k in range(6, int(l / 8.0) - 6):
				var q3 := c.sample_baked(k * 8.0)
				low = minf(low, q3.y - maxf(0.0, main.ground_at(q3.x, q3.z)))
	ok(low > 6.0, "flights clear the hills by %.1f m" % low)
	# a real flight, skipped twice
	G.isle = -1
	var t0 := Time.get_ticks_msec()
	tr.go(0)
	await get_tree().create_timer(1.5).timeout
	ok(tr.flying and tr.bird.state == Bird.St.RIDDEN, "in the air")
	tr._skip = true
	await get_tree().create_timer(1.2).timeout
	ok(tr.flying and tr.bird.global_position.distance_to(Isles.centre(0)) < 420.0, "the first skip goes to the approach")
	tr._skip = true
	while tr.flying and Time.get_ticks_msec() - t0 < 15000: await get_tree().process_frame
	ok(G.isle == 0 and not tr.flying and G.player.process_mode == Node.PROCESS_MODE_INHERIT, "the second skip lands")
	await tr.go(-1, true)
	await ticks(20)
	ok(G.player.global_position.distance_to(was) < 1.0, "back where we left")
	ok(G.factory.buildings.size() == n + 1 and G.factory.visible, "factory untouched")
	q.collide_with_areas = false
	hit = G.world.get_world_3d().direct_space_state.intersect_ray(q)
	ok(not hit.is_empty(), "home machines are solid again")
	G.factory.remove(farm)
	await ticks(2)


func saving() -> void:
	var f := G.factory
	var before := JSON.stringify(JSON.parse_string(JSON.stringify(f.save_data())))
	var d := {"seed": G.world.data.seed_value, "g": G.save_data(), "f": f.save_data(), "flora": G.world.flora.save_data(), "hour": 12.0, "player": [1, 5, 2, 0.5], "hud": main.hud.save_data()}
	var js: Dictionary = JSON.parse_string(JSON.stringify(d))
	var hearts := G.hearts
	await main.build(int(js.seed), js)
	G.factory.set_block_signals(true)
	ok(G.hearts == hearts, "hearts survive")
	ok(main.pals.all[0].points() == Pal.FULL and main.pals.all[3].home.distance_to(_home3) < 0.01, "friends and their homes survive")
	var after: Dictionary = JSON.parse_string(JSON.stringify(G.factory.save_data()))
	ok((after.b as Array).size() == (JSON.parse_string(before).b as Array).size(), "all buildings survive")
	ok(G.factory.pad != null and G.factory.cannery != null, "pad and cannery found again")
	# save while visiting an island, load, and be there again
	begin()
	G.player.teleport(Vector3(-10, 4.3, 6), 0.5)
	await main.travel.go(0, true)
	G.dest = 0
	var pad: Launchpad = G.factory.pad
	var food: float = G.villages[0].food
	pad.phase = Launchpad.Ph.LOADING
	pad.cargo = {DB.item_idx.carrot: 5}
	pad.cargo_n = 5
	pad.launch(0.0)
	for i in 600: G.factory.tick(1.0 / 30.0)
	ok(G.villages[0].food > food + 3.0 and (main.travel.village.rocket_state != Village.Rk.NONE or not main.travel.village._pending.is_empty()), "a launch at home arrives here")
	js = JSON.parse_string(JSON.stringify(main.snapshot()))
	ok(Vector3(js.player[0], 0, js.player[2]).distance_to(Isles.centre(0)) < 60.0, "the save remembers where you are")
	await main.build(int(js.seed), js)
	begin()
	await ticks(20)
	ok(G.isle == 0 and main.travel.village != null and G.dest == 0 and (G.player as Player).is_on_floor(), "loading puts you back on that island")
	await main.travel.go(-1, true)
	ok(Vector2(G.player.global_position.x + 10, G.player.global_position.z - 6).length() < 1.5, "home spot survives too: %s, wanted %s" % [G.player.global_position, G.home_pos])
