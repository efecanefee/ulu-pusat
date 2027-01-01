shader_type spatial;
// Yerdeki çeliğin çakması: kameraya dönen dört kollu ince ışık; uzaktan da seçilsin diye mesafeyle büyür.
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
uniform vec3 renk : source_color = vec3(1.0, 0.86, 0.66);
uniform float guc = 1.0;

void vertex() {
	vec3 o = MODEL_MATRIX[3].xyz;
	float boy = clamp(distance(CAMERA_POSITION_WORLD, o) * 0.13, 0.26, 2.6);
	o += normalize(CAMERA_POSITION_WORLD - o) * boy * 0.4;
	o.y += boy * 0.30 * smoothstep(3.0, 9.0, distance(CAMERA_POSITION_WORLD, o));                                                    // alt kolu toprağa gömülmesin
	mat4 m = mat4(INV_VIEW_MATRIX[0] * boy, INV_VIEW_MATRIX[1] * boy, INV_VIEW_MATRIX[2] * boy, vec4(o, 1.0));
	MODELVIEW_MATRIX = VIEW_MATRIX * m;
}

void fragment() {
	vec2 p = (UV - 0.5) * 2.0;
	float r = length(p);
	float kol = exp(-abs(p.y) * 46.0) * exp(-abs(p.x) * 4.2) + exp(-abs(p.x) * 46.0) * exp(-abs(p.y) * 5.5) * 0.75;
	float oz = exp(-r * r * 70.0) + exp(-r * 7.0) * 0.16;
	float an = 0.35 + 0.65 * pow(0.5 + 0.5 * sin(TIME * 2.3), 3.0);      // yavaşça çakıp söner
	ALBEDO = renk * (kol + oz) * an * guc * smoothstep(1.0, 0.6, r) * 1.6;
}
