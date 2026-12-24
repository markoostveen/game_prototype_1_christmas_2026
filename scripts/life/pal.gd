class_name Pal
extends Node3D
## One creature and its talking mat. It hops from button to button to speak; the player can press the same buttons back.

const WORDS := ["HI", "ME", "YOU", "LOVE", "PETS", "PLAY", "SNACK", "LOOK"]
const WORD_COL := [Color("ffc93c"), Color("8fd05a"), Color("4bb6ea"), Color("ff5d7d"), Color("ff9ec4"), Color("f58a1f"), Color("c98a4a"), Color("a06be0")]
const NOTES := [0, 2, 4, 12, 7, 9, 5, 11]          # each word has its own note, so sentences are little tunes
const FULL := 10                                    # points for a best friend; two points make one heart
const ROAM := 6.5

class WordButton extends Area3D:
	var word := ""
	var pal: Pal
	var cap: Node3D
	var lit: Node3D
	var _t := 0.0

	func press() -> void:
		_t = 0.45
		var k: int = WORDS.find(word)
		Sfx.at("critter_btn", global_position, 0.8, pow(2.0, NOTES[k] / 12.0), 0.0)
		Fx.text(G.main, global_position + Vector3(0, 0.35, 0), word, WORD_COL[k].lightened(0.35), 60, 0.7)

	func tick(dt: float) -> void:
		_t = maxf(0.0, _t - dt)
		cap.position.y = lerpf(cap.position.y, -0.05 if _t > 0.22 else 0.0, 1.0 - exp(-dt * 25.0))
		lit.visible = _t > 0.0

	func use() -> void:
		press()
		G.player.swing()
		pal.hear(word)

var index := 0
var kind := ""
var nick := ""
var def: Dictionary
var home := Vector3.ZERO
var mat_yaw := 0.0
var mat: Node3D
var buttons := {}
var want := ""
var acts: Array[Dictionary] = []
var speed_now := 0.0
var _r: Dictionary
var _bubble: Label3D
var _bubble_t := 0.0
var _said := []
var _want_t := 0.0
var _talk_cd := 0.0
var _pet_cd := 0.0
var _pet_t := 0.0
var _phase := 0.0
var _t := randf() * 20.0
var _blink := 2.0
var _tilt := 0.0
var _joy := 0.0
var _ray_t := 0.0
var _snack: MeshInstance3D
var _asleep := false


func _ready() -> void:
	def = Pals.KINDS[kind]
	_make_mat()
	_r = PalMeshes.rig(kind)
	add_child(_r.root)
	(_r.root as Node3D).scale = Vector3.ONE * 1.15
	var a := Area3D.new()
	a.collision_layer = DB.L_INTERACT
	a.collision_mask = 0
	a.monitoring = false
	a.set_meta("pickup", self)
	var cs := CollisionShape3D.new()
	var sp := SphereShape3D.new()
	sp.radius = 0.52
	cs.shape = sp
	cs.position.y = 0.5
	a.add_child(cs)
	add_child(a)
	_bubble = Label3D.new()
	_bubble.font = load("res://assets/fonts/LilitaOne.ttf")
	_bubble.font_size = 64
	_bubble.outline_size = 22
	_bubble.pixel_size = 0.0045
	_bubble.modulate = Color("fff6e2")
	_bubble.outline_modulate = Color("3d2a20")
	_bubble.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_bubble.no_depth_test = true
	_bubble.position.y = 1.42
	add_child(_bubble)
	global_position = _ground(home + _side(-1.6))
	rotation.y = mat_yaw
	_prompt()


func _side(z: float, x := 0.0) -> Vector3: return Basis(Vector3.UP, mat_yaw) * Vector3(x, 0, z)
func _ground(p: Vector3) -> Vector3: return Vector3(p.x, G.main.world.ground(p.x, p.z), p.z)
func met() -> bool: return G.friends.has(str(index))
func points() -> int: return int(G.friends.get(str(index), 0))


func _prompt() -> void:
	set_meta("prompt", "Pet %s" % nick if met() else "Pet the little creature")
	var why := ""
	if want in ["PETS", "HI", "LOVE"]: why = "It would love that"
	elif want != "": why = "It is asking for something: %s" % want
	elif met(): why = "%s, %s" % [def.name, "your best friend" if points() >= FULL else "%d of 5 hearts" % (points() / 2)]
	set_meta("sub", why)


