shader_type spatial;
// Overlay for whatever the player is looking at.
render_mode unshaded, blend_add, cull_back, shadows_disabled, depth_draw_never;

uniform vec4 col : source_color = vec4(1.0, 0.85, 0.35, 1.0);

void fragment() {
	float rim = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 1.6);
	float pulse = 0.65 + 0.35 * sin(TIME * 5.0);
	ALBEDO = col.rgb;
	ALPHA = (0.10 + rim * 0.65) * pulse;
}
