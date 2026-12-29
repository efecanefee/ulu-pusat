extends Control
## Maç konuşmaları için sabit yazı kutusu: konuşanın adı + sözü. Savaşçıların üstünde gezmez, okunur.
## TalkBox.show_line(ebeveyn, taraf, ad, söz, renk, sn). Taraf: 0 sol kenar, 1 sağ kenar, 2 alt orta (maç öncesi).
## Gerçek zamanla söner (ağır çekimden etkilenmez).

const UiStyle := preload("res://scripts/ui/ui_style.gd")

const SIDE_W := 520.0
const CENTER_W := 980.0

var _left: float = 0.0
var _total: float = 1.0
var _last_ms: int = 0
var _name: Label
var _text: Label
var _hint: Label
var _panel: Panel


static func show_line(parent: Node, side: int, who: String, msg: String, col: Color, secs: float, hint: String = "") -> Control:
	if parent == null or msg == "":
		return null
	var key := "TalkBox%d" % side
	var b: Control = parent.get_node_or_null(key)
	if b == null:
		b = (load("res://scripts/ui/talk_box.gd") as GDScript).new()
		b.name = key
		parent.add_child(b)
	b.call("_show", side, who, msg, col, secs, hint)
	return b


## Konuşma süresi: metnin uzunluğuna göre (okumaya yetsin).
static func read_time(msg: String) -> float:
	return clampf(1.8 + msg.length() * 0.05, 2.8, 6.5)


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_panel = Panel.new()
	_panel.add_theme_stylebox_override("panel", UiStyle.panel_box(0.86))
	_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_panel)
	_name = Label.new()
	_name.add_theme_font_size_override("font_size", 22)
	UiStyle.outline(_name, 6)
	add_child(_name)
	_text = Label.new()
	_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_text.add_theme_color_override("font_color", Color(0.97, 0.93, 0.84))
	UiStyle.outline(_text, 5)
	add_child(_text)
	_hint = Label.new()
	_hint.add_theme_font_size_override("font_size", 17)
	_hint.add_theme_color_override("font_color", Color(0.85, 0.78, 0.6, 0.85))
	_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	add_child(_hint)
	visible = false


func _show(side: int, who: String, msg: String, col: Color, secs: float, hint: String) -> void:
	var w: float = CENTER_W if side == 2 else SIDE_W
	var fs: int = 28 if side == 2 else 23
	var pad := 24.0
	_name.text = UiStyle.upper(who)
	_name.add_theme_color_override("font_color", col.lightened(0.35))
	_name.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT if side == 1 else HORIZONTAL_ALIGNMENT_LEFT
	_text.text = msg
	_text.add_theme_font_size_override("font_size", fs)
	_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT if side == 1 else HORIZONTAL_ALIGNMENT_LEFT
	_hint.text = hint
	_hint.visible = hint != ""
	# Yükseklik: etiketin kendi satır sayısından (kelime kaydırmalı).
	_text.size = Vector2(w - pad * 2.0, 10.0)
	var text_h: float = maxf(1, _text.get_line_count()) * float(_text.get_line_height()) + 4.0
	var h: float = pad + 30.0 + text_h + pad + (24.0 if hint != "" else 0.0)
	size = Vector2(w, h)
	match side:
		0:
			position = Vector2(40.0, 210.0)
		1:
			position = Vector2(1920.0 - 40.0 - w, 210.0)
		_:
			position = Vector2((1920.0 - w) * 0.5, 1080.0 - 190.0 - h)
	_panel.position = Vector2.ZERO
	_panel.size = size
	_name.position = Vector2(pad, pad - 4.0)
	_name.size = Vector2(w - pad * 2.0, 30.0)
	_text.position = Vector2(pad, pad + 28.0)
	_text.size = Vector2(w - pad * 2.0, text_h)
	_hint.position = Vector2(pad, h - pad - 22.0)
	_hint.size = Vector2(w - pad * 2.0, 22.0)
	_left = secs
	_total = secs
	_last_ms = Time.get_ticks_msec()
	visible = true
	modulate.a = 0.0


func hide_now() -> void:
	_left = 0.0
	visible = false


func is_showing() -> bool:
	return _left > 0.0


func _process(_delta: float) -> void:
	var now := Time.get_ticks_msec()
	var dt: float = (now - _last_ms) / 1000.0
	_last_ms = now
	if _left <= 0.0:
		visible = false
		return
	_left -= dt
	modulate.a = clampf(minf(_left, _total - _left) * 5.0, 0.0, 1.0)
