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


## Menü ekranlarının ortak arka planı: kitap kapağının bulanık hâli + koyu örtü.
static func screen_bg(parent: Control, dim: float = 0.6) -> void:
	var path := "res://assets/ui/kapak_bg.jpg"
	if ResourceLoader.exists(path):
		var pic := TextureRect.new()
		pic.texture = load(path)
		pic.set_anchors_preset(Control.PRESET_FULL_RECT)
		pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
		parent.add_child(pic)
	var shade := ColorRect.new()
	shade.color = Color(0.03, 0.025, 0.03, dim)
	shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(shade)


## Koyu, altın kenarlı panel kutusu.
static func panel_box(bg_alpha: float = 0.78) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.05, 0.035, 0.025, bg_alpha)
	sb.border_color = Color(0.85, 0.66, 0.32, 0.8)
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(10)
	sb.shadow_color = Color(0, 0, 0, 0.45)
	sb.shadow_size = 12
	return sb


## Panel düğümü (yerine ColorRect kullanılan eski kutular için).
static func panel(parent: Control, pos: Vector2, size_px: Vector2, bg_alpha: float = 0.78) -> Panel:
	var p := Panel.new()
	p.position = pos
	p.size = size_px
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.add_theme_stylebox_override("panel", panel_box(bg_alpha))
	parent.add_child(p)
	return p


## Boyun arena resmi (assets/arena/<id>.png|jpg) ya da null.
static func arena_texture(id: String) -> Texture2D:
	for ext in ["png", "jpg"]:
		var path := "res://assets/arena/%s.%s" % [id, ext]
		if ResourceLoader.exists(path):
			return load(path) as Texture2D
	return null


## Resmi dikdörtgeni kaplayacak şekilde ortadan kırparak çizer.
static func draw_cover(ci: CanvasItem, tex: Texture2D, r: Rect2, tint: Color = Color.WHITE) -> void:
	if tex == null:
		return
	var ts := Vector2(tex.get_width(), tex.get_height())
	var k: float = maxf(r.size.x / ts.x, r.size.y / ts.y)
	var src_size: Vector2 = r.size / k
	var src := Rect2((ts - src_size) * 0.5, src_size)
	ci.draw_texture_rect_region(tex, r, src, tint)
