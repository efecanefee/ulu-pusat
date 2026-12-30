extends CanvasLayer
## Yürürken ya da at üstünde söylenen sözler: ekranın altında hep aynı yerde duran kutu. Solda konuşanın yüzü, üstte adı.
## Baş üstü yazıları (balloon.gd) sözü buraya gönderir; aynı anda tek kişi konuşur.

const UiStyle := preload("res://scripts/ui/ui_style.gd")
const GROUP := "altyazi"
const AT := Rect2(560, 922, 1080, 132)
const FACE := 108.0

var _box: Panel
var _name: Label
var _text: Label
var _frame: Panel
var _face: TextureRect
var _by: Object                    # sözü gösterilen yazı


static func of(tree: SceneTree) -> CanvasLayer:
	var n: Node = tree.get_first_node_in_group(GROUP)
	if n == null or n.is_queued_for_deletion():
		n = load("res://scripts/world/subtitle.gd").new()
		tree.current_scene.add_child(n)
	return n


func _init() -> void:
	add_to_group(GROUP)
	layer = 4
	var root := Control.new()
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)
	_box = UiStyle.panel(root, AT.position, AT.size, 0.80)
	_name = _label(34, Color(1.0, 0.84, 0.46))
	_text = _label(38, Color(0.98, 0.95, 0.89))
	_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_frame = Panel.new()
	var rim := StyleBoxFlat.new()
	rim.bg_color = Color(0.05, 0.04, 0.035)
	rim.border_color = Color(0.72, 0.54, 0.27)
	rim.set_border_width_all(3)
	rim.set_corner_radius_all(8)
	_frame.add_theme_stylebox_override("panel", rim)
	_frame.position = Vector2(12, 12)
	_frame.size = Vector2.ONE * FACE
	_box.add_child(_frame)
	_face = TextureRect.new()
	_face.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_face.position = Vector2.ONE * 4
	_face.size = Vector2.ONE * (FACE - 8.0)
	_frame.add_child(_face)
	visible = false


func _label(font: int, col: Color) -> Label:
	var l := Label.new()
	l.add_theme_font_size_override("font_size", font)
	l.add_theme_color_override("font_color", col)
	l.add_theme_constant_override("line_spacing", -4)
	_box.add_child(l)
	return l


## a: görünürlük (0-1). Söz bitince a = 0 gelir ve kutu kapanır.
func put(by: Object, who: String, face: String, words: String, a: float) -> void:
	if a <= 0.01:
		if by == _by:
			visible = false
			_by = null
		return
	if by != _by or _text.text != words:
		_by = by
		var has: bool = face != "" and ResourceLoader.exists(face)
		_frame.visible = has
		if has:
			_face.texture = load(face)
		var x: float = FACE + 34.0 if has else 34.0
		_name.text = tr(who)
		_name.position = Vector2(x, 6)
		_text.text = words
		_text.position = Vector2(x, 44 if who != "" else 24)
		_text.size = Vector2(AT.size.x - x - 28.0, 84)
	visible = true
	_box.modulate.a = a
