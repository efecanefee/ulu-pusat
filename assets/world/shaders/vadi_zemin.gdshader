shader_type spatial;
// Irmak vadisinin zemini: çimen, çiğnenmiş toprak, kaya ve ıslak çakıl; hangisinin nerede olduğu aşınma haritasından gelir (hun/vadi.py).
uniform sampler2D karisim : filter_linear, repeat_disable;      // R kaya, G toprak, B ıslak çakıl, A ot
uniform sampler2D egim : filter_linear_mipmap, repeat_disable;  // ince arazinin yönü
uniform sampler2D cim : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D cim_n : hint_normal, filter_linear_mipmap_anisotropic;
uniform sampler2D toprak : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D toprak_n : hint_normal, filter_linear_mipmap_anisotropic;
uniform sampler2D kaya : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D kaya_n : hint_normal, filter_linear_mipmap_anisotropic;
uniform sampler2D cakil : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D cakil_n : hint_normal, filter_linear_mipmap_anisotropic;
uniform vec3 cim_renk = vec3(1.0);
uniform vec3 toprak_renk = vec3(1.0);
uniform vec3 kaya_renk = vec3(1.0);
uniform vec3 cakil_renk = vec3(1.0);
uniform float boy = 640.0;
uniform float su = -2.0;
varying vec3 yer;
float hash(vec2 p) {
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
	for (int i = 0; i < 4; i++) { s += a * vn(p); p = mat2(vec2(0.8, 0.6), vec2(-0.6, 0.8)) * p * 2.07 + vec2(11.3, 7.9); a *= 0.5; }
	return s;
}
const mat2 TUR = mat2(vec2(0.57, 0.82), vec2(-0.82, 0.57));
void vertex() { yer = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	vec2 m = yer.xz / boy + 0.5;
	vec4 k = texture(karisim, m);
	vec3 e = texture(egim, m).rgb * 2.0 - vec3(1.0, 1.0, 1.0);
	vec3 up = normalize(vec3(e.x, max((e.z + 1.0) * 0.5, 0.05), e.y));
	float far = length(yer - CAMERA_POSITION_WORLD);
	float yakin = 1.0 - smoothstep(14.0, 55.0, far);
	float q = smoothstep(0.38, 0.62, fbm(yer.xz * 0.21));
	vec2 a = yer.xz * 0.42, b = TUR * yer.xz * 0.18 + 3.7;
	vec3 c = mix(texture(cim, a).rgb, texture(cim, b).rgb, q);
	vec3 n = mix(texture(cim_n, a).rgb, texture(cim_n, b).rgb, q);
	float obek = fbm(yer.xz * 1.3) * 0.5 + fbm(yer.xz * 0.35 + 9.0) * 0.5;
	vec3 uz = textureLod(cim, vec2(0.5), 9.0).rgb * mix(0.60, 1.45, smoothstep(0.30, 0.68, obek));
	c = mix(c, uz, 1.0 - yakin);
	float g = fbm(yer.xz * 0.035 + 20.0);                       // geniş kuru ve sulak alanlar
	c *= mix(vec3(0.62, 0.84, 0.50), vec3(1.22, 1.08, 0.86), smoothstep(0.30, 0.64, g)) * cim_renk;
	float derin = 0.8;
	float ince = fbm(yer.xz * 2.3);
	float t = smoothstep(0.30, 0.62, k.g + (ince - 0.5) * 0.7);
	vec2 u = yer.xz * 0.30;
	vec3 tc = mix(texture(toprak, u).rgb, texture(toprak, TUR * u * 0.53).rgb, q) * toprak_renk * (0.72 + 0.56 * fbm(yer.xz * 0.9 + 4.0));
	c = mix(c, tc, t);
	n = mix(n, texture(toprak_n, u).rgb, t);
	float w = smoothstep(0.25, 0.60, k.b + (ince - 0.5) * 0.6);
	vec3 cc = mix(texture(cakil, yer.xz * 0.45).rgb, texture(cakil, TUR * yer.xz * 0.21).rgb, q) * cakil_renk;
	c = mix(c, cc, w);
	n = mix(n, texture(cakil_n, yer.xz * 0.45).rgb, w);
	float r = smoothstep(0.32, 0.58, k.r + (ince - 0.5) * 0.55);
	if (r > 0.01) {
		vec3 p = pow(abs(up), vec3(4.0));
		p /= p.x + p.y + p.z;
		vec3 kc = texture(kaya, yer.zy * 0.11).rgb * p.x + texture(kaya, yer.xz * 0.11).rgb * p.y + texture(kaya, yer.xy * 0.11).rgb * p.z;
		float kat = 0.78 + 0.34 * vn(vec2(yer.y * 1.7 + 1.6 * fbm(yer.xz * 0.08), 3.0));
		c = mix(c, kc * kaya_renk * kat, r);
		n = mix(n, texture(kaya_n, yer.xz * 0.11).rgb, r);
	}
	float nem = 1.0 - smoothstep(su + 0.04, su + 0.55 + 0.35 * ince, yer.y);       // suya yakın yer koyu ve parlak
	ALBEDO = c * mix(1.0, 0.45, nem);
	ROUGHNESS = mix(mix(0.97, 0.88, t), 0.28, nem * 0.85);
	SPECULAR = mix(0.12, 0.5, nem);
	NORMAL = normalize((VIEW_MATRIX * vec4(up, 0.0)).xyz);
	TANGENT = normalize((VIEW_MATRIX * vec4(1.0, 0.0, 0.0, 0.0)).xyz);
	BINORMAL = normalize(cross(NORMAL, TANGENT));
	TANGENT = normalize(cross(BINORMAL, NORMAL));
	NORMAL_MAP = n;
	NORMAL_MAP_DEPTH = derin * (0.25 + 0.75 * yakin);
	float y = fbm(yer.xz * 0.34);                                // uzakta da belli olan tümsekler
	vec3 kabar = vec3(y - fbm((yer.xz + vec2(1.4, 0.0)) * 0.34), 0.0, y - fbm((yer.xz + vec2(0.0, 1.4)) * 0.34)) / 1.4;
	NORMAL = normalize(NORMAL + (VIEW_MATRIX * vec4(kabar * 1.8 * smoothstep(10.0, 50.0, far) * (1.0 - t), 0.0)).xyz);
}
