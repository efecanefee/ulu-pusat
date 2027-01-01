shader_type spatial;
// Pusat'ın namlusu (ruya.png'deki kılıç): dövme çelik, ortada oluk, iki ağızda ince altın ışık çizgisi, kabzanın altında ışıyan tamga.
// UV.x: bir ağızdan öbürüne 0..1, UV.y: balçaktan uca 0..1. isik = 0 sönük, 1 uyanık. pas = 1 paslı ve tamgasız.
render_mode cull_disabled;
uniform float isik = 1.0;
uniform float pas = 0.0;
uniform float boy = 0.80;                              // namlunun boyu (m)
uniform float en = 0.066;                              // balçaktaki eni (m)
uniform sampler2D kir : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec3 altin = vec3(1.0, 0.56, 0.16);
varying float gen;                                      // bu yükseklikteki en (m)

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
float fbm(vec2 p) { return gur(p) * 0.5 + gur(p * 2.1 + 17.0) * 0.3 + gur(p * 4.3 + 5.0) * 0.2; }
float dogru(vec2 p, vec2 a, vec2 b) { vec2 q = b - a; return length(p - a - q * clamp(dot(p - a, q) / dot(q, q), 0.0, 1.0)); }
// Tamga: dik çizgi, üstte yukarı açılan iki kol, altta aşağı kıvrılan yay. p: metre, y aşağı doğru
float tamga(vec2 p) {
	float d = dogru(p, vec2(0.0, -0.050), vec2(0.0, 0.050));
	vec2 q = vec2(abs(p.x), p.y);
	vec2 a = q - vec2(0.0, -0.036);                    // kollar: U biçimi yayın yanları
	d = min(d, a.y > 0.0 ? abs(length(a * vec2(1.0, 1.05)) - 0.0185) : length(a - vec2(0.0185, 0.0)));
	vec2 b = q - vec2(0.0, 0.030);
	d = min(d, b.y < 0.0 ? abs(length(b) - 0.0155) : length(b - vec2(0.0155, 0.0)));
	return d;
}
void vertex() { gen = COLOR.r * en; }
void fragment() {
	float x = (UV.x - 0.5) * gen;                      // ortadan uzaklık (m)
	float y = UV.y * boy;
	float kenar = gen * 0.5 - abs(x);                  // ağza uzaklık (m)
	vec2 p = vec2(x, y);
	float px = max(length(fwidth(p)), 0.00005);        // bir ekran noktası kaç metre: uzakta çizgiler kaybolmasın
	// dövme çeliğin dalgalı damarları
	float dalga = fbm(p * vec2(95.0, 26.0) + 1.7 * vec2(fbm(p * 38.0), fbm(p * 31.0 + 9.0)));
	float damar = smoothstep(0.35, 0.5, abs(fract(dalga * 7.0) - 0.5) * 2.0) * smoothstep(0.006, 0.0, px * 4.0);
	float oluk = smoothstep(0.0095, 0.0060, abs(x)) * smoothstep(0.78, 0.66, UV.y);
	float pah = smoothstep(0.0095, 0.0080, kenar);     // bilenmiş ağız
	vec3 celik = mix(vec3(0.30, 0.31, 0.34), vec3(0.47, 0.47, 0.49), damar * 0.7 + 0.15);
	celik = mix(celik, vec3(0.20, 0.20, 0.22), oluk * 0.65);
	celik = mix(celik, vec3(0.66, 0.65, 0.64), pah * 0.75);
	float cizik = gur(vec2(x * 2600.0, y * 22.0));
	float ruh = 0.34 + 0.12 * cizik - 0.12 * pah + 0.08 * damar;
	// pas
	vec3 k = texture(kir, vec2(x * 7.0, y * 3.2)).rgb;
	float leke = fbm(p * 46.0) * 0.6 + fbm(p * 190.0 + 3.0) * 0.4;
	float ust = pas * smoothstep(0.30, 0.56, leke + 0.10 * pah);
	vec3 pasli = mix(vec3(0.115, 0.050, 0.026), vec3(0.34, 0.155, 0.065), fbm(p * 260.0 + 31.0)) * (0.55 + 1.2 * k.r);
	celik = mix(celik, celik * vec3(0.62, 0.54, 0.47), pas);
	ALBEDO = mix(celik, pasli, ust * 0.92);
	METALLIC = mix(0.72, 0.05, ust);
	ROUGHNESS = mix(ruh, 0.92, ust);
	SPECULAR = 0.5;
	// yüzey eğimi: oluk, pah ve çukurlar
	float egim = -sign(x) * (smoothstep(0.0095, 0.0078, abs(x)) * smoothstep(0.0056, 0.0070, abs(x))) * 0.55 * smoothstep(0.78, 0.66, UV.y) + sign(x) * pah * 0.35;
	vec3 n = normalize(vec3(egim + (cizik - 0.5) * 0.05 + (leke - 0.5) * 0.9 * ust, (dalga - 0.5) * 0.10 + (fbm(p * 210.0) - 0.5) * 0.9 * ust, 1.0));
	NORMAL_MAP = n * 0.5 + 0.5;
	// ışık: ağızlarda ince çizgi, içeride duman gibi damarlar, tamga
	float kal = max(0.0011, px * 0.85);
	float cizgi = smoothstep(kal * 1.7, kal * 0.5, kenar);
	float hale = exp(-kenar * 260.0) * 0.16;
	float tel = smoothstep(0.60, 0.80, fbm(p * vec2(70.0, 30.0) + 40.0)) * 0.20 * smoothstep(0.06, 0.20, UV.y);
	float t = tamga(vec2(x, y - 0.150)) * (1.0 - pas) + pas;
	float isaret = smoothstep(0.0022 + px, 0.0012, t) * 1.35 + exp(-t * 300.0) * 0.28;
	float soluk = smoothstep(1.02, 0.55, UV.y) * 0.75 + 0.25;
	EMISSION = (altin * (cizgi * 1.35 * soluk + hale + tel) + mix(altin, vec3(1.0, 0.84, 0.52), 0.40) * isaret * 1.25) * isik * (1.0 - pas);
}
