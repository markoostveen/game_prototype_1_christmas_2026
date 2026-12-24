extends Node3D
## Boot, title, play, pause and save. Everything else hangs off this node.

const SAVE := "user://island.json"
const AUTOSAVE := 60.0

var world: World                 # the home island; G.world is the one the player is on
var worlds: Array[World] = []    # home first, then one per region, all in this scene
var ocean: MultiMeshInstance3D
var _homely: Array[Node3D] = []  # home things that are not drawn from across the sea
var travel: Travel
var factory: Factory
var player: Player
var builder: Builder
var interactor: Interactor
var hud: Hud
var items: ItemRenderer
var critters: Critters
var pals: Pals
var tutorial: Tutorial
var playing := false
var busy := false
var _title_cam: Camera3D
var _load: Control
var _load_l: Label
var _load_b: ProgressBar
var _save_t := 0.0
var _title_t := 0.0
var _anim_i := 0
var _pending: Array = []        # region popups waiting for the rocket to clear


func _ready() -> void:
	G.main = self
	get_tree().auto_accept_quit = false
	hud = Hud.new()
	add_child(hud)
	G.hud = hud
	hud.play_visible(false)
	_loading_screen()
	travel = Travel.new()
	add_child(travel)
	_title_cam = Camera3D.new()
	_title_cam.far = 2600
	_title_cam.fov = 58
	add_child(_title_cam)
	G.region_done.connect(func(i: int) -> void: _pending.append(i))
	G.delivered.connect(_on_delivered)
	Settings.changed.connect(func(_k: String) -> void: pass)
	if "--shot" in OS.get_cmdline_user_args(): return
	var d := _read()
	await build(int(d.get("seed", 20261224)), d)
	to_title()


func _loading_screen() -> void:
	var cl := CanvasLayer.new()
	cl.layer = 20
	add_child(cl)
	_load = ColorRect.new()
	(_load as ColorRect).color = Color("fddea3")
	_load.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_load.theme = UI.theme()
	cl.add_child(_load)
	var c := CenterContainer.new()
	c.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_load.add_child(c)
	var v := UI.vbox(20)
	c.add_child(v)
	var ic := UI.icon("carrot", 150)
	ic.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	v.add_child(ic)
	_load_l = UI.label("Waking up", 32, UI.INK, true)
	_load_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(_load_l)
	_load_b = UI.bar(0, UI.ORANGE, 22)
	_load_b.custom_minimum_size.x = 460
	v.add_child(_load_b)


func capture(on: bool) -> void:
	if not playing or "--shot" in OS.get_cmdline_user_args(): on = false
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED if on else Input.MOUSE_MODE_VISIBLE
	if player: player.frozen = hud.screens.is_open() or travel.flying


## Height of the ground anywhere in the archipelago; deep water counts as -9.
func ground_at(x: float, z: float) -> float:
	var i := Isles.at(x, z)
	return worlds[i + 1].ground(x, z) if i > -2 and i + 1 < worlds.size() else -9.0


## The player is at p: that island becomes the current one. At sea it stays the last one.
func locate(p: Vector3) -> void:
	var i := Isles.at(p.x, p.z)
	if i == -2 or worlds.size() < Isles.LIST.size() + 1 or worlds[i + 1] == G.world and G.isle == i: return
	G.isle = i
	G.world = worlds[i + 1]
	travel.village = travel.villages[i] if i >= 0 else null
	if builder and i >= 0: builder.cancel()


## Choose how much to draw of every island for a camera at eye.
func look_from(eye: Vector3) -> void:
	for w in worlds:
		var d := Vector2(eye.x - w.position.x, eye.z - w.position.z).length()
		w.set_near(d < (560.0 if w.near else 520.0))
	var far := Vector2(eye.x, eye.z).length()
	for n in _homely: n.visible = far < (900.0 if n == factory else 520.0)


func show_progress(t: String, f: float) -> void:
	if not travel.flying and not t.is_empty(): _load_l.text = t
	_load_b.value = f


## The loading curtain, also used as the cloud the bird disappears into.
func veil(on: bool, text: String, secs: float) -> void:
	if on:
		_load_l.text = text
		_load_b.value = 0.0
		if not _load.visible: _load.modulate.a = 0.0
		_load.visible = true
	if secs > 0.0:
		var t := create_tween()
		t.tween_property(_load, "modulate:a", 1.0 if on else 0.0, secs)
		await t.finished
	_load.modulate.a = 1.0 if on else 0.0
	_load.visible = on


