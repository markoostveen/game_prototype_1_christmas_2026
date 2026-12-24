class_name Travel
extends Node
## Gusty's flights. All islands share one sea and one scene, so a flight really crosses the water in between.

const CRUISE := 88.0                 # metres above the sea
const RAMP := 200.0                  # length of the climb and of the descent
const APPROACH := 330.0              # skipping jumps to this far before landing

var bird: Bird
var flying := false
var village: Village                 # of the island the player is on; null at home
var villages: Array[Village] = []
var _cam: Camera3D
var _rider: Avatar
var _skip := false
var _orbit := Vector2.ZERO           # looking around from the saddle
var _head := 0.0
var _t := 0.0
var _hint: Control
var _hint_l: Label


func _ready() -> void:
	bird = Bird.new()
	add_child(bird)
	_cam = Camera3D.new()
	_cam.far = 2600
	_cam.fov = 66
	add_child(_cam)
	_rider = Avatar.new()
	bird.seat.add_child(_rider)
	_rider.visible = false
	for l in _rider.legs: l.rotation.x = -1.35
	_rider.position.y = -0.62
	var layer := CanvasLayer.new()
	layer.layer = 3
	add_child(layer)
	_hint = CenterContainer.new()
	_hint.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	_hint.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_hint.offset_bottom = -44
	_hint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(_hint)
	var c := UI.card(UI.CREAM, 20, 18, 8)
	_hint.add_child(c)
	_hint_l = UI.label("", 22, UI.INK, true)
	c.add_child(_hint_l)
	_hint.visible = false


func away() -> bool: return G.isle >= 0


## The bird key.
func whistle() -> void:
	if flying: return
	G.flags["bird"] = true
	var p := G.player.global_position
	if bird.state == Bird.St.WAITING and bird.global_position.distance_to(p) < 14.0:
		G.hud.screens.open_travel()
		return
	if bird.state in [Bird.St.COMING, Bird.St.RIDDEN]: return
	Sfx.play("trip_whistle", 0.6)
	bird.call_to(_perch_near(p, G.player.yaw))


## A clear bit of ground, roof or water a few steps in front of p.
func _perch_near(p: Vector3, yaw: float) -> Vector3:
	var space := (G.main.world as World).get_world_3d().direct_space_state
	var best := p + Vector3(5, 0, 0)
	var score := 1e9
	for i in 10:
		var a: float = yaw + PI + (i + 1) / 2 * (0.6 if i % 2 else -0.6)
		var q := p + Vector3(sin(a), 0, cos(a)) * 6.0
		var ray := PhysicsRayQueryParameters3D.create(q + Vector3(0, 26, 0), q + Vector3(0, -30, 0), DB.L_WORLD | DB.L_BUILD | DB.L_SLAB | DB.L_BELT)
		var h := space.intersect_ray(ray)
		q.y = maxf(0.0, h.position.y if not h.is_empty() else G.main.ground_at(q.x, q.z))
		var s := absf(q.y - p.y) + i * 0.15
		if s < score:
			score = s
			best = q
	return best


## Fly to an island (Isles.HOME or a region index). fast puts the player there at once; tests use it.
func go(to: int, fast := false) -> void:
	if flying or to == G.isle or not G.isle_open(to): return
	var m := G.main
	var pl: Player = G.player
	flying = true
	m.builder.cancel()
	if m.hud.minigame.active(): m.hud.minigame.stop()
	m.interactor.clear()
	m.hud.play_visible(false)
	m.hud.hide_hand = true
	pl.frozen = true
	pl.velocity = Vector3.ZERO
	var from := pl.global_position
	if G.isle < 0: G.home_pos = [from.x, from.y, from.z, pl.yaw]
	# where we come down, and where the player stands afterwards
	var spot: Vector3
	var stand: Vector3
	var yaw: float
	var dir: Vector3                  # direction of the final approach
	if to < 0:
		stand = Vector3(G.home_pos[0], G.home_pos[1], G.home_pos[2]) if G.home_pos.size() >= 4 else Vector3(-2, WorldData.YARD_H + 0.3, -7)
		yaw = float(G.home_pos[3]) if G.home_pos.size() >= 4 else PI + 0.55
		spot = _perch_near(stand, yaw)
		dir = Vector3(spot.x - from.x, 0, spot.z - from.z).normalized()
	else:
		var c: Vector3 = m.worlds[to + 1].position
		spot = c + Vector3(Village.LANDING.x, 0, Village.LANDING.y)
		spot.y = m.ground_at(spot.x, spot.z)
		dir = Vector3(c.x - spot.x, 0, c.z - spot.z).normalized()
		stand = spot + dir.cross(Vector3.UP) * 4.4
		stand.y = m.ground_at(stand.x, stand.z) + 0.15
		yaw = atan2(-dir.x, -dir.z)
	if fast:
		_put(pl, stand, yaw)
		bird.perch(spot, atan2(dir.x, dir.z))
		for i in 4: await get_tree().process_frame
	else: await _fly(pl, spot, dir, stand, yaw, to)
	_rider.visible = false
	pl.avatar.visible = true
	pl.cam.make_current()
	m.hud.hide_hand = false
	m.hud.play_visible(m.playing)
	m.hud.refresh_order()
	flying = false
	pl.frozen = m.hud.screens.is_open()
	if to >= 0: G.once("isle%d" % to, _hello(to))


