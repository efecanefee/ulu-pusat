shader_type spatial;
// Yakındaki çimen: tek tek kıvrık yapraklar (doku kartı değil). Dibi koyu, ucu kuru; rüzgâr öbek öbek yatırır, ışık yaprağın içinden geçer.
render_mode cull_disabled;
uniform vec3 dip_renk : source_color = vec3(0.29, 0.30, 0.12);
uniform vec3 uc_renk : source_color = vec3(0.60, 0.60, 0.25);
uniform vec3 kuru_renk : source_color = vec3(0.76, 0.65, 0.37);
uniform vec2 uzak = vec2(20.0, 30.0);
varying float up;
varying float dalga;
varying vec2 kisi;
void vertex() {
	vec3 o = MODEL_MATRIX[3].xyz;
	vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	up = UV.y;
	kisi = vec2(UV.x, INSTANCE_CUSTOM.x);
	float d = distance(o, CAMERA_POSITION_WORLD);
	VERTEX *= 1.0 - smoothstep(uzak.x, uzak.y, d);             // bütünüyle küçülür: yere yatmış kıl gibi üçgen kalmaz (tek noktada ışık patlıyordu)
	float a = sin(TIME * 1.15 - w.x * 0.30 - w.z * 0.21) * 0.5 + 0.5;
	a = a * a * 0.8 + 0.25 * sin(TIME * 3.3 + w.x * 1.9 + UV.x * 9.0);
	dalga = a;
	vec2 yat = vec2(0.86, 0.50) * (0.05 + a) * 0.10 * up * up;
	VERTEX += (inverse(MODEL_MATRIX) * vec4(yat.x, -0.2 * length(yat), yat.y, 0.0)).xyz;
}
void fragment() {
	if (!(dot(NORMAL, NORMAL) > 0.25) || !(up > -1.0 && up < 2.0)) discard;      // piksel inceliğindeki üçgende bozuk değer çıkarsa parlama yayılmasın
	float kuru = clamp(kisi.y * 0.75 + (kisi.x - 0.5) * 0.7, 0.0, 1.0);          // her öbekte birkaç kuru yaprak
	vec3 uc = mix(uc_renk, kuru_renk, kuru * smoothstep(0.1, 0.8, up + kuru * 0.4));
	vec3 c = mix(dip_renk, uc, smoothstep(0.0, 0.85, up)) * mix(0.78, 1.18, fract(kisi.x * 7.31));
	ALBEDO = c * COLOR.rgb * (1.0 + 0.14 * dalga * up);
	AO = mix(0.55, 1.0, smoothstep(0.0, 0.6, up));
	AO_LIGHT_AFFECT = 0.65;
	ROUGHNESS = 0.78;
	SPECULAR = 0.08;
	BACKLIGHT = ALBEDO * 0.60 * up;
	vec3 yukari = normalize((VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz);
	NORMAL = normalize(mix(yukari, FRONT_FACING ? NORMAL : -NORMAL, 0.28));
}
