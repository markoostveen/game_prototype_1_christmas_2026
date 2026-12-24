class_name Mats
extends RefCounted
## Shared materials, created once.

static var _cache := {}


static func shader(path: String) -> ShaderMaterial:
	if not _cache.has(path):
		var m := ShaderMaterial.new()
		m.shader = load("res://shaders/%s.gdshader" % path)
		_cache[path] = m
	return _cache[path]


static func lowpoly() -> ShaderMaterial: return shader("lowpoly")
static func flora() -> ShaderMaterial: return shader("flora")
static func terrain() -> ShaderMaterial: return shader("terrain")
static func highlight() -> ShaderMaterial: return shader("highlight")


static func metal() -> ShaderMaterial:
	if not _cache.has("metal"):
		var m := ShaderMaterial.new()
		m.shader = load("res://shaders/lowpoly.gdshader")
		m.set_shader_parameter("roughness", 0.35)
		m.set_shader_parameter("metallic", 0.55)
		_cache["metal"] = m
	return _cache["metal"]


static func glass(col := Color(0.7, 0.9, 1.0, 0.28)) -> StandardMaterial3D:
	var key := "glass" + col.to_html()
	if not _cache.has(key):
		var m := StandardMaterial3D.new()
		m.albedo_color = col
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.roughness = 0.08
		m.metallic_specular = 0.7
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
		_cache[key] = m
	return _cache[key]


## Flat colour that ignores light; used for beams, markers and particles.
static func unlit(col: Color, additive := false, vertex_colors := false) -> StandardMaterial3D:
	var key := "unlit%s%s%s" % [col.to_html(), additive, vertex_colors]
	if not _cache.has(key):
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.albedo_color = col
		if col.a < 0.999 or additive or vertex_colors:
			m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		if additive:
			m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		m.vertex_color_use_as_albedo = vertex_colors
		m.vertex_color_is_srgb = vertex_colors
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
		_cache[key] = m
	return _cache[key]


## Lit, soft particle material tinted by the particle colour ramp.
static func puff() -> StandardMaterial3D:
	if not _cache.has("puff"):
		var m := StandardMaterial3D.new()
		m.vertex_color_use_as_albedo = true
		m.vertex_color_is_srgb = true
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.roughness = 1.0
		m.metallic_specular = 0.0
		m.emission_enabled = true
		m.emission = Color(0.28, 0.28, 0.3)
		_cache["puff"] = m
	return _cache["puff"]