func _put(pl: Player, stand: Vector3, yaw: float) -> void:
	pl.teleport(stand, yaw)
	pl.pitch = -0.04
	G.main.locate(stand)


func _hello(i: int) -> String:
	if G.villages[i].food > 0.0: return "Welcome to %s! Your rockets land right there, on the heart. Go on, say hello to someone." % Isles.title(i)
	return "This is %s. Look at them, so thin and so polite. One rocket from home would change everything." % Isles.title(i)


## Forget everything; the session is being torn down.
func reset() -> void:
	village = null
	villages.clear()
	flying = false
	_hint.visible = false
	bird.state = Bird.St.AWAY
	bird.visible = false
	G.isle = Isles.HOME


# ------------------------------------------------------------------ the ride

func _input(e: InputEvent) -> void:
	if not flying: return
	if e is InputEventMouseMotion:
		_orbit += (e as InputEventMouseMotion).relative * 0.0022 * float(Settings.v.sens)
		_orbit.y = clampf(_orbit.y, -0.9, 0.7)
	elif e is InputEventKey and e.pressed and not e.is_echo() and (e.is_action_pressed("use") or e.is_action_pressed("jump") or e.is_action_pressed("menu")):
		_skip = true
		get_viewport().set_input_as_handled()


## The route: a wide curve that ends along `dir`, climbing over whatever lies below.
func route(a: Vector3, b: Vector3, dir: Vector3) -> Curve3D:
	var flat := Vector2(b.x - a.x, b.z - a.z)
	var l := flat.length()
	var c1 := a.lerp(b, 0.35)
	var c2 := b - dir * minf(260.0, l * 0.3)
	var n := maxi(24, int(l / 14.0))
	var pts: Array[Vector3] = []
	for i in n + 1: pts.append(a.bezier_interpolate(c1, c2, b, float(i) / n))
	var along := [0.0]
	for i in n: along.append(along[i] + Vector2(pts[i + 1].x - pts[i].x, pts[i + 1].z - pts[i].z).length())
	var total: float = along[n]
	var top := minf(CRUISE, total * 0.3)
	var need: Array[float] = []
	for i in n + 1:
		var s: float = along[i]
		var u := minf(1.0, s / minf(RAMP, total * 0.4))
		var w := minf(1.0, (total - s) / minf(RAMP, total * 0.4))
		var y := lerpf(a.y, b.y, s / total) + top * minf(1.0 - (1.0 - u) * (1.0 - u), 1.0 - (1.0 - w) * (1.0 - w))
		if i > 0 and i < n: y = maxf(y, maxf(G.main.ground_at(pts[i].x, pts[i].z), 0.0) + minf(14.0, minf(s, total - s) * 0.4))
		need.append(y)
	var c := Curve3D.new()
	c.bake_interval = 2.0
	for i in n + 1:
		var y := need[i]
		if i > 1 and i < n - 1: y = maxf(y, (need[i - 1] + need[i + 1]) * 0.5)      # start climbing before the cliff
		c.add_point(Vector3(pts[i].x, y, pts[i].z))
	return c


