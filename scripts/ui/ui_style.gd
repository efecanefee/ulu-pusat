extends RefCounted
## Oyun içi yazıların okunurluğu: koyu kontur ve büyük duyurular için yarı saydam panel.
## Boyalı arka planların üstünde yazılar kaybolmasın, uzun yazılar ekrandan taşmasın.


## Yazıya koyu kontur ve gölge verir.
static func outline(lb: Label, size: int = 7) -> void:
	lb.add_theme_constant_override("outline_size", size)
	lb.add_theme_color_override("font_outline_color", Color(0.02, 0.015, 0.01, 0.9))
	lb.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.55))
	lb.add_theme_constant_override("shadow_offset_x", 2)
	lb.add_theme_constant_override("shadow_offset_y", 3)


## Büyük duyuru (kazandın, ders tamam...): ekranın ortasında, satır kaydırmalı, koyu panelli.
static func banner(lb: Label, font_size: int = 56, width: float = 1400.0) -> void:
	lb.position = Vector2((1920.0 - width) * 0.5, 300.0)
	lb.size = Vector2(width, 0.0)
	lb.custom_minimum_size = Vector2(width, 0.0)
	lb.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	lb.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lb.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	lb.add_theme_font_size_override("font_size", font_size)
	outline(lb, 8)
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.05, 0.035, 0.025, 0.78)
	sb.border_color = Color(0.85, 0.66, 0.32, 0.9)
	sb.set_border_width_all(2)
	sb.border_width_bottom = 3
	sb.set_corner_radius_all(10)
	sb.content_margin_left = 40
	sb.content_margin_right = 40
	sb.content_margin_top = 22
	sb.content_margin_bottom = 22
	sb.shadow_color = Color(0, 0, 0, 0.5)
	sb.shadow_size = 14
	lb.add_theme_stylebox_override("normal", sb)
	# Yükseklik yazıya göre büyür; dikeyde ortalı kalsın.
	lb.grow_vertical = Control.GROW_DIRECTION_BOTH
	lb.resized.connect(func() -> void:
		lb.position.y = 430.0 - lb.size.y * 0.5
		lb.pivot_offset = lb.size * 0.5)
