shader_type spatial;
// Ateşin yatağı: ortaya yakın odun kömürleşir ve çatlaklarından kor görünür, taşlar islenir, küldeki korlar nefes alır.
uniform sampler2D doku : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D kabartma : hint_normal, filter_linear_mipmap_anisotropic;
uniform vec3 renk = vec3(1.0);
uniform float olcek = 3.0;
uniform float tur = 0.0;                       // 0 taş, 1 odun, 2 kor, 3 kül
uniform float sicak = 1.0;                     // 0 sönmüş
uniform vec3 kor_rengi : source_color = vec3(1.0, 0.28, 0.05);
varying vec3 yer;
varying vec3 yon;
float hash(vec3 p) {
	ivec3 i = ivec3(floor(p));
	uint n = uint(i.x) * 1597334677u ^ uint(i.y) * 3812015801u ^ uint(i.z) * 2798796415u;
	n = (n ^ (n >> 16u)) * 2246822519u;
	n ^= n >> 13u;
	return float(n & 16777215u) / 16777216.0;
}
float vn(vec3 x) {
	vec3 i = floor(x), f = fract(x);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(hash(i), hash(i + vec3(1, 0, 0)), f.x), mix(hash(i + vec3(0, 1, 0)), hash(i + vec3(1, 1, 0)), f.x), f.y),
		mix(mix(hash(i + vec3(0, 0, 1)), hash(i + vec3(1, 0, 1)), f.x), mix(hash(i + vec3(0, 1, 1)), hash(i + vec3(1, 1, 1)), f.x), f.y), f.z);
}
vec2 hucre(vec3 x) {                           // en yakın iki noktanın uzaklığı: farkı çatlak çizer
	vec3 b = floor(x);
	float d1 = 9.0, d2 = 9.0;
	for (int i = -1; i <= 1; i++) for (int j = -1; j <= 1; j++) for (int k = -1; k <= 1; k++) {
		vec3 c = b + vec3(float(i), float(j), float(k));
		vec3 q = c + vec3(hash(c + 40.0), hash(c + 90.0), hash(c + 170.0)) - x;
		float d = dot(q, q);
		if (d < d1) { d2 = d1; d1 = d; } else if (d < d2) { d2 = d; }
	}
	return sqrt(vec2(d1, d2));
}
void vertex() { yer = VERTEX; yon = NORMAL; }
void fragment() {
	float r = length(yer.xz);
	vec3 c = texture(doku, UV * olcek).rgb * renk;
	vec2 h = hucre(yer * (tur > 1.5 ? 24.0 : 34.0) + vn(yer * 20.0) * 0.7);
	float catlak = 1.0 - smoothstep(0.03, 0.20, h.y - h.x);
	float nefes = 0.55 + 0.45 * sin(TIME * 0.9 + vn(yer * 9.0) * 9.0);
	float is_ = vn(yer * 13.0) * 0.6 + vn(yer * 37.0) * 0.4;
	vec3 isik = vec3(0.0);
	float puruz = 0.95;
	if (tur < 0.5) {
		float s = smoothstep(0.66, 0.44, r + (is_ - 0.5) * 0.16);
		c = mix(c, vec3(0.018, 0.015, 0.013), s * 0.86);
		c *= 0.75 + 0.5 * is_;
	} else if (tur < 1.5) {
		float s = smoothstep(0.33, 0.19, r + (is_ - 0.5) * 0.14);
		vec3 komur = mix(vec3(0.014, 0.012, 0.012), vec3(0.20, 0.19, 0.18), smoothstep(0.55, 0.85, is_) * 0.55);
		c = mix(c * (0.6 + 0.7 * is_), komur, s);
		c *= mix(1.0, 0.25, catlak * s);
		float alt = smoothstep(0.35, -0.75, yon.y) * 0.8 + 0.2;
		isik = kor_rengi * mix(catlak * 1.0, 1.0, 0.16 * alt) * s * smoothstep(0.30, 0.08, r) * nefes * 7.0 * alt;
	} else if (tur < 2.5) {
		float kul = smoothstep(0.42, 0.72, is_ + 0.30 * max(yon.y, 0.0) - 0.1);
		c = mix(vec3(0.020, 0.016, 0.015), vec3(0.30, 0.28, 0.27), kul);
		float s = (1.0 - kul * 0.85) * smoothstep(0.36, 0.10, r + (is_ - 0.5) * 0.12);
		isik = mix(kor_rengi, vec3(1.0, 0.55, 0.18), catlak * nefes) * (0.18 + 1.5 * catlak) * s * nefes * 3.4;
	} else {
		c = mix(vec3(0.07, 0.062, 0.058), vec3(0.34, 0.32, 0.30), is_) * (0.7 + 0.5 * vn(yer * 90.0));
		c = mix(c, vec3(0.03), smoothstep(0.50, 0.64, r + (is_ - 0.5) * 0.2) * 0.6);
	}
	ALBEDO = c;
	EMISSION = isik * sicak;
	ROUGHNESS = puruz;
	SPECULAR = 0.2;
	NORMAL_MAP = texture(kabartma, UV * olcek).rgb;
	NORMAL_MAP_DEPTH = 1.3;
}
