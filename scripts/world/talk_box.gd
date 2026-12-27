extends CanvasLayer
## 3D dünyada konuşma kutusu, "E" ipucu yazısı ve toplanan ipuçları.

signal finished
## Oyuncu bir seçenek seçti (sırası).
signal chosen(index: int)

const UiStyle := preload("res://scripts/ui/ui_style.gd")

const TALK_AT := Vector2(330, 826)
const TALK_SIZE := Vector2(1260, 230)
const ASK_AT := Vector2(56, 500)         # karar sorulurken kutu solda durur: ortadaki karakteri kapatmaz
const ASK_SIZE := Vector2(720, 230)

var _next: Label
var active: bool = false
var _lines: Array = []
var _i: int = 0
var _panel: Panel
var _name: Label
var _text: Label
var _hint: Label
var _clue: Label
var _toast: Label
var _shown: float = 0.0
var _options: Array[Button] = []
var _toast_tw: Tween


func _ready() -> void:
	layer = 5
	_panel = UiStyle.panel(_root(), TALK_AT, TALK_SIZE, 0.86)
	_name = _label(_panel, Vector2(44, 22), Vector2(1160, 50), 36, Color(1.0, 0.86, 0.5))
	_text = _label(_panel, Vector2(44, 72), Vector2(1172, 146), 33, Color(0.96, 0.93, 0.87))
	_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_next = _label(_panel, Vector2(44, 28), Vector2(1172, 36), 24, Color(0.8, 0.75, 0.65))
	_next.text = "Devam: E"
	_next.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_panel.visible = false
	_hint = _label(_root(), Vector2(460, 930), Vector2(1000, 60), 36, Color(1.0, 0.9, 0.65))
	_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	UiStyle.outline(_hint)
	_clue = _label(_root(), Vector2(1480, 40), Vector2(400, 48), 32, Color(1.0, 0.86, 0.5))
	_clue.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	UiStyle.outline(_clue)
	_toast = _label(_root(), Vector2(360, 60), Vector2(1200, 110), 34, Color(1.0, 0.92, 0.72))
	_toast.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_toast.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	UiStyle.outline(_toast)
	_toast.modulate.a = 0.0


func _root() -> Control:
	if has_node("Kok"):
		return get_node("Kok")
	var c := Control.new()
	c.name = "Kok"
	c.set_anchors_preset(Control.PRESET_FULL_RECT)
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(c)
	return c


func _label(parent: Control, pos: Vector2, sz: Vector2, font: int, col: Color) -> Label:
	var l := Label.new()
	l.position = pos
	l.size = sz
	l.add_theme_font_size_override("font_size", font)
	l.add_theme_color_override("font_color", col)
	parent.add_child(l)
	return l


## lines: [["Konuşan", "metin"], ...]
func start(lines: Array) -> void:
	if _toast_tw:
		_toast_tw.kill()
	_toast.modulate.a = 0.0            # duyuru yazısı konuşmanın üstünde kalmasın
	_lines = lines
	_i = 0
	active = true
	_panel.visible = true
	hint("")
	_show()


## Kararı sorar: seçenekler ekranda düğme olur; 1/2 tuşu, gamepad ya da fare ile seçilir.
func ask(who: String, question: String, options: Array) -> void:
	_lines = [[who, question]]
	_i = 0
	active = true
	_panel.visible = true
	hint("")
	_show()
	_text.visible_ratio = 1.0
	_place(ASK_AT, ASK_SIZE)
	_next.visible = false
	var items: Array = []
	for i in options.size():
		items.append(["%d. %s" % [i + 1, tr(str(options[i]))], pick.bind(i)])
	_options = UiStyle.button_row(_root(), items, 640.0, 720.0, 40.0, 84.0, 30)
	for i in _options.size():
		_options[i].position = ASK_AT + Vector2(0, ASK_SIZE.y + 18 + i * 100)
		_options[i].size = Vector2(ASK_SIZE.x, 84)
	_options[0].grab_focus()
	if DisplayServer.get_name() != "headless":
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func _place(pos: Vector2, sz: Vector2) -> void:
	_panel.position = pos
	_panel.size = sz
	_text.size.x = sz.x - 88.0


func asking() -> bool:
	return not _options.is_empty()


func pick(i: int) -> void:
	if i >= _options.size():
		return
	for b in _options:
		b.queue_free()
	_options.clear()
	_place(TALK_AT, TALK_SIZE)
	_next.visible = true
	active = false
	_panel.visible = false
	chosen.emit(i)


func _show() -> void:
	_name.text = tr(str(_lines[_i][0]))
	_text.text = tr(str(_lines[_i][1]))
	_text.visible_ratio = 0.0
	_shown = 0.0


## Önce yazının tamamını gösterir, sonraki basışta ilerler.
func advance() -> void:
	if not active or asking():
		return
	if _text.visible_ratio < 1.0:
		_text.visible_ratio = 1.0
		return
	_i += 1
	if _i < _lines.size():
		_show()
		return
	active = false
	_panel.visible = false
	finished.emit()


func _process(delta: float) -> void:
	if active and _text.visible_ratio < 1.0:
		_shown += delta * 48.0
		_text.visible_ratio = minf(1.0, _shown / maxf(1.0, _text.text.length()))


func hint(t: String) -> void:
	_hint.text = tr(t) if t != "" else ""


func clues(n: int, total: int) -> void:
	_clue.text = tr("İpucu: %d / %d") % [n, total]


## İpucu sayacı yolda gizlenir.
func clues_visible(on: bool) -> void:
	_clue.visible = on


func toast(t: String) -> void:
	_toast.text = tr(t)
	if _toast_tw:
		_toast_tw.kill()
	var tw := create_tween()
	_toast_tw = tw
	tw.tween_property(_toast, "modulate:a", 1.0, 0.4)
	tw.tween_interval(4.5)
	tw.tween_property(_toast, "modulate:a", 0.0, 0.8)
