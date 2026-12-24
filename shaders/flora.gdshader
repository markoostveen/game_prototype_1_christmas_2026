shader_type spatial;
// Trees, bushes, reeds. COLOR.a is the wind sway weight, instance colour tints.
render_mode cull_disabled, diffuse_lambert_wrap, specular_disabled, world_vertex_coords;
#include "common.gdshaderinc"

global uniform float wind_strength;
global uniform vec3 player_pos;
global uniform float night;
instance uniform float fade_end = 0.0;   // small plants shrink away before their chunk is culled
varying vec3 tint;
varying float shade;

void vertex() {
	vec3 origin = MODEL_MATRIX[3].xyz;
	vec3 wp = VERTEX;
	float w = COLOR.a;
	float phase = dot(origin.xz, vec2(0.13, 0.17));
	float gust = sin(TIME * 0.7 + origin.x * 0.03 + origin.z * 0.02) * 0.5 + 0.8;
	vec3 off = vec3(0.0);
	off.x = sin(TIME * 1.6 + phase + wp.y * 0.35) * 0.12 + sin(TIME * 4.3 + wp.x * 1.7 + wp.z) * 0.025;
	off.z = cos(TIME * 1.3 + phase * 1.3 + wp.y * 0.3) * 0.09 + cos(TIME * 3.7 + wp.z * 1.9) * 0.02;
	wp += off * w * gust * wind_strength;
	vec2 d = origin.xz - player_pos.xz;
	float near = smoothstep(1.3, 0.2, length(d)) * step(abs(origin.y - player_pos.y), 2.0);
	wp.xz += normalize(d + vec2(0.001)) * near * 0.35 * w * clamp(wp.y - origin.y, 0.0, 1.0);
	if (fade_end > 0.0) {
		float s = 1.0 - smoothstep(fade_end * 0.72, fade_end, distance(origin, CAMERA_POSITION_WORLD));
		wp = origin + (wp - origin) * s;
	}
	VERTEX = wp;
	tint = COLOR.rgb;
	shade = mix(cloud_shade(origin.xz, TIME), 1.0, night);
}

void fragment() {
	ALBEDO = to_linear(clamp(tint, 0.0, 1.0)) * shade;
	ROUGHNESS = 1.0;
	BACKLIGHT = ALBEDO * 0.3;
	EMISSION = ALBEDO * 0.045 * (1.0 - night * 0.8);
}