func _make_mat() -> void:
	mat = Node3D.new()
	mat.top_level = true
	add_child(mat)
	mat.global_transform = Transform3D(Basis(Vector3.UP, mat_yaw) * Basis(Vector3.RIGHT, deg_to_rad(9)), home + Vector3(0, 0.17, 0))
	var lp := LP.new()
	lp.cbox(Vector3(0, -0.02, 0), Vector3(2.76, 0.1, 1.5), def.col, 0.04)
	lp.cbox(Vector3(0, 0.035, 0), Vector3(2.6, 0.03, 1.34), Color("fff3d6"), 0.01)
	for x: float in [-1.15, 1.15]: for z: float in [-0.6, 0.6]: lp.cyl(Vector3(x, -0.75, z), 0.07, 0.07, 0.72, 6, Color("8a5f3c"))
	var bm := lp.node()
	bm.visibility_range_end = 90
	mat.add_child(bm)
	var body := StaticBody3D.new()
	body.collision_layer = DB.L_BUILD
	body.collision_mask = 0
	body.set_meta("surface", "wood")
	var cs := CollisionShape3D.new()
	var bx := BoxShape3D.new()
	bx.size = Vector3(2.76, 0.14, 1.5)
	cs.shape = bx
	cs.position.y = -0.02
	body.add_child(cs)
	mat.add_child(body)
	for i in WORDS.size():
		var b := WordButton.new()
		b.word = WORDS[i]
		b.pal = self
		b.collision_layer = DB.L_INTERACT
		b.collision_mask = 0
		b.monitoring = false
		b.set_meta("pickup", b)
		b.set_meta("prompt", "Say \"%s\"" % WORDS[i])
		b.position = Vector3((i % 4 - 1.5) * 0.63, 0.05, -0.32 if i < 4 else 0.32)
		mat.add_child(b)
		var s := CollisionShape3D.new()
		var cy := CylinderShape3D.new()
		cy.radius = 0.27; cy.height = 0.2
		s.shape = cy
		s.position.y = 0.06
		b.add_child(s)
		var ring := LP.new()
		ring.cyl(Vector3.ZERO, 0.28, 0.27, 0.035, 12, Color("5b4636"))
		var rn := ring.node(null, false)
		rn.visibility_range_end = 40
		b.add_child(rn)
		b.cap = Node3D.new()
		b.add_child(b.cap)
		var on: LP = LP.new().cyl(Vector3(0, 0.02, 0), 0.24, 0.225, 0.09, 12, WORD_COL[i], 0.025)
		var cap := on.node()
		cap.visibility_range_end = 60
		b.cap.add_child(cap)
		var gl: LP = LP.new().cyl(Vector3(0, 0.02, 0), 0.25, 0.235, 0.095, 12, LP.glow(WORD_COL[i].lightened(0.3), 0.8), 0.025)
		b.lit = gl.node(null, false)
		b.lit.visible = false
		b.cap.add_child(b.lit)
		var l := Label3D.new()
		l.text = WORDS[i]
		l.font = load("res://assets/fonts/LilitaOne.ttf")
		l.font_size = 64
		l.outline_size = 14
		l.pixel_size = 0.0019
		l.modulate = Color("fffaf0")
		l.outline_modulate = Color("3d2a20")
		l.rotation.x = -PI / 2
		l.position.y = 0.125
		l.visibility_range_end = 22
		b.cap.add_child(l)
		buttons[WORDS[i]] = b


# ------------------------------------------------------------------ talking

## Queue a sentence. It leaps from button to button and the words gather above its head.
func speak(words: Array, asks := "") -> void:
	var from := _side(-1.25)
	if global_position.distance_to(home) > 1.9: acts.append({"k": "go", "p": home + from, "v": 3.6})
	acts.append({"k": "call", "f": func() -> void: _said.clear()})
	for w: String in words:
		acts.append({"k": "leap", "w": w})
		acts.append({"k": "wait", "t": 0.18})
	acts.append({"k": "call", "f": func() -> void:
		want = asks
		_want_t = 45.0
		_bubble_t = 9.0
		_prompt()
		if not met(): _meet()})
	acts.append({"k": "face"})
	acts.append({"k": "wait", "t": 0.7})
	acts.append({"k": "leap", "w": "", "p": home + from})


