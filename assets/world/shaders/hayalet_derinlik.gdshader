shader_type spatial;
// Hayaletin görünmez ilk geçişi: yalnızca derinlik yazar, böylece gözler ve ağzın içi yüzün arkasından seçilmez.
render_mode unshaded, blend_mix, depth_draw_always, shadows_disabled;
void fragment() {
	ALBEDO = vec3(0.0);
	ALPHA = 0.0;
}
