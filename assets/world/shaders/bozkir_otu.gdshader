shader_type spatial;
// Bezier ot: her yaprak dipten uca ikinci derece bir eğridir; rüzgâr eğrinin ucunu yatırır, dalga bozkırda ilerler.
// Köşede: UV.x = yaprağın sağı/solu (0..1), UV.y = boydaki yeri (0 dip, 1 uç), CUSTOM yerine COLOR = (yön, boy, bükülme, ton).
render_mode cull_disabled;
uniform float ruzgar = 1.0;
uniform float uzak = 34.0;                    // buradan sonra yere iner, yerini kart otlar alır
varying float boy;
varying float ton;
varying vec3 on;
void vertex() {
	vec3 kok = (MODEL_MATRIX * vec4(VERTEX.x, 0.0, VERTEX.z, 1.0)).xyz;
	float t = UV.y;
	float yon = COLOR.r * 6.2831853;
	float d = distance(kok.xz, CAMERA_POSITION_WORLD.xz);
	float uzun = mix(0.16, 0.58, COLOR.g) * smoothstep(uzak, uzak * 0.72, d);
	float dalga = sin(TIME * 1.5 - kok.x * 0.35 - kok.z * 0.22) * 0.5 + 0.5;
	dalga = dalga * dalga * 0.75 + 0.25 * (sin(TIME * 4.1 + kok.x * 2.3 + COLOR.r * 9.0) * 0.5 + 0.5);
	vec2 kendi = vec2(cos(yon), sin(yon));
	vec2 yat = kendi * mix(0.20, 0.85, COLOR.b) + vec2(0.86, 0.50) * ruzgar * (0.15 + 0.55 * dalga);
	vec3 p1 = vec3(kendi.x * 0.06, 0.62, kendi.y * 0.06) * uzun;
	vec3 p2 = vec3(yat.x * 0.75, 1.0 - 0.34 * dot(yat, yat), yat.y * 0.75) * uzun;
	vec3 e = 2.0 * (1.0 - t) * t * p1 + t * t * p2;
	vec3 teget = normalize(2.0 * (1.0 - t) * p1 + 2.0 * t * (p2 - p1) + vec3(0.0, 1e-4, 0.0));
	vec3 yan = vec3(-kendi.y, 0.0, kendi.x);
	vec3 w = kok + e + yan * (UV.x - 0.5) * 0.0085 * (1.0 - t * t * 0.95) * (1.0 + d * 0.06);
	VERTEX = (inverse(MODEL_MATRIX) * vec4(w, 1.0)).xyz;
	vec3 n = normalize(vec3(0.0, 1.0, 0.0) + kendi.x * vec3(0.35, 0.0, 0.0) + kendi.y * vec3(0.0, 0.0, 0.35));
	on = n;
	NORMAL = normalize((inverse(MODEL_MATRIX) * vec4(n, 0.0)).xyz);
	boy = t;
	ton = COLOR.a;
}
void fragment() {
	vec3 dip = vec3(0.20, 0.145, 0.062);
	vec3 uc = mix(vec3(0.55, 0.43, 0.23), vec3(0.38, 0.35, 0.17), ton);
	ALBEDO = mix(dip, uc, smoothstep(0.0, 0.85, boy));
	ROUGHNESS = 0.8;
	SPECULAR = 0.2;
	BACKLIGHT = ALBEDO * 0.7;
	NORMAL = normalize((VIEW_MATRIX * vec4(on, 0.0)).xyz);       // iki yüz de aynı ışığı alır
}