func _meet() -> void:
	G.friends[str(index)] = 0
	G.toast.emit("You met %s the %s!" % [nick, def.name], "gold")
	Sfx.play("goal", 0.6)
	G.once("pal", "It is talking to you! Every button on that mat says a word. Press one to answer, or give it a good pet.")
	_prompt()


## The player pressed a word on the mat.
func hear(w: String) -> void:
	_drop()
	_asleep = false
	_talk_cd = randf_range(16, 28)
	_said = [w]
	_bubble_t = 0.0
	var fit := want == w
	if fit: _please()
	_chirp()
	acts.append({"k": "face"})
	match w:
		"HI":
			acts.append({"k": "hop", "n": 2})
			if not fit or not met(): speak(["HI", "YOU"])
		"PETS": acts.append({"k": "come", "t": 7.0})
		"PLAY":
			if not G.player: return
			for k in 11: acts.append({"k": "zoom", "a": k * TAU / 5.0, "v": 6.6})
			acts.append({"k": "spin", "t": 0.7})
			acts.append({"k": "hop", "n": 3})
		"SNACK":
			var at := _ground(home + _side(0.2, 1.95))
			acts.append({"k": "call", "f": func() -> void: _serve(at)})
			acts.append({"k": "go", "p": at + _side(-0.5), "v": 4.5})
			acts.append({"k": "face", "p": at})
			acts.append({"k": "eat", "t": 1.9})
			acts.append({"k": "hop", "n": 1})
		"LOOK":
			var to := treasure()
			if to == Vector3.ZERO:
				acts.append({"k": "tilt", "t": 1.4})
				speak(["ME", "LOVE", "YOU"])
			else: acts.append({"k": "guide", "p": to, "from": global_position})
		"LOVE":
			acts.append({"k": "call", "f": func() -> void:
				_joy = 1.0
				Fx.burst(G.main, global_position + Vector3(0, 1, 0), "heart", 14, 1.0)})
			acts.append({"k": "hop", "n": 2})
			speak(["ME", "LOVE", "YOU"] if points() >= 4 else ["YOU", "HI"])
		"ME": acts.append({"k": "tilt", "t": 1.6})
		"YOU":
			acts.append({"k": "tilt", "t": 0.8})
			acts.append({"k": "spin", "t": 0.6})
	_prompt()


## Nearest golden seed or closed supply pod.
func treasure() -> Vector3:
	var best := Vector3.ZERO
	var bd := 1e9
	var d: WorldData = G.main.world.data
	for q: Array in [[d.seeds, G.taken_seeds], [d.crates, G.opened_crates]]:
		for i in (q[0] as Array).size():
			if i in q[1]: continue
			var p: Vector3 = q[0][i]
			var e := Vector2(p.x - home.x, p.z - home.z).length()
			if e < bd: bd = e; best = p
	return best


func _serve(at: Vector3) -> void:
	_clear_snack()
	_snack = MeshInstance3D.new()
	_snack.mesh = ItemMeshes.get_mesh(def.snack)
	_snack.top_level = true
	add_child(_snack)
	_snack.global_position = at + Vector3(0, 0.05, 0)
	Fx.burst(G.main, at + Vector3(0, 0.3, 0), "poof", 5, 0.5)
	Sfx.at("pick", at, 0.6)


func _clear_snack() -> void:
	if _snack and is_instance_valid(_snack): _snack.queue_free()
	_snack = null


func _drop() -> void:
	acts.clear()
	_clear_snack()


# ------------------------------------------------------------------ friendship

## E on the creature itself.
func use() -> void:
	if _pet_t > 0.0: return
	_drop()
	_asleep = false
	_pet_t = 1.5
	_joy = 1.0
	G.player.swing()
	Sfx.at("critter_purr", global_position, 0.8, def.pitch, 0.03)
	Fx.burst(G.main, global_position + Vector3(0, 0.95, 0), "heart", 7, 0.8)
	if not met(): _meet()
	if want in ["PETS", "HI", "LOVE"]: _please()
	elif _pet_cd <= 0.0: _befriend(1)
	_pet_cd = 60.0
	acts.append({"k": "petted", "t": 1.5})
	acts.append({"k": "hop", "n": 1})
	if want == "" and randf() < 0.35 and points() >= 4: speak(["ME", "LOVE", "YOU"])
	_talk_cd = randf_range(16, 28)
	_prompt()