# ------------------------------------------------------------------ building a session

func build(seed_value: int, d: Dictionary) -> void:
	var t0 := Time.get_ticks_msec()
	busy = true
	playing = false
	_load.visible = true
	_load.modulate.a = 1.0
	hud.play_visible(false)
	await _tear_down()
	G.reset()
	G.sandbox = false
	world = World.new()
	add_child(world)
	G.world = world
	world.progress.connect(show_progress)
	await world.generate(seed_value)
	worlds = [world]
	ocean = World.ocean()
	ocean.set_meta("session", true)
	add_child(ocean)
	if d.has("g"): G.load_data(d.g)
	for i in Isles.LIST.size():
		show_progress("Discovering %s" % Isles.title(i), 0.2 + 0.1 * i)
		var w := World.new()
		w.sky = world.sky
		w.theme = (Isles.LIST[i].theme as Dictionary).duplicate()
		w.theme.name = Isles.title(i)
		w.position = Isles.centre(i)
		add_child(w)
		await w.generate(Isles.seed_of(seed_value, i))
		worlds.append(w)
		var vl := Village.new()
		vl.isle = i
		vl.w = w
		w.add_child(vl)
		travel.villages.append(vl)
		w.set_near(false)
	Settings.apply_quality(world)
	factory = Factory.new()
	factory.world = world
	add_child(factory)
	G.factory = factory
	if d.has("f"):
		world.flora.load_data(d.get("flora", []))
		factory.load_data(d.f)
		world.sky.hour = d.get("hour", 9.0)
	else:
		var y := WorldData.YARD_H + 0.02
		factory.place("cannery", Transform3D(Basis(), Vector3(-6, y, -17)))
		factory.place("launchpad", Transform3D(Basis(), Vector3(14, y, 3)))
	for b in factory.buildings:
		if b is Launchpad:
			factory.pad = b
			_wire_pad(b)
		if b is Cannery: factory.cannery = b
	items = ItemRenderer.new()
	add_child(items)
	items.setup(factory)
	var cb := Cables.new()
	cb.factory = factory
	add_child(cb)
	cb.set_meta("session", true)
	player = Player.new()
	add_child(player)
	G.player = player
	var pp: Array = d.get("player", [])
	if pp.size() >= 4: player.teleport(Vector3(pp[0], pp[1], pp[2]), pp[3])
	else: player.teleport(Vector3(-2, WorldData.YARD_H + 0.3, -7), PI + 0.55)
	locate(player.global_position)
	builder = Builder.new()
	add_child(builder)
	builder.mode_changed.connect(hud.refresh_hotbar)
	interactor = Interactor.new()
	add_child(interactor)
	critters = Critters.new()
	add_child(critters)
	pals = Pals.new()
	add_child(pals)
	for i in world.data.seeds.size():
		if i in G.taken_seeds: continue
		var s := GoldenSeed.new()
		s.index = i
		s.position = world.data.seeds[i] + Vector3(0, 1.1, 0)
		world.add_child(s)
	for i in world.data.crates.size():
		var c := SupplyPod.new()
		c.index = i
		c.opened = i in G.opened_crates
		c.position = world.data.crates[i]
		world.add_child(c)
	_homely = [factory, items, cb, pals]
	tutorial = Tutorial.new()
	add_child(tutorial)
	hud.load_data(d.get("hud", {}))
	hud.refresh_order()
	_pending.clear()
	_save_t = 0.0
	# let shaders and physics settle behind the curtain
	for i in 6: await get_tree().process_frame
	busy = false
	print("[main] ready in %d ms" % (Time.get_ticks_msec() - t0))
	var t := create_tween()
	t.tween_property(_load, "modulate:a", 0.0, 0.5)
	t.tween_callback(func() -> void: _load.visible = false)


func _tear_down() -> void:
	travel.reset()
	_homely.clear()
	for i in range(1, worlds.size()): worlds[i].queue_free()
	worlds.clear()
	G.player = null
	G.world = null
	G.factory = null
	for n: Node in [tutorial, pals, critters, interactor, builder, player, items, factory, world]:
		if n and is_instance_valid(n): n.queue_free()
	for c in get_children():
		if c.has_meta("session"): c.queue_free()
	tutorial = null; critters = null; pals = null; interactor = null; builder = null; player = null; items = null; factory = null; world = null
	await get_tree().process_frame
	await get_tree().process_frame


