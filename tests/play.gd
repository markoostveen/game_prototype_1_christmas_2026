extends Node
## Scripted play session with screenshots: tools/offscreen.sh res://tests/play.tscn -- --shot <outdir> <scenario> [seed]

var main: Node
var out := ""
var n := 0


func _ready() -> void:
	var a := OS.get_cmdline_user_args()
	out = a[1]
	var sc: String = a[2] if a.size() > 2 else "start"
	main = load("res://scenes/main.tscn").instantiate()
	get_tree().root.add_child.call_deferred(main)
	await get_tree().process_frame
	await get_tree().process_frame
	main._load.visible = true
	if sc == "loading":
		main._load_b.value = 0.4
		await wait(0.3)
		await shot("loading")
	await main.build(int(a[3]) if a.size() > 3 else 7, {})
	await call(sc)
	get_tree().quit()


func wait(s: float) -> void: await get_tree().create_timer(s, true, false, true).timeout


func shot(tag: String) -> void:
	for i in 2: await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/%02d_%s.png" % [out, n, tag])
	print("shot %02d_%s  fps %d  draws %d" % [n, tag, Engine.get_frames_per_second(), Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)])
	n += 1


func begin() -> void:
	main._load.visible = false
	main._start()


func view(p: Vector3, at: Vector3) -> void:
	p.y = maxf(p.y, G.world.ground(p.x, p.z) + 0.1)
	var d := (at - p - Vector3(0, 1.62, 0)).normalized()
	G.player.teleport(p, atan2(-d.x, -d.z))
	G.player.pitch = asin(d.y)


func put(id: String, x: float, z: float, yaw := 0.0) -> Building:
	var y := -99.0
	var h: Vector3 = DB.BUILDINGS[id].size * 0.5
	for i in 5:
		for j in 5:
			var c := Vector3(x, 0, z) + Basis(Vector3.UP, yaw) * Vector3(lerpf(-h.x, h.x, i / 4.0), 0, lerpf(-h.z, h.z, j / 4.0))
			y = maxf(y, G.world.ground(c.x, c.z))
	return G.factory.place(id, Transform3D(Basis(Vector3.UP, yaw), Vector3(x, maxf(y + 0.04, 0.5), z)))


func link(a: Building, ai: int, b: Building, bi: int, mk := 1) -> Belt:
	var t := G.factory.connect_ports(a.outputs()[ai], b.inputs()[bi], mk)
	if t == null: print("NO BELT ", a.id, " ", b.id)
	return t


func click(act: String) -> void:
	var e := InputEventAction.new()
	e.action = act
	e.pressed = true
	Input.parse_input_event(e)
	await get_tree().process_frame
	await get_tree().process_frame
	e = e.duplicate()
	e.pressed = false
	Input.parse_input_event(e)
	await get_tree().process_frame


# ------------------------------------------------------------------ scenarios

func start() -> void:
	main.to_title()
	main._load.visible = false
	await wait(1.0)
	await shot("title")
	begin()
	await wait(2.5)
	await shot("start")
	main.hud.screens.open_build()
	await wait(0.6)
	await shot("buildmenu")
	main.hud.screens.close()
	view(Vector3(-4, 4.1, 12), Vector3(-3, 4, 1))
	main.builder.choose("farm")
	await wait(0.6)
	await shot("ghost")
	await click("place")
	await wait(0.8)
	print("farms ", G.factory.buildings.size(), " hearts ", G.hearts)
	var farm: Building = G.factory.buildings[-1]
	main.builder.choose("belt")
	var o := farm.outputs()[0].gpos()
	view(o + Vector3(-1, -1, 6), o)
	await wait(0.3)
	await shot("belt_start")
	await click("place")
	print("start ", main.builder.start)
	view(o + Vector3(1.0, -1, 5), G.factory.pad.ports[1].gpos())
	await wait(0.4)
	await shot("belt_drag")
	await click("place")
	main.builder.cancel()
	print("belts ", G.factory.belts.size(), " why ", main.builder.why)
	Engine.time_scale = 4.0
	await wait(5.0)
	Engine.time_scale = 1.0
	var g: Gadget = (farm as Station).gadget
	view(g.global_position + g.global_transform.basis.z * 1.9, g.global_position + Vector3(0, 0.9, 0))
	await wait(0.5)
	await shot("gadget_prompt")
	await click("use")
	await wait(0.9)
	await shot("minigame")
	main.hud.minigame.auto = true
	await wait(2.5)
	print("zest ", (farm as Station).zest)
	main.hud.screens.open_station(farm)
	await wait(0.4)
	await shot("station")
	main.hud.screens.close()
	view(Vector3(2, 4.1, 14), Vector3(14, 8, 3))
	await wait(0.4)
	await shot("pad")
	for i in 12: G.factory.pad.accept(G.factory.pad.ports[0], 0)
	G.factory.pad.launch(0.25)
	await wait(4.6)
	await shot("liftoff")
	print("tut ", G.tutorial_step)


