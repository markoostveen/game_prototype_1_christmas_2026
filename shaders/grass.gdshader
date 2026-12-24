shader_type spatial;
// One MultiMesh tile that wraps around the camera. Height, colour and density come from baked maps, so it costs no CPU.
render_mode cull_disabled, diffuse_lambert, specular_disabled, world_vertex_coords;
#include "common.gdshaderinc"

uniform sampler2D height_tex : filter_linear, repeat_disable;
uniform sampler2D ground_tex : source_color, filter_nearest, repeat_disable;
uniform float world_size = 512.0;
uniform vec2 origin_xz = vec2(0.0);   // centre of this island
uniform float tile = 44.0;
uniform float fade_in = -1.0;    // inner radius where this ring begins
uniform float fade_out = 22.0;
uniform float blade_scale = 1.0;
global uniform float wind_strength;
global uniform vec3 player_pos;
global uniform float night;
varying vec3 root_col;
varying vec3 tip_col;
varying float hgt;

void vertex() {
	vec3 origin = MODEL_MATRIX[3].xyz;
	vec3 local = VERTEX - origin;
	vec2 cam = CAMERA_POSITION_WORLD.xz;
	vec2 p = origin.xz + tile * round((cam - origin.xz) / tile);
	vec2 uv = (p - origin_xz) / world_size + 0.5;
	vec4 g = textureLod(ground_tex, uv, 0.0);
	float dist = distance(p, cam);
	float rnd = hash21(floor(p * 3.7));
	float lush = 0.62 + 0.75 * vnoise(p * 0.16);
	float s = step(rnd, g.a) * lush * (1.0 - smoothstep(fade_out * 0.7, fade_out, dist));
	if (fade_in > 0.0) { s *= smoothstep(fade_in * 0.75, fade_in, dist); }
	if (uv.x < 0.0 || uv.y < 0.0 || uv.x > 1.0 || uv.y > 1.0) { s = 0.0; }
	float y = textureLod(height_tex, uv, 0.0).r;
	local *= s * blade_scale;
	hgt = UV.y;
	float bend = UV.y * UV.y;
	float wave = sin(dot(p, vec2(0.16, 0.11)) - TIME * 1.7) * 0.5 + 0.5;
	wave *= vnoise(p * 0.05 + TIME * 0.05);
	vec2 wind = vec2(0.85, 0.5) * (wave * 0.32 + sin(TIME * 3.1 + p.x * 1.3 + p.y) * 0.035) * wind_strength;
	local.xz += wind * bend * s;
	vec2 away = p - player_pos.xz;
	float push = smoothstep(1.1, 0.15, length(away)) * step(abs(y - player_pos.y), 1.6);
	local.xz += normalize(away + vec2(0.0001)) * push * 0.4 * bend * s;
	local.y *= 1.0 - push * 0.55;
	VERTEX = vec3(p.x, y - 0.03, p.y) + local;
	NORMAL = vec3(0.0, 1.0, 0.0);
	float shade = mix(cloud_shade(p, TIME), 1.0, night);
	root_col = g.rgb * 0.86 * shade;
	tip_col = (g.rgb * (1.12 + 0.28 * wave) + vec3(0.035, 0.045, 0.0)) * (0.9 + 0.2 * rnd) * shade;
	if (s < 0.02) { VERTEX = vec3(0.0, -200.0, 0.0); }
}

void fragment() {
	// light every blade like the ground it grows from, whichever way it faces
	NORMAL = normalize((VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz);
	ALBEDO = mix(root_col, tip_col, hgt);
	ROUGHNESS = 1.0;
	BACKLIGHT = ALBEDO * 0.15;
}