func _wire_pad(p: Launchpad) -> void:
	p.lifted.connect(func(b: Dictionary) -> void:
		var c := {}
		for i: int in b: c[DB.item_ids[i]] = b[i]
		travel.villages[G.target_was].incoming(c)
		Sfx.at("rocket", p.global_position, 1.0, 1.0, 0.02)
		var d := player.global_position.distance_to(p.global_position)
		player.shake(clampf(1.2 - d / 60.0, 0.0, 1.0)))


func new_game(seed_value: int, sandbox := false) -> void:
	if busy: return
	hud.screens.close()
	if FileAccess.file_exists(SAVE): DirAccess.copy_absolute(ProjectSettings.globalize_path(SAVE), ProjectSettings.globalize_path(SAVE + ".bak"))
	await build(seed_value, {})
	G.sandbox = sandbox
	hud.refresh_hotbar()
	_start()
	save_game()


func continue_game() -> void:
	if busy: return
	_start()


func _start() -> void:
	playing = true
	hud.screens.close()
	hud.play_visible(true)
	player.cam.make_current()
	capture(true)
	tutorial.start()


func to_title() -> void:
	playing = false
	if builder: builder.cancel()
	if hud.minigame.active(): hud.minigame.stop()
	interactor.clear()
	hud.play_visible(false)
	_title_cam.make_current()
	hud.screens.open_title(has_save())


func has_save() -> bool: return FileAccess.file_exists(SAVE)


func _read() -> Dictionary:
	for p: String in [SAVE, SAVE + ".old"]:
		if not FileAccess.file_exists(p): continue
		var d: Variant = JSON.parse_string(FileAccess.get_file_as_string(p))
		if d is Dictionary and (d as Dictionary).has("seed"): return d
	return {}


## Everything a save holds. In the air the player still counts as standing where the flight began.
func snapshot() -> Dictionary:
	var p := player.global_position
	return {"v": 1, "seed": world.data.seed_value, "g": G.save_data(), "f": factory.save_data(), "flora": world.flora.save_data(), "hour": world.sky.hour,
		"player": [p.x, p.y, p.z, player.yaw], "hud": hud.save_data()}


func save_game() -> void:
	if factory == null or player == null or "--shot" in OS.get_cmdline_user_args(): return
	var d := snapshot()
	# write beside, then swap, so a crash never eats the island
	var f := FileAccess.open(SAVE + ".new", FileAccess.WRITE)
	if f == null:
		G.toast.emit("Could not save", "bad")
		return
	f.store_string(JSON.stringify(d))
	f.close()
	var dir := DirAccess.open("user://")
	if dir.file_exists("island.json"): dir.rename("island.json", "island.json.old")
	dir.rename("island.json.new", "island.json")
	_save_t = 0.0


# ------------------------------------------------------------------ running

func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST:
		if playing: save_game()
		get_tree().quit()
	elif what == NOTIFICATION_APPLICATION_FOCUS_OUT and playing and not busy and not travel.flying and hud and not hud.screens.is_open() and not "--shot" in OS.get_cmdline_user_args():
		if hud.minigame.active(): hud.minigame.stop()
		hud.screens.open_pause()


func _physics_process(dt: float) -> void:
	if factory and not busy: factory.tick(dt)
	if playing and not travel.flying: interactor.scan()


func _process(dt: float) -> void:
	if busy or factory == null: return
	var cam := get_viewport().get_camera_3d()
	if cam: look_from(cam.global_position)
	if cam and items.visible:
		items.draw(cam, Engine.get_physics_interpolation_fraction())
		_animate(cam, dt)
	if not playing:
		_title_t += dt
		var a := 0.9 + _title_t * 0.035
		_title_cam.position = Vector3(4 + cos(a) * 40, 19 + sin(_title_t * 0.1) * 2.0, -2 + sin(a) * 40)
		_title_cam.look_at(Vector3(4, 8, -4))
		_title_cam.h_offset = -9.0
		return
	if not travel.flying: locate(player.global_position)
	G.play_time += dt
	G.tick_villages(dt)
	_save_t += dt
	if travel.flying: return
	if _save_t > AUTOSAVE: save_game()
	if not _pending.is_empty() and not travel.flying and not hud.screens.is_open() and not hud.minigame.active() and factory.pad.phase in [Launchpad.Ph.AWAY, Launchpad.Ph.ARRIVE, Launchpad.Ph.LOADING]: _celebrate(_pending.pop_front())


