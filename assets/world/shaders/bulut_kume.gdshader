shader_type spatial;
// Bulut denizinin kabarık kümeleri: her biri kameraya dönen hazır ışıklı resim. r: üstten ışık, g: arkadan sızan ışık, b: dip, a: örtü.
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
uniform sampler2D doku : filter_linear_mipmap, repeat_disable;
uniform vec3 dip : source_color = vec3(0.07, 0.07, 0.14);
uniform vec3 govde : source_color = vec3(0.38, 0.38, 0.58);
uniform vec3 isik : source_color = vec3(1.0, 0.78, 0.56);
uniform vec3 uzak : source_color = vec3(0.42, 0.38, 0.54);
uniform float isik_yonu = -1.0;             // ışığın geldiği z yanı
varying flat vec4 k;
varying float far;
void vertex() {
	k = INSTANCE_CUSTOM;                       // x: karo, y: ayna, z: ton, w: kayma
	vec3 o = MODEL_MATRIX[3].xyz;
	o.x += sin(TIME * 0.021 + k.w * 40.0) * 1.6;
	o.y += sin(TIME * 0.11 + k.w * 90.0) * 0.16;
	vec3 to = CAMERA_POSITION_WORLD - o;
	far = length(to.xz);
	vec3 f = normalize(vec3(to.x, 0.0, to.z));
	vec3 r = vec3(f.z, 0.0, -f.x);
	float sx = length(MODEL_MATRIX[0].xyz), sy = length(MODEL_MATRIX[1].xyz);
	POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(o + r * VERTEX.x * sx + vec3(0.0, VERTEX.y * sy, 0.0), 1.0);
	vec2 u = vec2(k.y > 0.5 ? 1.0 - UV.x : UV.x, UV.y);
	UV = (u * 0.985 + 0.0075 + vec2(mod(k.x, 2.0), floor(k.x / 2.0))) * 0.5;
	UV2 = vec2(UV2.x, 1.0 - (VERTEX.y + 0.5));
}
void fragment() {
	vec4 c = texture(doku, UV);
	vec3 col = mix(dip, govde * (0.80 + 0.40 * k.z), pow(c.r, 0.72));
	col += govde * 0.16 * c.b;
	col += isik * pow(c.g, 1.7) * (0.10 + 0.60 * smoothstep(35.0, 170.0, far));
	col = mix(col, uzak, smoothstep(40.0, 260.0, far) * 0.72);
	ALBEDO = col;
	ALPHA = c.a * smoothstep(4.0, 13.0, far) * smoothstep(1.0, 0.72, UV2.y);
}
