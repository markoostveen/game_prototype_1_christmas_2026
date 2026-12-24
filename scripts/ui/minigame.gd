class_name Minigame
extends Control
## Runs the hands-on game for a Gadget. Draws its own meter at the bottom centre.

signal finished(score: float)

var g: Gadget = null
var kind := ""
var t := 0.0
var val := 0.0
var phase := 0.0
var hits: Array[float] = []
var zone := Vector2(0.4, 0.6)
var rounds := 1
var goal := 0.0
var good := 0.0
var spent := 0.0
var mouse := Vector2.ZERO
var ang := 0.0
var lit := -1
var lit_t := 0.0
var idle := 0.0
var done_t := -1.0
var result := 0.0
var flash := 0.0
var auto := false                 # tests and trailers: plays by itself
var _held := false
var _snd := 0.0
var _dir := 0


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visible = false


func active() -> bool: return g != null


func start(gad: Gadget) -> void:
	g = gad
	kind = gad.kind
	t = 0.0; val = 0.0; phase = 0.0; hits.clear(); goal = 0.0; good = 0.0; spent = 0.0; ang = 0.0
	mouse = Vector2.ZERO; lit = -1; lit_t = 0.5; idle = 0.0; done_t = -1.0; flash = 0.0; _dir = 0
	_held = true                      # ignore the press that opened it
	rounds = {"timing": 5, "simon": 6, "lever": 1}.get(kind, 1)
	match kind:
		"charge": _zone(0.2, 0.6, 0.85)
		"timing": _zone(0.2, 0.25, 0.75)
		"lever": zone = Vector2(0.44, 0.56)
		"balance": val = 0.3; zone = Vector2(0.42, 0.66)
	g.in_use = true
	visible = true
	var pl: Player = G.player
	pl.frozen = true
	var eye := g.global_transform * g.eye
	var at := g.global_transform * g.look
	pl.cam_override = Transform3D(Basis(), eye).looking_at(at, Vector3.UP)
	pl.use_override = true
	Sfx.play("ui_open", 0.4)


func _zone(w: float, lo: float, hi: float) -> void:
	var c := randf_range(lo, hi)
	zone = Vector2(clampf(c - w / 2, 0.02, 0.98 - w), clampf(c - w / 2, 0.02, 0.98 - w) + w)


func stop() -> void:
	if g == null: return
	g.in_use = false
	g = null
	visible = false
	G.player.use_override = false
	G.player.frozen = false


func _end(score: float) -> void:
	if done_t >= 0: return
	result = clampf(score, 0, 1)
	done_t = 0.0
	g.apply(result)
	var top := g.global_transform * (g.look + Vector3(0, 0.7, 0))
	Fx.text(G.main, top, rating(result), [Color("d8e0ea"), Color("bfe89a"), Color("ffe45c")][_tier()], 72, 0.5)
	Fx.burst(G.main, top - Vector3(0, 0.5, 0), "heart" if kind == "pet" else "spark", 10 + int(result * 22), 0.7)
	Sfx.play(["mg_ok", "mg_good", "mg_perfect"][_tier()], 0.8, 1.0, 0.0)
	finished.emit(result)


func _tier() -> int: return 2 if result > 0.85 else (1 if result > 0.45 else 0)
static func rating(s: float) -> String: return "Perfect!" if s > 0.85 else ("Great!" if s > 0.6 else ("Good" if s > 0.35 else "Not bad"))


func _input(e: InputEvent) -> void:
	if g == null: return
	if e is InputEventMouseMotion: mouse += (e as InputEventMouseMotion).relative
	elif e.is_action_pressed("menu") or e.is_action_pressed("cancel"):
		get_viewport().set_input_as_handled()
		stop()
	elif kind == "simon" and done_t < 0:
		for i in 3:
			if e.is_action_pressed("slot%d" % (i + 1)): _simon(i)


