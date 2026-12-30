shader_type spatial;
// Yol zemini: kum, ezilmiş yol ve dik yerlerde kaya. COLOR.r = yol payı, COLOR.g = kaya payı.
uniform sampler2D kum : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D kum_n : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D yol : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D yol_n : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D kaya : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D kaya_n : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D cakil : source_color, filter_linear_mipmap_anisotropic, repeat_enable;      // a: taşın örtüsü
uniform sampler2D cakil_n : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D eski_iz : filter_linear_mipmap_anisotropic, repeat_enable;                  // rg: kabartma, b: çukur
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
	float yakin = 1.0 - smoothstep(14.0, 42.0, length(VERTEX));      // ince ayrıntılar uzakta sönsün
	vec3 zemin = mix(sand, way, road);
	vec3 kab = mix(texture(kum_n, a).rgb, texture(yol_n, wp.xz * 0.21).rgb, road);
	float guc = mix(dalga * (0.45 + 0.9 * texture(kum, b * 1.7).g), 0.42, road);
	// kağnı tekerlerinin açtığı iki iz ve aralarında geçen hayvanların ayak izleri (UV.x: yolun ortasından uzaklık)
	float dolan = UV.x + 0.10 * sin(UV.y * 0.31) + 0.05 * sin(UV.y * 0.83 + 1.0);
	float teker = abs(dolan) - 0.82;
	float iz = (1.0 - smoothstep(0.05, 0.13, abs(teker))) * road * (0.45 + 0.75 * smoothstep(0.35, 0.65, texture(kum, vec2(UV.x * 0.02, UV.y * 0.031)).r));
	float yama = smoothstep(0.04, 0.12, abs(teker)) * (1.0 - smoothstep(0.12, 0.24, abs(teker))) * road;
	vec4 basik = texture(eski_iz, vec2(UV.x, -UV.y) * 0.417);
	float ayak = road * (1.0 - smoothstep(1.4, 2.6, abs(UV.x)));
	zemin *= 1.0 - 0.34 * iz + 0.10 * yama;
	zemin *= 1.0 - 0.42 * basik.b * ayak;
	vec2 egim = (basik.rg * 2.0 - 1.0) * ayak * 0.9;
	egim.x += sign(teker) * sign(dolan) * smoothstep(0.03, 0.09, abs(teker)) * (1.0 - smoothstep(0.09, 0.16, abs(teker))) * road * -0.55;
	kab.rg = clamp(kab.rg + egim * 0.5 * yakin, 0.0, 1.0);
	// çakıl: yolun kenarında ve kumun taşlı yamalarında
	float taslik = max(smoothstep(0.18, 0.5, COLOR.r) * (1.0 - smoothstep(0.62, 0.95, COLOR.r)), smoothstep(0.52, 0.66, texture(kum, wp.zx * 0.017 + 0.3).g));
	taslik = clamp(taslik * smoothstep(0.30, 0.62, texture(kum, wp.xz * 0.063 + 0.17).r) * 1.2, 0.0, 1.0);
	vec4 tas = texture(cakil, wp.xz * 0.625);
	float ort = smoothstep(0.35, 0.75, tas.a * (0.35 + taslik)) * taslik * smoothstep(0.0, 0.25, taslik) * (1.0 - smoothstep(24.0, 60.0, length(VERTEX)));
	zemin = mix(zemin, tas.rgb * 1.05, ort);
	kab = mix(kab, texture(cakil_n, wp.xz * 0.625).rgb, ort);
	guc = mix(guc, 1.0, ort);
	// ince kum tanesi: yakından düz görünmesin
	zemin *= 1.0 + (texture(kum, wp.xz * 1.9).g / 0.55 - 1.0) * 0.55 * yakin;
	ALBEDO = mix(zemin, rock, stone);
	ROUGHNESS = 0.95;
	SPECULAR = 0.25;
	NORMAL_MAP = mix(kab, texture(kaya_n, side * 0.13).rgb, stone);
	NORMAL_MAP_DEPTH = mix(guc, 0.4, stone);
}
// Yüzeyin kendisi ışığa dönük değilse kabartma dokusu parlamasın (kanyon duvarındaki ışık çizgisi).
void light() {
	float facing = smoothstep(0.03, 0.22, dot(normalize(vn), LIGHT));
	DIFFUSE_LIGHT += clamp(dot(NORMAL, LIGHT), 0.0, 1.0) * facing * ATTENUATION * LIGHT_COLOR / PI;
}
