extends Control
## Öğrenilen hareketin sayfası: ne yapar, zayıf anı, karşılığı (move_quest.gd). leather: kâğıt yerine deri.

const BLOOD := Color(0.55, 0.16, 0.08)

var leather: bool = false


static func make(p: Dictionary, on_leather: bool = false) -> Control:
	var page: Control = (load("res://scripts/ui/notebook_page.gd") as GDScript).new()
	page.leather = on_leather
	page.position = Vector2(510, 170)
	page.size = Vector2(900, 700)
	page._ink(page.tr(p["title"]), 60, 60, true)
	var y: float = 190.0
	for part: Array in [["Ne yapar", p["does"]], ["Zayıf anı", p["weak"]], ["Karşılığı", p["answer"]]]:
		page._ink(page.tr(part[0]), y, 32, false, BLOOD)
		page._ink(page.tr(part[1]), y + 42.0, 32)
		y += 142.0
	page._ink(page.tr(p["note"]), 602.0, 26, true, Color(0.36, 0.25, 0.14))
	return page


func _ink(text: String, y: float, font: int, center: bool = false, col: Color = Color(0.17, 0.11, 0.07)) -> void:
	var l := Label.new()
	l.text = text
	l.position = Vector2(80, y)
	l.size = Vector2(740, 90)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER if center else HORIZONTAL_ALIGNMENT_LEFT
	l.add_theme_font_size_override("font_size", font)
	l.add_theme_color_override("font_color", col)
	l.add_theme_constant_override("outline_size", 0)           # mürekkep: menü yazılarının koyu konturu olmasın
	l.add_theme_color_override("font_shadow_color", Color.TRANSPARENT)
	add_child(l)


func _draw() -> void:
	var r := Rect2(Vector2.ZERO, size)
	if leather:
		_hide_sheet(r)
		return
	draw_rect(Rect2(r.position + Vector2(10, 14), r.size), Color(0, 0, 0, 0.45))
	draw_rect(r, Color(0.86, 0.76, 0.57))
	for i in 26:                                      # kâğıdın lifleri
		var y: float = 14.0 + i * 26.5
		draw_line(Vector2(8, y), Vector2(r.size.x - 8, y + 5.0 * sin(i * 2.3)), Color(0.62, 0.48, 0.29, 0.10), 5.0)
	draw_rect(r.grow(-22), Color(BLOOD, 0.75), false, 3.0)
	draw_rect(r.grow(-30), Color(BLOOD, 0.35), false, 1.0)
	draw_line(Vector2(250, 158), Vector2(650, 158), Color(BLOOD, 0.7), 2.0)


## Kenarı düzgün kesilmemiş, dikiş delikli deri.
func _hide_sheet(r: Rect2) -> void:
	var edge := PackedVector2Array()
	for i in 72:
		var t: float = i / 18.0
		var k: float = fposmod(t, 1.0)
		var p: Vector2 = [Vector2(k, 0), Vector2(1, k), Vector2(1.0 - k, 1), Vector2(0, 1.0 - k)][int(t)] * r.size
		var out: Vector2 = (p - r.size * 0.5).normalized()
		edge.append(p + out * (9.0 * sin(i * 1.7) + 7.0 * sin(i * 0.61 + 1.0)))
	var shade := PackedVector2Array()
	for p in edge:
		shade.append(p + Vector2(11, 15))
	draw_colored_polygon(shade, Color(0, 0, 0, 0.45))
	draw_colored_polygon(edge, Color(0.74, 0.58, 0.40))
	for i in 5:                                        # derinin açık ortası
		draw_rect(r.grow(-26.0 * (i + 1)), Color(0.90, 0.76, 0.56, 0.11))
	edge.append(edge[0])
	draw_polyline(edge, Color(0.34, 0.21, 0.12), 4.0, true)
	for i in 36:
		var a: Vector2 = edge[i * 2].lerp(r.size * 0.5, 0.045)
		draw_circle(a, 3.2, Color(0.22, 0.13, 0.08))
	draw_line(Vector2(250, 158), Vector2(650, 158), Color(BLOOD, 0.7), 2.0)
