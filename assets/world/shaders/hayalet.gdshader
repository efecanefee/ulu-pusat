shader_type spatial;
// Pusat'ın hatırası: kenarları parlayan, içi görünmeyen gece mavisi gölge.
render_mode unshaded, blend_mix, depth_draw_never, shadows_disabled;
uniform float guc : hint_range(0.0, 1.0) = 0.0;
uniform vec3 renk : source_color = vec3(0.35, 0.62, 1.0);
varying float yer;
void vertex() { yer = (MODEL_MATRIX * vec4(VERTEX, 1.0)).y; }
void fragment() {
	float kenar = pow(1.0 - abs(dot(NORMAL, VIEW)), 1.7);
	float dalga = 0.75 + 0.25 * sin(yer * 38.0 - TIME * 3.0);
	ALBEDO = renk * (0.75 + kenar * 0.55);      // üst üste binen giysi katmanları beyaza patlamasın
	ALPHA = clamp((0.05 + kenar * 0.55) * dalga, 0.0, 1.0) * guc;
}
