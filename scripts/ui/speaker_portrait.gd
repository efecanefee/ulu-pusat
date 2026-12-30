extends Control
## Hikâye ekranında konuşanın portresi: altın çerçeveli yuvarlak madalyon + ad levhası.
## Resim sırası: assets/story/portraits/<anahtar>.png|jpg (Figma portreleri) → boyalı savaşçı başı → yok (gizli).
## set_speaker("Umay") — ad hikâye metnindeki "Ad:" kısmıdır (Türkçe ya da İngilizce).

const FighterSprites := preload("res://scripts/character/fighter_sprites.gd")
const Campaign := preload("res://scripts/progression/campaign.gd")

const R := 92.0
const GOLD := Color(0.86, 0.68, 0.3)

## Metindeki ad → portre anahtarı.
const KEYS := {
	"Kayra": "kayra", "Sen": "kayra", "You": "kayra",
	"Umay": "umay", "Kutluğ": "kutlug", "Kutlug": "kutlug", "Kara Tolun": "kara_tolun",
	"Bilge İnal": "bilge_inal", "Bilge Inal": "bilge_inal", "Künay": "kunay", "Kunay": "kunay",
	"Ozan": "ozan", "Bard": "ozan",
	"Kangar Alp": "kangar_alp", "Bitig Er": "bitig_er", "Kurtbay": "kurtbay", "Dağbars": "dagbars",
	"Dagbars": "dagbars", "Aybike": "aybike", "Işbara Alp": "isbara_alp", "Isbara Alp": "isbara_alp",
	"Ilgaz Bey": "ilgaz_bey",
	"Serhan": "serhan", "Efehan": "efehan", "Sadık": "sadik", "Yağız": "yagiz", "Aziz": "aziz", "Emir": "emir",
	"Çağan": "cagan",
}
## Figma portresi yoksa kullanılacak boyalı baş (savaşçı resim seti). "player" = oyuncunun boyu.
const FALLBACK := {
	"kayra": "player", "umay": "karluk_kadin", "kara_tolun": "kara_tolun", "kunay": "karluk_kadin",
	"kangar_alp": "pecenek", "bitig_er": "uygur", "kurtbay": "kipcak", "dagbars": "hun",
	"aybike": "karluk_kadin", "isbara_alp": "gokturk", "ilgaz_bey": "selcuklu",
}

var speaker: String = ""
var _tex: Texture2D
var _src: Rect2 = Rect2()   # resimde gösterilecek kare bölge
var _name_label: Label
var _active: bool = true
var _glow_t: float = 0.0
var _fade: Tween


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	size = Vector2(R * 2.0 + 20.0, R * 2.0 + 70.0)
	_name_label = Label.new()
	_name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_name_label.position = Vector2(-30.0, R * 2.0 + 14.0)
	_name_label.size = Vector2(size.x + 60.0, 40.0)
	_name_label.add_theme_font_size_override("font_size", 26)
	_name_label.add_theme_color_override("font_color", Color(1.0, 0.86, 0.5))
	_name_label.add_theme_constant_override("outline_size", 6)
	_name_label.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.85))
	add_child(_name_label)
	visible = false


## Bu konuşanın portresi (ya da boyalı başı) var mı?
static func has_portrait(who: String) -> bool:
	var key: String = str(KEYS.get(who, ""))
	if key == "":
		return false
	for ext in ["png", "jpg"]:
		if ResourceLoader.exists("res://assets/story/portraits/%s.%s" % [key, ext]):
			return true
	return FALLBACK.has(key)


