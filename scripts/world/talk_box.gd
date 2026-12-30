extends CanvasLayer
## 3D dünyada konuşma kutusu, "E" ipucu yazısı ve toplanan ipuçları.

signal finished
## Oyuncu bir seçenek seçti (sırası).
signal chosen(index: int)

const UiStyle := preload("res://scripts/ui/ui_style.gd")

const TALK_AT := Vector2(290, 838)
const TALK_SIZE := Vector2(1340, 218)
const ASK_AT := Vector2(56, 552)         # karar sorulurken kutu solda durur: ortadaki karakteri kapatmaz
const ASK_SIZE := Vector2(720, 230)
const FACE := "res://assets/world/portre/%s.webp"        # Efecan'ın görselleri (kaynak/insan/portre.py keser)
const FACES := {"Kayra": "kayra", "Kutluğ": "kutlug", "Umay": "umay", "Serhan": "kervanbasi", "Efehan": "bekci", "Kervancı": "kervanci",
	"Demirci": "demirci", "Tüccar": "tuccar", "Kâtip": "katip", "Fener ustası": "fenerci",
	"Sadık": "gozcu", "Yağız": "muhafiz", "Aziz": "nobetci", "Emir": "dost"}
const FACE_SIZE := 244.0

var _next: Label
var active: bool = false
var _lines: Array = []
var _i: int = 0
var _panel: Panel
var _name: Label
var _text: Label
var _face: TextureRect
var _frame: Panel
var _hint: Label
var _clue: Label
var _toast: Label
var _shown: float = 0.0
var _options: Array[Button] = []
var _toast_tw: Tween


func _ready() -> void:
	layer = 5
	_panel = UiStyle.panel(_root(), TALK_AT, TALK_SIZE, 0.86)
	_name = _label(_panel, Vector2(44, 16), Vector2(1160, 50), 38, Color(1.0, 0.86, 0.5))
	_text = _label(_panel, Vector2(44, 68), Vector2(1172, 140), 38, Color(0.96, 0.93, 0.87))
	_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_next = _label(_panel, Vector2(44, 24), Vector2(1252, 36), 28, Color(0.8, 0.75, 0.65))
	_next.text = "Devam: E"
	_next.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_frame = Panel.new()
	var rim := StyleBoxFlat.new()
	rim.bg_color = Color(0.05, 0.04, 0.035)
	rim.border_color = Color(0.72, 0.54, 0.27)
	rim.set_border_width_all(4)
	rim.set_corner_radius_all(10)
	_frame.add_theme_stylebox_override("panel", rim)
	_frame.position = Vector2(24, TALK_SIZE.y - FACE_SIZE - 16)
	_frame.size = Vector2.ONE * FACE_SIZE
	_panel.add_child(_frame)
	_face = TextureRect.new()
	_face.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_face.position = Vector2.ONE * 6
	_face.size = Vector2.ONE * (FACE_SIZE - 12.0)
	_frame.add_child(_face)
	_panel.visible = false
	_hint = _label(_root(), Vector2(460, 846), Vector2(1000, 60), 40, Color(1.0, 0.9, 0.65))
	_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	UiStyle.outline(_hint)
	_clue = _label(_root(), Vector2(1480, 40), Vector2(400, 48), 36, Color(1.0, 0.86, 0.5))
	_clue.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	UiStyle.outline(_clue)
	_toast = _label(_root(), Vector2(300, 60), Vector2(1320, 120), 40, Color(1.0, 0.92, 0.72))
	_toast.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_toast.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_toast.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	UiStyle.outline(_toast)
	var back := StyleBoxFlat.new()             # açık renk gökyüzünün önünde de okunsun
	back.bg_color = Color(0.05, 0.035, 0.025, 0.62)
	back.set_corner_radius_all(12)
	back.content_margin_left = 28.0
	back.content_margin_right = 28.0
	back.content_margin_top = 8.0
	back.content_margin_bottom = 10.0
	_toast.add_theme_stylebox_override("normal", back)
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
	_next.visible = false
	var items: Array = []
	for i in options.size():
		items.append(["%d. %s" % [i + 1, tr(str(options[i]))], pick.bind(i)])
	var top := Vector2(ASK_AT.x, ASK_AT.y - 100.0 * maxi(0, options.size() - 2))
	_place(top, ASK_SIZE)
	_options = UiStyle.button_row(_root(), items, 640.0, 720.0, 40.0, 84.0, 34)
	for i in _options.size():
		_options[i].position = top + Vector2(0, ASK_SIZE.y + 18 + i * 100)
		_options[i].size = Vector2(ASK_SIZE.x, 84)
	_options[0].grab_focus()
	if DisplayServer.get_name() != "headless":
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func _place(pos: Vector2, sz: Vector2) -> void:
	_panel.position = pos
	_panel.size = sz
	_text.size.x = sz.x - 88.0
	_portrait("")


## Konuşanın portresi yazının solunda durur; portresi olmayanlarda yazı bütün kutuyu kullanır.
func _portrait(who: String) -> void:
	_frame.visible = FACES.has(who)
	if _frame.visible:
		_face.texture = load(FACE % FACES[who])
	var x: float = 48.0 + FACE_SIZE if _frame.visible else 44.0
	_name.position.x = x
	_text.position.x = x
	_text.size.x = _panel.size.x - x - 44.0


## Konuşanın adı (çevrilmemiş); konuşma yoksa boş.
func speaker() -> String:
	return str(_lines[_i][0]) if active and _i < _lines.size() else ""


func _unhandled_key_input(event: InputEvent) -> void:
	var n: int = (event as InputEventKey).physical_keycode - KEY_1
	if asking() and event.is_pressed() and not event.is_echo() and n >= 0 and n < _options.size():
		get_viewport().set_input_as_handled()
		pick(n)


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
	_portrait(str(_lines[_i][0]) if _panel.size == TALK_SIZE else "")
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
