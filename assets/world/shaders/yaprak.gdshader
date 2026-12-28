shader_type spatial;
// Kavak yaprağı: kenarı keskin kesilir (sis ve gölgeyle uyumlu), rüzgârda salınır, arkadan ışık geçirir.
render_mode cull_disabled, depth_prepass_alpha;
uniform sampler2D tex : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D kabartma : hint_normal, filter_linear_mipmap_anisotropic;
uniform float wind = 0.10;
void vertex() {
	vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float a = sin(TIME * 1.1 + w.x * 0.6 + w.z * 0.4) + 0.5 * sin(TIME * 2.7 + w.y * 1.4 + w.x * 1.9);
	VERTEX.xz += vec2(a, a * 0.6) * wind * smoothstep(1.0, 9.0, VERTEX.y);
	NORMAL = normalize(vec3(VERTEX.x, 0.6, VERTEX.z));
}
void fragment() {
	vec4 c = texture(tex, UV);
	ALBEDO = c.rgb;
	ALPHA = c.a;
	ALPHA_SCISSOR_THRESHOLD = 0.45;
	ROUGHNESS = 0.85;
	SPECULAR = 0.2;
	NORMAL_MAP = texture(kabartma, UV).rgb;
	NORMAL_MAP_DEPTH = 0.7;
	BACKLIGHT = c.rgb * 0.45;
	if (!FRONT_FACING) { NORMAL = -NORMAL; }
}
