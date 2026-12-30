shader_type canvas_item;
// Resim 3D sahneye erir: boya fırça lekeleri hâlinde açılır, kenarlarında ince bir yaldız kalır.
uniform float erime = 0.0;      // 0 = resim, 1 = yalnız 3D
uniform float yakin = 1.0;      // hafif yaklaşma
uniform vec2 oran = vec2(1.0);  // resmin ekrana sığan payı
uniform vec2 orta = vec2(0.5);  // kırpmanın ortası

float r(vec2 p) { return fract(sin(dot(p, vec2(41.3, 289.1))) * 45758.5); }
float g(vec2 p) {
	vec2 i = floor(p), f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(r(i), r(i + vec2(1, 0)), f.x), mix(r(i + vec2(0, 1)), r(i + vec2(1, 1)), f.x), f.y);
}
void fragment() {
	vec2 q = UV * vec2(16.0, 9.0);
	float n = g(q * vec2(0.45, 0.8)) * 0.5 + g(q * vec2(1.1, 2.6) + 7.0) * 0.3 + g(q * vec2(3.0, 9.0) + 3.0) * 0.2;
	float a = 1.0 - smoothstep(n - 0.16, n + 0.02, erime * 1.25 - 0.10);
	vec3 c = texture(TEXTURE, orta + (UV - 0.5) * oran / yakin).rgb;
	float kenar = a * (1.0 - a) * 4.0;
	COLOR = vec4(c + vec3(0.30, 0.19, 0.07) * kenar * 0.5, a);
}
