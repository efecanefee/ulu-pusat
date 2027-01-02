shader_type spatial;
// Irmak: dibi kıyıda görünen, akıntı çizgili su. Işıltı güneşin yansımasından, köpük kıyıdan gelir.
render_mode specular_schlick_ggx, cull_disabled, depth_draw_always;
uniform vec3 derin_renk = vec3(0.014, 0.040, 0.044);
uniform vec3 sig_renk = vec3(0.10, 0.12, 0.085);
uniform sampler2D derinlik : hint_depth_texture, filter_nearest;
uniform sampler2D ekran : hint_screen_texture, filter_linear_mipmap;
varying vec3 yer;
float hash(vec2 p) {
	ivec2 i = ivec2(p);
	uint n = uint(i.x) * 1597334677u ^ uint(i.y) * 3812015801u;
	n = (n ^ (n >> 16u)) * 2246822519u;
	n ^= n >> 13u;
	return float(n & 16777215u) / 16777216.0;
}
float vn(vec2 p) {
	vec2 i = floor(p), f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}
float dalga(vec2 p) {                                           // UV.y akıntı boyunca
	float s = vn(p * vec2(1.1, 0.55) + vec2(0.0, -TIME * 0.9)) * 0.9;
	s += vn(p * vec2(2.6, 1.5) + vec2(TIME * 0.15, -TIME * 1.7)) * 0.42;
	s += vn(p * vec2(6.1, 4.2) + vec2(-TIME * 0.3, -TIME * 2.3)) * 0.17;
	return s + vn(p * vec2(13.0, 10.0) + vec2(TIME * 0.5, -TIME * 2.9)) * 0.06;
}
void vertex() { yer = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	float uzak = length(VERTEX);
	float e = mix(0.05, 0.45, smoothstep(10.0, 120.0, uzak));
	float h = dalga(UV);
	vec2 g = vec2(dalga(UV + vec2(e, 0.0)) - h, dalga(UV + vec2(0.0, e)) - h) / e;
	float guc = 0.12;
	vec3 bak = normalize(CAMERA_POSITION_WORLD - yer);
	vec2 yat = bak.xz * (1.0 - bak.y) * mix(0.10, 0.26, smoothstep(8.0, 70.0, uzak));      // yatık bakışta dalgaların bize dönük yüzü görünür: ufkun akını değil göğün koyusunu yansıtır
	vec3 n = normalize(vec3(-g.x * guc + yat.x, 1.0, -g.y * guc + yat.y));
	NORMAL = normalize((VIEW_MATRIX * vec4(n, 0.0)).xyz);
	float z = texture(derinlik, SCREEN_UV).r;
	vec4 v = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, z, 1.0);
	float su = max(0.0, -v.z / v.w + VERTEX.z);
	float dik = su * abs(dot(normalize(VERTEX), (VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz)) + su * 0.12;
	vec2 kir = n.xz * 0.05 * clamp(dik, 0.0, 1.0);
	vec3 dip = textureLod(ekran, SCREEN_UV + kir, 0.0).rgb;
	float ort = 1.0 - exp(-dik * 2.1);
	float kopuk = (1.0 - smoothstep(0.0, 0.16, dik)) * smoothstep(0.55, 1.05, vn(UV * vec2(5.0, 3.0) - vec2(0.0, TIME * 1.2)) + 0.4 * vn(UV * 17.0));
	ALBEDO = mix(mix(sig_renk, derin_renk, ort), vec3(0.55), kopuk * 0.6) * ort;
	EMISSION = dip * (1.0 - ort) * 0.9;
	ROUGHNESS = mix(0.06, 0.14, smoothstep(20.0, 200.0, uzak)) + kopuk * 0.4;
	SPECULAR = 0.42;
	METALLIC = 0.0;
}
