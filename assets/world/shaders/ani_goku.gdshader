shader_type sky;
// Hatıranın göğü: bozkırda gün batımı, uzun bulutlar ve uzakta karlı dağlar. TIME kullanma: göğün yansıması her karede baştan hesaplanır.
uniform vec3 top : source_color = vec3(0.20, 0.38, 0.64);
uniform vec3 mid : source_color = vec3(0.90, 0.64, 0.46);
uniform vec3 low : source_color = vec3(1.0, 0.70, 0.36);
uniform vec3 bulut_koyu = vec3(0.42, 0.33, 0.38);
uniform vec3 bulut_isik = vec3(1.75, 0.98, 0.46);
uniform vec3 hale = vec3(1.0, 0.58, 0.22);
uniform vec3 kurs = vec3(5.0, 3.6, 2.0);      // güneş ya da ay
uniform vec3 dag = vec3(1.0);
uniform float dag_boy = 1.0;                  // 0 = ufukta dağ yok
float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float vn(vec2 x) {
	vec2 i = floor(x), f = fract(x);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}
float fbm(vec2 p) {
	float a = 0.5, s = 0.0;
	for (int i = 0; i < 5; i++) { s += a * vn(p); p = mat2(vec2(0.8, 0.6), vec2(-0.6, 0.8)) * p * 2.03 + vec2(17.3, 9.1); a *= 0.5; }
	return s;
}
// Sırt çizgisi: a = yön, sivri tepeler
float ridge(float a, float seed) {
	float s = 0.0, w = 0.55, f = 1.0;
	for (int i = 0; i < 5; i++) { s += w * (1.0 - abs(2.0 * vn(vec2(a * f + seed, seed * 1.7 + float(i) * 3.1)) - 1.0)); f *= 2.1; w *= 0.46; }
	return s;
}
void sky() {
	float h = max(EYEDIR.y, 0.0);
	float m = LIGHT0_ENABLED ? max(dot(EYEDIR, LIGHT0_DIRECTION), 0.0) : 0.0;
	vec3 c = mix(low, mid, smoothstep(0.02, 0.20, h));
	c = mix(c, top, smoothstep(0.12, 0.55, h));
	c = mix(c * vec3(0.82, 0.86, 1.0), c, 0.35 + 0.65 * m);
	vec2 q = EYEDIR.xz / (h + 0.13) * vec2(0.95, 2.1);
	q += 0.9 * vec2(fbm(q * 0.7 + 5.0), fbm(q * 0.7 + 31.0));
	float d = fbm(q + 3.0);
	float cl = smoothstep(0.42, 0.60, d) * smoothstep(0.05, 0.22, h);
	vec3 lit = mix(bulut_koyu, bulut_isik, clamp(pow(m, 3.0) * 0.55 + 2.6 * (0.60 - d) + 0.10, 0.0, 1.0));
	c = mix(c, lit, cl * 0.85);
	c += hale * (pow(m, 10.0) * 0.30 + pow(m, 260.0) * 0.8);
	if (!AT_CUBEMAP_PASS) c += kurs * smoothstep(0.99962, 0.9998, m);
	float a = atan(EYEDIR.x, -EYEDIR.z);
	float swell = exp(-pow((a - 0.04) / 0.42, 2.0));                    // en yüksek tepe ortada
	float far = 0.030 + ridge(a * 5.0, 4.0) * (0.055 + 0.085 * swell);
	float near = 0.012 + ridge(a * 3.2, 11.0) * 0.045;
	far = mix(-1.0, far, dag_boy);
	near = mix(-1.0, near, dag_boy);
	float y = EYEDIR.y;
	float k = smoothstep(far + 0.0015, far - 0.0015, y);
	float side = ridge(a * 5.0 + 0.03, 4.0) - ridge(a * 5.0 - 0.03, 4.0);      // güneşe bakan yamaç
	float cut = fbm(vec2(a * 46.0 + y * 60.0, y * 70.0));
	float face = clamp(0.5 - side * 2.2 + (cut - 0.5) * 1.6, 0.0, 1.0);
	vec3 rock = mix(vec3(0.26, 0.25, 0.36), vec3(0.60, 0.41, 0.36), face);
	vec3 snow = mix(vec3(0.50, 0.50, 0.66), vec3(1.10, 0.82, 0.62), face);
	float white = smoothstep(-0.012, 0.012, y - 0.088 + (cut - 0.5) * 0.075);
	vec3 hill = mix(rock, snow, white);
	vec3 haze = mix(vec3(0.72, 0.52, 0.44), vec3(1.10, 0.66, 0.34), pow(m, 5.0));
	hill *= dag;
	haze *= dag;
	c = mix(c, mix(hill, haze, 0.14 + 0.45 * smoothstep(0.07, 0.0, y)), k);
	vec3 front = mix(vec3(0.34, 0.26, 0.28) * dag, haze, 0.35 + 0.4 * smoothstep(0.03, 0.0, y));
	c = mix(c, front, smoothstep(near + 0.001, near - 0.001, y));
	COLOR = c;
}
