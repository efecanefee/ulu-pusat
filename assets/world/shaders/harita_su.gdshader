shader_type spatial;
// Haritanın ırmak ve gölleri: küçük dalga, bakış açısına göre göğün rengi, kıyıda açık ton.
render_mode specular_schlick_ggx, depth_draw_always;
uniform sampler2D yukseklik : filter_linear, repeat_disable;
uniform vec3 derin : source_color = vec3(0.05, 0.16, 0.20);
uniform vec3 gok : source_color = vec3(0.5, 0.62, 0.72);
uniform float saat = 0.0;
varying vec3 yer;
float rast(vec2 p) {
	ivec2 i = ivec2(p);
	uint n = uint(i.x) * 1597334677u ^ uint(i.y) * 3812015801u;
	n = (n ^ (n >> 16u)) * 2246822519u;
	n ^= n >> 13u;
	return float(n & 16777215u) / 16777216.0;
}
float gur(vec2 p) {
	vec2 i = floor(p), f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(rast(i), rast(i + vec2(1, 0)), f.x), mix(rast(i + vec2(0, 1)), rast(i + vec2(1, 1)), f.x), f.y);
}
float dalga(vec2 p) { return gur(p * 1.6 + vec2(0.0, saat * 0.8)) * 0.6 + gur(p * 3.9 - vec2(saat * 0.5, 0.0)) * 0.4; }
// Suyun derinliği: kıyı çizgisi arazi ağının dişlerini değil bu yumuşak değeri izler.
float derinlik(vec2 p) {
	vec2 u = ((p / vec2(260.0, 180.0) + 0.5) * vec2(520.0, 360.0) + 0.5) / vec2(521.0, 361.0);
	vec2 e = vec2(0.9) / vec2(521.0, 361.0);
	float h = texture(yukseklik, u).r * 2.0;
	h += texture(yukseklik, u + e * vec2(1, 0)).r + texture(yukseklik, u - e * vec2(1, 0)).r;
	h += texture(yukseklik, u + e * vec2(0, 1)).r + texture(yukseklik, u - e * vec2(0, 1)).r;
	return -0.55 - h / 6.0;
}
void vertex() { yer = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	float h = dalga(yer.xz);
	vec3 n = normalize(vec3((dalga(yer.xz + vec2(0.12, 0.0)) - h) * -0.9, 1.0, (dalga(yer.xz + vec2(0.0, 0.12)) - h) * -0.9));
	NORMAL = normalize((VIEW_MATRIX * vec4(n, 0.0)).xyz);
	float f = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
	ALBEDO = mix(derin, gok * 0.6, f * 0.8);
	float d = derinlik(yer.xz) + (gur(yer.xz * 3.0) - 0.5) * 0.07;
	float kopuk = smoothstep(0.17, 0.11, d) * smoothstep(0.03, 0.08, d) * (0.35 + 0.65 * gur(yer.xz * 6.0 + saat));
	ALBEDO = mix(mix(ALBEDO, vec3(0.16, 0.24, 0.22), smoothstep(0.55, 0.10, d) * 0.6), vec3(0.62, 0.66, 0.66), kopuk * 0.55);
	ALPHA = smoothstep(0.04, 0.20, d) * mix(0.86, 1.0, smoothstep(0.1, 0.6, d));
	ROUGHNESS = 0.24;
	SPECULAR = 0.45;
}
