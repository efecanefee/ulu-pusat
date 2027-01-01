shader_type spatial;
// Ateş alevi: akışkan benzetiminden çıkmış 64 kare (bozkir.py alev), kameraya dönen düzlemde akar. Isı renge çevrilir: dipte saydam mavi, içte sarı, uçta kızıl.
render_mode unshaded, blend_premul_alpha, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;

instance uniform float sira = 0.0;
uniform sampler2D kareler : filter_linear_mipmap, repeat_disable;
uniform sampler2D derinlik : hint_depth_texture, filter_nearest, repeat_disable;
uniform vec3 dip : source_color = vec3(1.0, 0.35, 0.05);
uniform vec3 oz : source_color = vec3(1.0, 0.82, 0.42);

void vertex() {
	// yalnızca dikey eksende kameraya döner
	vec3 o = MODEL_MATRIX[3].xyz;
	vec3 d = CAMERA_POSITION_WORLD - o;
	vec2 n = normalize(d.xz + vec2(0.0001));
	float sx = length(MODEL_MATRIX[0].xyz), sy = length(MODEL_MATRIX[1].xyz);
	mat4 m = mat4(vec4(n.y * sx, 0, -n.x * sx, 0), vec4(0, sy, 0, 0), vec4(n.x, 0, n.y, 0), vec4(o, 1));
	MODELVIEW_MATRIX = VIEW_MATRIX * m;
}

float al(vec2 uv, float k) {
	k = mod(floor(k), 64.0);
	uv = clamp(uv, vec2(0.012), vec2(0.988));
	return textureLod(kareler, (uv + vec2(mod(k, 8.0), floor(k / 8.0))) / 8.0, 0.0).r;
}

void fragment() {
	vec2 uv = UV;
	if (mod(floor(sira), 2.0) > 0.5) { uv.x = 1.0 - uv.x; }      // her dil ayrı görünsün
	float y = 1.0 - uv.y;
	float k = TIME * (22.0 + mod(sira, 3.0) * 2.0) + sira * 17.0;
	float t = mix(al(uv, k), al(uv, k + 1.0), fract(k));
	float ham = texture(derinlik, SCREEN_UV).r;
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
	ham = ham * 2.0 - 1.0;
#endif
	vec4 v = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, ham, 1.0);
	float yumusak = clamp((VERTEX.z - v.z / v.w) / 0.06, 0.0, 1.0);       // odunu keserken çizgi yapmaz
	float a = smoothstep(0.03, 0.42, t) * yumusak * smoothstep(0.0, 0.11, y);
	vec3 c = mix(dip * vec3(0.62, 0.34, 0.25), dip, smoothstep(0.10, 0.42, t));
	c = mix(c, oz, smoothstep(0.42, 0.95, t));
	c = mix(c, c * vec3(1.0, 0.70, 0.42), 0.55 * (1.0 - smoothstep(0.55, 0.95, t)));      // kenarlar kızıl kalır, orta bembeyaz patlamaz
	c *= mix(0.60, 1.42, smoothstep(0.10, 0.90, t));
	ALBEDO = c * a;
	ALPHA = a * 0.42;
}
