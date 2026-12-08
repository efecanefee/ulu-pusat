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


## Resmi verilen boyuta ortadan kırpıp küçültülmüş yeni bir doku olarak döndürür (önbellekli).
## Büyük resimleri küçük kartlara doğrudan çizmek bazı ekran kartlarında düz gri/beyaz görünüyordu;
## önceden küçültülmüş kopya her yerde aynı görünür.
static var _thumbs := {}


static func cover_thumb(tex: Texture2D, size_px: Vector2) -> Texture2D:
	if tex == null or size_px.x < 2.0 or size_px.y < 2.0:
		return null
	var key := "%s|%d|%d" % [tex.resource_path, int(size_px.x), int(size_px.y)]
	if _thumbs.has(key):
		return _thumbs[key]
	var img: Image = tex.get_image()
	if img == null:
		return tex
	if img.is_compressed():
		img.decompress()
	img.clear_mipmaps()
	var ts := Vector2(img.get_width(), img.get_height())
	var k: float = maxf(size_px.x / ts.x, size_px.y / ts.y)
	var src_size: Vector2 = (size_px / k).floor()
	var src_pos: Vector2 = ((ts - src_size) * 0.5).floor()
	img = img.get_region(Rect2i(Vector2i(src_pos), Vector2i(src_size)))
	img.resize(int(size_px.x), int(size_px.y), Image.INTERPOLATE_CUBIC)
	var out := ImageTexture.create_from_image(img)
	_thumbs[key] = out
	return out


## Kartın arkasına boyun arena resmini çizer (küçültülmüş kopya ile).
static func draw_thumb(ci: CanvasItem, tex: Texture2D, r: Rect2, tint: Color = Color.WHITE) -> void:
	var th := cover_thumb(tex, r.size)
	if th != null:
		ci.draw_texture_rect(th, r, false, tint)


## Altın dolgulu ince değer çubuğu (ProgressBar teması).
static func style_bar(bar: ProgressBar, fill: Color = Color(0.86, 0.68, 0.3)) -> void:
	var bg := StyleBoxFlat.new()
	bg.bg_color = Color(0.03, 0.025, 0.02, 0.85)
	bg.border_color = Color(0.55, 0.42, 0.22, 0.9)
	bg.set_border_width_all(1)
	bg.set_corner_radius_all(4)
	var fg := StyleBoxFlat.new()
	fg.bg_color = fill
	fg.set_corner_radius_all(4)
	fg.border_color = fill.lightened(0.35)
	fg.border_width_top = 2
	bar.add_theme_stylebox_override("background", bg)
	bar.add_theme_stylebox_override("fill", fg)


## Ekranın altındaki düğme sırası: eşit genişlik, eşit aralık, yatayda ortalı.
## items: [[yazı, Callable], ...]. Düğmeleri sırayla döndürür.
static func button_row(parent: Control, items: Array, y: float, width: float = 380.0, gap: float = 28.0,
		height: float = 70.0, font_size: int = 28) -> Array[Button]:
	var out: Array[Button] = []
	var n: int = items.size()
	var total: float = width * n + gap * (n - 1)
	var x: float = (1920.0 - total) * 0.5
	for it in items:
		var b := Button.new()
		b.text = str(it[0])
		b.position = Vector2(x, y)
		b.size = Vector2(width, height)
		b.custom_minimum_size = Vector2(width, height)
		b.clip_text = true
		b.add_theme_font_size_override("font_size", font_size)
		if it.size() > 1 and it[1] is Callable:
			b.pressed.connect(it[1])
		parent.add_child(b)
		out.append(b)
		x += width + gap
	return out
