class_name Critters
extends Node3D
## Bunnies, butterflies, birds and fireflies that keep the player company.

const HOPS := 0.52

class Bunny:
	var n: Node3D
	var body: Node3D
	var t := 0.0
	var wait := 0.0
	var from := Vector3.ZERO
	var to := Vector3.ZERO
	var scared := 0.0

var bunnies: Array[Bunny] = []
var fly: MultiMesh
var fly_p := []
var birds: Array[Dictionary] = []
var fireflies: GPUParticles3D
var _t := 0.0


func _ready() -> void:
	for i in 9:
		var b := Bunny.new()
		b.n = Node3D.new()
		add_child(b.n)
		b.body = _bunny([Color("d9c3a5"), Color("f4efe6"), Color("a98463")][i % 3])
		b.n.add_child(b.body)
		b.n.position = Vector3(0, -80, 0)
		bunnies.append(b)
	var lp := LP.new()
	lp.tri(Vector3(0, 0, -0.05), Vector3(0.085, 0.04, -0.07), Vector3(0.075, 0.035, 0.055), Color.WHITE)
	lp.tri(Vector3(0, 0, -0.05), Vector3(-0.075, 0.035, 0.055), Vector3(-0.085, 0.04, -0.07), Color.WHITE)
	fly = MultiMesh.new()
	fly.transform_format = MultiMesh.TRANSFORM_3D
	fly.use_colors = true
	var sm := StandardMaterial3D.new()
	sm.vertex_color_use_as_albedo = true
	sm.vertex_color_is_srgb = true
	sm.cull_mode = BaseMaterial3D.CULL_DISABLED
	sm.emission_enabled = true
	sm.emission = Color(0.12, 0.12, 0.12)
	fly.mesh = lp.build(sm)
	fly.instance_count = 26
	for i in 26:
		fly.set_instance_color(i, [Color("ff8a1f"), Color("3f9fe8"), Color("ffd21f"), Color("f56aa0"), Color("fdf6e6")][i % 5])
		fly.set_instance_transform(i, Transform3D(Basis(), Vector3(0, -90, 0)))
		fly_p.append({"p": Vector3(0, -90, 0), "s": randf() * 100.0})
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = fly
	mi.custom_aabb = AABB(Vector3(-300, -100, -300), Vector3(600, 300, 600))
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	for i in 14:
		var n := Node3D.new()
		var wings := []
		var bl := LP.new()
		bl.ball(Vector3.ZERO, Vector3(0.09, 0.08, 0.3), Color("f7f7f2"), 0)
		bl.cone(Vector3(0, 0, 0), 0.03, 0.05, 4, Color("f3a13b"))
		n.add_child(bl.node(null, false))
		for s: float in [-1.0, 1.0]:
			var w := Node3D.new()
			var wl := LP.new()
			wl.quad(Vector3(0, 0, -0.12), Vector3(0, 0, 0.14), Vector3(s * 0.7, 0, 0.1), Vector3(s * 0.62, 0, -0.02), Color("e8ebee"))
			wl.quad(Vector3(s * 0.62, 0, -0.02), Vector3(s * 0.7, 0, 0.1), Vector3(0, 0, 0.14), Vector3(0, 0, -0.12), Color("cfd6dd"))
			w.add_child(wl.node(null, false))
			n.add_child(w)
			wings.append(w)
		add_child(n)
		birds.append({"n": n, "w": wings, "c": Vector2.from_angle(i * 2.4) * (40.0 + 13.0 * (i % 7)), "r": 26.0 + 5.0 * (i % 5), "h": 34.0 + 5.0 * (i % 6), "s": 0.16 + 0.02 * (i % 4), "o": i * 0.45})
	fireflies = GPUParticles3D.new()
	var m := ParticleProcessMaterial.new()
	m.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	m.emission_box_extents = Vector3(22, 1.6, 22)
	m.gravity = Vector3.ZERO
	m.initial_velocity_min = 0.1; m.initial_velocity_max = 0.5
	m.spread = 180
	m.turbulence_enabled = true
	m.turbulence_noise_strength = 0.6
	m.color_ramp = Fx._ramp([Color(1, 0.95, 0.4, 0), Color(1, 0.95, 0.45, 1), Color(1, 0.9, 0.3, 0.1), Color(1, 0.95, 0.45, 1), Color(1, 0.9, 0.3, 0)])
	fireflies.process_material = m
	var q := QuadMesh.new()
	q.size = Vector2(0.09, 0.09)
	var fm := Mats.unlit(Color(2.2, 2.0, 0.9, 1.0), true, true).duplicate() as StandardMaterial3D
	fm.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	q.material = fm
	fireflies.draw_pass_1 = q
	fireflies.amount = 90
	fireflies.lifetime = 6
	fireflies.local_coords = false
	fireflies.emitting = false
	fireflies.visibility_aabb = AABB(Vector3(-30, -8, -30), Vector3(60, 20, 60))
	add_child(fireflies)