func _fly(pl: Player, spot: Vector3, dir: Vector3, stand: Vector3, yaw: float, to: int) -> void:
	var m := G.main
	if bird.state != Bird.St.WAITING or bird.global_position.distance_to(pl.global_position) > 20.0: bird.perch(_perch_near(pl.global_position, pl.yaw), pl.yaw + PI)
	bird.state = Bird.St.RIDDEN
	bird.visible = true
	_rider.visible = true
	_rider.set_shadow_only(false)
	pl.avatar.visible = false
	pl.process_mode = Node.PROCESS_MODE_DISABLED
	var c := route(bird.global_position, spot, dir)
	var total := c.get_baked_length()
	var top := 72.0 + total * 0.012
	var first := pl.cam.global_transform
	_cam.global_transform = first
	_cam.fov = pl.cam.fov
	_cam.make_current()
	_orbit = Vector2.ZERO
	_skip = false
	_head = atan2(spot.x - bird.global_position.x, spot.z - bird.global_position.z)
	_t = 0.0
	Sfx.play("trip_call", 0.6)
	_hint_l.text = "%s   Skip the flight to %s" % [Settings.key_name("use"), "home" if to < 0 else Isles.title(to)]
	_hint.visible = true
	var s := 0.0
	var v := 0.0
	var called := false
	while s < total - 0.15:
		await get_tree().process_frame
		if not flying: return
		var dt := minf(get_process_delta_time(), 0.05)
		_t += dt
		if _skip:
			_skip = false
			var jump := total - APPROACH if s < total - APPROACH - 60.0 else total
			await m.veil(true, "Flying home" if to < 0 else "Flying to %s" % Isles.title(to), 0.3)
			if not flying: return
			s = jump
			v = minf(top, sqrt(maxf(0.0, 2.0 * 13.0 * (total - s))))
			bird.global_position = c.sample_baked(s)
			var ahead := c.sample_baked(minf(total, s + 4.0)) - c.sample_baked(maxf(0.0, s - 4.0))
			_head = atan2(ahead.x, ahead.z)
			bird.rotation = Vector3(0, _head, 0)
			_orbit = Vector2.ZERO
			_t = maxf(_t, 10.0)
			_cam.global_transform = _rig()
			m.look_from(_cam.global_position)
			m.veil(false, "", 0.4)
			_hint_l.text = "%s   Skip the landing" % Settings.key_name("use")
			continue
		# speed up after the hop, and brake in time for the landing
		var brake := sqrt(2.0 * 13.0 * maxf(total - s, 0.0)) + 0.8
		if _t > 0.6: v = minf(minf(v + (6.0 + v * 0.35) * dt, top), brake)
		s = minf(total, s + v * dt)
		var p := c.sample_baked(s, true)
		p.y += sin(_t * 0.9) * 0.8 * clampf(v / 60.0, 0.0, 1.0)
		var step := p - bird.global_position
		var left := total - s
		bird.flap = 0.3 if _t < 0.5 else (1.0 if s < 260.0 or left < 60.0 else (0.75 if fmod(_t, 7.0) < 2.6 else 0.12))
		if step.length() > 0.01: bird.face(step if left > 6.0 else Vector3(step.x, 0, step.z), dt)
		bird.global_position = p
		_head = lerp_angle(_head, bird.rotation.y, 1.0 - exp(-dt * 2.2)) if s > 8.0 else _head
		var rig := _rig()
		var blend := smoothstep(0.0, 2.2, _t)
		if left < 26.0:
			# slip from the chase camera into the player's own eyes
			var k := smoothstep(26.0, 0.0, left)
			rig = rig.interpolate_with(Transform3D(Basis(Vector3.UP, yaw) * Basis(Vector3.RIGHT, -0.04), stand + Vector3(0, Player.EYE, 0)), k)
			_cam.fov = lerpf(70.0, Settings.v.fov, k)
			if k > 0.75: _rider.visible = false
		else: _cam.fov = lerpf(_cam.fov, 70.0, 1.0 - exp(-dt * 2.0))
		_cam.global_transform = first.interpolate_with(rig, blend) if blend < 1.0 else rig
		if not called and left < 300.0:
			called = true
			Sfx.play("trip_call", 0.45, 1.1)
	_hint.visible = false
	bird.perch(spot, bird.rotation.y)
	Fx.burst(G.main, spot, "dust", 14, 1.4)
	Sfx.at("land", spot, 0.8)
	pl.process_mode = Node.PROCESS_MODE_INHERIT
	_put(pl, stand, yaw)


## Behind and above the bird, turned by the mouse, never under the ground.
func _rig() -> Transform3D:
	var b := bird.global_position + Vector3(0, 1.9, 0)
	var turn := Basis(Vector3.UP, _head + PI - _orbit.x) * Basis(Vector3.RIGHT, -0.27 - _orbit.y)
	var at := b + turn * Vector3(1.6, 0.6, 10.5)
	at.y = maxf(at.y, maxf(G.main.ground_at(at.x, at.z), 0.0) + 1.4)
	return Transform3D(turn * Basis(Vector3.RIGHT, 0.1), at)
