shader_type sky;

uniform vec3 top : source_color;
uniform vec3 horizon : source_color;
uniform vec3 ground : source_color;
uniform vec3 sun_col : source_color;
uniform vec3 sun_d = vec3(0.0, 1.0, 0.0);
uniform vec3 moon_d = vec3(0.0, -1.0, 0.0);
uniform float stars = 0.0;

float hash31(vec3 p) {
	p = fract(p * 0.3183099 + 0.1);
	p *= 17.0;
	return fract(p.x * p.y * p.z * (p.x + p.y + p.z));
}

void sky() {
	float y = EYEDIR.y;
	vec3 c = mix(horizon, top, pow(clamp(y * 1.05, 0.0, 1.0), 0.55));
	if (y < 0.0) { c = mix(horizon, ground, clamp(-y * 4.0, 0.0, 1.0)); }
	float sd = max(dot(EYEDIR, sun_d), 0.0);
	c += sun_col * (pow(sd, 6.0) * 0.10 + pow(sd, 48.0) * 0.22) * smoothstep(-0.18, 0.05, sun_d.y);
	if (!AT_CUBEMAP_PASS) {
		c = mix(c, vec3(1.0, 0.97, 0.86) * 2.2, smoothstep(0.99885, 0.9991, sd));
		float md = dot(EYEDIR, moon_d);
		float crater = step(0.99972, dot(EYEDIR, normalize(moon_d + vec3(0.012, 0.010, 0.0)))) + step(0.99985, dot(EYEDIR, normalize(moon_d + vec3(-0.014, -0.006, 0.004))));
		c = mix(c, vec3(0.92, 0.95, 1.0) * (1.35 - crater * 0.16), smoothstep(0.99925, 0.99945, md));
		if (stars > 0.0 && y > 0.0) {
			vec3 q = EYEDIR * 95.0;
			vec3 id = floor(q);
			float h = hash31(id);
			float d = length(fract(q) - 0.5);
			c += vec3(1.0, 0.96, 0.88) * step(0.988, h) * smoothstep(0.34, 0.08, d) * stars * smoothstep(0.0, 0.25, y) * (0.5 + h * 0.8);
		}
	}
	COLOR = c;
}
