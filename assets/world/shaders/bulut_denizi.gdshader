shader_type spatial;
// Kut Arenası'nın çevresindeki bulut denizi: yavaş akan, kabarık görünen düzlem.
render_mode unshaded, depth_draw_opaque, cull_disabled, shadows_disabled;
uniform vec3 koyu : source_color = vec3(0.10, 0.10, 0.20);
uniform vec3 acik : source_color = vec3(0.62, 0.62, 0.84);
varying vec3 w;
float r(vec2 p) {                                              // tam sayılarla: sin() ekran kartında komşu noktalarda farklı çıkıp göğü yırtıyordu
	ivec2 i = ivec2(p);
	uint n = uint(i.x) * 1597334677u ^ uint(i.y) * 3812015801u;
	n = (n ^ (n >> 16u)) * 2246822519u;
	n ^= n >> 13u;
	return float(n & 16777215u) / 16777216.0;
}
float g(vec2 p) {
	vec2 i = floor(p), f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(r(i), r(i + vec2(1, 0)), f.x), mix(r(i + vec2(0, 1)), r(i + vec2(1, 1)), f.x), f.y);
}
float b(vec2 p) { return g(p) * 0.5 + g(p * 2.1 + 3.7) * 0.27 + g(p * 4.3 + 9.1) * 0.15 + g(p * 9.0) * 0.08; }
void vertex() {
	w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	VERTEX.y += (b(w.xz * 0.045 + TIME * 0.012) - 0.5) * 6.0;
}
void fragment() {
	vec2 p = w.xz * 0.045 + TIME * 0.012;
	p += vec2(g(p * 0.8), g(p * 0.8 + 5.0)) * 0.9;
	float n = b(p * 2.4), m = b(p * 2.4 + vec2(0.05, 0.12));
	float k = clamp(0.45 + (n - m) * 3.0 + (n - 0.5) * 2.4, 0.0, 1.0);
	ALBEDO = mix(koyu, acik, k);
}
