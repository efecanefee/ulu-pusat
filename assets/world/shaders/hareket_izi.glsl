#[compute]
#version 450
// Hareket izi: her nokta, ekran hızı boyunca 12 örnekle yumuşatılır.
layout(local_size_x = 8, local_size_y = 8, local_size_z = 1) in;
layout(rgba16f, set = 0, binding = 0) uniform restrict writeonly image2D hedef;
layout(set = 0, binding = 1) uniform sampler2D renk;
layout(set = 0, binding = 2) uniform sampler2D hiz;
layout(push_constant, std430) uniform P { vec2 boy; float guc; float bos; } p;
void main() {
	ivec2 i = ivec2(gl_GlobalInvocationID.xy);
	if (i.x >= int(p.boy.x) || i.y >= int(p.boy.y)) { return; }
	vec2 uv = (vec2(i) + 0.5) / p.boy;
	if (p.bos > 0.5) { imageStore(hedef, i, textureLod(renk, uv, 0.0)); return; }      // ikinci tur: sonucu geri yaz
	vec2 v = vec2(0.0);
	float en = -1.0;
	for (int y = -1; y <= 1; y++) for (int x = -1; x <= 1; x++) {      // kenarlar da yayılsın: komşulardaki en büyük hız
		vec2 h = textureLod(hiz, uv + vec2(x, y) * 9.0 / p.boy, 0.0).xy;
		float l = dot(h * p.boy, h * p.boy);
		if (l > en) { en = l; v = h; }
	}
	v *= p.guc;
	float uz = length(v * p.boy);
	if (uz > 48.0) { v *= 48.0 / uz; }
	vec4 c = textureLod(renk, uv, 0.0);
	if (uz > 0.8) {
		float ti = fract(52.9829189 * fract(dot(vec2(i), vec2(0.06711056, 0.00583715)))) - 0.5;
		vec4 s = vec4(0.0);
		for (int k = 0; k < 12; k++) { s += min(textureLod(renk, uv + v * ((float(k) + 0.5 + ti) / 12.0 - 0.5), 0.0), vec4(12.0)); }
		c = s / 12.0;
	}
	imageStore(hedef, i, c);
}
