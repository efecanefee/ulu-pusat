shader_type spatial;
// Kut Arenası'nın gergin derisi: tek parça boyanmış yüzey; alfa kanalı ıslaklıktır (su, taze kan).
render_mode cull_disabled;
uniform sampler2D doku : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D kabartma : hint_normal, filter_linear_mipmap_anisotropic;
uniform sampler2D ince : hint_normal, filter_linear_mipmap_anisotropic;        // yakında derinin gözenekleri
uniform vec3 ton = vec3(1.0);
void fragment() {
	vec4 c = texture(doku, UV);
	float wet = c.a;
	vec2 n = texture(kabartma, UV).xy * 2.0 - 1.0;
	n += (texture(ince, UV * 9.0).xy * 2.0 - 1.0) * 0.55 * (1.0 - wet);
	ALBEDO = c.rgb * ton;
	ROUGHNESS = mix(0.86, 0.13, smoothstep(0.1, 0.8, wet));
	SPECULAR = mix(0.28, 0.62, wet);
	NORMAL_MAP = vec3(n * 0.5 + 0.5, 1.0);
	NORMAL_MAP_DEPTH = 1.0;
}