func factory() -> void:
	G.sandbox = true
	G.tier = 5
	begin()
	var B := {}
	for q: Array in [["carrot", "farm", -34, 24], ["wheat", "farm", -34, 12], ["wheat2", "farm", -34, 0], ["well", "well", -22, 32], ["kettle", "kettle", -14, 24], ["mill", "mill", -20, 8], ["mixer", "mixer", -10, 10], ["oven", "oven", 0, 14],
			["t1", "turbine", -30, 40], ["p1", "pylon", -22, 17], ["p2", "pylon", -5, 20], ["p3", "pylon", -12, 1], ["sun", "sunflower", -20, -4]]:
		B[q[0]] = put(q[1], q[2], q[3])
	(B.wheat as Station).set_recipe("wheat")
	(B.wheat2 as Station).set_recipe("wheat")
	link(B.carrot, 0, B.kettle, 0); link(B.wheat, 0, B.mill, 0); link(B.mill, 0, B.mixer, 0); link(B.mixer, 0, B.oven, 0)
	link(B.well, 0, B.kettle, 1)
	link(B.oven, 0, G.factory.pad, 1); link(B.kettle, 0, G.factory.pad, 0)
	B.mixer.in_buf[DB.item_idx.water] = 8
	for k: String in ["kettle", "oven", "mill"]:
		B[k].lv = {"speed": 2, "yield": 1, "bot": 1}
		B[k]._refresh_upgrades()
	Engine.time_scale = 6.0
	await wait(9.0)
	Engine.time_scale = 1.0
	main.world.sky.hour = 10.5
	view(Vector3(-12, 12, 40), Vector3(-10, 4, 8))
	G.player.set_physics_process(false)
	await wait(1.0)
	await shot("overview")
	view(Vector3(-15, 4.2, 18), Vector3(-9, 4.6, 10))
	await wait(0.5)
	await shot("line")
	main.hud.goggles = true
	await wait(0.3)
	await shot("goggles")
	main.hud.goggles = false
	G.player.toggle_view()
	view(Vector3(-6, 4.2, 18), Vector3(0, 5.5, 14))
	await wait(0.7)
	await shot("third")
	G.player.toggle_view()
	main.world.sky.hour = 21.0
	view(Vector3(-4, 4.2, 22), Vector3(-2, 6, 12))
	await wait(1.0)
	await shot("night")
	main.world.sky.hour = 10.5
	for t: String in ["world", "stats", "map", "help"]:
		main.hud.screens.open_tablet(t)
		await wait(0.4)
		await shot("tablet_" + t)
	main.hud.screens.open_region(2)
	await wait(0.4)
	await shot("region")
	main.hud.screens.open_settings("pause")
	await wait(0.4)
	await shot("settings")
	get_tree().paused = false
	main.hud.screens.open_ending()
	await wait(0.4)
	await shot("ending")


## Frame times with vsync off, in a busy factory, per quality preset.
func perf() -> void:
	G.sandbox = true
	G.tier = 5
	begin()
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = 0
	for row in 8:
		var a := put("farm", -40, -24 + row * 8)
		var b := put("oven", -20, -24 + row * 8)
		(b as Station).set_recipe("bread")
		var c := put("silo", -6, -24 + row * 8) if row > 2 else put("silo", -8, 40 + row * 6)
		link(a, 0, b, 0); link(b, 0, c, 0)
		put("mill", -52, -24 + row * 8)
		put("pizzeria", -64, -24 + row * 8)
	for t in G.factory.belts:
		var x := t.length
		while x > 0.0:
			t.items.append(randi() % 12)
			t.pos.append(x)
			x -= 0.7
	view(Vector3(8, 10, 36), Vector3(-34, 3, 0))
	G.player.set_physics_process(false)
	for q in 4:
		Settings.v.quality = q
		Settings.apply_quality(G.world)
		await wait(1.0)
		var t0 := Time.get_ticks_usec()
		var worst := 0
		var last := t0
		var k := 0
		var cpu := 0.0
		while Time.get_ticks_usec() - t0 < 3000000:
			await get_tree().process_frame
			var now := Time.get_ticks_usec()
			worst = maxi(worst, now - last)
			last = now
			cpu += Performance.get_monitor(Performance.TIME_PROCESS)
			k += 1
		print("%-7s %4.0f fps avg, worst frame %.1f ms, script %.1f ms, draws %d, tris %.1fM, belts %d items %d" % [Settings.QUALITY[q], k / 3.0, worst / 1000.0, cpu / k * 1000.0,
			Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME), Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME) / 1e6, G.factory.belts.size(), G.factory.belts.reduce(func(s: int, b: Belt) -> int: return s + b.items.size(), 0)])
	Settings.v.quality = 2


