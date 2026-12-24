shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_disabled, diffuse_lambert, specular_schlick_ggx, world_vertex_coords;
#include "common.gdshaderinc"

uniform sampler2D height_tex : filter_linear, repeat_disable;
uniform float world_size = 512.0;
uniform vec2 origin = vec2(0.0);      // centre of this island; far away for the open sea
global uniform vec4 sky_top : source_color;
global uniform vec4 sky_horizon : source_color;
global uniform float night;
varying vec3 wp;

void vertex() {
	wp = VERTEX;
	float edge = 1.0 - smoothstep(200.0, 250.0, max(abs(wp.x - origin.x), abs(wp.z - origin.y)));
	float w = sin(wp.x * 0.42 + TIME * 1.05) * 0.055 + sin(wp.z * 0.55 + wp.x * 0.23 + TIME * 1.35) * 0.05
		+ (vnoise(wp.xz * 0.45 + TIME * 0.35) - 0.5) * 0.16;
	VERTEX.y += w * edge;
	wp.y = VERTEX.y;
}

void fragment() {
	vec3 n = normalize(cross(dFdy(VERTEX), dFdx(VERTEX)));
	if (dot(n, VIEW) < 0.0) { n = -n; }
	NORMAL = n;
	vec2 uv = (wp.xz - origin) / world_size + 0.5;
	float ground = texture(height_tex, clamp(uv, 0.001, 0.999)).r;
	vec2 rim = abs(uv - 0.5);
	ground = mix(ground, -9.0, smoothstep(0.43, 0.495, max(rim.x, rim.y)));
	float depth = max(wp.y - ground, 0.0);
	vec3 shallow = vec3(0.24, 0.72, 0.68);
	vec3 deep = vec3(0.03, 0.24, 0.46);
	vec3 col = mix(shallow, deep, smoothstep(0.2, 5.5, depth));
	float n1 = vnoise(wp.xz * 0.9 + TIME * 0.25);
	float foam = 1.0 - step(0.10 + n1 * 0.16, depth);
	float ring = fract(depth * 0.95 - TIME * 0.16 + n1 * 0.35);
	foam = max(foam, step(ring, 0.10) * (1.0 - smoothstep(0.45, 1.25, depth)) * 0.75);
	// whitecaps far from shore, so the open sea has something to fly over
	float caps = smoothstep(0.80, 0.86, vnoise(wp.xz * vec2(0.07, 0.19) + vec2(TIME * 0.10, TIME * 0.17))) * smoothstep(6.0, 9.0, depth);
	foam = max(foam, caps * 0.38 * (1.0 - smoothstep(140.0, 520.0, length(VERTEX))));
	float fres = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.5);
	vec3 refl = mix(sky_horizon.rgb, sky_top.rgb, 0.35);
	col = mix(col, refl, fres * 0.65);
	col = mix(col, vec3(0.95, 0.99, 1.0), foam);
	ALBEDO = col;
	EMISSION = refl * fres * 0.18;
	// deep water has no waves of its own: break the sun's mirror image into glitter
	float open_sea = smoothstep(4.0, 9.0, depth);
	vec2 tilt = vec2(vnoise(wp.xz * 0.55 + TIME * 0.5), vnoise(wp.zx * 0.6 - TIME * 0.45)) - 0.5;
	NORMAL = normalize(NORMAL + (VIEW_MATRIX * vec4(tilt.x, 0.0, tilt.y, 0.0)).xyz * 0.55 * open_sea);
	ROUGHNESS = mix(mix(0.12, 0.42, open_sea), 0.9, foam);
	SPECULAR = mix(0.55, 0.3, open_sea);
	ALPHA = clamp(mix(0.62, 0.95, smoothstep(0.0, 2.6, depth)) + foam * 0.4 + fres * 0.2, 0.0, 1.0);
}
