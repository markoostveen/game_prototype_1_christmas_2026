class_name Player
extends CharacterBody3D
## Walk, sprint, jump, step up, swim, ride belts, and later fly a carrot jetpack.

const WALK := 5.2
const RUN := 8.8
const SWIM := 3.6
const JUMP := 8.6
const GRAV := 23.0
const EYE := 1.62
const STEP := 0.5

var yaw := 0.0
var pitch := 0.0
var cam: Camera3D
var avatar: Avatar
var hand: Node3D
var torch: SpotLight3D
var jet: GPUParticles3D
var third := false
var frozen := false                 # menus and minigames
var cam_override := Transform3D()
var use_override := false
var _ov := 0.0
var swimming := false
var fuel := 1.0
var _prev := Vector3.ZERO
var _cur := Vector3.ZERO
var _bob := 0.0
var _bob_k := 0.0
var _land := 0.0
var _step_y := 0.0
var _foot := 0.0
var _coyote := 0.0
var _jump_buf := 0.0
var _air_y := 0.0
var _sway := Vector2.ZERO
var _kick := 0.0
var _shake := 0.0
var _tp := 4.2


func _ready() -> void:
	collision_layer = DB.L_PLAYER
	collision_mask = DB.L_WORLD | DB.L_BUILD | DB.L_BELT | DB.L_SLAB
	floor_max_angle = deg_to_rad(52)
	floor_snap_length = 0.35
	var cs := CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 0.34
	cap.height = 1.8
	cs.shape = cap
	cs.position.y = 0.9
	add_child(cs)
	avatar = Avatar.new()
	add_child(avatar)
	avatar.set_shadow_only.call_deferred(true)
	cam = Camera3D.new()
	cam.top_level = true
	cam.near = 0.06
	cam.far = 2600
	cam.fov = Settings.v.fov
	add_child(cam)
	cam.make_current()
	hand = _make_hand()
	cam.add_child(hand)
	torch = SpotLight3D.new()
	torch.light_color = Color("ffe6b8")
	torch.spot_range = 34
	torch.spot_angle = 34
	torch.light_energy = 5
	torch.shadow_enabled = false
	torch.visible = false
	cam.add_child(torch)
	jet = Fx.plume(self, Vector3(0, 0.9, 0.2), [Color(1, 0.95, 0.6, 0.9), Color(1, 0.6, 0.2, 0.7), Color(0.95, 0.95, 0.95, 0)], 24, 0.28, -4.0, 0.5, 14.0)
	_prev = global_position
	_cur = global_position


func _make_hand() -> Node3D:
	# a wrench whose other end is a wooden spoon
	var n := Node3D.new()
	var lp := LP.new()
	lp.bar(Vector3(0, -0.2, 0), Vector3(0, 0.24, 0), 0.026, 7, Color("c39257"))
	lp.ball(Vector3(0, 0.3, 0), Vector3(0.062, 0.085, 0.028), Color("d7a769"), 1)
	lp.cbox(Vector3(0, 0.12, 0), Vector3(0.066, 0.05, 0.066), Color("e2504c"), 0.01)
	lp.cbox(Vector3(0, -0.05, 0.0), Vector3(0.105, 0.13, 0.115), Color("f3c94b"), 0.03)
	lp.cbox(Vector3(-0.055, -0.035, -0.02), Vector3(0.045, 0.055, 0.08), Color("f3c94b"), 0.018)
	lp.bar(Vector3(0.0, -0.08, 0.02), Vector3(0.05, -0.17, 0.08), 0.066, 7, Color("3f7fb8"))
	lp.bar(Vector3(0.03, -0.13, 0.055), Vector3(0.24, -0.6, 0.34), 0.06, 7, Color("faf6ee"), 0.085)
	var m := lp.node(null, false)
	m.rotation_degrees = Vector3(-22, -14, 12)
	n.add_child(m)
	n.position = Vector3(0.36, -0.33, -0.6)
	return n


func teleport(p: Vector3, y := 0.0) -> void:
	global_position = p
	_prev = p
	_cur = p
	yaw = y
	velocity = Vector3.ZERO


func look(rel: Vector2) -> void:
	var s: float = 0.0022 * Settings.v.sens
	yaw -= rel.x * s
	pitch = clampf(pitch - rel.y * s * (-1.0 if Settings.v.invert else 1.0), -1.5, 1.5)
	_sway += rel * 0.0006


func swing() -> void: _kick = 1.0
func shake(k: float) -> void: if Settings.v.shake: _shake = maxf(_shake, k)
func toggle_view() -> void:
	third = not third
	avatar.set_shadow_only(not third)