## It got what it asked for.
func _please() -> void:
	want = ""
	_joy = 1.0
	Sfx.at("critter_happy", global_position, 0.8, def.pitch, 0.03)
	Fx.burst(G.main, global_position + Vector3(0, 1.0, 0), "heart", 12, 1.0)
	_befriend(1)


func _befriend(n: int) -> void:
	var a := points()
	var b := mini(FULL, a + n)
	if b == a: return
	G.friends[str(index)] = b
	if b / 2 > a / 2:
		var gift := 10 * (b / 2) + (50 if b >= FULL else 0)
		G.add_hearts(gift)
		G.toast.emit("%s is your best friend! +%d hearts" % [nick, gift] if b >= FULL else "%s likes you more! +%d hearts" % [nick, gift], "gold")
		if b >= FULL: Fx.burst(G.main, global_position + Vector3(0, 1, 0), "confetti", 40, 0.6)


func _chirp(vol := 0.6) -> void: Sfx.at("critter_chirp", global_position, vol, def.pitch, 0.1)


# ------------------------------------------------------------------ living

func _process(dt: float) -> void:
	if G.player == null or G.world == null or not G.main.playing and not "--shot" in OS.get_cmdline_user_args(): return
	var here := G.player.global_position
	var d := global_position.distance_to(here)
	visible = d < 95.0
	if d > 70.0:
		# out of sight: be home again when the player returns
		if global_position.distance_to(home) > 12.0:
			_drop()
			global_position = _ground(home + _side(-1.6))
		return
	step(minf(dt, 0.1))


func step(dt: float) -> void:
	_t += dt
	_talk_cd -= dt
	_pet_cd -= dt
	_pet_t -= dt
	_bubble_t -= dt
	if want != "":
		_want_t -= dt
		if _want_t <= 0.0:
			want = ""
			_prompt()
	for b: WordButton in buttons.values(): b.tick(dt)
	speed_now = 0.0
	if acts.is_empty(): _decide()
	elif _act(acts[0], dt) and not acts.is_empty(): acts.pop_front()
	_pose(dt)


func _decide() -> void:
	_said.clear() if _bubble_t <= 0.0 else null
	var here := G.player.global_position
	var d := global_position.distance_to(here)
	var from_home := global_position.distance_to(home)
	if from_home > ROAM + 3.0:
		acts.append({"k": "go", "p": home + _side(-1.6), "v": 4.6})
		acts.append({"k": "wait", "t": 0.4})
		return
	if G.main.world.sky.night > 0.6 and d > 9.0:
		_asleep = true
		acts.append({"k": "sleep", "t": 4.0})
		return
	if _asleep:
		_asleep = false
		acts.append({"k": "hop", "n": 1})
	if not met() and d < 15.0 and _talk_cd <= 0.0:
		# a stranger! run over, then show off the buttons
		_talk_cd = 24.0
		if here.distance_to(home) > 5.0: acts.append({"k": "come", "t": 3.5, "once": true})
		acts.append({"k": "face"})
		acts.append({"k": "call", "f": _chirp})
		acts.append({"k": "hop", "n": 2})
		speak(["HI", "YOU"], "HI")
		return
	if want == "" and here.distance_to(home) < 11.0 and _talk_cd <= 0.0:
		_talk_cd = randf_range(24, 40)
		var say: Array = [[["ME", "PETS"], "PETS"], [["ME", "PLAY", "YOU"], "PLAY"], [["ME", "SNACK"], "SNACK"], [["YOU", "LOOK"], "LOOK"], [["YOU", "LOVE", "ME"], "LOVE"]].pick_random()
		if say[1] == "LOOK" and treasure() == Vector3.ZERO: say = [["ME", "PLAY", "YOU"], "PLAY"]
		speak(say[0], say[1])
		return
	if d < 7.0 and (want != "" or randf() < 0.5):
		acts.append({"k": "face"})
		acts.append({"k": "tilt" if randf() < 0.4 else "wait", "t": randf_range(1.0, 2.4)})
		if want != "" and randf() < 0.3: acts.append({"k": "call", "f": _chirp})
		return
	var p := home + Vector3.FORWARD.rotated(Vector3.UP, randf() * TAU) * randf_range(2.2, ROAM)
	acts.append({"k": "go", "p": p, "v": randf_range(1.3, 2.4)})
	acts.append({"k": "wait", "t": randf_range(0.8, 3.5)})


