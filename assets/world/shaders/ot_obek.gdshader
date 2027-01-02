shader_type spatial;
// Bozkır otu: dört ayrı öbek (kısa çim, sorguç otu, başaklı, yavşan). Dibi toprakla karışır, rüzgâr dalga dalga yatırır, ışık arkadan geçer.
render_mode cull_disabled;
uniform sampler2D tex : source_color, filter_linear_mipmap_anisotropic;
uniform vec3 tint = vec3(1.0);
uniform vec2 yakin = vec2(-2.0, -1.0);             // bu aralığın berisinde kısa çim kartı yerine gerçek yaprak görünür
uniform vec2 uzak = vec2(1000000.0, 1000001.0);   // bu aralıkta ot kısalıp yere karışır
varying float up;
varying float dalga;
varying vec2 kare;
void vertex() {
	vec3 o = MODEL_MATRIX[3].xyz;
	vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	up = 1.0 - UV.y;
	kare = (UV + vec2(mod(INSTANCE_CUSTOM.x, 2.0), floor(INSTANCE_CUSTOM.x * 0.5))) * 0.5;
	float d = distance(o, CAMERA_POSITION_WORLD);
	VERTEX *= 1.0 - smoothstep(uzak.x, uzak.y, d);             // bütünüyle küçülür: yere yatmış kartlar yıldız gibi kalmaz
	if (INSTANCE_CUSTOM.x < 0.5) VERTEX *= smoothstep(yakin.x, yakin.y, d);
	float a = sin(TIME * 1.15 - w.x * 0.30 - w.z * 0.21) * 0.5 + 0.5;
	a = a * a * 0.8 + 0.22 * sin(TIME * 3.3 + w.x * 1.9 + INSTANCE_CUSTOM.y * 6.0);
	dalga = a;
	vec2 yat = vec2(0.86, 0.50) * (0.05 + a) * 0.16 * up * up;
	VERTEX += (inverse(MODEL_MATRIX) * vec4(yat.x, -0.25 * length(yat), yat.y, 0.0)).xyz;
}
void fragment() {
	if (!(up > -1.0 && up < 2.0)) discard;                     // piksel inceliğindeki kartta bozuk değer çıkarsa parlama yayılmasın
	vec4 c = texture(tex, kare);
	float uz = length(VERTEX);
	ALPHA = c.a * (1.0 + smoothstep(4.0, 30.0, uz) * 1.6);     // küçülünce seyrelip yok olmasın
	ALPHA *= 1.0 - smoothstep(0.16, 0.40, abs(UV.x - 0.5)) * (1.0 - smoothstep(0.02, 0.24, up));      // kartın dip çizgisi yerde görünmesin
	ALPHA_SCISSOR_THRESHOLD = 0.42;
	float dip = smoothstep(0.0, 0.42, up);
	ALBEDO = c.rgb * tint * COLOR.rgb * mix(0.50, 1.0 + 0.22 * dalga, dip);
	AO = mix(0.35, 1.0, dip);
	AO_LIGHT_AFFECT = 0.6;
	ROUGHNESS = 0.85;
	SPECULAR = 0.12;
	BACKLIGHT = ALBEDO * 0.32 * dip;
	NORMAL = normalize((VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz);
}
