class_name Bird
extends Node3D
## Gusty, a very large and very patient bird. Whistle, and it lands beside you.

enum St { AWAY, COMING, WAITING, RIDDEN, LEAVING }

var state: int = St.AWAY
var flap := 0.0                 # wing effort, 0 = folded, 1 = full strokes
var seat: Node3D
var _r := {}
var _t := 0.0
var _ph := 0.0
var _from := Vector3.ZERO
var _to := Vector3.ZERO
var _k := 0.0
var _fold := 1.0
var _wing_up := false
var _area: Area3D


func _ready() -> void:
	_r = rig()
	add_child(_r.root)
	seat = Node3D.new()
	seat.position = Vector3(0, 2.02, 0.1)
	(_r.body as Node3D).add_child(seat)
	_area = Area3D.new()
	_area.collision_layer = DB.L_INTERACT
	_area.collision_mask = 0
	_area.monitoring = false
	_area.set_meta("pickup", self)
	var cs := CollisionShape3D.new()
	var bx := BoxShape3D.new()
	bx.size = Vector3(2.0, 3.0, 3.6)
	cs.shape = bx
	cs.position.y = 1.5
	_area.add_child(cs)
	add_child(_area)
	set_meta("prompt", "Fly with Gusty")
	set_meta("sub", "Choose an island")
	visible = false


