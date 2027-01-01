shader_type canvas_item;
// Hikâye resmi: ekrana sığan payı kırpılır, çok hafif yaklaşır. 3D sahneye geçiş kararmayla olur (opening_scene.gd painting).
uniform float yakin = 1.0;      // hafif yaklaşma
uniform vec2 oran = vec2(1.0);  // resmin ekrana sığan payı
uniform vec2 orta = vec2(0.5);  // kırpmanın ortası

void fragment() {
	COLOR.rgb = texture(TEXTURE, orta + (UV - 0.5) * oran / yakin).rgb;
}
