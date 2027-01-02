shader_type spatial;
// Koyun yünü: gövdenin üstünde iç içe kabuklar; her kabuk, lülenin o yükseklikteki kesitini çizer.
render_mode cull_back, diffuse_lambert_wrap;

uniform sampler2D lule : filter_linear_mipmap_anisotropic, repeat_enable, hint_default_white;
uniform vec3 renk : source_color = vec3(0.90, 0.84, 0.74);
uniform vec3 dip : source_color = vec3(0.34, 0.26, 0.19);
uniform float boy = 0.036;
uniform float olcek = 2.9;
uniform float isik = 0.35;

varying vec3 yer;
varying vec3 yon;
varying float kat;

void vertex() {
	kat = COLOR.r;
	yer = VERTEX;
	yon = NORMAL;
	VERTEX += NORMAL * boy * kat - vec3(0.0, 0.010, 0.0) * kat * kat;
}

void fragment() {
	vec3 w = pow(abs(normalize(yon)), vec3(6.0));
	w /= w.x + w.y + w.z;
	vec3 p = yer * olcek;
	vec3 s = texture(lule, p.zy).rgb * w.x + texture(lule, p.xz + 0.37).rgb * w.y + texture(lule, p.xy + 0.71).rgb * w.z;
	if (s.r < kat * 0.92) {
		discard;
	}
	float ust = smoothstep(0.0, 0.85, s.r);
	ALBEDO = mix(dip, renk, ust) * (0.62 + 0.55 * s.g) * (0.90 + 0.16 * s.b);
	AO = 0.35 + 0.65 * ust;
	AO_LIGHT_AFFECT = 0.55;
	ROUGHNESS = 0.95;
	SPECULAR = 0.12;
	BACKLIGHT = renk * isik * kat;
}
