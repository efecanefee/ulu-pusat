extends Control
## 2.0 oyun içi kısa sinematik (atlanabilir). Hikâye ekranı belli sahnelerden önce oynatır:
##   intro (yeni destan) -> assets/video/acilis.ogv, before_final -> assets/video/final_oncesi.ogv
## Video sessizdir; müzik Sfx'ten çalar (ses ayarlarına uyar). Alt yazılar burada (İngilizcesi en.txt'te).
## Enter / Esc / Boşluk / tık = geç. Bitince "finished" sinyali.

signal finished

## Sahne -> [video yolu, müzik, [[saniye, alt yazı], ...]]
const CLIPS := {
	"intro": ["res://assets/video/acilis.ogv", "bozkir", [
		[0.4, "Ozan: Ulu Bozkır'da yedi boy, eski bir töreyle yaşar."],
		[4.9, "Kayra ile Umay, bahar şenliğinde birbirlerine söz verecektir."],
		[9.4, "O gece Kara Tolun'un Kara Tamgalıları obayı basar. Umay kaybolur."],
		[13.9, "Ak Sakal Kutluğ, Kayra'ya tek bir yol gösterir: Yedi boyun Başbuğluk Toyu."],
		[18.4, "Bilge İnal, aile yadigârı Pusat'ı ona teslim eder."],
		[22.9, "Kayra bir boy adına and içer. Yolculuk başlar."],
	]],
	"before_final": ["res://assets/video/final_oncesi.ogv", "kut", [
		[0.4, "Yedi tamga tamamlandı. Pusat her gece biraz daha aydınlanıyor."],
		[4.9, "Yolda karşılaştığı Kara Tolun'un uyarısı Kayra'nın aklından çıkmıyor."],
		[9.4, "Rüyalarında yedi boyun birbirine kılıç çektiğini görüyor."],
		[13.9, "Bulutların üstünde dev kam davulu bekliyor: Kut Arenası."],
		[18.4, "Umay demir kafeste. Kara Tolun karşısında."],
		[22.9, "Pusat'ın içinden bir ses yükseliyor: \"Bu kez farklı olacak.\""],
	]],
}

var _player: VideoStreamPlayer
var _sub: Label
var _hint: Label
var _lines: Array = []
var _done: bool = false
var _skip_ready_ms: int = 0


static func has_clip(scene_id: String) -> bool:
	return CLIPS.has(scene_id) and ResourceLoader.exists(str(CLIPS[scene_id][0]))


func play(scene_id: String) -> void:
	var c: Array = CLIPS[scene_id]
	size = get_viewport_rect().size
	mouse_filter = Control.MOUSE_FILTER_STOP
	var bg := ColorRect.new()
	bg.color = Color.BLACK
	bg.size = size
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bg)
	_player = VideoStreamPlayer.new()
	_player.stream = load(str(c[0]))
	_player.expand = true
	_player.size = size
	_player.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_player)
	_sub = Label.new()
	_sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_sub.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_sub.position = Vector2(size.x * 0.15, size.y - 170.0)
	_sub.size = Vector2(size.x * 0.7, 120.0)
	_sub.add_theme_font_size_override("font_size", 34)
	_sub.add_theme_color_override("font_color", Color(0.98, 0.93, 0.82))
	_sub.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.9))
	_sub.add_theme_constant_override("outline_size", 9)
	_sub.modulate.a = 0.0
	add_child(_sub)
	_hint = Label.new()
	_hint.text = tr("Geçmek için Enter")
	_hint.position = Vector2(size.x - 330.0, size.y - 56.0)
	_hint.add_theme_font_size_override("font_size", 20)
	_hint.add_theme_color_override("font_color", Color(1, 1, 1, 0.45))
	add_child(_hint)
	_lines = c[2]
	var sfx: Node = get_node_or_null("/root/Sfx")
	if sfx and sfx.call("has_music", str(c[1])):
		sfx.call("play_music", str(c[1]))
	_player.finished.connect(_finish)
	_player.play()
	_skip_ready_ms = Time.get_ticks_msec() + 600


func _process(_delta: float) -> void:
	if _player == null or _done:
		return
	var t: float = _player.stream_position
	var cur: String = ""
	var start: float = 0.0
	for l in _lines:
		if t >= float(l[0]):
			cur = str(l[1])
			start = float(l[0])
	if cur != "" and _sub.text != tr(cur):
		_sub.text = tr(cur)
	# Her alt yazı yumuşak belirir, bir sonrakinden önce söner.
	var age: float = t - start
	_sub.modulate.a = clampf(age * 2.0, 0.0, 1.0) * clampf((4.9 - age) * 2.0, 0.0, 1.0) if cur != "" else 0.0


func _gui_input(event: InputEvent) -> void:
	var mb := event as InputEventMouseButton
	if mb and mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT:
		accept_event()
		_skip()


func _unhandled_input(event: InputEvent) -> void:
	var key := event as InputEventKey
	if key and key.pressed and not key.echo and key.physical_keycode in [KEY_ENTER, KEY_KP_ENTER, KEY_SPACE, KEY_ESCAPE]:
		get_viewport().set_input_as_handled()
		_skip()


func _skip() -> void:
	if Time.get_ticks_msec() < _skip_ready_ms:
		return
	_finish()


func _finish() -> void:
	if _done:
		return
	_done = true
	if _player:
		_player.stop()
	finished.emit()
	queue_free()
