shader_type spatial;
// Kanal suyu. Orta ve Yüksek kalitede gerçek düzlem yansıması (water_mirror.gd), Düşükte hazır yansıma küpü.
render_mode specular_schlick_ggx;
uniform vec3 deep : source_color = vec3(0.012, 0.035, 0.045);
uniform float ripple = 0.055;
uniform sampler2D ayna : filter_linear, repeat_disable;
uniform bool ayna_var = false;
varying vec3 wpos;

float hash(vec2 p) {                                              // tam sayılarla: sin() ekran kartında komşu noktalarda farklı çıkıp göğü yırtıyordu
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
float waves(vec2 p) {
	return vn(p * 1.7 + vec2(0.0, TIME * 0.35)) * 0.6 + vn(p * 4.3 + vec2(TIME * 0.22, TIME * 0.6)) * 0.3 + vn(p * 9.0 - vec2(TIME * 0.4, 0.0)) * 0.1;
}
void vertex() { wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	vec2 p = wpos.xz;
	const float e = 0.06;
	float h = waves(p);
	vec3 n = normalize(vec3(-(waves(p + vec2(e, 0.0)) - h) / e * ripple, 1.0, -(waves(p + vec2(0.0, e)) - h) / e * ripple));
	NORMAL = normalize((VIEW_MATRIX * vec4(n, 0.0)).xyz);
	ALBEDO = deep;
	ROUGHNESS = 0.04;
	SPECULAR = 0.75;
	if (ayna_var) {
		vec2 k = n.xz * 0.35 / max(1.0, -VERTEX.z * 0.35);       // dalga yansımayı kaydırır, uzakta daha az
		vec2 uv = vec2(SCREEN_UV.x + k.x, 1.0 - SCREEN_UV.y + k.y);
		vec3 r = texture(ayna, clamp(uv, vec2(0.002), vec2(0.998))).rgb;
		float f = 0.10 + 0.90 * pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
		EMISSION = min(r, vec3(6.0)) * f;
		RADIANCE = vec4(0.0, 0.0, 0.0, 1.0);                     // aynı yansıma iki kez eklenmesin
	}
}