## One step of an act; true when it is finished.
func _act(a: Dictionary, dt: float) -> bool:
	a.age = a.get("age", 0.0) + dt
	match a.k:
		"wait", "tilt", "petted", "sleep":
			_settle(dt)
			if a.k == "petted" or a.k == "tilt": _turn(G.player.global_position, dt)
			if a.k == "sleep" and G.player.global_position.distance_to(global_position) < 6.0: return true
			return a.age >= a.t
		"call":
			(a.f as Callable).call()
			return true
		"face":
			_settle(dt)
			return _turn(a.get("p", G.player.global_position), dt) or a.age > 0.7
		"go": return _walk(a.p, a.v, dt) or a.age > 9.0
		"come":
			var p := G.player.global_position
			if Vector2(p.x - global_position.x, p.z - global_position.z).length() < 1.7:
				_settle(dt)
				_turn(p, dt)
				if a.has("once"): return true
			elif p.distance_to(home) > 22.0: return true
			elif _walk(p, 4.4, dt) and a.has("once"): return true
			return a.age > a.t
		"zoom":
			var c := G.player.global_position
			return _walk(c + Vector3(cos(a.a), 0, sin(a.a)) * 2.5, a.v, dt, 0.6) or a.age > 1.2
		"spin":
			rotation.y += dt * TAU / a.t
			return a.age >= a.t
		"hop":
			if not a.has("y"): a.y = global_position.y
			var k: float = a.age / 0.34
			global_position.y = a.y + absf(sin(k * PI)) * 0.42
			if k >= a.n:
				global_position.y = a.y
				return true
			return false
		"leap":
			if not a.has("from"):
				a.from = global_position
				a.to = (buttons[a.w] as WordButton).global_position + Vector3(0, 0.1, 0) if a.w != "" else _ground(a.p)
			var k := minf(1.0, a.age / 0.36)
			var q := (a.from as Vector3).lerp(a.to, k)
			q.y += sin(k * PI) * 0.5
			global_position = q
			_turn(G.player.global_position if k > 0.5 else a.to, dt)
			if k < 1.0: return false
			if a.w != "":
				(buttons[a.w] as WordButton).press()
				_said.append(a.w)
				_bubble_t = 6.0
			return true
		"eat":
			_settle(dt)
			if fmod(a.age, 0.3) < dt:
				Fx.burst(G.main, global_position + global_basis.z * 0.5 + Vector3(0, 0.25, 0), "leaf", 3, 0.4)
				Sfx.at("critter_munch", global_position, 0.5, def.pitch, 0.1)
			if _snack: _snack.scale = Vector3.ONE * maxf(0.05, 1.0 - a.age / a.t)
			if a.age < a.t: return false
			_clear_snack()
			_joy = 1.0
			return true
		"guide": return _guide(a, dt)
	return true


## Run ahead towards treasure, waiting whenever the player falls behind, then point.
func _guide(a: Dictionary, dt: float) -> bool:
	var to: Vector3 = a.p
	var left := Vector2(to.x - global_position.x, to.z - global_position.z).length()
	if a.has("stop"):
		_settle(dt)
		_turn(to, dt)
		_said = ["LOOK!", "%d M" % int(left)]
		_bubble_t = 2.0
		if a.age - a.stop > 0.9 * a.get("yips", 1):
			a.yips = a.get("yips", 1) + 1
			_chirp()
		return a.age - a.stop > 5.0
	if global_position.distance_to(G.player.global_position) > 8.0:
		_settle(dt)
		_turn(G.player.global_position, dt)
		if fmod(a.age, 1.6) < dt: _chirp()
		return a.age > 90.0
	_said = ["LOOK"]
	_bubble_t = 1.0
	if left < 3.2 or global_position.distance_to(a.from) > 48.0 or _walk(to, 5.2, dt): a.stop = a.age
	return false


# ------------------------------------------------------------------ moving

func _turn(p: Vector3, dt: float) -> bool:
	var to := p - global_position
	if Vector2(to.x, to.z).length() < 0.15: return true
	var yaw := atan2(to.x, to.z)
	rotation.y = lerp_angle(rotation.y, yaw, 1.0 - exp(-dt * 11.0))
	return absf(angle_difference(rotation.y, yaw)) < 0.12


