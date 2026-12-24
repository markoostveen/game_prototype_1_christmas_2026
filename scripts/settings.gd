extends Node
## Player preferences and the input map. Stored in user://settings.cfg.

signal changed(key: String)

const PATH := "user://settings.cfg"
const QUALITY := ["Low", "Medium", "High", "Ultra"]
var v := {
	"quality": 2, "fullscreen": true, "vsync": true, "scale": 1.0, "fov": 80.0,
	"sens": 1.0, "invert": false, "bob": true, "shake": true,
	"vol_master": 0.8, "vol_music": 0.55, "vol_sfx": 0.9, "vol_amb": 0.7,
}

const KEYS := {
	"fwd": [KEY_W, KEY_UP], "back": [KEY_S, KEY_DOWN], "left": [KEY_A, KEY_LEFT], "right": [KEY_D, KEY_RIGHT],
	"jump": [KEY_SPACE], "sprint": [KEY_SHIFT], "free": [KEY_CTRL], "use": [KEY_E], "build": [KEY_Q], "belt": [KEY_B], "dismantle": [KEY_X],
	"rotate": [KEY_R], "copy": [KEY_C], "goggles": [KEY_G], "tablet": [KEY_TAB], "camera": [KEY_V], "lamp": [KEY_F], "bird": [KEY_T], "menu": [KEY_ESCAPE],
	"raise": [KEY_PAGEUP, KEY_BRACKETRIGHT], "lower": [KEY_PAGEDOWN, KEY_BRACKETLEFT],
	"slot1": [KEY_1], "slot2": [KEY_2], "slot3": [KEY_3], "slot4": [KEY_4], "slot5": [KEY_5], "slot6": [KEY_6], "slot7": [KEY_7], "slot8": [KEY_8], "slot9": [KEY_9],
}


func _init() -> void:
	for a: String in KEYS:
		if not InputMap.has_action(a): InputMap.add_action(a)
		for k: Key in KEYS[a]:
			var e := InputEventKey.new()
			# physical keys keep WASD in place on AZERTY and Dvorak
			e.physical_keycode = k
			InputMap.action_add_event(a, e)
	for q: Array in [["place", MOUSE_BUTTON_LEFT], ["cancel", MOUSE_BUTTON_RIGHT], ["copy", MOUSE_BUTTON_MIDDLE], ["wheel_up", MOUSE_BUTTON_WHEEL_UP], ["wheel_down", MOUSE_BUTTON_WHEEL_DOWN]]:
		if not InputMap.has_action(q[0]): InputMap.add_action(q[0])
		var e := InputEventMouseButton.new()
		e.button_index = q[1]
		InputMap.action_add_event(q[0], e)
	var cf := ConfigFile.new()
	if cf.load(PATH) == OK:
		for k: String in v:
			var x: Variant = cf.get_value("s", k, v[k])
			if typeof(x) == typeof(v[k]): v[k] = x


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	apply_window()
	apply_volume()


static func key_name(action: String) -> String:
	for e in InputMap.action_get_events(action):
		if e is InputEventKey:
			var k: Key = (e as InputEventKey).physical_keycode
			if DisplayServer.get_name() != "headless": k = DisplayServer.keyboard_get_label_from_physical(k)
			return OS.get_keycode_string(k)
		if e is InputEventMouseButton: return ["", "LMB", "RMB", "MMB", "Wheel", "Wheel"][mini((e as InputEventMouseButton).button_index, 5)]
	return "?"


func put(key: String, x: Variant) -> void:
	if v[key] == x: return
	v[key] = x
	if key in ["fullscreen", "vsync"]: apply_window()
	if key.begins_with("vol_"): apply_volume()
	changed.emit(key)


func save() -> void:
	var cf := ConfigFile.new()
	for k: String in v: cf.set_value("s", k, v[k])
	cf.save(PATH)


func apply_window() -> void:
	if DisplayServer.get_name() == "headless" or "--shot" in OS.get_cmdline_user_args(): return
	var want := DisplayServer.WINDOW_MODE_FULLSCREEN if v.fullscreen else DisplayServer.WINDOW_MODE_WINDOWED
	var cur := DisplayServer.window_get_mode()
	if v.fullscreen != (cur == DisplayServer.WINDOW_MODE_FULLSCREEN): DisplayServer.window_set_mode(want)
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_ENABLED if v.vsync else DisplayServer.VSYNC_DISABLED)


func apply_volume() -> void:
	for q: Array in [["Master", "vol_master"], ["Music", "vol_music"], ["Sfx", "vol_sfx"], ["Amb", "vol_amb"]]:
		var i := AudioServer.get_bus_index(q[0])
		if i < 0: continue
		AudioServer.set_bus_volume_db(i, linear_to_db(maxf(v[q[1]], 0.0001)))
		AudioServer.set_bus_mute(i, v[q[1]] < 0.005)


## Push the graphics preset into a running world.
func apply_quality(w: World) -> void:
	var q: int = v.quality
	var vp := get_viewport()
	vp.scaling_3d_mode = Viewport.SCALING_3D_MODE_FSR2 if v.scale < 0.99 else Viewport.SCALING_3D_MODE_BILINEAR
	vp.scaling_3d_scale = v.scale
	vp.msaa_3d = [Viewport.MSAA_DISABLED, Viewport.MSAA_2X, Viewport.MSAA_4X, Viewport.MSAA_4X][q] if v.scale >= 0.99 else Viewport.MSAA_DISABLED
	vp.screen_space_aa = Viewport.SCREEN_SPACE_AA_FXAA if q == 0 else Viewport.SCREEN_SPACE_AA_DISABLED
	RenderingServer.directional_shadow_atlas_set_size([1024, 2048, 4096, 4096][q], true)
	RenderingServer.directional_soft_shadow_filter_set_quality([RenderingServer.SHADOW_QUALITY_HARD, RenderingServer.SHADOW_QUALITY_SOFT_VERY_LOW, RenderingServer.SHADOW_QUALITY_SOFT_LOW, RenderingServer.SHADOW_QUALITY_SOFT_MEDIUM][q])
	if w == null or w.sky == null: return
	w.sky.env.ssao_enabled = q >= 2
	w.sky.env.glow_enabled = q >= 1
	w.sky.sun.directional_shadow_max_distance = [70.0, 110.0, 170.0, 230.0][q]
	w.sky.sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS if q < 2 else DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS
	for x: World in G.main.worlds:
		if x.grass: x.grass.set_density(q)
		if x.flora: x.flora.set_detail([0.5, 0.75, 1.0, 1.5][q])
