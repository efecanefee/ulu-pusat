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
uniform float dogal = 0.0;                     // 1 = yumuşak sırtlar, yamaçlarda dikey çizgi yok
uniform vec3 pus = vec3(0.0);                 // dag eteklerinin karıştığı ufuk sisi (zemin sisiyle aynı renk)
uniform float pus_guc = 1.0;                  // dağ eteğindeki pusun gücü
uniform vec2 firtina_kenar = vec2(0.50, 1.02);  // kara bulutun başladığı ve tam karardığı yer
uniform float firtina = 0.0;                  // kara bulutun gücü
uniform vec3 firtina_yon = vec3(0.57, 0.0, -0.82);
uniform vec3 firtina_renk = vec3(0.05, 0.042, 0.05);
float hash(vec2 p) {                                              // tam sayılarla: sin() ekran kartında komşu noktalarda farklı çıkıp göğü yırtıyordu
	ivec2 i = ivec2(p);
	uint n = uint(i.x) * 1597334677u ^ uint(i.y) * 3812015801u;
	n = (n ^ (n >> 16u)) * 2246822519u;
	n ^= n >> 13u;
	return float(n & 16777215u) / 16777216.0;
}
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
	d += (fbm(q * 3.6 + 8.0) - 0.5) * 0.17 + (fbm(q * 10.0 + 2.0) - 0.5) * 0.06;      // bulutun kenarı tel tel dağılır
	float cl = smoothstep(0.42, 0.60, d) * smoothstep(0.05, 0.22, h);
	vec3 lit = mix(bulut_koyu, bulut_isik, clamp(pow(m, 3.0) * 0.55 + 2.6 * (0.60 - d) + 0.10, 0.0, 1.0));
	c = mix(c, lit, cl * 0.85);
	float kara = 0.0;
	if (firtina > 0.0) {                                                // ufkun bir yanından sokulan kara bulut; kenarı dağınık
		vec2 w = vec2(fbm(q * 0.55 + 60.0), fbm(EYEDIR.xy * 5.0 + 9.0));
		float side = dot(normalize(vec3(EYEDIR.x, 0.0, EYEDIR.z) + vec3(0.0, 0.0, 0.0001)), normalize(firtina_yon));
		float s = smoothstep(firtina_kenar.x, firtina_kenar.y, side + (w.x - 0.5) * 0.55 + (w.y - 0.5) * 0.30 + 0.12 * (1.0 - smoothstep(0.06, 0.26, h)));
		float kat = fbm(q * 1.5 + vec2(fbm(q * 2.6 + 12.0), d) * 1.4 + 40.0);      // üst üste yığılan kabarık bulut
		vec3 dark = firtina_renk * (0.25 + 3.4 * smoothstep(0.36, 0.70, kat)) + bulut_isik * (0.012 + 0.10 * (1.0 - s)) * pow(m, 2.0) * smoothstep(0.30, 0.65, kat);
		kara = firtina * s;
		c = mix(c, dark, kara * (0.80 + 0.20 * smoothstep(0.02, 0.16, h)));
	}
	c += hale * (pow(m, 10.0) * 0.30 + pow(m, 260.0) * 0.8);
	float a = atan(EYEDIR.x, -EYEDIR.z);
	float swell = exp(-pow((a - 0.04) / 0.42, 2.0));                    // en yüksek tepe ortada
	float far = 0.030 + ridge(a * 5.0, 4.0) * (0.055 + 0.085 * swell);
	float near = 0.012 + ridge(a * 3.2, 11.0) * 0.045;
	if (dogal > 0.0) {                                                  // daha az kırık sırt
		float r1 = 0.0, r2 = 0.0;
		for (int i = -2; i <= 2; i++) { r1 += ridge((a + float(i) * 0.007) * 5.0, 4.0); r2 += ridge((a + float(i) * 0.010) * 3.2, 11.0); }
		float fine = (fbm(vec2(a * 42.0, 3.0)) - 0.5) * 0.010;
		far = mix(far, 0.030 + r1 * 0.2 * (0.055 + 0.085 * swell) + fine, dogal);
		near = mix(near, 0.012 + r2 * 0.2 * 0.045 + fine * 0.5, dogal);
	}
	float ek = 1.0 - 0.80 * smoothstep(2.60, 3.14, abs(a));             // güneyde sırtlar alçalır: yönün başa sardığı yerde kopma görünmez
	far *= ek;
	near *= ek;
	far = mix(-1.0, far, dag_boy);
	near = mix(-1.0, near, dag_boy);
	float y = EYEDIR.y;
	float soft = 0.0015 + 0.0012 * dogal;
	float k = smoothstep(far + soft, far - soft, y);
	if (!AT_CUBEMAP_PASS) c += kurs * smoothstep(0.99962, 0.9998, m) * (1.0 - k) * smoothstep(near - soft, near + soft, y);      // güneş dağın arkasında
	float side = ridge(a * 5.0 + 0.03, 4.0) - ridge(a * 5.0 - 0.03, 4.0);      // güneşe bakan yamaç
	float cut = fbm(vec2(a * 46.0 + y * 60.0, y * 70.0));
	float face = clamp(0.5 - side * 2.2 + (cut - 0.5) * 1.6, 0.0, 1.0);
	if (dogal > 0.0) {                                                  // yamaçlar eğik sırtlarla aydınlanır
		vec2 v = vec2(a, y * 1.25) * 30.0;
		v += 1.1 * vec2(fbm(v * 0.5 + 7.0), fbm(v * 0.5 + 23.0));
		float lean = fbm(v + vec2(0.16, 0.10)) - fbm(v - vec2(0.16, 0.10));
		face = mix(face, clamp(0.46 + lean * 2.6 + (fbm(v * 2.3) - 0.5) * 0.35, 0.0, 1.0), dogal);
	}
	vec3 rock = mix(vec3(0.26, 0.25, 0.36), vec3(0.60, 0.41, 0.36), face);
	vec3 snow = mix(vec3(0.50, 0.50, 0.66), vec3(1.10, 0.82, 0.62), face);
	float white = smoothstep(-0.012, 0.012, y - 0.088 + (cut - 0.5) * 0.075);
	vec3 hill = mix(rock, snow, white);
	vec3 haze = mix(vec3(0.72, 0.52, 0.44), vec3(1.10, 0.66, 0.34), pow(m, 5.0));
	hill *= dag * (1.0 - 0.72 * kara);                                   // kara bulutun altındaki dağlar gölgede
	haze *= dag * (1.0 - 0.72 * kara);
	c = mix(c, mix(hill, haze, 0.14 + 0.45 * smoothstep(0.07, 0.0, y)), k);
	vec3 front = mix(vec3(0.34, 0.26, 0.28) * dag, haze, 0.35 + 0.4 * smoothstep(0.03, 0.0, y));
	c = mix(c, front, smoothstep(near + soft, near - soft, y));
	c = mix(c, pus * (1.0 - 0.72 * kara) * (0.75 + 0.45 * pow(m, 3.0)), dogal * pus_guc * (0.90 * smoothstep(0.075, -0.004, y) + 0.10 * smoothstep(0.16, 0.05, y)));           // dağ eteğinde pus
	COLOR = c;
}