func _settle(dt: float) -> void:
	# stay on a button if standing on one, otherwise come down to the grass
	var g: float = G.main.world.ground(global_position.x, global_position.z)
	var l := mat.global_transform.affine_inverse() * global_position
	if absf(l.x) < 1.35 and absf(l.z) < 0.75: g = (mat.global_transform * Vector3(l.x, 0.1, l.z)).y
	global_position.y = lerpf(global_position.y, g, 1.0 - exp(-dt * 16.0))


## Trot towards p, stepping round water, cliffs and machines. True on arrival or when there is no way on.
func _walk(p: Vector3, v: float, dt: float, near := 0.25) -> bool:
	var to := Vector2(p.x - global_position.x, p.z - global_position.z)
	if to.length() < near: return true
	var base := atan2(to.x, to.y)
	for off: float in [0.0, 0.6, -0.6, 1.2, -1.2]:
		var dir := Vector3(sin(base + off), 0, cos(base + off))
		if not _open(dir): continue
		var q := global_position + dir * minf(v * dt, to.length())
		speed_now = v
		global_position.x = q.x
		global_position.z = q.z
		_settle(dt)
		rotation.y = lerp_angle(rotation.y, base + off, 1.0 - exp(-dt * 10.0))
		return false
	return true


func _open(dir: Vector3) -> bool:
	var q := global_position + dir * 0.7
	var g: float = G.main.world.ground(q.x, q.z)
	var g0: float = G.main.world.ground(global_position.x, global_position.z)
	if g < 0.3 and g <= g0 or absf(g - g0) > 0.75: return false
	var ray := PhysicsRayQueryParameters3D.create(global_position + Vector3(0, 0.62, 0), Vector3(q.x, g + 0.62, q.z), DB.L_BUILD)
	return get_world_3d().direct_space_state.intersect_ray(ray).is_empty()


func _pose(dt: float) -> void:
	var a: Dictionary = acts[0] if not acts.is_empty() else {}
	var k: String = a.get("k", "")
	var body: Node3D = _r.body
	var head: Node3D = _r.head
	_joy = maxf(0.0, _joy - dt * 0.4)
	_phase += dt * (4.0 + speed_now * 2.4)
	var run := clampf(speed_now / 4.0, 0.0, 1.0)
	body.position.y = absf(sin(_phase)) * 0.15 * run
	body.rotation = Vector3(sin(_phase * 2.0) * 0.08 * run, 0, sin(_phase) * 0.07 * run)
	var sq := sin(_t * 2.4) * 0.018
	if k == "petted": sq = sin(_t * 13.0) * 0.045 - 0.05
	elif k == "leap": sq = 0.1 * sin(minf(1.0, a.get("age", 0.0) / 0.36) * PI)
	elif k == "sleep": sq = -0.2 + sin(_t * 1.5) * 0.03
	body.scale = body.scale.lerp(Vector3(1.0 - sq * 0.6, 1.0 + sq, 1.0 - sq * 0.6), 1.0 - exp(-dt * 18.0))
	_tilt = lerpf(_tilt, 0.42 if k == "tilt" else (sin(_t * 6.0) * 0.16 if k == "petted" else 0.0), 1.0 - exp(-dt * 8.0))
	var nod := 0.0
	if k == "eat": nod = 0.35 + sin(_t * 20.0) * 0.18
	elif k == "sleep": nod = 0.35
	elif k in ["face", "wait", "tilt", "come", "petted"]: nod = -0.16        # look up at the player
	head.rotation = Vector3(lerpf(head.rotation.x, nod, 1.0 - exp(-dt * 9.0)), 0, _tilt)
	(_r.tail as Node3D).rotation.y = sin(_t * (6.0 + _joy * 14.0 + run * 6.0)) * (0.22 + _joy * 0.4)
	_blink -= dt
	if _blink < -0.13: _blink = randf_range(1.6, 5.0)
	var shut := _blink < 0.0 or k in ["petted", "sleep"] or (_joy > 0.6 and k == "hop")
	(_r.open as Node3D).visible = not shut
	(_r.shut as Node3D).visible = shut
	_bubble.text = "z z z" if k == "sleep" else ("  ".join(_said) if _bubble_t > 0.0 else ("?" if k == "tilt" else ""))
	_bubble.modulate.a = 1.0
