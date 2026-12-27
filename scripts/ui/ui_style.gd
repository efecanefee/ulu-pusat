extends RefCounted
## Oyun içi yazıların okunurluğu: koyu kontur ve büyük duyurular için yarı saydam panel.
## Boyalı arka planların üstünde yazılar kaybolmasın, uzun yazılar ekrandan taşmasın.

const OrnateBox := preload("res://scripts/ui/ornate_box.gd")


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


## Süslü panel kutusu (2.1): deri zemin + koçboynuzu köşeli altın çerçeve. Dokular yoksa eski düz kutu.
static func panel_box(bg_alpha: float = 0.78) -> StyleBox:
	if frame_tex("frame_panel") != null:
		var ob: StyleBox = OrnateBox.new()
		ob.set("frame", frame_tex("frame_panel"))
		ob.set("leather", frame_tex("leather_tile"))
		ob.set("leather_alpha", clampf(bg_alpha + 0.1, 0.0, 1.0))
		ob.set_content_margin_all(40.0)
		return ob
	return flat_panel_box(bg_alpha)


## Eski düz panel kutusu.
static func flat_panel_box(bg_alpha: float = 0.78) -> StyleBoxFlat:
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
	var bg: StyleBox = frame_box("bar_slot", 6.0, true)
	if not (bg is StyleBoxTexture):
		var fb := StyleBoxFlat.new()
		fb.bg_color = Color(0.03, 0.025, 0.02, 0.85)
		fb.border_color = Color(0.55, 0.42, 0.22, 0.9)
		fb.set_border_width_all(1)
		fb.set_corner_radius_all(4)
		bg = fb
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


# ----------------------------------------------------------------------------- süslü tema (2.1)
## Deri zemin + altın kabartma çerçeve (köşelerde koçboynuzu). Dokular assets/ui/frame/ (araç: gen_ui_frames.py).
const FRAME_DIR := "res://assets/ui/frame/"
static var _frame_cache: Dictionary = {}


static func frame_tex(name: String) -> Texture2D:
	if not _frame_cache.has(name):
		var path: String = FRAME_DIR + name + ".png"
		_frame_cache[name] = load(path) if ResourceLoader.exists(path) else null
	return _frame_cache[name]


## 9 dilimli çerçeve kutusu. name: frame_panel / frame_card / frame_card_on / btn_* / bar_slot.
static func frame_box(name: String, margin: float, draw_center: bool = false, content: float = 0.0) -> StyleBox:
	var t: Texture2D = frame_tex(name)
	if t == null:
		return flat_panel_box()
	var sb := StyleBoxTexture.new()
	sb.texture = t
	sb.texture_margin_left = margin
	sb.texture_margin_right = margin
	sb.texture_margin_top = margin
	sb.texture_margin_bottom = margin
	sb.draw_center = draw_center
	if content > 0.0:
		sb.set_content_margin_all(content)
	return sb


## Deri zemin (döşenen doku), alpha ile koyuluğu ayarlanır.
static func draw_leather(ci: CanvasItem, r: Rect2, alpha: float = 1.0, tint: Color = Color.WHITE) -> void:
	var t: Texture2D = frame_tex("leather_tile")
	if t == null:
		ci.draw_rect(r, Color(0.08, 0.055, 0.035, alpha))
		return
	ci.draw_texture_rect(t, r, true, Color(tint.r, tint.g, tint.b, alpha))


## Süslü panel: deri zemin (isteğe bağlı) + üstte altın çerçeve. Çerçeve, sonra eklenen içerikten önce gelir;
## içeriğin üstünde dursun istenirse front_frame ile ayrıca eklenir.
static func ornate_panel(parent: Control, pos: Vector2, size_px: Vector2, leather_alpha: float = 0.92) -> Control:
	var root := Control.new()
	root.position = pos
	root.size = size_px
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.draw.connect(func() -> void:
		var r := Rect2(Vector2(8, 8), size_px - Vector2(16, 16))
		# gölge
		var sh := StyleBoxFlat.new()
		sh.bg_color = Color(0, 0, 0, 0)
		sh.shadow_color = Color(0, 0, 0, 0.55)
		sh.shadow_size = 18
		sh.set_corner_radius_all(6)
		root.draw_style_box(sh, r)
		if leather_alpha > 0.0:
			draw_leather(root, r, leather_alpha)
			# kenarlara doğru koyulaşma
			for i in 10:
				var k: float = float(i) / 10.0
				root.draw_rect(r.grow(-k * 40.0), Color(0, 0, 0, 0.035), false, 4.0)
		root.draw_style_box(frame_box("frame_panel", 64.0), Rect2(Vector2.ZERO, size_px)))
	parent.add_child(root)
	return root


