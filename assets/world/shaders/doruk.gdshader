shader_type spatial;
// Bulut denizinden çıkan sarp kaya: üç yönden sarılan taş dokusu, çukurları koyu, düz yerleri tozlu; dibi sise karışır.
uniform sampler2D doku : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D kabartma : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec3 ton : source_color = vec3(0.50, 0.46, 0.56);
uniform vec3 sis : source_color = vec3(0.30, 0.29, 0.44);
uniform float sis_y = -4.0;
uniform float olcek = 0.16;
varying vec3 w;
varying vec3 wn;
void vertex() {
	w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wn = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}
void fragment() {
	vec3 b = pow(abs(wn), vec3(4.0));
	b /= b.x + b.y + b.z;
	vec3 p = w * olcek;
	vec3 c = texture(doku, p.zy).rgb * b.x + texture(doku, p.xz).rgb * b.y + texture(doku, p.xy).rgb * b.z;
	c *= 0.55 + 0.9 * (texture(doku, p.zy * 0.23).r * b.x + texture(doku, p.xy * 0.23).r * b.z + 0.4 * b.y);
	vec2 nx = texture(kabartma, p.zy).xy * 2.0 - 1.0, ny = texture(kabartma, p.xz).xy * 2.0 - 1.0, nz = texture(kabartma, p.xy).xy * 2.0 - 1.0;
	vec3 n = normalize(wn + 0.9 * (vec3(0.0, nx.y, nx.x) * b.x + vec3(ny.x, 0.0, ny.y) * b.y + vec3(nz.x, nz.y, 0.0) * b.z));
	NORMAL = normalize((VIEW_MATRIX * vec4(n, 0.0)).xyz) * (FRONT_FACING ? 1.0 : -1.0);
	float ao = COLOR.r;
	ALBEDO = c * ton * mix(0.28, 1.15, ao) * mix(1.0, 1.35, smoothstep(0.35, 0.9, n.y));
	ROUGHNESS = 0.92;
	SPECULAR = 0.25;
	float k = smoothstep(sis_y + 7.0, sis_y, w.y);
	float far = smoothstep(30.0, 190.0, length(w.xz)) * 0.62;
	float m = max(k * 0.9, far);
	ALBEDO *= 1.0 - m;
	EMISSION = sis * m;
}