func _process(dt: float) -> void:
	if g == null: return
	if not is_instance_valid(g):
		g = null
		visible = false
		G.player.use_override = false
		G.player.frozen = false
		return
	queue_redraw()
	flash = move_toward(flash, 0.0, dt * 3.0)
	if done_t >= 0:
		done_t += dt
		if done_t > 0.75: stop()
		return
	t += dt
	_snd -= dt
	var press := (Input.is_action_just_pressed("use") or Input.is_action_just_pressed("place")) and t > 0.15
	var hold := Input.is_action_pressed("use") or Input.is_action_pressed("place")
	if _held and not hold: _held = false
	if _held: hold = false
	var m := mouse
	mouse = Vector2.ZERO
	if auto:
		hold = true
		press = absf(val - (zone.x + zone.y) / 2) < 0.05
		m = Vector2.from_angle(t * 9.0) * 16.0
	idle = 0.0 if (hold or press or kind in ["timing", "simon", "lever"]) else idle + dt
	if idle > 6.0:
		stop()
		return
	match kind:
		"charge": _charge(dt, hold)
		"mash": _mash(dt, press or (auto and fmod(t, 0.14) < dt))
		"timing", "lever": _timing(dt, press)
		"stir": _stir(dt, hold, m)
		"plunge": _plunge(dt, hold, m)
		"pet": _pet(dt, hold, m)
		"balance": _balance(dt, hold)
		"simon": _simon_tick(dt)


func _pose(v: float, ph: float) -> void:
	if g and g.pose.is_valid(): g.pose.call(v, ph)


func _tick_sound(n: String, gap: float, vol := 0.4, pitch := 1.0) -> void:
	if _snd <= 0.0:
		_snd = gap
		Sfx.play(n, vol, pitch)


func _charge(dt: float, hold: bool) -> void:
	if hold:
		phase = 1.0
		val = minf(1.0, val + dt * (0.4 + val * 0.5))
		_tick_sound("ratchet", 0.12, 0.35, 0.8 + val * 0.7)
		if auto and val >= (zone.x + zone.y) / 2: hold = false
	if phase > 0.0 and (not hold or val >= 1.0):
		var mid := (zone.x + zone.y) / 2
		var d := absf(val - mid) / ((zone.y - zone.x) / 2)
		_end(1.0 - 0.25 * d * d if d <= 1.0 else maxf(0.1, 0.55 - (d - 1.0) * 0.2))
	_pose(val, t)


func _mash(dt: float, press: bool) -> void:
	if press:
		val += 0.105
		phase += 1.0
		flash = 1.0
		Sfx.play("pump", 0.55, 0.9 + val * 0.4)
	val = maxf(0.0, val - dt * 0.22)
	goal = lerpf(goal, phase, 1.0 - exp(-dt * 14.0))
	if phase > 0: spent += dt
	if val >= 1.0: _end(clampf(1.25 - (spent - 1.6) * 0.22, 0.3, 1.0))
	_pose(val, goal)


func _timing(dt: float, press: bool) -> void:
	phase += dt * (1.15 + hits.size() * 0.13) * (0.85 if kind == "lever" else 1.0)
	val = pingpong(phase, 1.0)
	if press and flash < 0.4:
		var mid := (zone.x + zone.y) / 2
		var d := absf(val - mid) / ((zone.y - zone.x) / 2)
		var s := 1.0 if d < 0.55 else (0.75 if d <= 1.0 else maxf(0.0, 0.4 - (d - 1.0) * 0.25))
		hits.append(s)
		flash = 1.0
		good = s
		Sfx.play("knock" if s > 0.5 else "miss", 0.7, 0.9 + hits.size() * 0.07, 0.02)
		if hits.size() >= rounds:
			var sum := 0.0
			for h in hits: sum += h
			_end(sum / rounds)
		else: _zone(0.2, 0.15, 0.85)
	if kind == "lever": _pose(1.0 if hits.size() > 0 else 0.12 * sin(t * 9.0) * 0.3, t)
	else: _pose(val, (hits.size() - minf(flash, 1.0)) * PI if g.host.id != "mill" else (hits.size() - flash) * TAU / 12.0)


