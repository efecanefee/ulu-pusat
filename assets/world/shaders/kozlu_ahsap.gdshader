shader_type spatial;
// Yanan çadırın ağacı: kömürleşmiş, çatlaklarından ve uçlarından kor sızar.
uniform float sicak = 1.0;
uniform vec3 kor_rengi : source_color = vec3(1.0, 0.24, 0.035);
varying vec3 yer;
float hash(vec3 p) {
	ivec3 i = ivec3(floor(p));
	uint n = uint(i.x) * 1597334677u ^ uint(i.y) * 3812015801u ^ uint(i.z) * 2798796415u;
	n = (n ^ (n >> 16u)) * 2246822519u;
	n ^= n >> 13u;
	return float(n & 16777215u) / 16777216.0;
}
float vn(vec3 x) {
	vec3 i = floor(x), f = fract(x);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(hash(i), hash(i + vec3(1, 0, 0)), f.x), mix(hash(i + vec3(0, 1, 0)), hash(i + vec3(1, 1, 0)), f.x), f.y),
		mix(mix(hash(i + vec3(0, 0, 1)), hash(i + vec3(1, 0, 1)), f.x), mix(hash(i + vec3(0, 1, 1)), hash(i + vec3(1, 1, 1)), f.x), f.y), f.z);
}
void vertex() { yer = VERTEX; }
void fragment() {
	float a = vn(yer * 5.0) * 0.6 + vn(yer * 21.0) * 0.4;
	float c = 1.0 - smoothstep(0.0, 0.10, abs(vn(yer * vec3(34.0, 17.0, 34.0)) - 0.5));
	float nefes = 0.65 + 0.35 * sin(TIME * 1.3 + vn(yer * 3.0) * 12.0);
	ALBEDO = mix(vec3(0.010, 0.008, 0.008), vec3(0.10, 0.09, 0.085), smoothstep(0.6, 0.9, a) * 0.6);
	float uz = smoothstep(4.0, 16.0, -VERTEX.z);             // uzakta çatlaklar tek tek kıvılcımlanmaz, ince bir kızıllık kalır
	EMISSION = kor_rengi * mix(c * 2.2 + 0.25, 0.42, uz) * smoothstep(0.46, 0.70, a) * nefes * sicak * 1.7;
	ROUGHNESS = 1.0;
	SPECULAR = 0.1;
}
