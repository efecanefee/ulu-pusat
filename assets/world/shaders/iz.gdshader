shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_disabled, shadows_disabled;
// Tek nal izi. INSTANCE_CUSTOM.x = basıldığı an, y = derinlik, z = ömür (sn).
uniform sampler2D iz : filter_linear_mipmap, repeat_disable;
uniform float simdi = 0.0;
uniform vec3 renk : source_color = vec3(0.27, 0.175, 0.105);
varying float guc;
void vertex() {
	float yas = simdi - INSTANCE_CUSTOM.x;
	guc = INSTANCE_CUSTOM.y * (1.0 - smoothstep(0.65, 1.0, yas / max(INSTANCE_CUSTOM.z, 0.1)));
	float uzak = length((MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).xyz);
	guc *= 1.0 - smoothstep(26.0, 38.0, uzak);
	if (guc < 0.01) VERTEX = vec3(0.0);
}
void fragment() {
	vec4 t = texture(iz, UV);
	vec2 n = t.rg * 2.0 - 1.0;
	NORMAL_MAP = vec3(n * 0.5 + 0.5, 1.0);
	NORMAL_MAP_DEPTH = 1.0;
	ALBEDO = renk * mix(1.7, 0.5, t.b);
	ROUGHNESS = 1.0;
	SPECULAR = 0.1;
	ALPHA = clamp(t.a * (0.30 + 1.3 * (abs(n.x) + abs(n.y)) + t.b), 0.0, 0.95) * guc;
}
