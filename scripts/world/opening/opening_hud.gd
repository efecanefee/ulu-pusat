extends CanvasLayer
## Açılışın ekran yazıları: anlatıcının alt yazısı, kısa ipucu, kara perde ve beyaz ışık.

const UiStyle := preload("res://scripts/ui/ui_style.gd")

const SpeechBox := preload("res://scripts/world/speech_box.gd")

const FONT := 38                           # orta boy (Ayarlar: Konuşma yazısı)
const FLOOR := 1034.0
const WIDE := 1300.0
const LETTERS := 15.0                     # saniyede okunan harf (rahat okuma)
const HINT_FOR := 6.0
const HINT_AGAIN := 10.0

var _line: Label
var _shade: TextureRect                   # sözün altında, alt kenara doğru koyulaşan geçiş
var _hint: Label
var _black: ColorRect
var _art: TextureRect                     # onaylı hikâye resmi
var _art_tw: Tween
var _tw: Tween
var _left: float = 0.0
var _want: String = ""
var _hint_t: float = 0.0


func _init() -> void:
	layer = 4
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)
	_black = ColorRect.new()
	_black.set_anchors_preset(Control.PRESET_FULL_RECT)
	_black.color = Color(0.008, 0.007, 0.008, 1.0)
	_black.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(_black)
	_art = TextureRect.new()
	_art.set_anchors_preset(Control.PRESET_FULL_RECT)
	_art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_art.visible = false
	var m := ShaderMaterial.new()
	m.shader = preload("res://assets/world/shaders/resim_canlanir.gdshader")
	_art.material = m
	root.add_child(_art)
	_shade = TextureRect.new()
	var g := Gradient.new()
	g.interpolation_mode = Gradient.GRADIENT_INTERPOLATE_CUBIC
	g.set_color(0, Color(0.02, 0.015, 0.012, 0.0))
	g.set_color(1, Color(0.02, 0.015, 0.012, 0.86))
	g.add_point(0.45, Color(0.02, 0.015, 0.012, 0.42))
	var gt := GradientTexture2D.new()
	gt.gradient = g
	gt.width = 8
	gt.height = 256
	gt.fill_from = Vector2(0, 0)
	gt.fill_to = Vector2(0, 1)
	_shade.texture = gt
	_shade.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_shade.stretch_mode = TextureRect.STRETCH_SCALE
	_shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_shade.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	_shade.offset_top = -330.0
	_shade.modulate.a = 0.0
	root.add_child(_shade)
	_line = _label(root, Rect2(330, 914, 1260, 120), FONT, Color(0.98, 0.95, 0.88))
	_line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_line.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	var back := StyleBoxEmpty.new()
	back.content_margin_left = 30.0
	back.content_margin_right = 30.0
	_line.add_theme_stylebox_override("normal", back)
	_line.modulate.a = 0.0
	_hint = _label(root, Rect2(360, 780, 1200, 56), 36, Color(1.0, 0.88, 0.58))
	_hint.modulate.a = 0.0


func _label(root: Control, r: Rect2, font: int, col: Color) -> Label:
	var l := Label.new()
	l.position = r.position
	l.size = r.size
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.add_theme_font_size_override("font_size", font)
	l.add_theme_color_override("font_color", col)
	UiStyle.outline(l)
	root.add_child(l)
	return l


func reset() -> void:
	tell("")
	_line.modulate.a = 0.0
	_shade.modulate.a = 0.0
	hint("")
	if _art_tw:
		_art_tw.kill()
	_art.visible = false


# --- Resimden 3D'ye ---

