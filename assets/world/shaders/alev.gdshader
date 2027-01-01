shader_type spatial;
// Ateş alevi: kameraya dönen düzlem, gürültüyle yukarı akan ışık.
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled;

instance uniform float sira = 0.0;
uniform vec3 dip : source_color = vec3(1.0, 0.35, 0.05);
uniform vec3 oz : source_color = vec3(1.0, 0.82, 0.42);

float rast(vec2 p) {                                              // tam sayılarla: sin() ekran kartında komşu noktalarda farklı çıkıp göğü yırtıyordu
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

void vertex() {
	// yalnızca dikey eksende kameraya döner
	vec3 o = MODEL_MATRIX[3].xyz;
	vec3 d = CAMERA_POSITION_WORLD - o;
	vec2 n = normalize(d.xz + vec2(0.0001));
	mat4 m = mat4(vec4(n.y, 0, -n.x, 0), vec4(0, 1, 0, 0), vec4(n.x, 0, n.y, 0), vec4(o, 1));
	MODELVIEW_MATRIX = VIEW_MATRIX * m;
}

void fragment() {
	float y = 1.0 - UV.y;
	float t = TIME * 1.7 + sira;
	float n = gur(vec2(UV.x * 3.4 + sira, y * 2.6 - t * 1.5)) * 0.62 + gur(vec2(UV.x * 7.5 - sira, y * 5.5 - t * 2.6)) * 0.38;
	float x = (UV.x - 0.5) * 2.0 + (n - 0.5) * 0.75 * y;
	float en = mix(0.62, 0.05, pow(y, 0.85)) * smoothstep(0.0, 0.10, y);
	float k = smoothstep(en, en * 0.25, abs(x)) * smoothstep(1.0, 0.35, y + (n - 0.5) * 0.9);
	k *= 0.55 + 0.75 * n;
	vec3 c = mix(dip, oz, smoothstep(0.35, 0.95, k * (1.15 - y * 0.6)));
	ALBEDO = c * k * 2.6;
	ALPHA = clamp(k, 0.0, 1.0);
}