## Near machines animate every frame, distant ones take turns.
func _animate(cam: Camera3D, dt: float) -> void:
	_anim_i += 1
	var eye := cam.global_position
	var fwd := -cam.global_transform.basis.z
	for b in factory.buildings:
		var to := b.global_position - eye
		var d := to.length()
		if d > 25.0 and to.dot(fwd) < -8.0: continue
		if d < 55.0: b.animate(dt)
		elif d < 170.0 and (_anim_i + b.uid) % 4 == 0: b.animate(dt * 4.0)


func _celebrate(i: int) -> void:
	builder.cancel()
	Sfx.play("fanfare", 0.9, 1.0, 0.0)
	var at := player.global_position + player.aim() * Vector3(6, 0, 6)
	for k in 3: Fx.burst(self, at + Vector3(k * 3 - 3, 0.5, 0), "confetti", 70, 1.0)
	hud.refresh_hotbar()
	if i == DB.REGIONS.size() - 1: hud.screens.open_ending()
	else: hud.screens.open_region(i)
	save_game()


func _on_delivered(_batch: Dictionary, hearts: int, bonus: float) -> void:
	if not playing: return
	Sfx.play("hearts", 0.7)
	G.toast.emit("+%d hearts%s" % [hearts, "  Perfect launch!" if bonus > 0.2 else ("  Nice launch!" if bonus > 0.0 else "")], "good")
	Fx.burst(self, factory.pad.global_position + Vector3(0, 3, 0), "heart", 30, 2.2)


func _unhandled_input(e: InputEvent) -> void:
	if not playing or busy or player == null or travel.flying: return
	if hud.screens.is_open():
		if hud.screens.key(e): get_viewport().set_input_as_handled()
		return
	if hud.minigame.active(): return
	if builder.handle(e): return
	if travel.away():
		for a: String in ["build", "belt", "dismantle", "copy", "goggles", "slot1", "slot2", "slot3", "slot4", "slot5", "slot6", "slot7", "slot8", "slot9"]:
			if e.is_action_pressed(a):
				G.toast.emit("Machines belong on your home island. Press %s to fly back." % Settings.key_name("bird"), "info")
				return
	if e.is_action_pressed("menu"): hud.screens.open_pause()
	elif e.is_action_pressed("bird"): travel.whistle()
	elif e.is_action_pressed("use"):
		if not builder.active(): interactor.use()
	elif e.is_action_pressed("build"): hud.screens.open_build()
	elif e.is_action_pressed("belt"): builder.choose("belt3" if G.unlocked("belt3") else ("belt2" if G.unlocked("belt2") else "belt"))
	elif e.is_action_pressed("dismantle"): builder.dismantle_mode()
	elif e.is_action_pressed("copy"): builder.copy_target()
	elif e.is_action_pressed("tablet"): hud.screens.open_tablet()
	elif e.is_action_pressed("camera"): player.toggle_view()
	elif e.is_action_pressed("lamp"):
		player.torch.visible = not player.torch.visible
		Sfx.play("ui_click", 0.5)
	elif e.is_action_pressed("goggles"):
		hud.goggles = not hud.goggles
		Sfx.play("ui_pick", 0.5, 1.3 if hud.goggles else 0.9)
	else:
		for i in 9:
			if e.is_action_pressed("slot%d" % (i + 1)):
				var id: String = hud.hot[i]
				if id == "": pass
				elif builder.active() and builder.id == id and builder.mode != Builder.M.DISMANTLE: builder.cancel()
				else: builder.choose(id)


func _input(e: InputEvent) -> void:
	# menus are modal: their keys come first, even with a button focused
	if hud and hud.screens.is_open() and e is InputEventKey and (e as InputEventKey).pressed and not (e as InputEventKey).echo:
		if get_viewport().gui_get_focus_owner() is LineEdit and not e.is_action_pressed("menu"): return
		if hud.screens.open in ["title"] : return
		if e.is_action_pressed("menu") or e.is_action_pressed("build") or e.is_action_pressed("tablet") or e.is_action_pressed("use") or hud.screens.open == "build":
			if hud.screens.key(e): get_viewport().set_input_as_handled()
