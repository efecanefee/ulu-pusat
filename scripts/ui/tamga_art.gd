extends RefCounted
## Boy tamgaları (damgalar): skor levhası, kavim seçimi ve harita aynı çizimi kullanır.
## Yaklaşık 28x28 birimlik; büyütmek için draw_set_transform ile ölçekle.

static func draw(ci: CanvasItem, c: Vector2, id: String, col: Color, w: float = 3.0) -> void:
	match id:
		"gokturk":  # dağ keçisi boynuzlu "Y"
			ci.draw_line(c + Vector2(0, 12), c + Vector2(0, -2), col, w)
			ci.draw_line(c + Vector2(0, -2), c + Vector2(-9, -12), col, w)
			ci.draw_line(c + Vector2(0, -2), c + Vector2(9, -12), col, w)
			ci.draw_line(c + Vector2(-6, 6), c + Vector2(6, 6), col, w)
		"uygur":
			ci.draw_arc(c, 10.0, 0.0, TAU, 24, col, w)
			ci.draw_line(c + Vector2(0, -14), c + Vector2(0, 14), col, w)
		"hun":  # yay ve ok
			ci.draw_arc(c + Vector2(4, 0), 12.0, PI * 0.6, PI * 1.4, 16, col, w)
			ci.draw_line(c + Vector2(-12, 0), c + Vector2(12, 0), col, w)
			ci.draw_line(c + Vector2(12, 0), c + Vector2(6, -5), col, w)
			ci.draw_line(c + Vector2(12, 0), c + Vector2(6, 5), col, w)
		"kipcak":  # kurt dişi
			ci.draw_polyline(PackedVector2Array([c + Vector2(-12, -8), c + Vector2(-6, 8), c + Vector2(0, -8), c + Vector2(6, 8), c + Vector2(12, -8)]), col, w)
		"pecenek":  # şahin kanadı
			ci.draw_line(c + Vector2(0, 12), c + Vector2(0, -12), col, w)
			ci.draw_line(c + Vector2(0, -4), c + Vector2(-11, -11), col, w)
			ci.draw_line(c + Vector2(0, -4), c + Vector2(11, -11), col, w)
			ci.draw_line(c + Vector2(0, 4), c + Vector2(-8, -2), col, w)
			ci.draw_line(c + Vector2(0, 4), c + Vector2(8, -2), col, w)
		"karluk":  # dağ
			ci.draw_polyline(PackedVector2Array([c + Vector2(-13, 9), c + Vector2(-4, -9), c + Vector2(1, 0), c + Vector2(6, -6), c + Vector2(13, 9)]), col, w)
		"selcuklu":  # Kınık: yay üstünde iki ok
			ci.draw_arc(c + Vector2(0, 6), 11.0, PI * 1.1, PI * 1.9, 16, col, w)
			ci.draw_line(c + Vector2(-4, 10), c + Vector2(-4, -12), col, w)
			ci.draw_line(c + Vector2(4, 10), c + Vector2(4, -12), col, w)
		_:  # Kara Tolun / bilinmeyen: kırık halka
			ci.draw_arc(c, 11.0, 0.3, TAU - 0.3, 24, col, w)
			ci.draw_line(c + Vector2(-6, -6), c + Vector2(6, 6), col, w)