func has_jet() -> bool: return G.tier >= 3 or G.sandbox


func _unhandled_input(e: InputEvent) -> void:
	if e is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED and not frozen:
		look((e as InputEventMouseMotion).relative)


func _physics_process(dt: float) -> void:
	_prev = _cur
	var wish := Vector2.ZERO
	var sprint := false
	if not frozen:
		wish = Input.get_vector("left", "right", "fwd", "back")
		sprint = Input.is_action_pressed("sprint")
		if Input.is_action_just_pressed("jump"): _jump_buf = 0.14
	var dir := Basis(Vector3.UP, yaw) * Vector3(wish.x, 0, wish.y)
	var ground: float = G.world.ground(global_position.x, global_position.z) if G.world else -100.0
	# never fall through the island
	if global_position.y < ground - 1.5 and ground > -8.0:
		global_position.y = ground + 0.2
		velocity.y = 0
	var was := swimming
	swimming = global_position.y < -1.0 and not is_on_floor() or (swimming and global_position.y < -0.4)
	if swimming and not was and velocity.y < -3.0:
		Fx.burst(get_parent(), Vector3(global_position.x, 0.1, global_position.z), "splash", 26, 1.3)
		Sfx.play("splash", 0.7)
	_jump_buf -= dt
	if swimming:
		var want := dir * (SWIM * (1.5 if sprint else 1.0))
		velocity.x = move_toward(velocity.x, want.x, 14 * dt)
		velocity.z = move_toward(velocity.z, want.z, 14 * dt)
		velocity.y = lerpf(velocity.y, clampf((-1.15 - global_position.y) * 3.5, -2.0, 2.2), 1.0 - exp(-dt * 11.0))
		# hop out onto a bank or a slab
		if not frozen and (Input.is_action_pressed("jump") or is_on_wall()) and wish.length() > 0.1 and (is_on_wall() or ground > -1.4): velocity.y = 6.2
	else:
		var sp := RUN if sprint else WALK
		var want := dir * sp
		var acc := 60.0 if is_on_floor() else 22.0
		velocity.x = move_toward(velocity.x, want.x, acc * dt)
		velocity.z = move_toward(velocity.z, want.z, acc * dt)
		if is_on_floor():
			_coyote = 0.12
			fuel = minf(1.0, fuel + dt * 0.8)
			if _air_y < -6.0:
				_land = clampf(-_air_y / 22.0, 0.1, 0.6)
				Sfx.play("land", clampf(-_air_y / 18.0, 0.2, 0.9))
				Fx.burst(get_parent(), global_position, "dust", 8, 0.9)
			_air_y = 0.0
		else:
			_coyote -= dt
			velocity.y -= GRAV * dt * (1.0 if velocity.y > 0 else 1.25)
			velocity.y = maxf(velocity.y, -38.0)
			_air_y = velocity.y
		if _jump_buf > 0 and _coyote > 0:
			velocity.y = JUMP
			_jump_buf = 0
			_coyote = 0
			Sfx.play("jump", 0.4)
		var flying := has_jet() and not frozen and not is_on_floor() and _coyote < -0.12 and Input.is_action_pressed("jump") and fuel > 0.0
		if flying:
			velocity.y = minf(velocity.y + 48.0 * dt, 7.5)
			fuel = maxf(0.0, fuel - dt / 2.6)
			if Engine.get_physics_frames() % 7 == 0: Sfx.play("jet", 0.35)
		jet.emitting = flying
	avatar.pack.visible = has_jet()
	var hv := Vector3(velocity.x, 0, velocity.z)
	if is_on_floor() and hv.length() > 0.5: _try_step(hv * dt)
	move_and_slide()
	_ride(dt)
	_cur = global_position
	_step_y = lerpf(_step_y, 0.0, 1.0 - exp(-dt * 14.0))
	if is_on_floor() and hv.length() > 1.0:
		_foot += hv.length() * dt
		if _foot > (2.5 if sprint else 1.95):
			_foot = 0.0
			Sfx.play("step_" + surface(), 0.3 if not sprint else 0.42, 1.0, 0.12)
	RenderingServer.global_shader_parameter_set("player_pos", global_position)


func _try_step(mv: Vector3) -> void:
	var hit := KinematicCollision3D.new()
	var fwd := mv.normalized() * maxf(mv.length(), 0.12)
	if not test_move(global_transform, fwd, hit): return
	if hit.get_normal().y > 0.62: return
	var up := global_transform
	if test_move(up, Vector3(0, STEP, 0)): return
	up.origin.y += STEP
	if test_move(up, fwd): return
	up.origin += fwd
	var down := KinematicCollision3D.new()
	if not test_move(up, Vector3(0, -STEP, 0), down): return
	if down.get_normal().y < 0.7: return
	var rise := STEP + down.get_travel().y
	if rise < 0.03: return
	global_position.y += rise + 0.01
	_step_y -= rise


