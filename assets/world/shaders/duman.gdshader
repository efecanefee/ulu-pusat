shader_type spatial;
// Duman parçacığı: kabarık kümelerin hazır ışıklı resmi. Renk parçacıktan gelir; yere ve çadırlara girerken yumuşar, kameraya yaklaşınca erir.
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
uniform sampler2D doku : filter_linear_mipmap, repeat_disable;
uniform sampler2D derinlik : hint_depth_texture, filter_nearest, repeat_disable;
uniform vec3 alt_isik : source_color = vec3(0.0);      // alttan vuran ateş
varying flat float no;
varying vec2 eg;
void vertex() {
	no = float(INSTANCE_ID);
	float a = INSTANCE_CUSTOM.x;
	vec3 r = normalize(INV_VIEW_MATRIX[0].xyz), u = normalize(INV_VIEW_MATRIX[1].xyz);
	vec2 v = mat2(vec2(cos(a), sin(a)), vec2(-sin(a), cos(a))) * VERTEX.xy;
	eg = vec2(sin(a), cos(a));
	float s = length(MODEL_MATRIX[0].xyz);
	POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(MODEL_MATRIX[3].xyz + (r * v.x + u * v.y) * s, 1.0);
	VERTEX = (inverse(MODEL_MATRIX) * vec4(MODEL_MATRIX[3].xyz + (r * v.x + u * v.y) * s, 1.0)).xyz;
}
void fragment() {
	vec2 u = (UV * 0.97 + 0.015 + vec2(mod(no, 2.0), mod(floor(no * 0.5), 2.0))) * 0.5;
	vec4 c = texture(doku, u);
	float yuk = dot(UV - 0.5, -eg) + 0.5;                  // dönmüş kümede yukarısı
	float ham = texture(derinlik, SCREEN_UV).r;
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
	ham = ham * 2.0 - 1.0;
#endif
	vec4 v = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, ham, 1.0);
	float far = -VERTEX.z;
	float yum = clamp((VERTEX.z - v.z / v.w) / 1.2, 0.0, 1.0) * smoothstep(0.5, 2.4, far);
	float k = smoothstep(1.0, 0.30, length(UV - 0.5) * 2.0);      // küme kartın kenarına varmadan erir
	vec3 renk = COLOR.rgb;
#if CURRENT_RENDERER != RENDERER_COMPATIBILITY
	renk = pow(renk, vec3(2.0));                            // parçacık rengi ekran rengi olarak verilir
#endif
	ALBEDO = renk * (0.50 + 0.85 * c.r) + alt_isik * smoothstep(0.75, 0.1, yuk) * (0.35 + c.g);
	ALPHA = c.a * COLOR.a * yum * k;
}
