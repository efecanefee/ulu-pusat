extends RefCounted
## 3D bölümlerdeki bütün konuşmaların ortak kutusu: herkes için aynı yer, aynı ölçü, aynı portre boyu.
## Yolda ve baş üstünde söylenenler (subtitle.gd) ile durup konuşmalar (talk_box.gd) bunu kullanır.
## Büyüklük ayarlardan gelir (Settings.talk_size): küçük, orta, büyük. Söz sığmazsa yazı küçülür, kutudan taşmaz.

const UiStyle := preload("res://scripts/ui/ui_style.gd")

const NAMES := ["Küçük", "Orta", "Büyük"]
const SCALES := [0.84, 1.0, 1.24]
const SIZE := Vector2(1240, 200)          # orta boy
const FLOOR := 1054.0                     # kutunun alt kenarı
const PAD := 26.0                         # süslü çerçevenin içinde kalan boşluk
const NAME_FONT := 32
const TEXT_FONT := 36
const SMALLEST := 20

var panel: Panel
var name_label: Label
var text_label: Label
var next_label: Label
var _frame: Panel
var _face: TextureRect
var _letter: Label
var _k: float = 1.0


## Ayarlardaki büyüklük çarpanı.
static func scale_now() -> float:
	var tree: SceneTree = Engine.get_main_loop()
	var st: Node = tree.root.get_node_or_null("Settings")
	return SCALES[clampi(int(st.get("talk_size")) if st else 1, 0, 2)]


## Kutunun ekrandaki yeri.
static func rect() -> Rect2:
	var sz: Vector2 = SIZE * scale_now()
	return Rect2(Vector2(960.0 - sz.x * 0.5, FLOOR - sz.y), sz)


func _init(parent: Control) -> void:
	panel = UiStyle.panel(parent, Vector2.ZERO, SIZE, 0.84)
	name_label = _label(Color(1.0, 0.84, 0.46))
	text_label = _label(Color(0.98, 0.95, 0.89))
	text_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	text_label.add_theme_constant_override("line_spacing", 0)
	next_label = _label(Color(0.8, 0.75, 0.65))
	next_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_frame = Panel.new()
	var rim := StyleBoxFlat.new()
	rim.bg_color = Color(0.09, 0.065, 0.045)
	rim.border_color = Color(0.72, 0.54, 0.27)
	rim.set_border_width_all(3)
	rim.set_corner_radius_all(8)
	_frame.add_theme_stylebox_override("panel", rim)
	panel.add_child(_frame)
	_face = TextureRect.new()
	_face.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_frame.add_child(_face)
	_letter = Label.new()                      # portresi olmayanın yerinde adının baş harfi durur
	_letter.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_letter.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_letter.add_theme_color_override("font_color", Color(0.80, 0.62, 0.32))
	_frame.add_child(_letter)


func _label(col: Color) -> Label:
	var l := Label.new()
	l.add_theme_color_override("font_color", col)
	l.add_theme_constant_override("outline_size", 0)
	panel.add_child(l)
	return l


## who: ekranda yazacak ad (çevrilmiş), face: portre yolu ya da "", words: söz (çevrilmiş).
## at: kutunun yeri (verilmezse herkesin kullandığı alt orta yer); portrait: portre yeri açılsın mı.
func fill(who: String, face: String, words: String, at: Rect2 = Rect2(), portrait: bool = true) -> void:
	_k = scale_now()
	var r: Rect2 = at if at.has_area() else rect()
	panel.position = r.position
	panel.size = r.size
	var pad: float = PAD * _k
	var side: float = r.size.y - pad * 2.0
	_frame.visible = portrait
	_frame.position = Vector2(pad, pad)
	_frame.size = Vector2.ONE * side
	var has: bool = face != "" and ResourceLoader.exists(face)
	_face.visible = has
	_face.texture = load(face) if has else null
	_face.position = Vector2.ONE * 4
	_face.size = Vector2.ONE * (side - 8.0)
	_letter.visible = not has
	_letter.text = who.left(1).to_upper()
	_letter.size = Vector2.ONE * side
	_letter.add_theme_font_size_override("font_size", int(side * 0.55))
	var x: float = pad * 1.9 + side if portrait else pad * 2.5      # portresiz kutuda yazı köşe süsünden içeride başlar
	var up: float = pad * (0.72 if portrait else 1.25)
	var wide: float = r.size.x - x - pad * (1.4 if portrait else 2.5)
	name_label.add_theme_font_size_override("font_size", int(NAME_FONT * _k))
	next_label.add_theme_font_size_override("font_size", int(24 * _k))
	name_label.text = who
	name_label.position = Vector2(x, up)
	name_label.size = Vector2(wide, 0)
	next_label.position = Vector2(x, up + pad * 0.13)
	next_label.size = Vector2(wide - pad * 1.2, 0)
	var top: float = up + (NAME_FONT * 1.32) * _k
	_fit(words, Vector2(wide, r.size.y - top - pad * (0.62 if portrait else 1.0)))
	text_label.position = Vector2(x, top)


## Söz kutuya sığana kadar yazıyı küçültür.
func _fit(words: String, room: Vector2) -> void:
	var font: Font = text_label.get_theme_font("font")
	var n: int = int(TEXT_FONT * _k)
	while n > SMALLEST:
		var h: float = font.get_multiline_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, room.x, n).y
		if h <= room.y:
			break
		n -= 1
	text_label.add_theme_font_size_override("font_size", n)
	text_label.text = words
	text_label.size = room
