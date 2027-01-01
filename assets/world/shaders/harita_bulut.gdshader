shader_type spatial;
// Haritanın üstünden geçen alçak bulut: kameraya dönen yumuşak küme.
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled;
instance uniform float sira = 0.0;
uniform vec3 isik : source_color = vec3(1.0);
uniform float guc = 1.0;
uniform float saat = 0.0;
float rast(vec2 p) {
	ivec2 i = ivec2(p);
	uint n = uint(i.x) * 1597334677u ^ uint(i.y) * 3812015801u;
	n = (n ^ (n >> 16u)) * 2246822519u;
	n ^= n >> 13u;
	return float(n & 16777215u) / 16777216.0;
}
float gur(vec2 p) {
	vec2 i = floor(p), f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(rast(i), rast(i + vec2(1, 0)), f.x), mix(rast(i + vec2(0, 1)), rast(i + vec2(1, 1)), f.x), f.y);
}
float fbm(vec2 p) { return gur(p) * 0.5 + gur(p * 2.1 + 9.0) * 0.27 + gur(p * 4.3 + 3.0) * 0.15 + gur(p * 8.9) * 0.08; }
void vertex() {
	mat4 m = mat4(INV_VIEW_MATRIX[0], INV_VIEW_MATRIX[1], INV_VIEW_MATRIX[2], MODEL_MATRIX[3]);
	m = m * mat4(vec4(length(MODEL_MATRIX[0].xyz), 0, 0, 0), vec4(0, length(MODEL_MATRIX[1].xyz), 0, 0), vec4(0, 0, 1, 0), vec4(0, 0, 0, 1));
	MODELVIEW_MATRIX = VIEW_MATRIX * m;
}
void fragment() {
	vec2 p = UV * vec2(3.4, 2.2) + sira * 7.3 + 20.0;
	float n = fbm(p + vec2(saat * 0.03, 0.0));
	vec2 q = (UV - 0.5) * 2.0;
	float a = smoothstep(1.0, 0.1, length(q)) * smoothstep(0.32, 0.66, n + 0.22 * (1.0 - length(q)));
	float ust = smoothstep(0.75, 0.15, UV.y + (n - 0.5) * 0.6);
	ALBEDO = isik * mix(0.62, 1.08, ust);
	float yakin = smoothstep(5.0, 16.0, -VERTEX.z);
	ALPHA = a * guc * yakin * 0.85;
}
