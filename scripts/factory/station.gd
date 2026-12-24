class_name Station
extends Building
## A machine that turns recipe inputs into an output, with Zest, upgrades and a gadget to play with.

enum St { WORKING, STARVED, FULL, NO_POWER }
const ZEST_FADE := 1.0 / 120.0
const STATE_TEXT := ["Working", "Waiting for ingredients", "Output blocked", "No power"]
const STATE_COL := [Color("6fd35a"), Color("ffc53d"), Color("ff7a45"), Color("9aa3b5")]

var recipe: Dictionary
var need := {}                 # item index -> count per batch
var in_buf := {}               # item index -> stored
var out_item := -1
var out_buf := 0
var busy := false
var progress := 0.0
var zest := 0.0
var lv := {"speed": 0, "yield": 0, "bot": 0}
var state: int = St.STARVED
var site := 1.0
var spin := 0.0                # smoothed activity for animation
var made := 0
var uptime := 0.0              # rolling share of time spent working
var gadget: Gadget = null
var popped := 0.0              # squash-and-stretch after producing
var bonus_flash := 0.0
var _rr := 0
var wrong_item := -1


func _configure() -> void:
	set_recipe(DB.BUILDINGS[id].recipes[0].id)


func set_recipe(rid: String) -> void:
	recipe = DB.recipe(id, rid)
	need = {}
	in_buf = {}
	for k: String in recipe["in"]:
		var ix: int = DB.item_idx[k]
		need[ix] = recipe["in"][k]
		in_buf[ix] = 0
	out_item = DB.item_idx[recipe.out]
	out_buf = 0
	busy = false
	progress = 0.0
	wrong_item = -1
	if is_inside_tree(): _recipe_changed()


func _recipe_changed() -> void:
	pass


func cap(item: int) -> int:
	return need.get(item, 0) * 2 + 4


func out_cap() -> int:
	return 6


func accept(_port: Port, item: int, _over := 0.0) -> bool:
	if not in_buf.has(item):
		wrong_item = item
		return false
	if in_buf[item] >= cap(item): return false
	in_buf[item] += 1
	wrong_item = -1
	return true


## Output per second as a multiple of the recipe's base speed.
func speed_factor() -> float:
	return (1.0 + 0.5 * lv.speed) * (1.0 + zest) * site * maxf(powered, 0.0) * _extra_speed()


func _extra_speed() -> float:
	return 1.0


func per_minute() -> float:
	return 60.0 / recipe.time * recipe.n * speed_factor() * (1.0 + 0.2 * lv.yield)


func power_draw() -> float:
	return def.power * (1.0 + 0.6 * lv.speed)


func can_start() -> bool:
	if out_buf + recipe.n > out_cap(): return false
	for k: int in need:
		if in_buf[k] < need[k]: return false
	return true


func tick(dt: float) -> void:
	var rest: float = DB.BOT_ZEST[lv.bot]
	if zest > rest: zest = maxf(rest, zest - dt * ZEST_FADE)
	elif zest < rest: zest = minf(rest, zest + dt * 0.08)
	if out_buf > 0: _push()
	if not busy and can_start():
		for k: int in need:
			in_buf[k] -= need[k]
			factory.stat_used(k, need[k])
		busy = true
	if powered <= 0.0:
		state = St.NO_POWER
	elif busy:
		state = St.WORKING
		progress += dt * speed_factor() / recipe.time
		if progress >= 1.0:
			_finish()
	else:
		state = St.FULL if out_buf + recipe.n > out_cap() else St.STARVED
	uptime = lerpf(uptime, 1.0 if state == St.WORKING else 0.0, 1.0 - exp(-dt / 12.0))


func _finish() -> void:
	busy = false
	progress = 0.0
	var n: int = recipe.n
	if lv.yield > 0 and randf() < 0.2 * lv.yield:
		n += 1
		bonus_flash = 1.0
	out_buf += n
	made += n
	popped = 1.0
	factory.stat_made(out_item, n)
	_push()


func _push() -> void:
	for p in ports:
		if p.is_input or p.belt == null: continue
		if p.belt.can_insert():
			p.belt.insert(out_item)
			out_buf -= 1
			return


func add_zest(v: float) -> void:
	zest = clampf(zest + v, 0.0, 1.0)


func upgrade_cost(kind: String) -> int:
	var l: int = lv[kind]
	if l >= 3: return -1
	return int(ceilf(def.cost * DB.UPGRADES[kind].cost[l] / 5.0)) * 5


## The last level of every upgrade also takes a golden seed.
func upgrade_needs_seed(kind: String) -> bool:
	return lv[kind] == 2


