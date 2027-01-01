shader_type spatial;
// Açılışın bozkır zemini: aynı doku iki ölçek ve iki açıyla karışır, uzakta düz renge döner; tekrar çizgisi görünmez.
uniform sampler2D doku : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D kabartma : hint_normal, filter_linear_mipmap_anisotropic;
uniform vec3 renk = vec3(1.0);
uniform float olcek = 0.15;
uniform float derin = 0.35;
varying vec3 yer;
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
	for (int i = 0; i < 4; i++) { s += a * vn(p); p = mat2(vec2(0.8, 0.6), vec2(-0.6, 0.8)) * p * 2.07 + vec2(11.3, 7.9); a *= 0.5; }
	return s;
}
void vertex() { yer = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	vec2 a = yer.xz * olcek;
	vec2 b = mat2(vec2(0.57, 0.82), vec2(-0.82, 0.57)) * yer.xz * olcek * 0.43 + 3.7;
	float m = smoothstep(0.38, 0.62, fbm(yer.xz * 0.21));
	float far = length(yer - CAMERA_POSITION_WORLD);
	vec3 c = mix(texture(doku, a).rgb, texture(doku, b).rgb, m);
	vec3 uz = textureLod(doku, vec2(0.5), 9.0).rgb;            // uzakta da düz renk değil: ot öbekleri, yarıntılar, çıplak toprak
	float obek = fbm(yer.xz * 1.7) * 0.55 + fbm(yer.xz * 0.55 + 9.0) * 0.45;
	obek = mix(obek, fbm(yer.xz * 0.24 + 4.0), smoothstep(60.0, 190.0, far));
	uz *= mix(0.52, 1.50, smoothstep(0.30, 0.68, obek));
	uz = mix(uz, uz * vec3(1.16, 0.96, 0.80), smoothstep(0.52, 0.72, fbm(yer.xz * 0.11 + 33.0)));
	c = mix(c, uz, smoothstep(12.0, 60.0, far));
	float g = fbm(yer.xz * 0.045 + 20.0);                     // geniş kuru ve otlu alanlar
	float s = fbm(yer.xz * vec2(0.16, 0.42) + 50.0);
	c *= mix(vec3(0.66, 0.74, 0.58), vec3(1.26, 1.14, 1.0), smoothstep(0.28, 0.66, g)) * (0.78 + 0.44 * s);
	ALBEDO = c * renk * COLOR.rgb;
	NORMAL_MAP = mix(texture(kabartma, a).rgb, texture(kabartma, b).rgb, m);
	NORMAL_MAP_DEPTH = derin * (1.0 - smoothstep(10.0, 45.0, far));
	float e = mix(0.5, 2.6, smoothstep(40.0, 160.0, far));     // alçak güneşte belli olan tümsekler
	float o = fbm(yer.xz * 0.34);
	vec3 egim = vec3(o - fbm((yer.xz + vec2(e, 0.0)) * 0.34), 0.0, o - fbm((yer.xz + vec2(0.0, e)) * 0.34)) / e;
	NORMAL = normalize(NORMAL + (VIEW_MATRIX * vec4(egim * 2.6 * smoothstep(8.0, 40.0, far), 0.0)).xyz);
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
}