func _bunny(col: Color) -> Node3D:
	var lp := LP.new()
	lp.ball(Vector3(0, 0.17, -0.04), Vector3(0.15, 0.16, 0.2), col, 1)
	lp.ball(Vector3(0, 0.32, 0.15), Vector3(0.11, 0.11, 0.12), LP.shade(col, 1.05), 1)
	for s: float in [-1.0, 1.0]:
		lp.ball(Vector3(s * 0.05, 0.5, 0.1), Vector3(0.03, 0.13, 0.02), col, 0)
		lp.ball(Vector3(s * 0.09, 0.05, 0.08), Vector3(0.04, 0.05, 0.08), LP.shade(col, 0.92), 0)
		lp.cbox(Vector3(s * 0.07, 0.35, 0.235), Vector3(0.022, 0.032, 0.02), Color("20283a"))
	lp.cbox(Vector3(0, 0.31, 0.265), Vector3(0.03, 0.022, 0.02), Color("f08a94"))
	lp.ball(Vector3(0, 0.2, -0.25), Vector3.ONE * 0.07, Color.WHITE, 0)
	return lp.node()


func _process(dt: float) -> void:
	if G.world == null or G.player == null: return
	_t += dt
	if G.main.travel.flying: return
	var here := G.player.global_position
	for b in bunnies: _hop(b, here, dt)
	var day := G.world.sky.night < 0.4
	for i in fly_p.size():
		var f: Dictionary = fly_p[i]
		var p: Vector3 = f.p
		if Vector2(p.x - here.x, p.z - here.z).length() > 30.0:
			if not day: continue
			var a := randf() * TAU
			p = here + Vector3(cos(a), 0, sin(a)) * randf_range(8, 27)
			var h := G.world.ground(p.x, p.z)
			if h < 0.6 or G.world.biome(p.x, p.z) in [5, 7, 8]: continue
			p.y = h + 0.8
		var s: float = f.s + _t
		var v := Vector3(sin(s * 0.7) + sin(s * 1.9) * 0.6, 0, cos(s * 0.8) + sin(s * 1.3) * 0.6)
		p += v * dt * 1.1
		p.y = lerpf(p.y, G.world.ground(p.x, p.z) + 0.9 + sin(s * 2.3) * 0.45, dt * 2.0)
		f.p = p
		# the flap is a squash of the wing span
		var bs := Basis(Vector3.UP, atan2(-v.x, -v.z)).scaled_local(Vector3(0.25 + absf(sin(s * 16.0)), 1.0 + absf(cos(s * 16.0)) * 1.6, 1.0) if day else Vector3.ONE * 0.001)
		fly.set_instance_transform(i, Transform3D(bs, p))
	for q in birds:
		var a: float = q.o + _t * q.s
		var p := Vector3(q.c.x + cos(a) * q.r, q.h + sin(_t * 0.4 + q.o) * 3.0, q.c.y + sin(a) * q.r)
		q.n.position = p
		q.n.rotation = Vector3(0, -a, 0.25)
		var fl := sin(_t * 7.0 + q.o * 5.0) * 0.55 * clampf(sin(_t * 0.5 + q.o * 3.0) + 0.6, 0.1, 1.0)
		q.w[0].rotation.z = -fl
		q.w[1].rotation.z = fl
		q.n.visible = day
	fireflies.emitting = G.world.sky.night > 0.5
	fireflies.global_position = here + Vector3(0, 1.6, 0)


func _hop(b: Bunny, here: Vector3, dt: float) -> void:
	var p := b.n.position
	var d := Vector2(p.x - here.x, p.z - here.z).length()
	if d > 58.0:
		var a := randf() * TAU
		var q := here + Vector3(cos(a), 0, sin(a)) * randf_range(26, 50)
		var h := G.world.ground(q.x, q.z)
		if h < 0.8 or G.world.biome(q.x, q.z) == 9: return
		b.n.position = Vector3(q.x, h, q.z)
		b.from = b.n.position; b.to = b.from; b.t = 1.0; b.wait = randf() * 2.0
		return
	if d < 5.0: b.scared = 2.2
	b.scared -= dt
	if b.t < 1.0:
		b.t = minf(1.0, b.t + dt / (HOPS * (0.62 if b.scared > 0 else 1.0)))
		var q := b.from.lerp(b.to, b.t)
		q.y = lerpf(b.from.y, b.to.y, b.t) + sin(b.t * PI) * 0.38
		b.n.position = q
		b.body.rotation.x = -cos(b.t * PI) * 0.4
		if b.t >= 1.0: b.wait = 0.02 if b.scared > 0 else (randf_range(0.1, 0.3) if randf() < 0.65 else randf_range(1.5, 5.0))
		return
	b.body.rotation.x = 0.0
	b.body.scale.y = 1.0 + sin(_t * 9.0) * 0.012
	b.wait -= dt
	if b.wait > 0.0 and b.scared <= 0.0: return
	var dir := b.n.rotation.y + randf_range(-0.7, 0.7)
	if b.scared > 0.0: dir = atan2(p.x - here.x, p.z - here.z) + randf_range(-0.5, 0.5)
	for k in 6:
		var step := Vector3(sin(dir), 0, cos(dir)) * (1.5 if b.scared > 0 else 0.8)
		var q := p + step
		q.y = G.world.ground(q.x, q.z)
		if q.y > 0.5 and absf(q.y - p.y) < 0.9:
			b.from = p; b.to = q; b.t = 0.0
			b.n.rotation.y = dir
			return
		dir += 1.1
	b.wait = 0.5