func rank() -> int:
	var t: int = lv.speed + lv.yield + lv.bot
	return 0 if t == 0 else (1 if t < 4 else (2 if t < 9 else 3))


func upgraded(_kind: String) -> void:
	_refresh_upgrades()


func title() -> String:
	return "%s Mk.%d" % [def.name, rank() + 1]


func save_data() -> Dictionary:
	var ib := {}
	for k: int in in_buf: ib[DB.item_ids[k]] = in_buf[k]
	return {"recipe": recipe.id, "in": ib, "out": out_buf, "busy": busy, "progress": progress, "zest": zest, "lv": lv, "made": made}


func load_data(d: Dictionary) -> void:
	set_recipe(d.get("recipe", recipe.id))
	for k: String in d.get("in", {}):
		var ix: int = DB.item_idx.get(k, -1)
		if in_buf.has(ix): in_buf[ix] = int(d["in"][k])
	out_buf = int(d.get("out", 0))
	busy = d.get("busy", false)
	progress = d.get("progress", 0.0)
	zest = d.get("zest", 0.0)
	made = int(d.get("made", 0))
	for k: String in d.get("lv", {}): lv[k] = int(d.lv[k])
	_refresh_upgrades()


# ------------------------------------------------------------------ shared look

const RANK_COL := [Color(0, 0, 0, 0), Color("3fb8d6"), Color("a06be0"), Color("ffc52e")]

var body_mesh: MeshInstance3D
var lamp: MeshInstance3D
var _lamp_mat: StandardMaterial3D
var _addons: Node3D
var _bot: Node3D


## Finish a station's main mesh and attach the shared trimmings.
func finish_body(lp: LP) -> void:
	StationKit.base(lp, half)
	for p in ports: StationKit.port(lp, p)
	body_mesh = lp.node()
	add_child(body_mesh)
	_addons = Node3D.new()
	add_child(_addons)
	if not ghost: _refresh_upgrades()


func add_lamp(p: Vector3) -> void:
	var lp := LP.new()
	lp.cyl(Vector3.ZERO, 0.13, 0.13, 0.08, 8, Color("4a5260"))
	add_child_at(lp.node(), p)
	var bulb := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = 0.13; sm.height = 0.26; sm.radial_segments = 8; sm.rings = 4
	bulb.mesh = sm
	_lamp_mat = StandardMaterial3D.new()
	_lamp_mat.emission_enabled = true
	bulb.material_override = _lamp_mat
	lamp = bulb
	add_child_at(bulb, p + Vector3(0, 0.14, 0))


func add_child_at(n: Node3D, p: Vector3) -> Node3D:
	n.position = p
	add_child(n)
	return n


func _refresh_upgrades() -> void:
	if body_mesh == null or _addons == null: return
	body_mesh.set_instance_shader_parameter("accent", _rank_v())
	for c in _addons.get_children(): c.queue_free()
	_bot = null
	StationKit.addons(self, _addons)


func _rank_v() -> Vector4:
	var c: Color = RANK_COL[rank()]
	return Vector4(c.r, c.g, c.b, c.a)


## Shared per-frame look: lamp colour, bounce, activity smoothing.
func animate(dt: float) -> void:
	anim_t += dt
	var target := clampf(speed_factor(), 0.0, 3.0) if state == St.WORKING else 0.0
	spin = lerpf(spin, target, 1.0 - exp(-dt * 3.0))
	popped = move_toward(popped, 0.0, dt * 3.5)
	bonus_flash = move_toward(bonus_flash, 0.0, dt * 1.2)
	if _lamp_mat:
		var c: Color = STATE_COL[state]
		var blink := 1.0
		if state == St.NO_POWER: blink = 0.5 + 0.5 * signf(sin(anim_t * 6.0))
		if zest > 0.5 and state == St.WORKING: c = c.lerp(Color("ffe45c"), 0.6 + 0.4 * sin(anim_t * 8.0))
		_lamp_mat.albedo_color = c
		_lamp_mat.emission = c
		_lamp_mat.emission_energy_multiplier = 1.4 * blink
	if body_mesh:
		# a tiny happy jiggle while working, a squash when something pops out
		var w := sin(anim_t * (7.0 + spin * 4.0)) * 0.006 * clampf(spin, 0, 1.6)
		var p := sin(popped * PI) * 0.028
		body_mesh.scale = Vector3(1.0 + p - w, 1.0 - p + w, 1.0 + p - w)
	if _bot:
		_bot.position.y = _bot.get_meta("y") + sin(anim_t * 3.0) * 0.05
		_bot.rotation.y = sin(anim_t * 0.9) * 0.5
	if gadget: gadget.idle(dt)
	_anim(dt)


func _anim(_dt: float) -> void:
	pass