func _stir(dt: float, hold: bool, m: Vector2) -> void:
	# circular motion = the mouse direction keeps turning the same way
	var sp := 0.0
	if hold and m.length() > 1.0:
		var a := m.angle()
		if good != 0.0: sp = absf(angle_difference(goal, a)) / dt
		goal = a
		good = 1.0
	ang = lerpf(ang, clampf(sp, 0.0, 30.0), 1.0 - exp(-dt * 4.0))
	val = clampf(ang / 16.0, 0.0, 1.0)
	zone = Vector2(0.28, 0.72)
	phase += dt * ang * 0.55
	if ang > 1.5:
		spent += dt
		if val > zone.x and val < zone.y:
			if hits.is_empty(): hits.append(0.0)
			hits[0] += dt
		_tick_sound("stir", 0.42, 0.35, 0.8 + val * 0.4)
	if spent > 4.0: _end((hits[0] if hits.size() > 0 else 0.0) / 3.2)
	_pose(val, phase)


func _plunge(dt: float, hold: bool, m: Vector2) -> void:
	if hold:
		val = clampf(val - m.y * 0.0065, 0.0, 1.0)
		if auto: val = 0.5 + 0.5 * sin(t * 7.0)
	if val > 0.86 and _dir != 1:
		_dir = 1
		phase += 0.5
		_tick_sound("churn", 0.05, 0.45, 1.1)
	elif val < 0.14 and _dir != -1:
		_dir = -1
		phase += 0.5
		_tick_sound("churn", 0.05, 0.45, 0.85)
	if phase > 0.5: spent += dt
	if phase >= 7.0: _end(clampf(1.3 - (spent - 2.6) * 0.16, 0.3, 1.0))
	_pose(val, t)


func _pet(dt: float, hold: bool, m: Vector2) -> void:
	var sp := m.length() / dt if hold else 0.0
	if auto: sp = 420.0
	ang = lerpf(ang, sp, 1.0 - exp(-dt * 5.0))
	val = clampf(ang / 1300.0, 0.0, 1.0)
	zone = Vector2(0.1, 0.6)
	if ang > 40.0:
		spent += dt
		phase += dt * clampf(ang / 260.0, 0.3, 3.0)
		if val > zone.x and val < zone.y:
			good += dt
			if fmod(good, 0.5) < dt: Fx.burst(G.main, g.global_transform * Vector3(0.1, 1.9, 0.7), "heart", 2, 0.5)
		if fmod(spent, 1.7) < dt: Sfx.play("moo", 0.5)
	if spent > 3.6: _end(good / 3.0)
	_pose(val, phase)


func _balance(dt: float, hold: bool) -> void:
	if auto: hold = val < (zone.x + zone.y) / 2
	ang = clampf(ang + ((1.5 if hold else -1.15) * dt), -0.75, 0.75)
	val = clampf(val + ang * dt * 1.15, 0.0, 1.0)
	if val <= 0.0 or val >= 1.0: ang = 0.0
	var c := 0.55 + sin(t * 0.9) * 0.17
	zone = Vector2(c - 0.13, c + 0.13)
	if hold:
		phase += dt * 2.2
		_tick_sound("bellows", 0.45, 0.35)
	if val > zone.x and val < zone.y: good += dt
	if t > 5.5: _end((good - 0.5) / 4.0)
	_pose(val, phase)


func _simon_tick(dt: float) -> void:
	lit_t -= dt
	if lit < 0:
		if lit_t <= 0.0:
			lit = (randi() % 2 + 1 + _dir) % 3
			_dir = lit
			lit_t = 1.35
			Sfx.play("ping", 0.45, [0.8, 1.0, 1.25][lit], 0.0)
	elif lit_t <= 0.0: _simon(-1)
	elif auto and lit_t < 0.9: _simon(lit)
	_pose((lit + 1) / 3.0 if lit >= 0 else 0.0, flash)


func _simon(i: int) -> void:
	if lit < 0: return
	var ok := i == lit
	hits.append(clampf(0.55 + lit_t * 0.6, 0.0, 1.0) if ok else 0.0)
	flash = 1.0
	good = 1.0 if ok else 0.0
	Sfx.play("knock" if ok else "miss", 0.6)
	lit = -1
	lit_t = 0.22
	if hits.size() >= rounds:
		var s := 0.0
		for h in hits: s += h
		_end(s / rounds)


