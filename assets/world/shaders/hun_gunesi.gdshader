shader_type spatial;
// Hun sancağının ortasındaki güneş: kumaşla birlikte dalgalanır (sancak.gdshader ile aynı dalga).
render_mode cull_disabled;
uniform sampler2D doku : source_color, filter_linear_mipmap_anisotropic;
uniform vec3 renk = vec3(1.0);
uniform vec2 olcek = vec2(1.0);
uniform float guc = 1.0;
instance uniform float ust = 0.0;             // parçanın sancağın tepesinden uzaklığı
void vertex() {
	vec3 w = MODEL_MATRIX[3].xyz;
	float d = ust - VERTEX.y;
	float p = TIME * 2.6 + w.x * 1.3 + w.z * 0.7;
	float k = guc * d * d * 0.055;
	float a = d * 3.4 - p + VERTEX.x * 1.6;
	VERTEX.z += k * (sin(a) + 0.45 * sin(a * 2.3 + 1.0) + 0.9);
	VERTEX.x += k * 0.35 * sin(a * 0.7 + 2.0);
	NORMAL = normalize(NORMAL + vec3(-k * 1.6 * cos(a), -k * 3.4 * cos(a), 0.0));
}
void fragment() {
	vec2 p = (UV - 0.5) * 2.0;
	float r = length(p), a = atan(p.x, p.y);
	float halka = smoothstep(0.035, 0.0, abs(r - 0.50) - 0.05) + smoothstep(0.03, 0.0, r - 0.24);
	float isin = smoothstep(0.03, 0.0, abs(sin(a * 6.0)) * r - 0.10 * (1.0 - r)) * step(0.58, r) * step(r, 0.97);
	ALBEDO = renk * (0.75 + 0.5 * texture(doku, UV * 2.0).r);
	ALPHA = clamp(halka + isin, 0.0, 1.0);
	ALPHA_SCISSOR_THRESHOLD = 0.5;
	ROUGHNESS = 0.7;
	SPECULAR = 0.3;
	BACKLIGHT = ALBEDO * 0.4;
}
