extends Node
## Sound: one-shots, positional one-shots, machine loops, ambience and adaptive music.

const DIR := "res://assets/audio/"
var _cache := {}
var _pool: Array[AudioStreamPlayer] = []
var _pool3: Array[AudioStreamPlayer3D] = []
var _i := 0
var _i3 := 0
var _amb := {}
var _music := {}
var _loops: Array[AudioStreamPlayer3D] = []
var _loop_t := 0.0
var _last := {}
var silent := false


func _init() -> void:
	silent = DisplayServer.get_name() == "headless"
	for n: String in ["Music", "Sfx", "Amb"]:
		if AudioServer.get_bus_index(n) < 0:
			AudioServer.add_bus()
			AudioServer.set_bus_name(AudioServer.bus_count - 1, n)


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	Settings.apply_volume()
	if silent: return
	for i in 14:
		var p := AudioStreamPlayer.new()
		p.bus = "Sfx"
		add_child(p)
		_pool.append(p)
	for i in 20:
		var p := _p3(38.0, 7.0)
		_pool3.append(p)
	for i in 8:
		var p := _p3(22.0, 4.0)
		_loops.append(p)
	for a: String in ["amb_day", "amb_night", "amb_water"]:
		_amb[a] = _layer(a, "Amb")
	for m: String in ["music_pad", "music_pluck", "music_beat"]:
		_music[m] = _layer(m, "Music")
	for p: AudioStreamPlayer in _music.values(): p.play()
	for p: AudioStreamPlayer in _amb.values(): p.play()


func _p3(dist: float, unit: float) -> AudioStreamPlayer3D:
	var p := AudioStreamPlayer3D.new()
	p.bus = "Sfx"
	p.max_distance = dist
	p.unit_size = unit
	p.attenuation_model = AudioStreamPlayer3D.ATTENUATION_INVERSE_DISTANCE
	add_child(p)
	return p


func _layer(n: String, bus: String) -> AudioStreamPlayer:
	var p := AudioStreamPlayer.new()
	p.stream = stream(n, true)
	p.bus = bus
	p.volume_db = -80
	add_child(p)
	return p


func stream(n: String, loop := false) -> AudioStream:
	if not _cache.has(n):
		var path := DIR + n + ".ogg"
		var s: AudioStream = load(path) if ResourceLoader.exists(path) else null
		if s is AudioStreamOggVorbis: (s as AudioStreamOggVorbis).loop = loop
		_cache[n] = s
	return _cache[n]


func _limited(n: String, gap: float) -> bool:
	var t := Time.get_ticks_msec() / 1000.0
	if t - _last.get(n, -9.0) < gap: return true
	_last[n] = t
	return false


func play(n: String, vol := 1.0, pitch := 1.0, vary := 0.05) -> void:
	if silent or _limited(n, 0.03): return
	var s := stream(n)
	if s == null: return
	var p := _pool[_i]
	_i = (_i + 1) % _pool.size()
	p.stream = s
	p.volume_db = linear_to_db(vol)
	p.pitch_scale = pitch * randf_range(1.0 - vary, 1.0 + vary)
	p.play()


func at(n: String, pos: Vector3, vol := 1.0, pitch := 1.0, vary := 0.08) -> void:
	if silent: return
	var cam := get_viewport().get_camera_3d()
	if cam == null or cam.global_position.distance_to(pos) > 60.0: return
	var s := stream(n)
	if s == null: return
	var p := _pool3[_i3]
	_i3 = (_i3 + 1) % _pool3.size()
	p.stream = s
	p.max_distance = 220.0 if n.begins_with("rocket") else 45.0
	p.unit_size = 30.0 if n.begins_with("rocket") else 7.0
	p.global_position = pos
	p.volume_db = linear_to_db(vol)
	p.pitch_scale = pitch * randf_range(1.0 - vary, 1.0 + vary)
	p.play()


const LOOP_OF := {"farm": "loop_soft", "well": "loop_water", "kettle": "loop_bubble", "mill": "loop_wood", "mixer": "loop_motor", "oven": "loop_fire",
	"barn": "loop_soft", "creamery": "loop_motor", "pizzeria": "loop_motor", "packer": "loop_soft", "turbine": "loop_wind"}


func _process(dt: float) -> void:
	if silent: return
	var night := 0.0
	var near_water := 0.0
	var busy := 0.0
	var in_world := G.world != null and G.world.ready_done and G.player != null
	if in_world:
		night = G.world.sky.night
		var p := G.player.global_position
		near_water = clampf(1.0 - (G.world.water_distance(p.x, p.z) - 2.0) / 26.0, 0.0, 1.0)
		if G.factory:
			for b in G.factory.buildings:
				if b is Station and (b as Station).state == Station.St.WORKING: busy += 1.0
		busy = clampf(busy / 8.0, 0.0, 1.0)
	_fade(_amb.amb_day, (1.0 - night) * 0.8 if in_world else 0.35, dt)
	_fade(_amb.amb_night, night * 0.8, dt)
	_fade(_amb.amb_water, near_water * 0.8, dt)
	_fade(_music.music_pad, 0.8, dt * 0.5)
	_fade(_music.music_pluck, 0.7 if in_world else 0.45, dt * 0.4)
	_fade(_music.music_beat, busy * 0.75, dt * 0.25)
	_loop_t -= dt
	if _loop_t <= 0.0 and in_world and G.factory:
		_loop_t = 0.35
		_assign_loops()


func _fade(p: AudioStreamPlayer, target: float, dt: float) -> void:
	var cur := db_to_linear(p.volume_db)
	p.volume_db = linear_to_db(maxf(move_toward(cur, target, dt * 0.6), 0.0001))


## The few nearest running machines get the loop players.
func _assign_loops() -> void:
	var here := G.player.global_position
	var cand := []
	for b in G.factory.buildings:
		if G.isle >= 0: break
		if not LOOP_OF.has(b.id): continue
		if b is Station and (b as Station).state != Station.St.WORKING: continue
		var d := b.global_position.distance_to(here)
		if d < 24.0: cand.append([d, b])
	cand.sort_custom(func(a: Array, c: Array) -> bool: return a[0] < c[0])
	cand.resize(mini(cand.size(), _loops.size()))
	var want := {}
	for c: Array in cand: want[c[1].uid] = c[1]
	for p in _loops:
		var u: int = p.get_meta("u", 0)
		if want.has(u): want.erase(u)
		elif u != 0:
			p.stop()
			p.set_meta("u", 0)
	for u: int in want:
		for p in _loops:
			if p.get_meta("u", 0) == 0:
				var b: Building = want[u]
				p.stream = stream(LOOP_OF[b.id], true)
				if p.stream == null: break
				p.global_position = b.global_position + Vector3(0, 1.5, 0)
				p.volume_db = -9
				p.pitch_scale = randf_range(0.93, 1.07)
				p.play(randf() * 1.5)
				p.set_meta("u", u)
				break