func games() -> void:
	G.sandbox = true
	begin()
	await wait(0.3)
	var x := -40.0
	for id: String in ["well", "kettle", "mixer", "oven", "barn", "creamery", "pizzeria", "packer", "turbine"]:
		var b := put(id, x, 26 if x < 0 else 34)
		x += 11.0
		if b is Station: (b as Station).lv = {"speed": 1, "yield": 2, "bot": 0}; (b as Station)._refresh_upgrades()
		G.player.teleport(b.global_position + Vector3(0, 0.3, 8), 0)
		main.hud.minigame.start(b.get("gadget"))
		main.hud.minigame.auto = true
		await wait(1.3)
		await shot(id)
		main.hud.minigame.stop()


## Nice places, for a look at the light and the plants.
func scenic() -> void:
	begin()
	main.hud.play_visible(false)
	main._load.visible = false
	G.player.hand.visible = false
	var d := G.world.data
	var b: Dictionary = d.bridges[0]
	var side := Vector3(b.dir.y, 0, -b.dir.x)
	var bp := Vector3(b.pos.x, 0, b.pos.y)
	view(bp + Vector3(b.dir.x, 0, b.dir.y) * 15 + side * 9, bp + Vector3(0, 1, 0))
	await wait(1.0)
	await shot("bridge")
	view(d.crates[0] + Vector3(7, 0, 5), d.crates[0] + Vector3(0, 1, 0))
	await wait(1.0)
	await shot("pod")
	G.world.sky.hour = 18.4
	view(Vector3(-26, 4, 28), Vector3(6, 7, -8))
	await wait(1.0)
	await shot("sunset")
	main.to_title()
	G.world.sky.hour = 9.0
	await wait(1.0)
	await shot("title")


## Boot only; used to stress start-up.
func boot() -> void:
	await wait(0.1)
	print("boot ok")


## Creatures: meeting, talking, petting, each species, the Friends tab.
func pals() -> void:
	begin()
	await wait(1.2)
	await shot("start")
	var p: Pal = main.pals.all[0]
	view(p.home + p._side(2.7), p.home + Vector3(0, 0.5, 0))
	for i in 400:
		await get_tree().process_frame
		if p._said.size() == 2: break
	await shot("talk")
	await wait(1.6)
	p.use()
	await wait(0.5)
	await shot("pet")
	p.hear("SNACK")
	await wait(1.8)
	await shot("snack")
	for i: int in [2, 4, 6, 8, 10, 12]:
		p = main.pals.all[i]
		view(p.home + p._side(3.0), p.home + Vector3(0, 0.6, 0))
		G.friends[str(i)] = i
		p._talk_cd = 99.0
		p.acts.assign([{"k": "face"}, {"k": "wait", "t": 3.0}])
		p.global_position = p.home + p._side(0.0, 0.3) + Vector3(0, 0.3, 0)
		await wait(0.9)
		await shot(p.kind)
	main.hud.screens.open_tablet("pals")
	await wait(0.6)
	await shot("tab")


## The bird and the villages: isles [seed]
func isles() -> void:
	begin()
	G.tier = 5
	var tr: Travel = main.travel
	view(Vector3(-4, 4.1, 14), Vector3(4, 5, 4))
	tr.whistle()
	await wait(1.6)
	await shot("bird_coming")
	await wait(2.2)
	G.player.yaw += angle_difference(G.player.yaw, atan2(-(tr.bird.global_position.x - G.player.global_position.x), -(tr.bird.global_position.z - G.player.global_position.z)))
	await wait(0.4)
	await shot("bird")
	main.hud.screens.open_travel()
	await wait(0.5)
	await shot("travel")
	main.hud.screens.close()
	G.villages[0] = {"food": 60.0, "got": 60.0, "last": {"carrot": 12, "soup": 4}, "post": 0.0}
	tr.go(0)
	await wait(4.0)
	await shot("takeoff")
	await wait(5.0)
	await shot("sea")
	await wait(5.0)
	await shot("nearing")
	while tr.flying and Vector2(tr.bird.global_position.x - 1024, tr.bird.global_position.z - 512).length() > 170.0: await get_tree().process_frame
	await shot("arriving")
	while tr.flying: await get_tree().process_frame
	await wait(0.6)
	await shot("cove")
	var v := tr.village
	var o := Isles.centre(0)
	G.world.sky.hour = 12.5
	for i in 260: v.step(0.1)
	view(o + Vector3(5, 4.1, -8.5), o + Vector3(-1, 4.8, -13))
	await wait(0.6)
	await shot("lunch")
	G.world.sky.hour = 9.5
	v.incoming({"carrot": 6, "soup": 6})
	view(o + Vector3(-6, 4.1, 12), o + Vector3(-18, 6, 17))
	for i in 95: v.step(0.1)
	await wait(0.6)
	await shot("rocket")
	G.world.sky.hour = 19.8
	for i in 1100: v.step(0.1)
	view(o + Vector3(-15.5, 4.1, 8.5), o + Vector3(-8, 5, 4.0))
	await wait(0.8)
	await shot("evening")
	v.people[0].position = Vector3(-13.4, 4.02, 7.4)
	v.people[0].use()
	view(o + Vector3(-15.0, 4.1, 8.6), o + Vector3(-13.4, 5.2, 7.4))
	await wait(0.5)
	await shot("talk")
	main.hud.screens.open_tablet("isles")
	await wait(0.5)
	await shot("tab")
	main.hud.screens.open_tablet("map")
	await wait(0.5)
	await shot("map")
	main.hud.screens.close()


