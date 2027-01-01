shader_type spatial;
// Bozkır otu: altın rengi, dipte koyu, rüzgârda salınır; ışığı zeminle birlikte alır.
render_mode cull_disabled, depth_prepass_alpha;
uniform sampler2D tex : source_color, filter_linear_mipmap_anisotropic;
uniform vec3 tint = vec3(1.18, 1.16, 0.66);
uniform vec2 uzak = vec2(1000000.0, 1000001.0);   // bu aralıkta ot kısalıp yere karışır
varying float up;
void vertex() {
	vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	up = VERTEX.y;
	VERTEX.y *= 1.0 - smoothstep(uzak.x, uzak.y, distance(MODEL_MATRIX[3].xyz, CAMERA_POSITION_WORLD));
	float a = sin(TIME * 1.3 + w.x * 0.45 + w.z * 0.3) + 0.4 * sin(TIME * 3.1 + w.x * 1.7);
	VERTEX.xz += vec2(a, a * 0.4) * 0.07 * up * up;
	NORMAL = vec3(0.0, 1.0, 0.0);
}
void fragment() {
	vec4 c = texture(tex, UV);
	ALBEDO = c.rgb * tint * COLOR.rgb * mix(0.55, 1.15, smoothstep(0.0, 0.7, up));
	ALPHA = c.a;
	ALPHA_SCISSOR_THRESHOLD = 0.35;
	ROUGHNESS = 0.9;
	SPECULAR = 0.1;
	BACKLIGHT = ALBEDO * 0.55;
	NORMAL = normalize((VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz);
}