## Yalnız çerçeve (resmin/çizimin ÜSTÜNE): önizleme gibi içeriği çerçeveyle örtmek için.
static func front_frame(parent: Control, pos: Vector2, size_px: Vector2) -> Control:
	var fr := Panel.new()
	fr.position = pos
	fr.size = size_px
	fr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fr.add_theme_stylebox_override("panel", frame_box("frame_panel", 64.0))
	parent.add_child(fr)
	return fr


## Düğmeye süslü deri/altın görünüm.
static func ornate_button(b: Button) -> void:
	if frame_tex("btn_normal") == null:
		return
	b.add_theme_stylebox_override("normal", frame_box("btn_normal", 20.0, true, 10.0))
	b.add_theme_stylebox_override("hover", frame_box("btn_hover", 20.0, true, 10.0))
	b.add_theme_stylebox_override("pressed", frame_box("btn_pressed", 20.0, true, 10.0))
	b.add_theme_stylebox_override("hover_pressed", frame_box("btn_pressed", 20.0, true, 10.0))
	b.add_theme_stylebox_override("focus", frame_box("btn_hover", 20.0, true, 10.0))
	b.add_theme_color_override("font_color", Color(0.93, 0.85, 0.66))
	b.add_theme_color_override("font_hover_color", Color(1.0, 0.93, 0.72))
	b.add_theme_color_override("font_pressed_color", Color(1.0, 0.88, 0.55))
	b.add_theme_color_override("font_outline_color", Color(0.05, 0.03, 0.02))
	b.add_theme_constant_override("outline_size", 6)


## Başlığın altındaki koçboynuzlu ayraç.
static func divider(parent: Control, center_x: float, y: float, width: float = 520.0) -> void:
	var t: Texture2D = frame_tex("divider")
	if t == null:
		return
	var tr_ := TextureRect.new()
	tr_.texture = t
	tr_.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tr_.stretch_mode = TextureRect.STRETCH_SCALE
	tr_.size = Vector2(width, width * t.get_height() / t.get_width())
	tr_.position = Vector2(center_x - width * 0.5, y)
	tr_.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(tr_)


## Süslü değer çubuğu: koyu oluk + altın kenar; dolgu iki tonlu (üstten ışık).
static func draw_stat_bar(ci: CanvasItem, slot: Rect2, a: float, b: float, col: Color) -> void:
	var sb: StyleBox = frame_box("bar_slot", 6.0, true)
	ci.draw_style_box(sb, slot)
	var inner := slot.grow(-2.5)
	var r := Rect2(a, inner.position.y, maxf(b - a, 2.0), inner.size.y)
	var top := col.lightened(0.25)
	var bot := col.darkened(0.35)
	ci.draw_polygon(PackedVector2Array([r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)]),
		PackedColorArray([top, top, bot, bot]))
	ci.draw_line(r.position + Vector2(0, 0.5), Vector2(r.end.x, r.position.y + 0.5), Color(1, 1, 1, 0.35), 1.0)


## Bütün oyunun düğmelerine süslü görünüm (proje temasına yazılır; Settings açılışta çağırır).
static func apply_theme() -> void:
	var th: Theme = ThemeDB.get_project_theme()
	if th == null or frame_tex("btn_normal") == null:
		return
	for t in ["Button", "OptionButton", "MenuButton", "CheckButton"]:
		th.set_stylebox("normal", t, frame_box("btn_normal", 20.0, true, 12.0))
		th.set_stylebox("hover", t, frame_box("btn_hover", 20.0, true, 12.0))
		th.set_stylebox("pressed", t, frame_box("btn_pressed", 20.0, true, 12.0))
		th.set_stylebox("hover_pressed", t, frame_box("btn_pressed", 20.0, true, 12.0))
		th.set_stylebox("focus", t, frame_box("btn_hover", 20.0, true, 12.0))
		var dis: StyleBox = frame_box("btn_normal", 20.0, true, 12.0)
		dis.set("modulate_color", Color(0.6, 0.6, 0.6, 0.7))
		th.set_stylebox("disabled", t, dis)
		th.set_color("font_color", t, Color(0.93, 0.85, 0.66))
		th.set_color("font_hover_color", t, Color(1.0, 0.93, 0.72))
		th.set_color("font_pressed_color", t, Color(1.0, 0.88, 0.55))
		th.set_color("font_focus_color", t, Color(1.0, 0.93, 0.72))
		th.set_color("font_outline_color", t, Color(0.05, 0.03, 0.02))
		th.set_constant("outline_size", t, 6)
	th.set_stylebox("panel", "Panel", panel_box(0.9))
	th.set_stylebox("panel", "PanelContainer", panel_box(0.9))
