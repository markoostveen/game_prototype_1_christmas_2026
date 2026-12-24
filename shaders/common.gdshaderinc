vec3 to_linear(vec3 col) {
	return mix(pow((col + 0.055) / 1.055, vec3(2.4)), col / 12.92, vec3(lessThan(col, vec3(0.04045))));
}

float hash21(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

float vnoise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash21(i), hash21(i + vec2(1.0, 0.0)), f.x), mix(hash21(i + vec2(0.0, 1.0)), hash21(i + vec2(1.0, 1.0)), f.x), f.y);
}

// soft cloud shadows sliding over the island
float cloud_shade(vec2 xz, float time) {
	vec2 p = xz * 0.011 + vec2(time * 0.012, time * 0.007);
	float n = vnoise(p) * 0.65 + vnoise(p * 2.3 + 7.0) * 0.35;
	return mix(0.76, 1.0, smoothstep(0.36, 0.56, n));
}
