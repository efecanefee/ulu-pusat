shader_type spatial;
// Yol zemini: kum, ezilmiş yol ve dik yerlerde kaya. COLOR.r = yol payı, COLOR.g = kaya payı.
uniform sampler2D kum : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D kum_n : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D yol : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D yol_n : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D kaya : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D kaya_n : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform float dalga = 1.1;      // kum çizgilerinin kabartma gücü (yatık ay ışığında düşük tutulur)
varying vec3 wp;
varying vec3 vn;
varying vec3 wn;
void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wn = NORMAL;
	vn = (MODELVIEW_MATRIX * vec4(NORMAL, 0.0)).xyz;
	TANGENT = vec3(1.0, 0.0, 0.0);
	BINORMAL = vec3(0.0, 0.0, 1.0);
}
void fragment() {
	vec2 a = wp.xz * 0.26, b = wp.xz * 0.043;
	vec3 sand = texture(kum, a).rgb * (0.55 + 0.75 * texture(kum, b).g);
	float n = texture(kum, wp.xz * 0.11).r;
	float road = smoothstep(0.30, 0.62, COLOR.r + (n - 0.55) * 0.7);
	vec3 way = texture(yol, wp.xz * 0.21).rgb * vec3(1.12, 1.10, 1.02) * (0.8 + 0.4 * texture(yol, b).g);
	vec3 nn = normalize(wn);
	vec2 side = abs(nn.x) > abs(nn.z) ? wp.zy : wp.xy;      // dik yüzde doku yandan sarılır, uzamaz
	float steep = smoothstep(0.88, 0.70, nn.y);
	vec3 w = pow(abs(normalize(wn)), vec3(4.0));
	w /= w.x + w.y + w.z;
	vec3 rock = texture(kaya, wp.zy * 0.13).rgb * w.x + texture(kaya, wp.xy * 0.13).rgb * w.z + texture(kaya, wp.xz * 0.13).rgb * w.y;
	rock *= 0.65 + 0.6 * texture(kaya, vec2(wp.x + wp.z, wp.y * 2.0) * 0.03).g;
	float stone = smoothstep(0.35, 0.65, COLOR.g + (mix(n, texture(kum, side * 0.11).r, steep) - 0.5) * 0.5 * (1.0 - 0.85 * steep));
	stone = max(stone, steep);
	ALBEDO = mix(mix(sand, way, road), rock, stone);
	ROUGHNESS = 0.95;
	SPECULAR = 0.25;
	NORMAL_MAP = mix(mix(texture(kum_n, a).rgb, texture(yol_n, wp.xz * 0.21).rgb, road), texture(kaya_n, side * 0.13).rgb, stone);
	NORMAL_MAP_DEPTH = mix(mix(dalga * (0.45 + 0.9 * texture(kum, b * 1.7).g), 0.5, road), 0.4, stone);
}
// Yüzeyin kendisi ışığa dönük değilse kabartma dokusu parlamasın (kanyon duvarındaki ışık çizgisi).
void light() {
	float facing = smoothstep(0.03, 0.22, dot(normalize(vn), LIGHT));
	DIFFUSE_LIGHT += clamp(dot(NORMAL, LIGHT), 0.0, 1.0) * facing * ATTENUATION * LIGHT_COLOR / PI;
}