static func rig() -> Dictionary:
	var teal := Color("2f8fa8")
	var dark := Color("23708a")
	var cream := Color("fff1d6")
	var org := Color("ff9a2e")
	var root := Node3D.new()
	var body := Node3D.new()
	root.add_child(body)
	var b := LP.new()
	b.ball(Vector3(0, 1.35, 0), Vector3(0.88, 0.82, 1.3), teal, 2, cream)
	b.ball(Vector3(0, 1.2, 0.55), Vector3(0.7, 0.62, 0.75), cream, 2)
	b.tube([Vector3(0, 1.55, 0.85), Vector3(0, 2.05, 1.2), Vector3(0, 2.45, 1.3)], 0.42, 9, teal, 0.36)
	# scarf and saddle
	b.at(Vector3(0, 2.02, 1.17), Vector3(26, 0, 0)).torus(Vector3.ZERO, 0.42, 0.12, 12, 6, Color("e2504c")).end()
	b.at(Vector3(-0.38, 1.85, 1.1), Vector3(24, 0, -18)).cbox(Vector3(0, -0.3, 0), Vector3(0.26, 0.75, 0.07), Color("e2504c"), 0.02).end()
	b.dome(Vector3(0, 1.9, -0.05), Vector3(0.56, 0.3, 0.7), 2, 10, Color("8a4f2d"))
	b.cbox(Vector3(0, 2.2, -0.62), Vector3(0.7, 0.42, 0.14), Color("a9652b"), 0.05)
	for s: float in [-1.0, 1.0]: b.ball(Vector3(s * 0.86, 1.25, -0.55), Vector3(0.2, 0.3, 0.36), Color("c98440"), 1)
	body.add_child(b.node())
	var head := Node3D.new()
	head.position = Vector3(0, 2.5, 1.3)
	body.add_child(head)
	var h := LP.new()
	h.ball(Vector3(0, 0.25, 0.05), Vector3(0.5, 0.46, 0.52), teal, 2)
	h.ball(Vector3(0, 0.12, 0.22), Vector3(0.42, 0.32, 0.4), cream, 2)
	h.at(Vector3(0, 0.18, 0.52), Vector3(94, 0, 0)).cone(Vector3.ZERO, 0.25, 0.75, 7, org).end()
	h.at(Vector3(0, 0.04, 0.5), Vector3(102, 0, 0)).cone(Vector3.ZERO, 0.17, 0.5, 6, Color("e07a1a")).end()
	for s: float in [-1.0, 1.0]:
		h.ball(Vector3(s * 0.3, 0.36, 0.41), Vector3(0.1, 0.13, 0.06), Color("241f33"), 1)
		h.ball(Vector3(s * 0.33, 0.41, 0.465), Vector3(0.035, 0.045, 0.02), Color.WHITE, 0)
		h.ball(Vector3(s * 0.4, 0.17, 0.4), Vector3(0.08, 0.05, 0.05), Color("ff9d8a"), 0)
		h.at(Vector3(s * 0.21, 0.66, 0.2), Vector3(68, s * 24, 0)).torus(Vector3.ZERO, 0.16, 0.045, 10, 5, Color("6b4326")).cyl(Vector3(0, -0.02, 0), 0.14, 0.14, 0.04, 10, Color("a9e4f5")).end()
	h.torus(Vector3(0, 0.5, 0.0), 0.47, 0.04, 12, 4, Color("6b4326"))
	for i in 3: h.tube([Vector3(0, 0.68, -0.15 - i * 0.08), Vector3((i - 1) * 0.1, 0.95 - i * 0.05, -0.3 - i * 0.12)], 0.06, 5, org, 0.02)
	head.add_child(h.node())
	var tail := Node3D.new()
	tail.position = Vector3(0, 1.45, -1.15)
	body.add_child(tail)
	var t := LP.new()
	for i in 5: t.at(Vector3.ZERO, Vector3(10, 180 + (i - 2) * 17, 0)).ball(Vector3(0, 0, 0.55), Vector3(0.17, 0.05, 0.7), dark if i % 2 else teal, 1).end()
	tail.add_child(t.node())
	var out := {"root": root, "body": body, "head": head, "tail": tail, "wings": [], "tips": [], "legs": []}
	for s: float in [-1.0, 1.0]:
		var w := Node3D.new()
		w.position = Vector3(s * 0.68, 1.75, 0.25)
		body.add_child(w)
		var a := LP.new()
		a.ball(Vector3(s * 0.85, 0, -0.1), Vector3(0.98, 0.11, 0.62), teal, 1)
		for i in 4: a.at(Vector3(s * (0.35 + i * 0.36), -0.03, -0.42), Vector3(0, s * -6, 0)).ball(Vector3(0, 0, -0.32), Vector3(0.2, 0.05, 0.56), dark, 0).end()
		w.add_child(a.node())
		var tip := Node3D.new()
		tip.position = Vector3(s * 1.65, 0, 0)
		w.add_child(tip)
		var c := LP.new()
		c.ball(Vector3(s * 0.65, 0, -0.12), Vector3(0.8, 0.08, 0.45), teal, 1)
		for i in 5: c.at(Vector3(s * (0.2 + i * 0.28), -0.02, -0.25), Vector3(0, s * (-8 - i * 13), 0)).ball(Vector3(0, 0, -0.4), Vector3(0.15, 0.04, 0.6), dark if i < 4 else org, 0).end()
		tip.add_child(c.node())
		out.wings.append(w)
		out.tips.append(tip)
		var l := Node3D.new()
		l.position = Vector3(s * 0.36, 0.75, -0.05)
		body.add_child(l)
		var g := LP.new()
		g.bar(Vector3.ZERO, Vector3(0, -0.7, 0), 0.075, 6, org)
		for i in 3: g.tube([Vector3(0, -0.7, 0), Vector3((i - 1) * 0.17, -0.72, 0.36)], 0.06, 5, org, 0.035)
		l.add_child(g.node())
		out.legs.append(l)
	return out


## Glide in from the sky and land at p.
func call_to(p: Vector3) -> void:
	_to = p
	var side := Vector3.FORWARD.rotated(Vector3.UP, G.player.yaw + 0.9)
	_from = p + side * 75.0 + Vector3(0, 46, 0) if state == St.AWAY or global_position.distance_to(p) > 90.0 else global_position
	global_position = _from
	_k = 0.0
	state = St.COMING
	visible = true
	Sfx.at("trip_call", p + side * 14.0 + Vector3(0, 8, 0), 0.9)


func perch(p: Vector3, yaw: float) -> void:
	state = St.WAITING
	visible = true
	global_position = p
	rotation = Vector3(0, yaw, 0)


