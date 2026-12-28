shader_type spatial;
// Göz küresi: UV ortası göz bebeği. Kornea bombesi, ıslak parlama ve göz kapağının gölgesi (COLOR.r, pişmiş) burada birleşir.
uniform vec3 iris_ic : source_color = vec3(0.26, 0.145, 0.075);
uniform vec3 iris_dis : source_color = vec3(0.095, 0.05, 0.03);
uniform vec3 ak : source_color = vec3(0.47, 0.42, 0.395);
const float ACI = 1.75;         // UV kenarının göz merkezine göre açısı (radyan)
uniform float iris_boy = 0.46;
varying float kapak;
varying vec2 bak;

float h(float n) { return fract(sin(n * 12.9898) * 43758.5453); }
float g(vec2 p) {
	vec2 i = floor(p), f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h(i.x + i.y * 57.0), h(i.x + 1.0 + i.y * 57.0), f.x), mix(h(i.x + i.y * 57.0 + 57.0), h(i.x + i.y * 57.0 + 58.0), f.x), f.y);
}
void vertex() {
	kapak = COLOR.r;
	// Küçük bakış sıçramaları: göz hiçbir zaman cam gibi sabit durmaz.
	float t = TIME * 0.7 + float(INSTANCE_ID) * 3.1;
	float k = floor(t), s = smoothstep(0.0, 0.06, fract(t));
	bak = mix(vec2(h(k), h(k + 9.0)), vec2(h(k + 1.0), h(k + 10.0)), s) * vec2(0.10, 0.05) - vec2(0.05, 0.025);
}
void fragment() {
	vec2 d = (UV - 0.5) * 2.0 * ACI - bak;
	float r = length(d), a = atan(d.y, d.x);
	float ri = r / iris_boy;
	float lif = g(vec2(a * 22.0, ri * 2.0)) * 0.6 + g(vec2(a * 55.0, ri * 4.0)) * 0.4;
	vec3 iris = mix(iris_ic, iris_dis, smoothstep(0.42, 1.0, ri)) * (0.55 + 0.9 * lif);
	iris *= 1.0 + 0.9 * smoothstep(-0.2, 0.9, d.y / iris_boy) * smoothstep(1.0, 0.5, ri);     // korneanın altta topladığı ışık
	iris *= smoothstep(0.34, 0.41, ri) * (1.0 - 0.75 * smoothstep(0.80, 1.0, ri));
	float damar = smoothstep(0.62, 0.9, g(vec2(a * 9.0 + g(d * 14.0) * 1.6, r * 5.0))) * smoothstep(0.55, 1.1, r);
	vec3 beyaz = mix(ak, ak * vec3(0.95, 0.66, 0.58), clamp(damar * 0.45 + smoothstep(0.75, 1.25, r) * 0.55, 0.0, 1.0));
	float k = smoothstep(0.93, 1.06, ri);
	float golge = mix(0.10, 1.0, smoothstep(0.02, 0.62, kapak));
	ALBEDO = mix(iris, beyaz, k) * golge * mix(vec3(0.95, 0.72, 0.66), vec3(1.0), smoothstep(0.1, 0.6, kapak));
	vec2 yon = d / max(r, 0.001);
	float bombe = 0.42 * smoothstep(0.0, 0.9, ri) * (1.0 - smoothstep(0.95, 1.18, ri));
	NORMAL = normalize(NORMAL + (TANGENT * yon.x - BINORMAL * yon.y) * bombe);
	ROUGHNESS = 0.07;
	SPECULAR = 0.55 * smoothstep(0.05, 0.4, kapak);
	AO = golge;
	AO_LIGHT_AFFECT = 0.4;
}
void light() {
	float n = clamp((dot(NORMAL, LIGHT) + 0.25) / 1.25, 0.0, 1.0);
	DIFFUSE_LIGHT += n * ATTENUATION * LIGHT_COLOR / PI;
	// Işık yandan gelse de göz bebeğinin kenarında bir parıltı kalsın.
	vec3 h2 = normalize(normalize(LIGHT + VIEW * 0.9) + VIEW);
	float p = max(dot(NORMAL, h2), 0.0);
	SPECULAR_LIGHT += (smoothstep(0.9915, 0.9955, p) * 0.55 + pow(p, 60.0) * 0.05) * smoothstep(0.0, 0.25, dot(VIEW, LIGHT) + 0.35) * ATTENUATION * LIGHT_COLOR * SPECULAR_AMOUNT;
}