## Standing on a conveyor moves you along with the carrots.
func _ride(dt: float) -> void:
	for i in get_slide_collision_count():
		var c := get_slide_collision(i)
		var o := c.get_collider()
		if o is Node and (o as Node).has_meta("belt") and c.get_normal().y > 0.6:
			var t: Belt = (o as Node).get_meta("belt")
			var k := clampi(t.path.nearest(global_position), 0, t.path.pts.size() - 2)
			move_and_collide((t.path.pts[k + 1] - t.path.pts[k]).normalized() * t.speed * dt)
			return


func surface() -> String:
	for i in get_slide_collision_count():
		var o := get_slide_collision(i).get_collider()
		if o is Node and (o as Node).has_meta("surface"): return (o as Node).get_meta("surface")
	if G.world and G.world.biome(global_position.x, global_position.z) in [5, 6]: return "sand"
	return "grass"


func eye_pos() -> Vector3: return cam.global_position
func aim() -> Vector3: return -cam.global_transform.basis.z


func _process(dt: float) -> void:
	var f := Engine.get_physics_interpolation_fraction()
	var p := _prev.lerp(_cur, f)
	var hv := Vector2(velocity.x, velocity.z).length()
	var moving := is_on_floor() and hv > 0.6
	_bob += dt * hv * 1.55
	_bob_k = lerpf(_bob_k, 1.0 if moving else 0.0, 1.0 - exp(-dt * 8.0))
	_land = lerpf(_land, 0.0, 1.0 - exp(-dt * 7.0))
	_kick = move_toward(_kick, 0.0, dt * 4.5)
	_shake = move_toward(_shake, 0.0, dt * 0.9)
	var b := _bob_k if Settings.v.bob else 0.0
	var eye := p + Vector3(0, EYE + _step_y - _land * 0.45 + sin(_bob * 2.0) * 0.032 * b, 0)
	var rot := Basis(Vector3.UP, yaw) * Basis(Vector3.RIGHT, pitch)
	eye += rot.x * cos(_bob) * 0.025 * b
	if _shake > 0.0: eye += Vector3(randf_range(-1, 1), randf_range(-1, 1), randf_range(-1, 1)) * 0.06 * _shake
	var xf := Transform3D(rot, eye)
	avatar.global_transform = Transform3D(Basis(Vector3.UP, yaw + PI), p + Vector3(0, _step_y, 0))
	if swimming: avatar.global_position.y += sin(Time.get_ticks_msec() * 0.003) * 0.05
	avatar.animate(dt, hv, is_on_floor(), swimming, pitch)
	if third:
		var piv := eye + rot.x * 0.55 + Vector3(0, 0.25, 0)
		var q := PhysicsRayQueryParameters3D.create(piv, piv + rot.z * 4.4, DB.L_WORLD | DB.L_BUILD | DB.L_SLAB, [get_rid()])
		var h := get_world_3d().direct_space_state.intersect_ray(q)
		var want: float = 4.2 if h.is_empty() else maxf(piv.distance_to(h.position) - 0.25, 0.4)
		_tp = minf(want, lerpf(_tp, want, 1.0 - exp(-dt * 6.0)))
		xf.origin = piv + rot.z * _tp
	_ov = move_toward(_ov, 1.0 if use_override else 0.0, dt * 3.6)
	if _ov > 0.0: xf = xf.interpolate_with(cam_override, smoothstep(0.0, 1.0, _ov))
	cam.global_transform = xf
	var fov: float = Settings.v.fov
	if hv > WALK + 1.0 and _ov <= 0.0: fov += 5.0
	cam.fov = lerpf(cam.fov, lerpf(fov, 62.0, _ov), 1.0 - exp(-dt * 7.0))
	hand.visible = not third and _ov < 0.05 and not (G.hud and G.hud.get("hide_hand"))
	_sway = _sway.lerp(Vector2.ZERO, 1.0 - exp(-dt * 9.0)).limit_length(0.09)
	var k := sin(_kick * PI)
	hand.position = Vector3(0.36 - _sway.x + cos(_bob) * 0.013 * b, -0.33 + _sway.y - absf(sin(_bob)) * 0.017 * b + k * 0.05 - _land * 0.1, -0.6 - k * 0.09)
	hand.rotation = Vector3(-k * 0.95, k * 0.25, 0)
