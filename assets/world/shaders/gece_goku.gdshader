shader_type sky;
// Gece göğü: renk geçişi, yıldızlar, Samanyolu ve ay (LIGHT0 yönünde). TIME kullanma: göğün yansıması her karede baştan hesaplanır.
uniform vec3 top : source_color = vec3(0.035, 0.05, 0.17);
uniform vec3 mid : source_color = vec3(0.12, 0.11, 0.30);
uniform vec3 low : source_color = vec3(0.36, 0.22, 0.30);
float hash(vec3 p) { p = fract(p * 0.3183099 + 0.1); p *= 17.0; return fract(p.x * p.y * p.z * (p.x + p.y + p.z)); }
float vn(vec3 x) {
	vec3 i = floor(x), f = fract(x);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(hash(i), hash(i + vec3(1,0,0)), f.x), mix(hash(i + vec3(0,1,0)), hash(i + vec3(1,1,0)), f.x), f.y),
		mix(mix(hash(i + vec3(0,0,1)), hash(i + vec3(1,0,1)), f.x), mix(hash(i + vec3(0,1,1)), hash(i + vec3(1,1,1)), f.x), f.y), f.z);
}
void sky() {
	float h = max(EYEDIR.y, 0.0);
	vec3 c = mix(low, mid, smoothstep(0.0, 0.22, h));
	c = mix(c, top, smoothstep(0.15, 0.7, h));
	vec3 band = normalize(vec3(0.55, 0.45, 0.7));
	float milky = exp(-pow(dot(EYEDIR, band) * 4.0, 2.0)) * (0.35 + 0.65 * vn(EYEDIR * 7.0)) * smoothstep(0.05, 0.4, h);
	c += vec3(0.16, 0.13, 0.27) * milky * 0.55;
	if (!AT_CUBEMAP_PASS) {
		vec3 g = EYEDIR * 95.0, id = floor(g);
		float r = hash(id + 3.0);
		vec3 o = vec3(hash(id + 7.0), hash(id + 13.0), hash(id + 19.0)) * 0.6 + 0.2;
		float d = length(fract(g) - o);
		float on = step(0.955 - milky * 0.05, r);
		c += on * smoothstep(0.16, 0.0, d) * (0.6 + 1.8 * hash(id + 23.0)) * smoothstep(0.02, 0.25, h) * vec3(0.85, 0.9, 1.0);
	}
	if (LIGHT0_ENABLED) {
		float m = dot(EYEDIR, LIGHT0_DIRECTION);
		c += vec3(0.75, 0.8, 0.95) * smoothstep(0.99955, 0.9997, m) * (0.8 + 0.4 * vn(EYEDIR * 160.0)) + vec3(0.16, 0.18, 0.3) * pow(max(m, 0.0), 180.0);
	}
	COLOR = c * 0.55;
}
