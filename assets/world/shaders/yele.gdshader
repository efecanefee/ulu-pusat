shader_type spatial;
// At yelesi: tutamın kökü boyunda sabit, ucu rüzgârda ve koşarken savrulur (UV.y kökten uca gider).
render_mode cull_disabled, alpha_to_coverage;
uniform sampler2D doku : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D kabartma : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
instance uniform vec3 savrul = vec3(0.0);                   // dünyada: koşunun rüzgârı ve sıçrama (m)
void vertex() {
	float uc = UV.y * UV.y;
	vec3 yer = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float faz = VERTEX.z * 7.0 + UV.x * 5.0;                 // dalga yele boyunca yürür
	float guc = 1.0 + length(savrul) * 9.0;
	vec3 it = vec3(sin(TIME * 1.9 + faz + yer.x * 0.3), 0.35 * sin(TIME * 2.7 + faz * 1.3), cos(TIME * 1.5 + faz * 0.8)) * 0.010 * guc;
	it += savrul * (0.8 + 0.35 * sin(TIME * 6.1 + faz));
	VERTEX += (inverse(MODEL_MATRIX) * vec4(it * uc, 0.0)).xyz;
}
void fragment() {
	vec4 t = texture(doku, UV);
	ALBEDO = t.rgb;
	ALPHA = t.a;
	ALPHA_SCISSOR_THRESHOLD = 0.35;
	ALPHA_ANTIALIASING_EDGE = 0.25;
	ALPHA_TEXTURE_COORDINATE = UV * vec2(textureSize(doku, 0));
	NORMAL_MAP = texture(kabartma, UV).rgb;
	ROUGHNESS = 0.65;
	SPECULAR = 0.3;
}
