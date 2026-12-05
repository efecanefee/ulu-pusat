extends RefCounted
## Kavimlerin geçici görünüşü: göğüste kuşak ve başta boyun başlığı.
## Hem savaşçı hem kavim seçim ekranı kullanır. Aşama 9'da gerçek çizimlerle değişecek.


## Gövde merkezli yerel koordinatlarda çizer. h = gövde yarı boyutu (20, 40).
static func draw_gear(ci: CanvasItem, h: Vector2, face: float, headgear: int, acc: Color, body_color: Color) -> void:
	var top: float = -h.y
	var dark: Color = body_color.darkened(0.5)
	# Kuşak (çapraz).
	ci.draw_line(Vector2(-h.x, top + 30.0), Vector2(h.x, top + 58.0), acc, 6.0)
	match headgear:
		0:  # Göktürk: sivri miğfer + sorguç.
			var steel := Color(0.72, 0.74, 0.78)
			ci.draw_colored_polygon(PackedVector2Array([Vector2(-23, top + 2), Vector2(23, top + 2), Vector2(0, top - 30)]), steel)
			ci.draw_line(Vector2(-23, top + 1), Vector2(23, top + 1), acc, 4.0)
			ci.draw_line(Vector2(0, top - 30), Vector2(-face * 10.0, top - 42), acc, 3.0)
		1:  # Hun: geniş kürk börk.
			var fur := Color(0.42, 0.30, 0.19)
			ci.draw_circle(Vector2(0, top - 10), 15.0, acc)
			ci.draw_rect(Rect2(-25, top - 8, 50, 12), fur)
			for i in 6:
				ci.draw_circle(Vector2(-21 + i * 8.4, top + 4), 4.5, fur)
		2:  # Uygur: yuvarlak süslü başlık + altın bant.
			ci.draw_colored_polygon(_arc(Vector2(0, top + 2), 21.0), acc)
			ci.draw_rect(Rect2(-22, top - 4, 44, 6), Color(0.95, 0.8, 0.3))
			ci.draw_circle(Vector2(0, top - 19), 4.0, Color(0.95, 0.8, 0.3))
		3:  # Kıpçak: miğfer + yüz maskesi (göz yarığı).
			var metal := Color(0.70, 0.71, 0.74)
			ci.draw_colored_polygon(_arc(Vector2(0, top + 2), 22.0), metal)
			ci.draw_rect(Rect2(-20, top + 2, 40, 26), metal.lightened(0.1))
			ci.draw_line(Vector2(-16, top + 20), Vector2(16, top + 20), Color(0.08, 0.08, 0.1), 5.0)
			ci.draw_line(Vector2(0, top - 20), Vector2(0, top - 30), acc, 4.0)
		4:  # Peçenek: alın bandı, uçları arkaya savrulur.
			ci.draw_rect(Rect2(-21, top + 6, 42, 6), acc)
			var back := Vector2(-face * 21.0, top + 9)
			ci.draw_line(back, back + Vector2(-face * 16.0, 6.0), acc, 4.0)
			ci.draw_line(back, back + Vector2(-face * 13.0, 12.0), acc, 3.0)
		6:  # Selçuklu: sivri tepeli miğfer, alt kısmına sarık sarılı.
			var steel := Color(0.74, 0.75, 0.80)
			ci.draw_colored_polygon(PackedVector2Array([Vector2(-20, top - 4), Vector2(20, top - 4),
				Vector2(9, top - 22), Vector2(0, top - 36), Vector2(-9, top - 22)]), steel)
			ci.draw_rect(Rect2(-24, top - 6, 48, 10), Color(0.93, 0.91, 0.84))
			ci.draw_line(Vector2(-24, top - 1), Vector2(24, top - 1), acc, 3.0)
			ci.draw_circle(Vector2(0, top - 37), 3.0, acc)
		5:  # Karluk: kalın keçe başlık + gümüş kenar.
			ci.draw_colored_polygon(_arc(Vector2(0, top + 2), 25.0), Color(0.84, 0.79, 0.68))
			ci.draw_rect(Rect2(-26, top - 3, 52, 7), acc)
			ci.draw_rect(Rect2(-26, top - 3, 52, 7), dark, false, 1.5)


## Üst yarım daire çokgeni (miğfer kubbesi).
static func _arc(center: Vector2, r: float) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for i in 13:
		var ang: float = PI + PI * i / 12.0
		pts.append(center + Vector2(cos(ang), sin(ang)) * r)
	return pts


## Seçim ekranı için tam figür: gövde, başlık, göz.
static func draw_figure(ci: CanvasItem, center: Vector2, scale_f: float, headgear: int, acc: Color, body_color: Color) -> void:
	ci.draw_set_transform(center, 0.0, Vector2.ONE * scale_f)
	var h := Vector2(20, 40)
	ci.draw_rect(Rect2(-h, h * 2.0), body_color)
	ci.draw_rect(Rect2(-h, Vector2(40, 10)), body_color.lightened(0.4))
	ci.draw_rect(Rect2(-h, h * 2.0), body_color.darkened(0.5), false, 2.0)
	draw_gear(ci, h, 1.0, headgear, acc, body_color)
	ci.draw_circle(Vector2(9, -20), 4.0, Color(0.05, 0.05, 0.08))
	ci.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
