shader_type spatial;
// Gidilen yol: toprak patika. Üstünde harita mürekkebi: geçilen kısım altın dikiş, önündeki kısım noktalar; kamera yaklaşınca solar.
// UV.x = yol boyunca uzaklık, UV.y = enine.
render_mode blend_mix, depth_draw_never, cull_disabled, shadows_disabled, diffuse_burley;
uniform float varilan = 0.0;
uniform float gun = 1.0;                       // gündüz 1, gece koyulaşır
varying vec3 yer;
float rast(vec2 p) {
	ivec2 i = ivec2(floor(p));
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
void vertex() { yer = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	float d = UV.x;
	float y = abs(UV.y - 0.5) * 2.0;
	float g = gur(yer.xz * 2.6) * 0.6 + gur(yer.xz * 9.0) * 0.4;
	float toprak = smoothstep(0.98, 0.30, y + (g - 0.5) * 0.95) * 0.80;
	float teker = smoothstep(0.16, 0.05, abs(y - 0.34));                 // iki sıra iz
	vec3 c = mix(vec3(0.36, 0.25, 0.155), vec3(0.20, 0.135, 0.085), g * 0.6 + teker * 0.4);
	float uzak = smoothstep(10.0, 34.0, length(yer - CAMERA_POSITION_WORLD));
	float gecti = 1.0 - smoothstep(varilan - 0.3, varilan + 0.1, d);
	float dikis = smoothstep(0.52, 0.40, y) * smoothstep(0.08, 0.16, abs(fract(d / 1.1) - 0.5));
	vec2 n = vec2((fract(d / 1.1) - 0.5) * 1.1, (UV.y - 0.5) * 0.9);
	float nokta = smoothstep(0.20, 0.14, length(n));
	float murekkep = mix(nokta * 0.9, dikis, gecti) * uzak;
	ALBEDO = mix(c, vec3(0.0), murekkep);
	EMISSION = mix(vec3(0.72, 0.64, 0.46), vec3(0.95, 0.50, 0.13), gecti) * murekkep * mix(0.35, 1.0, gun);
	ALPHA = max(toprak, murekkep);
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
}
