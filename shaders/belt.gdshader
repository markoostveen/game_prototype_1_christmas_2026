shader_type spatial;
render_mode cull_disabled, diffuse_lambert;
#include "common.gdshaderinc"
instance uniform float belt_speed = 1.4;

void fragment() {
	float d = UV.y - TIME * belt_speed;
	float x = abs(UV.x - 0.5) * 2.0;
	// chevrons pointing along the flow
	float c = fract((d + x * 0.32) / 1.4);
	float mark = step(0.86, c) * step(x, 0.72);
	float seam = step(0.93, fract(d / 0.35)) * 0.35;
	vec3 col = mix(vec3(0.050, 0.056, 0.070), vec3(0.030, 0.033, 0.042), seam);
	col = mix(col, vec3(0.62, 0.40, 0.08), mark * 0.85);
	ALBEDO = col;
	ROUGHNESS = 0.8;
	SPECULAR = 0.2;
}
