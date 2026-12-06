extends RefCounted
## Kavimlerin geçici görünüşü: göğüste kuşak ve başta boyun başlığı.
## FighterArt (savaşçı çizimi) kullanır. Aşama 9'da gerçek çizimlerle değişecek.


## Gövde merkezli yerel koordinatlarda çizer. h = gövde yarı boyutu (20, 40).
static func draw_gear(ci: CanvasItem, h: Vector2, face: float, headgear: int, acc: Color, body_color: Color, sash: bool = true) -> void:
	var top: float = -h.y
	var dark: Color = body_color.darkened(0.5)
	# Kuşak (çapraz).
	if sash:
		ci.draw_line(Vector2(-h.x, top + 25.0), Vector2(h.x, top + 48.0), acc, 5.0)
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
			ci.draw_line(Vector2(-16, top + 15), Vector2(16, top + 15), Color(0.08, 0.08, 0.1), 6.0)
			ci.draw_line(Vector2(0, top - 20), Vector2(0, top - 30), acc, 4.0)
		4:  # Peçenek: alın bandı, uçları arkaya savrulur.
			ci.draw_rect(Rect2(-21, top + 6, 42, 6), acc)
			var back := Vector2(-face * 21.0, top + 9)
			ci.draw_line(back, back + Vector2(-face * 16.0, 6.0), acc, 4.0)
			ci.draw_line(back, back + Vector2(-face * 13.0, 12.0), acc, 3.0)
		6:  # Selçuklu: yuvarlak-sivri miğfer, tepede kanat açmış çakır kuşu (Kınık ongunu), arkada saç örgüsü.
			var steel := Color(0.74, 0.75, 0.80)
			var hair := Color(0.12, 0.09, 0.07)
			var back := Vector2(-face * 18.0, top + 4)
			ci.draw_line(back, back + Vector2(-face * 4.0, 18.0), hair, 5.0)
			ci.draw_line(back + Vector2(-face * 4.0, 18.0), back + Vector2(-face * 2.0, 34.0), hair, 4.0)
			ci.draw_colored_polygon(PackedVector2Array([Vector2(-22, top + 2), Vector2(22, top + 2),
				Vector2(18, top - 12), Vector2(8, top - 24), Vector2(0, top - 30), Vector2(-8, top - 24),
				Vector2(-18, top - 12)]), steel)
			ci.draw_line(Vector2(-22, top + 1), Vector2(22, top + 1), acc, 4.0)
			# Çakır kuşu: gövde ve açık kanatlar.
			var bird := Color(0.55, 0.42, 0.25)
			var c := Vector2(0, top - 34)
			ci.draw_colored_polygon(PackedVector2Array([c, c + Vector2(-16, -10), c + Vector2(-12, -2), c + Vector2(-4, 2)]), bird)
			ci.draw_colored_polygon(PackedVector2Array([c, c + Vector2(16, -10), c + Vector2(12, -2), c + Vector2(4, 2)]), bird)
			ci.draw_circle(c + Vector2(0, -2), 3.5, bird.darkened(0.2))
		7:  # Kurt başlı miğfer (Göktürk teçhizatı; oyun için tasarlandı): sivri miğfer, tepede kurt başı.
			var steel := Color(0.72, 0.74, 0.78)
			var fur := Color(0.45, 0.42, 0.40)
			ci.draw_colored_polygon(PackedVector2Array([Vector2(-23, top + 2), Vector2(23, top + 2), Vector2(0, top - 22)]), steel)
			ci.draw_line(Vector2(-23, top + 1), Vector2(23, top + 1), acc, 4.0)
			var hc := Vector2(0, top - 26)
			ci.draw_circle(hc, 9.0, fur)
			ci.draw_colored_polygon(PackedVector2Array([hc + Vector2(face * 6, -3), hc + Vector2(face * 20, 2), hc + Vector2(face * 6, 6)]), fur)
			ci.draw_colored_polygon(PackedVector2Array([hc + Vector2(-6, -6), hc + Vector2(-3, -17), hc + Vector2(0, -7)]), fur.darkened(0.2))
			ci.draw_colored_polygon(PackedVector2Array([hc + Vector2(1, -7), hc + Vector2(5, -17), hc + Vector2(7, -5)]), fur.darkened(0.2))
			ci.draw_circle(hc + Vector2(face * 4, -2), 1.8, Color(0.95, 0.8, 0.3))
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

