shader_type spatial;
// Machines, props and items. Vertex colour is sRGB; COLOR.a below 1 means emissive; UV.x marks accent trim.
render_mode cull_back, diffuse_lambert_wrap;

global uniform float night;
uniform float roughness : hint_range(0.0, 1.0) = 0.7;
uniform float metallic : hint_range(0.0, 1.0) = 0.0;
instance uniform vec4 accent = vec4(0.0);
instance uniform float glow_boost = 1.0;

vec3 to_linear(vec3 col) {
	return mix(pow((col + 0.055) / 1.055, vec3(2.4)), col / 12.92, vec3(lessThan(col, vec3(0.04045))));
}

void fragment() {
	vec3 src = COLOR.rgb;
	if (UV.x > 0.5 && accent.a > 0.0) {
		float lum = dot(src, vec3(0.35, 0.5, 0.15));
		src = accent.rgb * clamp(0.55 + lum * 0.6, 0.0, 1.25);
	}
	vec3 alb = to_linear(clamp(src, 0.0, 1.0));
	ALBEDO = alb;
	ROUGHNESS = roughness;
	METALLIC = metallic;
	SPECULAR = 0.35;
	float glow = 1.0 - COLOR.a;
	EMISSION = alb * glow * glow_boost * mix(1.6, 3.2, night);
}
