shader_type spatial;
// Uzak sıradağlar: kaya, yamaç tozu ve uzaklığın mavisi; güneş alan yüz sıcak, gölgede kalan soğuk.
render_mode cull_disabled, specular_disabled;
uniform vec3 kaya : source_color = vec3(0.36, 0.26, 0.20);
uniform vec3 yamac : source_color = vec3(0.52, 0.38, 0.27);
uniform vec3 hava : source_color = vec3(0.62, 0.53, 0.52);
uniform float pus = 0.42;
varying float yuk;
varying float egim;
void vertex() { yuk = UV2.x; egim = UV2.y; }
void fragment() {
	vec3 c = mix(yamac, kaya, smoothstep(0.25, 0.75, egim));
	c *= 0.86 + 0.28 * COLOR.r;
	float a = pus * (1.0 - 0.55 * yuk);
	ALBEDO = c * (1.0 - a);
	EMISSION = hava * a * 0.55;
	ROUGHNESS = 1.0;
}
