shader_type sky;
// Akşam göğü: altın ufuk, mavi tepe, ince bulutlar, güneş (LIGHT0). TIME kullanma: göğün yansıması her karede baştan hesaplanır.
uniform vec3 top : source_color = vec3(0.16, 0.27, 0.50);
uniform vec3 mid : source_color = vec3(0.60, 0.55, 0.60);
uniform vec3 low : source_color = vec3(1.0, 0.70, 0.42);
uniform float hava : hint_range(0.0, 1.0) = 0.45;            // Rayleigh ve Mie saçılmasının payı (0 = yalnız boyalı renkler)
// Havada tek saçılma: mavi ışık çok saçılır; alçak güneşin yolu uzadıkça ufuk sarı ve kızıla döner.
vec3 atmosfer(vec3 dir, vec3 sun) {
	const vec3 BR = vec3(5.8, 13.5, 33.1) * 1e-3;            // 1/km
	const float BM = 4.0e-3;
	float up = max(dir.y, 0.015);
	float yol = 8.0 / (up + 0.15 * pow(max(0.05, 93.885 - degrees(acos(up))), -1.253));
	float gun = max(sun.y, 0.02);
	float gunyol = 8.0 / (gun + 0.15 * pow(max(0.05, 93.885 - degrees(acos(gun))), -1.253));
	float mu = dot(dir, sun);
	float fr = 0.0597 * (1.0 + mu * mu);
	float g = 0.76;
	float fm = 0.1194 * (1.0 - g * g) * (1.0 + mu * mu) / ((2.0 + g * g) * pow(1.0 + g * g - 2.0 * g * mu, 1.5));
	vec3 top_ = vec3(0.0);
	for (int i = 0; i < 6; i++) {
		float t = (float(i) + 0.5) / 6.0;
		float yer = yol * t;                                   // gözden bu noktaya
		float h = 1.0 - t * up;                                 // yükseldikçe güneşin hava yolu kısalır
		vec3 sonme = exp(-(BR + BM * 1.1) * (min(yer, 90.0) + gunyol * h * 0.55));
		top_ += sonme * (BR * fr + BM * 1.6 * fm) * min(yol, 90.0) / 6.0;
	}
	return top_ * 15.0;
}
float hash(vec2 p) {                                              // tam sayılarla: sin() ekran kartında komşu noktalarda farklı çıkıp göğü yırtıyordu
	ivec2 i = ivec2(p);
	uint n = uint(i.x) * 1597334677u ^ uint(i.y) * 3812015801u;
	n = (n ^ (n >> 16u)) * 2246822519u;
	n ^= n >> 13u;
	return float(n & 16777215u) / 16777216.0;
}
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
	if (LIGHT0_ENABLED && hava > 0.0) c = mix(c, atmosfer(normalize(vec3(EYEDIR.x, h, EYEDIR.z)), LIGHT0_DIRECTION), hava);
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
