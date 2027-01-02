shader_type spatial;
// Saçın ve sakalın kütlesi: Efecan'ın görselindeki saç, önden (UV) ve yandan (UV2) bakışın karışımıyla kaplanır.
// COLOR: r yan görünüşün payı, g saçın içi (1) / kenarı (0: görseldeki saç çizgisi kadar yumuşak), b dipteki gölge.
render_mode cull_back, blend_mix, depth_draw_opaque, depth_prepass_alpha;
uniform sampler2D foto : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform float guc = 0.72;
uniform float parlak = 1.0;
varying vec3 teg;
varying float ense;                                    // başın arkası: görselde yok, kaplama orada yayılıp leke olur
void vertex() {
	ense = smoothstep(0.25, 0.70, -NORMAL.z);
	teg = (MODELVIEW_MATRIX * vec4(normalize(vec3(NORMAL.x * 0.3, NORMAL.z, -NORMAL.y) + vec3(0.0, 0.0, -0.001)), 0.0)).xyz;
}
void fragment() {
	vec4 a = mix(texture(foto, UV), texture(foto, UV2), smoothstep(0.25, 0.75, COLOR.r));
	float l = dot(a.rgb, vec3(0.33));
	ALBEDO = mix(vec3(l), a.rgb, 0.8) * guc * COLOR.b;
	if (ense > 0.0) {                                       // arkada saçın kendi koyu rengi ve aşağı inen teller
		float ince = UV2.x * 260.0 + UV.x * 260.0 + 3.0 * sin(UV.y * 9.0 + UV.x * 14.0);
		ivec2 n = ivec2(floor(vec2(ince, 0.0)));
		uint z = uint(n.x) * 1597334677u;
		z = (z ^ (z >> 16u)) * 2246822519u;
		float tel = float((z ^ (z >> 13u)) & 255u) / 255.0;
		vec3 koyu = textureLod(foto, vec2(0.5, 0.12), 5.0).rgb;
		koyu = mix(vec3(dot(koyu, vec3(0.33))), koyu, 0.7) * guc * (0.35 + 0.55 * tel);
		ALBEDO = mix(ALBEDO, koyu * COLOR.b, ense);
	}
	ALPHA = max(smoothstep(0.30, 0.95, a.a), COLOR.g);
	ROUGHNESS = 0.62;
	SPECULAR = 0.25;
	AO = COLOR.b;
}
void light() {
	float d = clamp((dot(NORMAL, LIGHT) + 0.45) / 1.45, 0.0, 1.0);
	DIFFUSE_LIGHT += d * ATTENUATION * LIGHT_COLOR / PI;
	vec3 h = normalize(LIGHT + VIEW);
	float s = dot(normalize(teg + NORMAL * 0.1), h);
	// parlama yalnız görselde de parlayan tellerde güçlenir
	SPECULAR_LIGHT += pow(max(0.0, 1.0 - s * s), 28.0) * 0.55 * ALBEDO * parlak * d * ATTENUATION * LIGHT_COLOR;
}
