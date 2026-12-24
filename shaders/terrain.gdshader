shader_type spatial;
render_mode cull_back, diffuse_lambert, specular_disabled, world_vertex_coords;
#include "common.gdshaderinc"

global uniform float night;
varying float shade;

void vertex() {
	shade = mix(cloud_shade(VERTEX.xz, TIME), 1.0, night);
}

void fragment() {
	ALBEDO = to_linear(COLOR.rgb) * shade;
	ROUGHNESS = 1.0;
}
