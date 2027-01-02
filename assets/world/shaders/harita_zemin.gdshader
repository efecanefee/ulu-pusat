shader_type spatial;
// Bozkır haritasının zemini: bütün ülkenin renk resmi + yakında ot, kum ve kaya dokusu. Mevsim ve bulut gölgesi buradan gelir.
render_mode diffuse_burley;
uniform sampler2D renk : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D kabartma : filter_linear_mipmap_anisotropic, repeat_disable;       // dünya yönü (x, z)
uniform sampler2D karisim : filter_linear_mipmap, repeat_disable;                     // r çöl, g kaya, b kar
uniform sampler2D ot : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D kum : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D kaya : source_color, filter_linear_mipmap_anisotropic;
uniform vec3 mevsim = vec3(1.0);              // otun rengi
uniform float kar = 0.0;                      // 0 yaz .. 1 ilk kar
uniform float bulut = 0.5;                    // bulut gölgesinin gücü
uniform vec3 pus : source_color = vec3(0.7, 0.68, 0.62);
uniform float saat = 0.0;                     // bulutların kayması
const vec2 BOY = vec2(260.0, 180.0);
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
// Karonun kenarında yarım karo kaymış örneğe geçer: ek yeri görünmez.
float kenar_payi(vec2 uv) {
	vec2 f = abs(fract(uv) - 0.5);
	return smoothstep(0.49, 0.32, max(f.x, f.y));
}
vec3 eksiz(sampler2D t, vec2 uv, float w) { return mix(texture(t, uv + 0.5).rgb, texture(t, uv).rgb, w); }
vec3 cevre(sampler2D t, vec2 uv, float w) { return mix(textureLod(t, uv + 0.5, 5.0).rgb, textureLod(t, uv, 5.0).rgb, w); }
float ton(sampler2D t, vec2 uv) {                              // dokunun yalnız açık-koyusu: rengi haritadan gelir
	vec2 iri = uv * 0.31 + 0.37;
	float w = kenar_payi(uv);
	float v = kenar_payi(iri);
	vec3 c = mix(eksiz(t, uv, w), eksiz(t, iri, v), 0.45);
	vec3 o = mix(cevre(t, uv, w), cevre(t, iri, v), 0.45);      // çevresine göre: karolar çizgi çizgi görünmesin
	return dot(c, vec3(0.333)) / max(dot(o, vec3(0.333)), 0.02);
}
void vertex() { yer = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	vec2 uv = yer.xz / BOY + 0.5;
	vec3 c = texture(renk, uv).rgb;
	vec3 k = texture(karisim, uv).rgb;
	float uzak = length(yer - CAMERA_POSITION_WORLD);
	float yakin = 1.0 - smoothstep(18.0, 70.0, uzak);
	vec2 egim = abs(texture(kabartma, uv).rg * 2.0 - 1.0);                                  // kayanın dokusu baktığı yöne serilir
	float yan = smoothstep(0.35, 0.65, egim.x / max(egim.x + egim.y, 0.001));
	float dik = smoothstep(0.35, 0.75, length(egim));
	float tas = mix(ton(kaya, yer.xz * 0.40), mix(ton(kaya, yer.xy * 0.40), ton(kaya, yer.zy * 0.40), yan), dik);
	mat2 don = mat2(vec2(0.80, 0.60), vec2(-0.60, 0.80));
	float cim = 0.5 * ton(ot, yer.xz * 1.9) + 0.5 * ton(ot, don * yer.xz * 1.13 + 0.3);     // iki açı: desen tekrar etmesin
	float d = mix(mix(mix(1.0, cim, 0.62), ton(kum, yer.xz * 0.36), k.r), tas, k.g);
	c *= mix(1.0, clamp(d, 0.45, 1.7), 0.85 * yakin);
	float yesil = (1.0 - k.r) * (1.0 - k.g) * (1.0 - k.b);
	c *= mix(vec3(1.0), mevsim, yesil);
	float leke = gur(yer.xz * 0.21) * 0.55 + gur(yer.xz * 0.67 + 3.0) * 0.30 + gur(yer.xz * 2.3) * 0.15;   // çayır, kuru ot ve çıplak toprak lekeleri
	c = mix(c, c * vec3(0.70, 0.86, 0.62), smoothstep(0.44, 0.22, leke) * yesil);
	c = mix(c, c * vec3(1.22, 1.02, 0.86), smoothstep(0.56, 0.78, leke) * yesil);
	c = mix(c, vec3(0.17, 0.125, 0.075), smoothstep(-0.16, -0.46, yer.y + (gur(yer.xz * 2.7) - 0.5) * 0.22) * 0.85);   // kıyının ıslak toprağı
	float ort = kar * smoothstep(0.30, 0.62, gur(yer.xz * 0.35) * 0.5 + gur(yer.xz * 1.9) * 0.25 + 0.35 * kar) * (1.0 - 0.75 * k.g);
	c = mix(c, vec3(0.80, 0.84, 0.90), ort);
	vec2 b = yer.xz * 0.032 + vec2(saat * 0.055, saat * 0.018);
	float gol = smoothstep(0.50, 0.72, gur(b) * 0.62 + gur(b * 2.3 + 7.0) * 0.26 + gur(b * 5.1) * 0.12);
	c *= 1.0 - bulut * gol;
	vec2 e = abs(uv - 0.5) * 2.0;
	float kenar = smoothstep(0.80, 0.985, max(e.x, e.y) + (gur(yer.xz * 0.06) - 0.5) * 0.12);   // haritanın ucu sisin içinde
	ALBEDO = mix(c, vec3(0.0), kenar);
	EMISSION = pus * kenar;
	vec2 n = texture(kabartma, uv).rg * 2.0 - 1.0;
	vec3 w = vec3(n.x, 0.0, -n.y);
	w.y = sqrt(max(0.05, 1.0 - dot(w.xz, w.xz)));
	NORMAL = normalize((VIEW_MATRIX * vec4(w, 0.0)).xyz);
	ROUGHNESS = 0.97;
	SPECULAR = 0.08;
}
