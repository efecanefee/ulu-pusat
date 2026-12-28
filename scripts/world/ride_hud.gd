extends CanvasLayer
## Yolculuk ekranı: atın nefesi, Kayra'nın dayanıklılığı, köye kalan yol ve kararma perdesi.

const UiStyle := preload("res://scripts/ui/ui_style.gd")

var _breath: ProgressBar
var _left: Label
var _pips: Array[Panel] = []
var _black: ColorRect


func _ready() -> void:
	layer = 4
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)
	_text(root, Vector2(60, 954), "Atın nefesi")
	_breath = ProgressBar.new()
	_breath.position = Vector2(60, 1006)
	_breath.size = Vector2(340, 20)
	_breath.show_percentage = false
	_breath.max_value = 1.0
	_breath.step = 0.001
	UiStyle.style_bar(_breath)
	root.add_child(_breath)
	_left = _text(root, Vector2(1460, 984), "")
	_left.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	for i in 3:
		var p := Panel.new()
		var sb := StyleBoxFlat.new()
		sb.bg_color = Color(0.80, 0.18, 0.12)
		sb.border_color = Color(1.0, 0.8, 0.45)
		sb.set_border_width_all(2)
		sb.set_corner_radius_all(4)
		p.add_theme_stylebox_override("panel", sb)
		p.position = Vector2(430 + i * 38, 1000)
		p.size = Vector2(26, 26)
		p.pivot_offset = Vector2(13, 13)
		p.rotation = PI / 4
		root.add_child(p)
		_pips.append(p)
	_black = ColorRect.new()
	_black.set_anchors_preset(Control.PRESET_FULL_RECT)
	_black.color = Color(0.02, 0.015, 0.01, 1.0)
	_black.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(_black)


func _text(root: Control, pos: Vector2, t: String) -> Label:
	var l := Label.new()
	l.position = pos
	l.size = Vector2(400, 44)
	l.text = t
	l.add_theme_font_size_override("font_size", 38)
	l.add_theme_color_override("font_color", Color(1.0, 0.92, 0.75))
	UiStyle.outline(l)
	root.add_child(l)
	return l


func show_state(breath: float, tired: bool, lives: int, chased: bool, metres: float) -> void:
	_breath.value = breath
	_breath.modulate = Color(1.0, 0.45, 0.35) if tired else Color.WHITE
	for i in _pips.size():
		_pips[i].visible = chased
		_pips[i].modulate.a = 1.0 if i < lives else 0.2
	_left.text = tr("Köye %d m") % int(ceilf(maxf(0.0, metres) / 10.0) * 10.0)


## Yalnızca kararma perdesi kalsın (at sürülmeyen sahnelerde).
func only_curtain() -> void:
	for c: CanvasItem in _black.get_parent().get_children():
		c.visible = c == _black


## Perde iniyor ya da kapalı.
func dark() -> bool:
	return _black.color.a > 0.6


## Ekranı karartır (1) ya da açar (0).
func fade(to: float, time: float) -> Tween:
	var tw := create_tween()
	tw.tween_property(_black, "color:a", to, time)
	return tw
