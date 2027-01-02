shader_type spatial;
// Uzun tüylü kürk: iç içe kabuklar; tüyler dışa çıkarken aşağı yatar. UV: u çevre, v aşağı (metre).
render_mode cull_disabled, diffuse_lambert_wrap;

uniform sampler2D doku : filter_linear_mipmap_anisotropic, repeat_enable, hint_default_white;
uniform vec3 uc : source_color = vec3(0.46, 0.35, 0.26);
uniform vec3 dip : source_color = vec3(0.07, 0.05, 0.04);
uniform float boy = 0.05;
uniform float yat = 0.05;
uniform float olcek = 3.4;

varying float kat;

void vertex() {
	kat = COLOR.r;
	float es = sin(TIME * 1.7 + VERTEX.y * 6.0 + VERTEX.x * 4.0) * 0.006 + sin(TIME * 3.9 + VERTEX.x * 11.0) * 0.003;      // rüzgâr
	VERTEX += NORMAL * boy * kat * (1.0 - 0.25 * kat) * COLOR.g + vec3(es, -yat * COLOR.g, es * 0.5) * kat * kat;
}

void fragment() {
	vec3 s = texture(doku, UV * olcek).rgb;
	float h = s.r * COLOR.b;
	if (h < kat * 0.94) {
		discard;
	}
	float k = smoothstep(0.05, 0.95, kat);
	ALBEDO = mix(dip, uc * (0.45 + 1.1 * s.g) * (0.62 + 0.75 * s.b), k);
	AO = 0.30 + 0.70 * k;
	AO_LIGHT_AFFECT = 0.6;
	ROUGHNESS = 0.72;
	SPECULAR = 0.25;
	BACKLIGHT = uc * 0.35 * k;
	NORMAL = FRONT_FACING ? NORMAL : -NORMAL;
}