# ------------------------------------------------------------------ drawing

const COLS := [Color("f0483a"), Color("ffc53d"), Color("4bb6ea")]


func _draw() -> void:
	if g == null: return
	var fat := UI.fat()
	var font := UI.body()
	var c := Vector2(size.x / 2, size.y - 190)
	var w := 620.0
	var card := UI.box(UI.CREAM, 26, 0, 0, Color.WHITE, 14)
	draw_style_box(card, Rect2(c.x - w / 2 - 40, c.y - 104, w + 80, 236))
	draw_string(fat, Vector2(c.x - w / 2, c.y - 56), g.title, HORIZONTAL_ALIGNMENT_CENTER, w, 34, UI.INK)
	draw_string(font, Vector2(c.x - w / 2, c.y - 22), g.hint, HORIZONTAL_ALIGNMENT_CENTER, w, 20, UI.INK2)
	var bar := Rect2(c.x - w / 2, c.y + 2, w, 46)
	if kind == "simon":
		for i in 3:
			var p := Vector2(c.x + (i - 1) * 130, c.y + 38)
			var on := lit == i
			draw_circle(p, 42 if on else 35, COLS[i].darkened(0.25))
			draw_circle(p - Vector2(0, 4), 40 if on else 33, COLS[i].lightened(0.25) if on else COLS[i].darkened(0.12))
			draw_string(fat, p + Vector2(-20, 9), str(i + 1), HORIZONTAL_ALIGNMENT_CENTER, 40, 34, Color.WHITE)
	else:
		draw_style_box(UI.box(Color("dcc69c"), 23, 0), bar)
		var ranged := kind in ["charge", "timing", "lever", "balance", "stir", "pet"]
		if ranged:
			draw_style_box(UI.box(UI.GREEN, 12, 0), Rect2(bar.position.x + zone.x * w, bar.position.y + 5, (zone.y - zone.x) * w, 36))
			var z := (zone.y - zone.x) * w * 0.5
			if kind in ["timing", "lever"]: draw_style_box(UI.box(Color("a5e06d"), 9, 0), Rect2(bar.position.x + zone.x * w + z * 0.45, bar.position.y + 8, z * 1.1, 30))
			var x := bar.position.x + clampf(val, 0.015, 0.985) * w
			draw_style_box(UI.box(UI.INK, 8, 0), Rect2(x - 8, bar.position.y - 9, 16, 64))
			draw_style_box(UI.box(Color.WHITE, 5, 0), Rect2(x - 4, bar.position.y - 5, 8, 56))
		else:
			var f := clampf(val if kind == "mash" else phase / 7.0, 0.04, 1.0)
			draw_style_box(UI.box(UI.ORANGE, 18, 0), Rect2(bar.position.x + 5, bar.position.y + 5, (w - 10) * f, 36))
	# progress pips or time
	var n := rounds if kind in ["timing", "simon"] else 0
	for i in n:
		var p := Vector2(c.x + (i - (n - 1) / 2.0) * 34, c.y + 100)
		draw_circle(p, 11, Color("dcc69c"))
		if i < hits.size(): draw_circle(p, 9, UI.GREEN if hits[i] > 0.7 else (UI.GOLD if hits[i] > 0.3 else UI.RED))
	var frac := -1.0
	match kind:
		"stir": frac = spent / 4.0
		"pet": frac = spent / 3.6
		"balance": frac = t / 5.5
	if frac >= 0.0:
		draw_style_box(UI.box(Color("dcc69c"), 6, 0), Rect2(c.x - 150, c.y + 92, 300, 12))
		draw_style_box(UI.box(UI.PINK, 6, 0), Rect2(c.x - 150, c.y + 92, maxf(12, 300 * clampf(frac, 0, 1)), 12))
	draw_string(font, Vector2(c.x + w / 2 - 170, c.y - 72), "%s to leave" % Settings.key_name("menu"), HORIZONTAL_ALIGNMENT_RIGHT, 180, 16, UI.INK2)
