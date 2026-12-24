class_name Building
extends Node3D
## Base of everything the player places. Subclasses fill in _visual() and tick().

var uid := 0
var id := ""
var def: Dictionary
var ports: Array[Port] = []
var factory: Node = null
var ghost := false
var invested := 0
var half := Vector2(1, 1)
var floor_drop := 0.0            # how far the foundation reaches down
var powered := 0.0               # 0..1 share of the power it wants; -1 when it is on no network
var anim_t := 0.0
var _solids: Array = []          # [Transform3D, Vector3 size]


func setup(bid: String, as_ghost := false) -> void:
	id = bid
	def = DB.BUILDINGS[bid]
	ghost = as_ghost
	half = Vector2(def.size.x, def.size.z) * 0.5
	name = bid
	_configure()
	_ports()


## Early hook: recipe defaults and such.
func _configure() -> void:
	pass


## Standard layout: inputs along -X, outputs along +X.
func _ports() -> void:
	var ni: int = def.get("inputs", 0)
	var no: int = def.get("outputs", 0)
	var spread := half.y * 0.62
	for i in ni:
		add_port(true, Vector3(-half.x, DB.PORT_HEIGHT, _lane(i, ni, spread)), Vector3.LEFT)
	for i in no:
		add_port(false, Vector3(half.x, DB.PORT_HEIGHT, _lane(i, no, spread)), Vector3.RIGHT)


static func _lane(i: int, n: int, spread: float) -> float:
	return 0.0 if n <= 1 else lerpf(-spread, spread, float(i) / (n - 1))


func add_port(inp: bool, p: Vector3, d: Vector3) -> Port:
	var q := Port.new()
	q.b = self
	q.is_input = inp
	q.pos = p
	q.dir = d
	q.idx = ports.size()
	ports.append(q)
	return q


func inputs() -> Array[Port]:
	return ports.filter(func(p: Port) -> bool: return p.is_input)


func outputs() -> Array[Port]:
	return ports.filter(func(p: Port) -> bool: return not p.is_input)


# ---- simulation hooks ----

func accept(_port: Port, _item: int, _over := 0.0) -> bool:
	return false


func tick(_dt: float) -> void:
	pass


func power_draw() -> float:
	return def.get("power", 0.0)


func power_gen() -> float:
	return 0.0


func is_power_node() -> bool:
	return false


## World position cables attach to.
func power_socket() -> Vector3:
	return global_transform * Vector3(0, def.size.y * 0.8, -half.y * 0.6)


func needs_power() -> bool:
	return def.get("power", 0.0) > 0.0


# ---- visuals ----

func build_visual() -> void:
	_visual()
	if not ghost:
		_make_bodies()


func _visual() -> void:
	pass


## Called every frame while the player is near enough to notice.
func animate(_dt: float) -> void:
	pass


## Register a solid box (bottom-centre position).
func solid(p: Vector3, s: Vector3, yaw := 0.0) -> void:
	_solids.append([Transform3D(Basis(Vector3.UP, yaw), p + Vector3(0, s.y * 0.5, 0)), s])


func _make_bodies() -> void:
	if _solids.is_empty(): return
	var body := StaticBody3D.new()
	body.collision_layer = DB.L_BUILD
	body.collision_mask = 0
	body.set_meta("building", self)
	body.set_meta("surface", "metal")
	for q: Array in _solids:
		var cs := CollisionShape3D.new()
		var bx := BoxShape3D.new()
		bx.size = q[1]
		cs.shape = bx
		cs.transform = q[0]
		body.add_child(cs)
	add_child(body)


## Concrete base that reaches down to the ground: skirt on gentle slopes, stilts over gaps and water.
func add_foundation(ground: Callable) -> void:
	var lp := LP.new()
	var top := Color("d8d2c4")
	var con := Color("b9b2a3")
	var deep := 0.0
	var corners := []
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			var l := Vector3(sx * (half.x - 0.25), 0, sz * (half.y - 0.25))
			var w := global_transform * l
			var gap: float = global_position.y - ground.call(w.x, w.z)
			corners.append([l, gap])
			deep = maxf(deep, gap)
	floor_drop = deep
	lp.box(Vector3(0, -0.28, 0), Vector3(half.x * 2, 0.28, half.y * 2), con, 0.05, top)
	if deep > 0.28 and deep <= 1.5:
		lp.box(Vector3(0, -deep - 0.3, 0), Vector3(half.x * 2 - 0.16, deep + 0.04, half.y * 2 - 0.16), LP.shade(con, 0.9))
	elif deep > 1.5:
		var pts := []
		for q: Array in corners:
			var l: Vector3 = q[0]
			lp.box(Vector3(l.x, -q[1] - 0.6, l.z), Vector3(0.42, q[1] + 0.4, 0.42), LP.shade(con, 0.92), 0.05)
			pts.append(Vector3(l.x, -minf(q[1] * 0.55, 2.2), l.z))
		var br := Color("7d8794")
		for e: Array in [[0, 1], [2, 3], [0, 2], [1, 3]]:
			lp.bar(pts[e[0]], pts[e[1]] + Vector3(0, 0.5, 0), 0.07, 5, br)
	add_child(lp.node())
	var body := StaticBody3D.new()
	body.collision_layer = DB.L_SLAB
	body.collision_mask = 0
	body.set_meta("building", self)
	body.set_meta("surface", "stone")
	var cs := CollisionShape3D.new()
	var bx := BoxShape3D.new()
	var h := 0.28 if deep > 1.5 else maxf(deep, 0.28) + 0.2
	bx.size = Vector3(half.x * 2, h, half.y * 2)
	cs.shape = bx
	cs.position = Vector3(0, -h * 0.5, 0)
	body.add_child(cs)
	add_child(body)


func on_placed() -> void:
	pass


func on_removed() -> void:
	pass


## Extra rows for the info panel: [[label, value], ...]
func info() -> Array:
	return []


func save_data() -> Dictionary:
	return {}


func load_data(_d: Dictionary) -> void:
	pass


func title() -> String:
	return def.name