## Konuşanı ayarlar; resmi yoksa gizlenir. true = gösteriliyor.
func set_speaker(who: String) -> bool:
	if who == speaker:
		return visible
	speaker = who
	_tex = null
	var key: String = str(KEYS.get(who, ""))
	if key != "":
		for ext in ["png", "jpg"]:
			var path := "res://assets/story/portraits/%s.%s" % [key, ext]
			if ResourceLoader.exists(path):
				_tex = load(path)
				var s: float = minf(_tex.get_width(), _tex.get_height())
				_src = Rect2((_tex.get_width() - s) * 0.5, 0.0, s, s)
				break
		if _tex == null and FALLBACK.has(key):
			var sid: String = str(FALLBACK[key])
			if sid == "player":
				sid = Campaign.player_tribe_id() if Campaign.player_tribe_id() != "" else "gokturk"
			var set_: Dictionary = FighterSprites.get_set(sid)
			if not set_.is_empty():
				_tex = set_["head"]
				var sk: Rect2 = set_["skull"]
				var side: float = maxf(sk.size.x, sk.size.y) * 1.08
				_src = Rect2(sk.get_center() - Vector2(side, side) * 0.5 + Vector2(0, side * 0.1), Vector2(side, side))
	visible = _tex != null
	_name_label.text = who
	if visible:
		modulate.a = 0.0
		_apply_tint(0.35)
	queue_redraw()
	return visible


## Konuşan parlar; dinleyen ya da anlatıcı sırasında portre kararır.
##   "speaking" — tam parlak, altın ışıltı · "listening" — karartılmış · "narrator" — iyice karartılmış.
func set_mood(mood: String) -> void:
	_active = mood == "speaking"
	_mood = mood
	_apply_tint(0.3)


var _mood: String = "speaking"


func _apply_tint(time: float) -> void:
	var target := Color(1, 1, 1, 1)
	match _mood:
		"listening":
			target = Color(0.45, 0.43, 0.44, 0.85)
		"narrator":
			target = Color(0.3, 0.29, 0.3, 0.55)
	if _fade:
		_fade.kill()
	_fade = create_tween().set_parallel(true)
	_fade.tween_property(self, "modulate", target, time).set_trans(Tween.TRANS_SINE)
	_fade.tween_property(self, "scale", Vector2.ONE * (1.0 if _active else 0.94), time).set_trans(Tween.TRANS_SINE)


func _process(delta: float) -> void:
	if visible and _active:
		_glow_t += delta
		queue_redraw()


func _draw() -> void:
	if _tex == null:
		return
	var c := Vector2(size.x * 0.5, R + 4.0)
	pivot_offset = c
	if _active:  # konuşanın çevresinde yumuşak altın ışıltı
		var pulse: float = 0.5 + 0.5 * sin(_glow_t * 2.4)
		for i in 4:
			draw_circle(c, R + 12.0 + i * 5.0, Color(1.0, 0.75, 0.35, (0.07 - i * 0.015) * (0.7 + 0.3 * pulse)))
	draw_circle(c + Vector2(0, 6), R + 10.0, Color(0, 0, 0, 0.45))
	draw_circle(c, R + 7.0, Color(0.05, 0.035, 0.025))
	draw_circle(c, R, Color(0.14, 0.11, 0.09))
	# Daire içine kırpılmış resim (UV ile).
	var pts := PackedVector2Array()
	var uvs := PackedVector2Array()
	var tw: float = float(_tex.get_width())
	var th: float = float(_tex.get_height())
	for i in 48:
		var d := Vector2.from_angle(i * TAU / 48.0)
		pts.append(c + d * R)
		var px: Vector2 = _src.get_center() + d * _src.size.x * 0.5
		uvs.append(Vector2(px.x / tw, px.y / th))
	draw_polygon(pts, PackedColorArray([Color.WHITE]), uvs, _tex)
	draw_arc(c, R, 0.0, TAU, 64, GOLD, 4.0, true)
	draw_arc(c, R + 6.0, 0.0, TAU, 64, Color(GOLD, 0.5), 1.5, true)
	# Altta küçük baklava süs.
	var b := c + Vector2(0, R + 6.0)
	draw_colored_polygon(PackedVector2Array([b + Vector2(0, -9), b + Vector2(9, 0), b + Vector2(0, 9), b + Vector2(-9, 0)]), GOLD)