## Hikâye resmini gösterir; center = kırpmanın ortası, zoom = 3D kadraja uysun diye yaklaştırma.
func art(tex: Texture2D, center: Vector2 = Vector2(0.5, 0.5), zoom: float = 1.0, fade_in: float = 0.0) -> void:
	var m: ShaderMaterial = _art.material
	var wide: float = tex.get_width() / float(tex.get_height()) * 9.0 / 16.0
	var part: Vector2 = Vector2(1.0 / maxf(wide, 1.0), minf(wide, 1.0)) / zoom
	m.set_shader_parameter("oran", part)
	m.set_shader_parameter("orta", center.clamp(part * 0.5, Vector2.ONE - part * 0.5))
	m.set_shader_parameter("yakin", 1.0)
	_art.texture = tex
	_art.modulate.a = 1.0
	_art.visible = true
	if fade_in > 0.0:
		_art.modulate.a = 0.0
		_art_tw = create_tween()
		_art_tw.tween_property(_art, "modulate:a", 1.0, fade_in)


## Resim dururken ne kadar yaklaşmış ve ne kadar kararmış (dark 1 = bütünüyle karanlık).
func art_look(push: float, dark_now: float) -> void:
	(_art.material as ShaderMaterial).set_shader_parameter("yakin", push)
	_art.self_modulate = Color(1.0 - dark_now, 1.0 - dark_now, 1.0 - dark_now)


func art_off() -> void:
	_art.visible = false
	_art.self_modulate = Color.WHITE


# --- Anlatıcı ---

func _font() -> int:
	return int(FONT * SpeechBox.scale_now())


func _wide() -> float:
	return minf(1640.0, WIDE * maxf(1.0, SpeechBox.scale_now()))


## Söz iki satıra sığıyor mu (uzun paragraf cümle sonundan bölünür).
func fits(t: String) -> bool:
	var f: Font = _line.get_theme_font("font")
	return f.get_multiline_string_size(t, HORIZONTAL_ALIGNMENT_CENTER, _wide() - 40.0, _font()).y <= f.get_height(_font()) * 2.1


## Sözü gösterir; süresi uzunluğuna göredir. "" kapatır.
## least: söz en az bu kadar durur (okunan sesin süresi).
func tell(t: String, least: float = 0.0) -> void:
	_left = 0.0 if t == "" else maxf(least, maxf(2.4, 1.2 + t.length() / LETTERS))
	if t != "":
		_line.text = ""                       # önce yer, sonra söz: kutu eski ölçüyle büyümesin
		var tall: float = 120.0 * SpeechBox.scale_now()
		_line.add_theme_font_size_override("font_size", _font())
		_line.position = Vector2(960.0 - _wide() * 0.5 - 30.0, FLOOR - tall)
		_line.size = Vector2(_wide() + 60.0, tall)
		_shade.offset_top = -(tall + 210.0)
		_line.text = t


func telling() -> bool:
	return _left > 0.0


## Oyuncu bastı: söz hemen kapansın.
func hurry() -> void:
	_left = minf(_left, 0.01)


# --- İpucu: tek ve kısa; oyuncu beklerse yeniden çıkar ---

func hint(t: String) -> void:
	if t == _want:
		return
	_want = t
	_hint_t = 0.0
	if t != "":
		_hint.text = tr(t)
		_hint.position.y = SpeechBox.rect().position.y - 74.0     # sözün üstünde kalır


func hint_text() -> String:
	return _want


# --- Perde ---

func black(a: float) -> void:
	if _tw:
		_tw.kill()
	_black.color.a = a


## Perdeyi açar ya da kapatır; renk verilirse o renkle (kapıdaki sabah ışığı için beyaz).
func fade(to: float, time: float, col: Color = Color(0.008, 0.007, 0.008)) -> void:
	if _tw:
		_tw.kill()
	_black.color = Color(col, _black.color.a)
	_tw = create_tween()
	_tw.tween_property(_black, "color:a", to, time)


func dark() -> float:
	return _black.color.a


func _process(delta: float) -> void:
	_left = maxf(0.0, _left - delta)
	_line.modulate.a = move_toward(_line.modulate.a, 1.0 if _left > 0.25 else 0.0, delta * 4.0)
	_shade.modulate.a = _line.modulate.a
	_hint_t += delta
	var on: bool = _want != "" and fmod(_hint_t, HINT_FOR + HINT_AGAIN) < HINT_FOR
	_hint.modulate.a = move_toward(_hint.modulate.a, 1.0 if on else 0.0, delta * 3.0)
