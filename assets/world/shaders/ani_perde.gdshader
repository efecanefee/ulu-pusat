shader_type canvas_item;
// Hatıranın perdesi: ateş altını bir aydınlık (altin 0-1) ve kenarlarda sıcak kararma (kenar 0-1).
uniform float altin = 0.0;
uniform float kenar = 0.0;
void fragment() {
	float r = length((UV - vec2(0.5, 0.52)) * vec2(1.25, 1.0));
	float g = clamp(altin * 1.9 - r * 0.9 * (1.0 - altin * altin), 0.0, 1.0);      // ortadan yayılır
	g = g * g * (3.0 - 2.0 * g);
	vec3 gold = mix(vec3(1.0, 0.80, 0.46), vec3(0.78, 0.36, 0.10), smoothstep(0.0, 0.8, r));
	float v = kenar * smoothstep(0.42, 0.95, r) * 0.62;
	COLOR = vec4(mix(vec3(0.17, 0.07, 0.02), gold, g / max(g + v * (1.0 - g), 0.001)), g + v * (1.0 - g));
}