func isles2() -> void:
	begin()
	G.tier = 5
	var tr: Travel = main.travel
	for i: int in [1, 2, 3, 4, 5]:
		G.villages[i] = {"food": 9000.0, "got": 1e6, "last": DB.REGIONS[i].need, "post": 0.0}
		await tr.go(i, true)
		var o := Isles.centre(i)
		G.world.sky.hour = 10.0
		for k in 200: tr.village.step(0.1)
		view(o + Vector3(7, 7.5, 19), o + Vector3(-2, 5.5, -6))
		G.player.process_mode = Node.PROCESS_MODE_DISABLED
		(G.player as Player).cam.global_transform = Transform3D(Basis(), o + Vector3(9, 11, 21)).looking_at(o + Vector3(-1, 5, -5))
		await wait(1.0)
		await shot(DB.REGIONS[i].id)
		G.player.process_mode = Node.PROCESS_MODE_INHERIT


## Frame rate in a full village compared with an empty home island.
func vperf() -> void:
	G.tier = 5
	begin()
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = 0
	view(Vector3(6, 5, 24), Vector3(-2, 5, -6))
	await wait(4.0)
	await shot("home")
	for i: int in [3, 4]:
		G.villages[i] = {"food": 9000.0, "got": 1e6, "last": DB.REGIONS[i].need, "post": 0.0}
		await main.travel.go(i, true)
		var o := Isles.centre(i)
		for h: float in [10.0, 20.0]:
			G.world.sky.hour = h
			view(o + Vector3(6, 5, 24), o + Vector3(-2, 5, -6))
			await wait(5.0)
			await shot("%s_%d" % [DB.REGIONS[i].id, int(h)])
			print("  process %.1f ms  physics %.1f ms" % [Performance.get_monitor(Performance.TIME_PROCESS) * 1000, Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000])


## What do the other islands cost, seen from home?
func costs() -> void:
	G.tier = 5
	begin()
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = 0
	view(Vector3(6, 5, 24), Vector3(-2, 5, -6))
	await wait(3.0)
	await _cost("all")
	for v in main.travel.villages: v.process_mode = Node.PROCESS_MODE_DISABLED
	await _cost("villages paused")
	for v in main.travel.villages: v.visible = false
	await _cost("villages hidden")
	main.world.sky._clouds.visible = false
	await _cost("no clouds")
	for i in range(1, 7): main.worlds[i].visible = false
	await _cost("islands hidden")
	main.ocean.visible = false
	await _cost("no ocean")
	for i in range(1, 7): main.worlds[i].process_mode = Node.PROCESS_MODE_DISABLED
	await _cost("islands paused")
	for i in range(1, 7): main.worlds[i].queue_free()
	main.worlds.resize(1)
	await _cost("islands gone")


func _cost(what: String) -> void:
	await wait(0.7)
	var vp := get_viewport().get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(vp, true)
	var n := Engine.get_process_frames()
	var t := Time.get_ticks_usec()
	var g := 0.0
	var c := 0.0
	var k := 0
	while Time.get_ticks_usec() - t < 2000000:
		await get_tree().process_frame
		g += RenderingServer.viewport_get_measured_render_time_gpu(vp)
		c += RenderingServer.viewport_get_measured_render_time_cpu(vp) + RenderingServer.get_frame_setup_time_cpu()
		k += 1
	print("cost %-18s %5.2f ms/frame  gpu %5.2f  render cpu %5.2f  tris %d" % [what, (Time.get_ticks_usec() - t) / 1000.0 / (Engine.get_process_frames() - n), g / k, c / k, RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)])
