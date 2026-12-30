shader_type spatial;
// Tündükten inen tozlu ışık: yukarıda parlak, aşağıda ve kenarlarda söner.
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
uniform vec3 renk : source_color = vec3(0.80, 0.88, 1.0);
uniform float guc = 0.42;
void fragment() {
	float kenar = pow(abs(dot(normalize(NORMAL), normalize(VIEW))), 1.6);
	float boy = smoothstep(0.5, 0.05, UV.y) * smoothstep(0.0, 0.03, UV.y);
	float serit = 0.75 + 0.25 * sin(UV.x * 40.0 + sin(TIME * 0.15) * 2.0) * sin(UV.x * 17.0);
	ALBEDO = renk * guc * kenar * boy * serit;
}