func leave() -> void:
	if state == St.WAITING:
		state = St.LEAVING
		_from = global_position
		_k = 0.0


func use() -> void: G.hud.screens.open_travel()


func _process(dt: float) -> void:
	if state == St.AWAY: return
	_t += dt
	match state:
		St.COMING:
			_k = minf(1.0, _k + dt / 3.0)
			var e := 1.0 - (1.0 - _k) * (1.0 - _k)
			var p := _from.lerp(_to, e)
			p.y = lerpf(_from.y, _to.y, 1.0 - pow(1.0 - _k, 1.7)) if _from.y > _to.y + 8.0 else lerpf(_from.y, _to.y, e) + sin(e * PI) * 3.0
			face(p - global_position, dt)
			global_position = p
			flap = 0.5 if _k < 0.55 else 1.0
			if _k >= 1.0:
				state = St.WAITING
				Fx.burst(G.main, _to, "dust", 14, 1.4)
				Sfx.at("land", _to, 0.8)
				Sfx.at("trip_call", _to, 0.6, 1.2)
		St.WAITING:
			flap = 0.0
			rotation.x = lerp_angle(rotation.x, 0.0, 1.0 - exp(-dt * 6.0))
			rotation.z = lerp_angle(rotation.z, 0.0, 1.0 - exp(-dt * 6.0))
			if G.player and G.player.global_position.distance_to(global_position) > 120.0: leave()
		St.LEAVING:
			_k += dt
			flap = 1.0
			var p := _from + global_basis.z * _k * _k * 6.0 + Vector3(0, _k * _k * 5.0, 0)
			global_position = p
			if _k > 4.0:
				state = St.AWAY
				visible = false
	pose(dt)


## Turn the beak along the flight path, with a bank into the turn.
func face(v: Vector3, dt: float) -> void:
	if v.length() < 0.001: return
	var yaw := atan2(v.x, v.z)
	var turn := angle_difference(rotation.y, yaw)
	rotation.y = lerp_angle(rotation.y, yaw, 1.0 - exp(-dt * 6.0))
	rotation.x = lerp_angle(rotation.x, clampf(-asin(clampf(v.normalized().y, -1, 1)) * 0.7, -0.7, 0.6), 1.0 - exp(-dt * 5.0))
	rotation.z = lerp_angle(rotation.z, clampf(-turn * 1.2, -0.5, 0.5), 1.0 - exp(-dt * 4.0))


func pose(dt: float) -> void:
	_fold = move_toward(_fold, 0.0 if flap > 0.0 else 1.0, dt * 2.6)
	_ph += dt * (3.0 + flap * 5.0)
	var s := sin(_ph) * (0.12 + flap * 0.62) * (1.0 - _fold)
	var up := s > 0.0
	if up != _wing_up:
		_wing_up = up
		if not up and flap > 0.4: Sfx.at("trip_wing", global_position, 0.5)
	for i in 2:
		var d := -1.0 if i == 0 else 1.0
		var w: Node3D = _r.wings[i]
		var tip: Node3D = _r.tips[i]
		w.rotation = Vector3(0, d * _fold * 1.28, d * (s + 0.08 - _fold * 0.42))
		tip.rotation = Vector3(0, d * _fold * 0.42, d * (sin(_ph - 0.9) * (0.1 + flap * 0.5) * (1.0 - _fold)))
		(_r.legs[i] as Node3D).rotation.x = lerpf((_r.legs[i] as Node3D).rotation.x, 0.0 if _fold > 0.4 else 1.25, 1.0 - exp(-dt * 6.0))
	(_r.body as Node3D).position.y = -s * 0.3 + sin(_t * 1.9) * 0.025 * _fold
	var head: Node3D = _r.head
	var look := Vector3(sin(_t * 0.7) * 0.12, sin(_t * 0.43) * 0.7, sin(_t * 0.31) * 0.22) * _fold
	head.rotation = head.rotation.lerp(look, 1.0 - exp(-dt * 5.0))
	(_r.tail as Node3D).rotation.y = sin(_t * 3.1) * 0.14 * _fold
