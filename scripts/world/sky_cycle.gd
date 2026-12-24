class_name SkyCycle
extends Node3D
## Sun, moon, sky colours, fog and the global `night` value.

const DAY_SECONDS := 960.0

var hour := 8.5
var running := true
var night := 0.0
var env: Environment
var sun: DirectionalLight3D
var _mat: ShaderMaterial
var _we: WorldEnvironment
var _clouds: MultiMeshInstance3D
var _acc := 1.0

# sun elevation (sine) -> palette
const KEYS := [-0.32, -0.12, 0.02, 0.16, 0.42]
const TOP := [Color("0a1233"), Color("232a63"), Color("4a63b0"), Color("4d95dd"), Color("3f8fe6")]
const HOR := [Color("1c2c55"), Color("8a5a7d"), Color("ffb06e"), Color("ffdfae"), Color("bfe6f7")]
const LIT := [Color("93b4ff"), Color("8f8fd0"), Color("ff9a57"), Color("ffd9a0"), Color("fff0d6")]
const NRG := [0.42, 0.12, 0.55, 1.15, 1.35]
const AMB := [0.55, 0.62, 0.75, 0.85, 0.95]


func _ready() -> void:
	_mat = ShaderMaterial.new()
	_mat.shader = load("res://shaders/sky.gdshader")
	var sky := Sky.new()
	sky.sky_material = _mat
	sky.radiance_size = Sky.RADIANCE_SIZE_128
	sky.process_mode = Sky.PROCESS_MODE_INCREMENTAL
	env = Environment.new()
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.tonemap_white = 1.6
	env.tonemap_exposure = 1.0
	env.ssao_enabled = true
	env.ssao_radius = 1.4
	env.ssao_intensity = 1.8
	env.ssao_power = 1.4
	env.glow_enabled = true
	env.glow_intensity = 0.55
	env.glow_bloom = 0.02
	env.glow_hdr_threshold = 1.1
	env.fog_enabled = true
	env.fog_density = 0.0011
	env.fog_aerial_perspective = 0.35
	env.fog_sun_scatter = 0.12
	env.fog_sky_affect = 0.0
	env.adjustment_enabled = true
	env.adjustment_saturation = 1.08
	env.adjustment_contrast = 1.02
	_we = WorldEnvironment.new()
	_we.environment = env
	add_child(_we)
	sun = DirectionalLight3D.new()
	sun.shadow_enabled = true
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS
	sun.directional_shadow_max_distance = 170.0
	sun.directional_shadow_split_1 = 0.07
	sun.directional_shadow_split_2 = 0.18
	sun.directional_shadow_split_3 = 0.45
	sun.directional_shadow_blend_splits = true
	sun.shadow_normal_bias = 1.6
	sun.shadow_bias = 0.04
	sun.shadow_blur = 1.2
	sun.light_angular_distance = 0.5
	add_child(sun)
	_make_clouds()
	apply()


func _make_clouds() -> void:
	var lp := LP.new()
	for q: Array in [[0.0, 0.0, 0.0, 9.0], [9.0, -1.0, 2.0, 6.5], [-9.5, -1.5, -1.0, 6.0], [3.5, 3.0, -2.0, 6.5], [-4.0, 2.0, 3.0, 5.5], [15.0, -2.5, 0.0, 4.0], [-15.0, -2.5, 1.0, 3.6]]:
		lp.ball(Vector3(q[0], q[1], q[2]), Vector3(q[3], q[3] * 0.55, q[3] * 0.8), Color.WHITE, 1, Color.WHITE, 0.06, int(q[3] * 10))
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = lp.build(Mats.shader("cloud"))
	mm.instance_count = 190
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	for i in mm.instance_count:
		var p := Vector2.from_angle(rng.randf() * TAU) * (90.0 + 2100.0 * sqrt(rng.randf()))
		var s := rng.randf_range(0.8, 2.3)
		mm.set_instance_transform(i, Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(s, s * rng.randf_range(0.7, 1.0), s)), Vector3(p.x, rng.randf_range(105, 165), p.y)))
	_clouds = MultiMeshInstance3D.new()
	_clouds.multimesh = mm
	_clouds.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_clouds)


func is_day() -> bool:
	return hour > 6.0 and hour < 19.5


## 0..1 sunlight for solar panels
func sunlight() -> float:
	return clampf(sin((hour - 6.0) / 13.5 * PI) * 1.6, 0.0, 1.0) if is_day() else 0.0


func _process(delta: float) -> void:
	if running:
		var speed := 24.0 / DAY_SECONDS * (2.4 if hour > 20.5 or hour < 5.0 else 0.86)
		hour = fmod(hour + delta * speed, 24.0)
	_clouds.rotation.y += delta * 0.0022
	_acc += delta
	if _acc > 0.1:
		_acc = 0.0
		apply()


func _grad(a: Array, e: float) -> Variant:
	if e <= KEYS[0]: return a[0]
	for i in KEYS.size() - 1:
		if e < KEYS[i + 1]:
			var f: float = smoothstep(KEYS[i], KEYS[i + 1], e)
			if a[i] is Color: return (a[i] as Color).lerp(a[i + 1], f)
			return lerpf(a[i], a[i + 1], f)
	return a[-1]


func sun_vector() -> Vector3:
	# rises east (+X), swings south (+Z) so the yard is front-lit, sets west
	var a := (hour - 6.0) / 13.5 * PI if is_day() else PI + (fposmod(hour - 19.5, 24.0)) / 10.5 * PI
	return Vector3(cos(a), sin(a) * 0.86, 0.52).normalized()


func apply() -> void:
	var sv := sun_vector()
	var e := sv.y
	night = smoothstep(0.06, -0.14, e)
	var top: Color = _grad(TOP, e)
	var hor: Color = _grad(HOR, e)
	var lit: Color = _grad(LIT, e)
	var nrg: float = _grad(NRG, e)
	# hand over from sun to moon while the light is dim
	var ld := sv
	if e < -0.05:
		ld = Vector3(-sv.x, maxf(-sv.y, 0.25), 0.45).normalized()
		nrg *= smoothstep(-0.05, -0.2, e)
	else:
		nrg *= smoothstep(-0.05, 0.10, e)
		ld.y = maxf(ld.y, 0.10)
	sun.look_at_from_position(Vector3.ZERO, -ld, Vector3.UP if absf(ld.y) < 0.98 else Vector3.RIGHT)
	sun.light_color = lit
	sun.light_energy = nrg
	env.ambient_light_energy = _grad(AMB, e)
	env.ambient_light_color = Color("ffe9cf").lerp(Color("5b6fb0"), night)
	env.ambient_light_sky_contribution = 0.62
	env.fog_light_color = hor.lerp(top, 0.25)
	env.fog_light_energy = lerpf(1.0, 0.55, night)
	_mat.set_shader_parameter("top", top)
	_mat.set_shader_parameter("horizon", hor)
	_mat.set_shader_parameter("ground", hor.darkened(0.35))
	_mat.set_shader_parameter("sun_col", lit)
	_mat.set_shader_parameter("sun_d", sv)
	_mat.set_shader_parameter("moon_d", Vector3(-sv.x, -sv.y, 0.45).normalized())
	_mat.set_shader_parameter("stars", night)
	RenderingServer.global_shader_parameter_set("night", night)
	RenderingServer.global_shader_parameter_set("sky_top", top)
	RenderingServer.global_shader_parameter_set("sky_horizon", hor)
	RenderingServer.global_shader_parameter_set("sun_dir", ld)
