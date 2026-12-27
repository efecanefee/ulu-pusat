shader_type sky;
// Akşam göğü: altın ufuk, mavi tepe, ince bulutlar, güneş (LIGHT0). TIME kullanma: göğün yansıması her karede baştan hesaplanır.
uniform vec3 top : source_color = vec3(0.16, 0.27, 0.50);
uniform vec3 mid : source_color = vec3(0.60, 0.55, 0.60);
uniform vec3 low : source_color = vec3(1.0, 0.70, 0.42);
float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float vn(vec2 x) {
	vec2 i = floor(x), f = fract(x);
	f = f * f * f * (f * (f * 6.0 - 15.0) + 10.0);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}
float fbm(vec2 p) {
	float a = 0.5, s = 0.0;
	for (int i = 0; i < 5; i++) { s += a * vn(p); p = mat2(vec2(0.8, 0.6), vec2(-0.6, 0.8)) * p * 2.03 + vec2(17.3, 9.1); a *= 0.5; }
	return s;
}
void sky() {
	float h = max(EYEDIR.y, 0.0);
	float m = LIGHT0_ENABLED ? max(dot(EYEDIR, LIGHT0_DIRECTION), 0.0) : 0.0;
	vec3 c = mix(low, mid, smoothstep(0.0, 0.24, h));
	c = mix(c, top, smoothstep(0.12, 0.62, h));
	c = mix(c * vec3(0.80, 0.84, 1.0), c, 0.35 + 0.65 * m);
	vec2 p = EYEDIR.xz / (h + 0.16);
	vec2 q = mat2(vec2(0.88, 0.47), vec2(-0.47, 0.88)) * p * vec2(0.8, 1.5);      // eğik ve kıvrılan bulutlar: ızgara çizgisi görünmez
	q += 1.3 * vec2(fbm(q * 0.7 + 5.0), fbm(q * 0.7 + 31.0));
	float cl = smoothstep(0.42, 0.78, fbm(q + 3.0)) * smoothstep(0.02, 0.20, h);
	float thick = fbm(q + 3.12);
	vec3 lit = mix(vec3(0.62, 0.50, 0.56), vec3(1.35, 0.98, 0.68), pow(m, 3.0) * 0.8 + 0.25 * (1.0 - thick));
	c = mix(c, lit, cl * 0.75);
	c += vec3(1.0, 0.62, 0.28) * (pow(m, 12.0) * 0.35 + pow(m, 220.0) * 0.9);
	if (!AT_CUBEMAP_PASS) c += vec3(6.0, 4.4, 2.6) * smoothstep(0.99965, 0.9998, m);
	COLOR = c;
}
