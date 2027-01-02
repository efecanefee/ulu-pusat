extends CanvasLayer
## 3D dünyada konuşma kutusu, "E" ipucu yazısı ve toplanan ipuçları.

signal finished
## Oyuncu bir seçenek seçti (sırası).
signal chosen(index: int)

const UiStyle := preload("res://scripts/ui/ui_style.gd")
const SpeechBox := preload("res://scripts/world/speech_box.gd")

const ASK_AT := Vector2(56, 552)         # karar sorulurken kutu solda durur: ortadaki karakteri kapatmaz
const ASK_SIZE := Vector2(720, 230)
const FACE := "res://assets/world/portre/%s.webp"        # Efecan'ın görselleri (kaynak/insan/portre.py keser)
const FACES := {"Kayra": "kayra", "Kutluğ": "kutlug", "Umay": "umay", "Bilge İnal": "inal", "Serhan": "kervanbasi", "Efehan": "bekci", "Kervancı": "kervanci",
	"Demirci": "demirci", "Tüccar": "tuccar", "Kâtip": "katip", "At terbiyecisi": "katip", "Konak eri": "genc", "Fener ustası": "fenerci", "Nine": "nine", "Çoban": "genc",
	"Sadık": "gozcu", "Yağız": "muhafiz", "Aziz": "nobetci", "Emir": "dost"}

var box: SpeechBox
var active: bool = false
var _lines: Array = []
var _i: int = 0
var _panel: Panel
var _text: Label
var _hint: Label
var _clue: Label
var _toast: Label
var _shown: float = 0.0
var _options: Array[Button] = []
var _toast_tw: Tween


func _ready() -> void:
	layer = 5
	box = SpeechBox.new(_root())
	_panel = box.panel
	_text = box.text_label
	box.next_label.text = "Devam: E"
	_panel.visible = false
	_hint = _label(_root(), Vector2(460, SpeechBox.rect().position.y - 76.0), Vector2(1000, 60), 40, Color(1.0, 0.9, 0.65))
	_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	UiStyle.outline(_hint)
	_clue = _label(_root(), Vector2(1480, 40), Vector2(400, 48), 36, Color(1.0, 0.86, 0.5))
	_clue.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	UiStyle.outline(_clue)
	_toast = _label(_root(), Vector2(440, 40), Vector2(1040, 120), 40, Color(1.0, 0.92, 0.72))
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
	var items: Array = []
	for i in options.size():
		items.append(["%d. %s" % [i + 1, tr(str(options[i]))], pick.bind(i)])
	var top := Vector2(ASK_AT.x, ASK_AT.y - 100.0 * maxi(0, options.size() - 2))
	box.fill(tr(who), "", tr(question), Rect2(top, ASK_SIZE), false)
	_text.visible_ratio = 1.0
	box.next_label.visible = false
	_options = UiStyle.button_row(_root(), items, 640.0, 720.0, 40.0, 84.0, 34)
	for i in _options.size():
		_options[i].position = top + Vector2(0, ASK_SIZE.y + 18 + i * 100)
		_options[i].size = Vector2(ASK_SIZE.x, 84)
	_options[0].grab_focus()
	if DisplayServer.get_name() != "headless":
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


## Konuşanın adı (çevrilmemiş); konuşma yoksa boş.
func speaker() -> String:
	return str(_lines[_i][0]) if active and _i < _lines.size() else ""


## Kaçıncı söz gösteriliyor.
func index() -> int:
	return _i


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
	box.next_label.visible = true
	active = false
	_panel.visible = false
	chosen.emit(i)


func _show() -> void:
	var who: String = str(_lines[_i][0])
	box.fill(tr(who), FACE % FACES[who] if FACES.has(who) else "", tr(str(_lines[_i][1])), Rect2(), who != "")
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


var _esc: int = -9999

## Esc yanlışlıkla basılınca yol ya da köy yarıda kalmasın: ilk basış sorar, hemen ardından gelen ikincisi çıkar.
func leaving() -> bool:
	var now: int = Time.get_ticks_msec()
	if now - _esc < 3500:
		return true
	_esc = now
	toast("Ana menüye dönmek için Esc'ye bir daha bas.")
	return false


func toast(t: String) -> void:
	_toast.text = tr(t)
	if _toast_tw:
		_toast_tw.kill()
	var tw := create_tween()
	_toast_tw = tw
	tw.tween_property(_toast, "modulate:a", 1.0, 0.4)
	tw.tween_interval(4.5)
	tw.tween_property(_toast, "modulate:a", 0.0, 0.8)
