shader_type spatial;
// Saç, sakal ve kürk telleri: kenarlar yumuşak erir, ışık tel boyunca parlar (Kajiya-Kay).
render_mode cull_disabled, depth_draw_opaque, alpha_to_coverage;
uniform sampler2D tel : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec3 renk : source_color = vec3(0.13, 0.095, 0.08);
uniform bool fotolu = false;                             // renk görselden gelir (UV2)
uniform sampler2D foto : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform bool uclu = true;                                 // doku tek boy: uçta (v=1) kökün dolu satırı sızmasın
uniform bool kokten = false;
uniform float uc = 0.90;                                  // tutamın ucu buradan sona doğru erir
uniform bool cizgi = false;                               // kirpik ve kaş: şerit başına tek ince tel
uniform float parlak : hint_range(0.0, 2.0) = 1.0;
uniform float esik = 0.72;                                // düşük kalitede tek geçiş: 0.34
uniform float kivrim : hint_range(0.0, 1.0) = 0.35;     // ışığın gölge yana sarkması
varying vec3 vn;
varying vec3 yon;
void vertex() {
	vn = (MODELVIEW_MATRIX * vec4(NORMAL, 0.0)).xyz;
	yon = (MODELVIEW_MATRIX * vec4(BINORMAL, 0.0)).xyz;
}
void fragment() {
	vec4 t = texture(tel, UV);
	if (cizgi) {
		float e = abs(fract(UV.x * 8.0) * 2.0 - 1.0);
		t.a = 0.75 * smoothstep(1.0, 0.25, e) * smoothstep(1.0, 0.75, UV.y);
	} else if (uclu) {
		t.a *= smoothstep(1.0, uc, UV.y);
		if (kokten) {                                         // tutamın kökü küt başlamasın: her tel başka yerden çıkar
			float k = fract(sin(floor(UV.x * 480.0) * 12.9898) * 43758.5453);
			t.a *= smoothstep(0.0, 0.05, UV.y - 0.16 * k);
		}
	}
	vec2 g = max(abs(dFdx(UV)), abs(dFdy(UV))) * vec2(textureSize(tel, 0));
	float uzak = max(0.0, log2(max(g.x, g.y)));
	ALBEDO = fotolu ? texture(foto, UV2).rgb * renk * mix(vec3(1.0), t.rgb * 3.6, 0.45) : t.rgb * renk;
	ALPHA = clamp(t.a * (1.0 + uzak * 0.16), 0.0, 1.0);      // uzakta teller seyrelip kaybolmasın
	ALPHA_SCISSOR_THRESHOLD = esik;
	ALPHA_ANTIALIASING_EDGE = 0.30;
	ALPHA_TEXTURE_COORDINATE = UV * vec2(textureSize(tel, 0));
	NORMAL = normalize(vn);                                    // iki yüzde de dışa bakan yumuşak normal
	ROUGHNESS = 0.75;
	SPECULAR = 0.12;
}
void light() {
	float d = clamp((dot(NORMAL, LIGHT) + kivrim) / (1.0 + kivrim), 0.0, 1.0);
	DIFFUSE_LIGHT += d * ATTENUATION * LIGHT_COLOR / PI;
	vec3 h = normalize(LIGHT + VIEW);
	vec3 y = normalize(yon);
	float a = dot(normalize(y + NORMAL * 0.12), h);
	float b = dot(normalize(y - NORMAL * 0.10), h);
	float ince = pow(max(0.0, 1.0 - a * a), 70.0);
	float genis = pow(max(0.0, 1.0 - b * b), 18.0);
	SPECULAR_LIGHT += (ince * 0.018 + genis * 0.5 * ALBEDO) * parlak * d * ATTENUATION * LIGHT_COLOR;
}
