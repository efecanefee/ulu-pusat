extends Control
## Bozkır temalı yazı kutusu: koyu füme zemin, eskitilmiş altın/bronz çift çerçeve, köşe süsleri.
## show_step(adım) → metni daktilo gibi harf harf yazar. Yazarken complete() metni anında bitirir.
##   Anlatıcı: italik, ortalı, sıcak gri.   Diyalog: düz, sola yaslı; konuşanın adı portrede yazar
##   (portresi olmayan konuşan için kutunun üstünde küçük ad levhası çıkar).

signal typing_finished

const GOLD := Color("#C89D54")
const BRONZE := Color("#8C6239")
const BG := Color(0.075, 0.062, 0.05, 0.86)
const RECT := Rect2(300, 806, 1320, 220)
const PAD := Vector2(46, 30)
const FONT_SIZE := 30
const LINE_SPACING := 10
## Daktilo hızı (harf / saniye).
const CPS := 58.0

var _panel: Panel
var _text: Label
var _name_plate: Label
var _arrow_t: float = 0.0
var _typing: bool = false
var _tw: Tween
var _italic: FontVariation
var _regular: Font
var _title_font: Font
var _deco: Control


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	position = RECT.position
	size = RECT.size
	_panel = Panel.new()
	_panel.size = size
	_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sb := StyleBoxFlat.new()
	sb.bg_color = BG
	sb.border_color = GOLD
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(3)
	sb.shadow_color = Color(0, 0, 0, 0.55)
	sb.shadow_size = 22
	sb.shadow_offset = Vector2(0, 6)
	_panel.add_theme_stylebox_override("panel", sb)
	add_child(_panel)
	move_child(_panel, 0)

	_regular = get_theme_default_font()
	_italic = FontVariation.new()
	_italic.base_font = _regular
	_italic.variation_transform = Transform2D(Vector2(1, 0), Vector2(0.22, 1), Vector2.ZERO)
	_title_font = load("res://assets/fonts/Cinzel.ttf") if ResourceLoader.exists("res://assets/fonts/Cinzel.ttf") else _regular

	_text = Label.new()
	_text.position = PAD
	_text.size = Vector2(size.x - PAD.x * 2.0, size.y - PAD.y * 2.0)
	_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_text.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_text.visible_characters_behavior = TextServer.VC_CHARS_AFTER_SHAPING
	_text.add_theme_font_size_override("font_size", FONT_SIZE)
	_text.add_theme_constant_override("line_spacing", LINE_SPACING)
	_text.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.75))
	_text.add_theme_constant_override("shadow_offset_x", 2)
	_text.add_theme_constant_override("shadow_offset_y", 2)
	_text.add_theme_constant_override("shadow_outline_size", 3)
	_text.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_text)

	_name_plate = Label.new()
	_name_plate.position = Vector2(PAD.x - 8.0, -46)
	_name_plate.add_theme_font_override("font", _title_font)
	_name_plate.add_theme_font_size_override("font_size", 26)
	_name_plate.add_theme_color_override("font_color", GOLD.lightened(0.15))
	_name_plate.add_theme_constant_override("outline_size", 6)
	_name_plate.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.85))
	_name_plate.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_name_plate.visible = false
	add_child(_name_plate)

	# Çerçeve süsleri en üstte çizilsin (panelin üstüne).
	_deco = Control.new()
	_deco.size = size
	_deco.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_deco.draw.connect(_draw_deco)
	add_child(_deco)


## Metin kutuya sığıyor mu (uzun paragraflar bölünürken kullanılır).
func fits(text: String) -> bool:
	var w: float = size.x - PAD.x * 2.0
	var h: float = _regular.get_multiline_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, w, FONT_SIZE).y
	var lines: float = roundf(h / _regular.get_height(FONT_SIZE))
	return lines * (_regular.get_height(FONT_SIZE) + LINE_SPACING) <= size.y - PAD.y * 2.0 + LINE_SPACING


## show_name: portresi olmayan konuşanın adı kutunun üstünde yazsın.
func show_step(step: Dictionary, show_name: bool) -> void:
	var narrator: bool = str(step.get("type", "narrator")) == "narrator"
	_text.text = str(step.get("text", ""))
	_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER if narrator else HORIZONTAL_ALIGNMENT_LEFT
	_text.add_theme_font_override("font", _italic if narrator else _regular)
	_text.add_theme_color_override("font_color", Color(0.86, 0.82, 0.74) if narrator else Color(0.97, 0.95, 0.9))
	_name_plate.text = str(step.get("speaker", ""))
	_name_plate.visible = show_name and not narrator and _name_plate.text != ""
	_type_out()


func _type_out() -> void:
	if _tw:
		_tw.kill()
	_text.visible_ratio = 0.0
	_typing = true
	var n: int = _text.get_total_character_count()
	_tw = create_tween()
	_tw.tween_property(_text, "visible_ratio", 1.0, maxf(0.15, n / CPS))
	_tw.tween_callback(_done_typing)
	_deco.queue_redraw()


func _done_typing() -> void:
	_typing = false
	typing_finished.emit()
	_deco.queue_redraw()


func is_typing() -> bool:
	return _typing


## Yazıyı anında tamamlar.
func complete() -> void:
	if _tw:
		_tw.kill()
	_text.visible_ratio = 1.0
	_done_typing()


func _process(delta: float) -> void:
	_arrow_t += delta
	if not _typing:
		_deco.queue_redraw()


func _draw_deco() -> void:
	var d0: Control = _deco
	var r := Rect2(Vector2.ZERO, size)
	# İç ince bronz çerçeve.
	d0.draw_rect(r.grow(-8.0), BRONZE, false, 1.5)
	# Köşe süsleri: L biçimli altın köşebent + küçük baklava.
	var k: float = 26.0
	for c in [Vector2(0, 0), Vector2(size.x, 0), Vector2(0, size.y), Vector2(size.x, size.y)]:
		var sx: float = 1.0 if c.x == 0.0 else -1.0
		var sy: float = 1.0 if c.y == 0.0 else -1.0
		var o: Vector2 = c + Vector2(sx, sy) * 4.0
		d0.draw_line(o, o + Vector2(sx * k, 0), GOLD, 3.0)
		d0.draw_line(o, o + Vector2(0, sy * k), GOLD, 3.0)
		var d: Vector2 = c + Vector2(sx, sy) * 14.0
		d0.draw_colored_polygon(PackedVector2Array([d + Vector2(0, -5), d + Vector2(5, 0), d + Vector2(0, 5), d + Vector2(-5, 0)]), GOLD)
	# Üst ve alt kenarın ortasında küçük süs.
	for y in [0.0, size.y]:
		var m := Vector2(size.x * 0.5, y)
		d0.draw_colored_polygon(PackedVector2Array([m + Vector2(0, -7), m + Vector2(12, 0), m + Vector2(0, 7), m + Vector2(-12, 0)]), GOLD)
		d0.draw_colored_polygon(PackedVector2Array([m + Vector2(0, -3), m + Vector2(5, 0), m + Vector2(0, 3), m + Vector2(-5, 0)]), BG)
	# Yazı bitince sağ altta "devam" oku.
	if not _typing:
		var b: float = sin(_arrow_t * 4.0) * 3.0
		var a := Vector2(size.x - 34.0, size.y - 24.0 + b)
		d0.draw_colored_polygon(PackedVector2Array([a + Vector2(-8, -5), a + Vector2(8, -5), a + Vector2(0, 5)]), GOLD)
