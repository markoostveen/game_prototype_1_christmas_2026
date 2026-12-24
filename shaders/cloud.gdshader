shader_type spatial;
render_mode diffuse_lambert_wrap, specular_disabled, shadows_disabled, fog_disabled;
global uniform vec4 sky_horizon : source_color;
global uniform vec4 sky_top : source_color;
varying float up;

void vertex() { up = NORMAL.y * 0.5 + 0.5; }

void fragment() {
	ALBEDO = vec3(0.92);
	EMISSION = mix(sky_top.rgb, sky_horizon.rgb, 0.65) * mix(0.42, 0.24, up);
	ROUGHNESS = 1.0;
}
