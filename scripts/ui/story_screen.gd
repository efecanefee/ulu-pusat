extends Control
## Hikâye ekranı (Aşama 8): ozanın anlattığı sayfalar. Metinler story_data.gd'de.
## Gösterilecek sahne Campaign.story_id, bittikten sonra açılacak sahne Campaign.story_next.
## Final zaferinden sonra iki son arasında seçim sorulur.
## Tuşlar: Enter / Space / sol tık sonraki sayfa · Esc sahneyi atla
## Seslendirme (isteğe bağlı): assets/voice/<sahne>_<sayfa>.ogg (ya da .mp3 / .wav) varsa sayfa açılınca
## çalar, yoksa sessiz geçer. İngilizce seçiliyse önce assets/voice/en/ klasörüne bakılır.
## Dosya adı listesi: assets/voice/OKU_BENI.txt

const Campaign := preload("res://scripts/progression/campaign.gd")
const StoryData := preload("res://scripts/progression/story_data.gd")
const Tribes := preload("res://scripts/progression/tribes.gd")
const StoryArt := preload("res://scripts/ui/story_art.gd")
const SpeakerPortrait := preload("res://scripts/ui/speaker_portrait.gd")

## Görsel alanı (üst) ve yazı alanı (alt).
const ART_RECT := Rect2(0, 0, 1920, 650)
## Yazı paneli: okunaklı genişlik, sayfaya sığmayan metin otomatik olarak sonraki sayfaya geçer.
const PANEL_RECT := Rect2(250, 662, 1420, 352)
const BODY_POS := Vector2(300, 700)
const BODY_W := 1320.0
const BODY_MAX_H := 300.0
const BODY_FONT := 27
const LINE_SPACING := 7
const PARA_SPACING := 14

var _pages: Array = []
var _page: int = 0
var _title: Label
var _body: Label
var _hint: Label
var _choice_box: VBoxContainer
var _choosing: bool = false
var _time: float = 0.0
var _backdrop: Control
var _ending_shown: bool = false
var _art_id: String = ""
var _art_info: Dictionary = {}
var _picture: TextureRect
var _shade: TextureRect
var _edge: ColorRect
var _voice: AudioStreamPlayer
var _voice_key: String = ""
## Konuşanların portreleri: ilk konuşan solda, ikincisi sağda.
var _portrait_l: Control
var _portrait_r: Control

## Hüzünlü hikâye müziği (assets/audio/music/hikaye_huzunlu) çalan sahneler; diğerlerinde "hikaye".
const SAD_SCENES: Array[String] = ["ara_6", "final_win", "ending_a", "ending_b", "ending_c"]

const VOICE_DIR := "res://assets/voice/"
const VOICE_EXT: Array[String] = ["ogg", "mp3", "wav"]


func _ready() -> void:
	if get_node_or_null("/root/Sfx"):
		get_node("/root/Sfx").call("play_music", _music_for(Campaign.story_id))
	set_anchors_preset(Control.PRESET_FULL_RECT)
	get_tree().paused = false
	Engine.time_scale = 1.0
	_build()
	_voice = AudioStreamPlayer.new()
	for bus in ["Voice", "SFX", "Master"]:
		if AudioServer.get_bus_index(bus) != -1:
			_voice.bus = bus
			break
	_voice.finished.connect(_on_voice_done)
	add_child(_voice)
	_load_scene(Campaign.story_id)


func _load_scene(id: String) -> void:
	_pages = _tag_voice(StoryData.get_scene(id), id, 0)
	if id == "intro" and Campaign.secret_unlocked():
		var secret: Array = _tag_voice(StoryData.get_scene(StoryData.SECRET_INTRO), StoryData.SECRET_INTRO, 0)
		if not secret.is_empty():
			_pages = secret + _pages.slice(StoryData.SECRET_INTRO_REPLACES)
	_pages = _paginate(_pages)
	_page = 0
	if _pages.is_empty():
		_finish()
		return
	_show_page()


func _music_for(id: String) -> String:
	var sfx: Node = get_node_or_null("/root/Sfx")
	if id in SAD_SCENES and sfx and sfx.has_method("has_music") and sfx.call("has_music", "hikaye_huzunlu"):
		return "hikaye_huzunlu"
	return "hikaye"


## Her sayfaya seslendirme anahtarını ekler: "<sahne>_<sayfa no>" (1'den başlar). Önbelleği bozmamak için kopyalar.
func _tag_voice(pages: Array, scene: String, offset: int) -> Array:
	var out: Array = []
	for i in pages.size():
		var q: Array = (pages[i] as Array).duplicate()
		while q.size() < 3:
			q.append("")
		q.resize(4)
		q[3] = "%s_%d" % [scene, i + 1 + offset]
		out.append(q)
	return out


## Seslendirme dosyasını bulur (yoksa ""). İngilizcede önce en/ klasörü.
func _voice_path(key: String) -> String:
	var dirs: Array[String] = []
	if TranslationServer.get_locale().begins_with("en"):
		dirs.append(VOICE_DIR + "en/")
	dirs.append(VOICE_DIR)
	for d in dirs:
		for ext in VOICE_EXT:
			var path: String = "%s%s.%s" % [d, key, ext]
			if ResourceLoader.exists(path):
				return path
	return ""


## Sayfanın seslendirmesini çalar. Uzun sayfa bölündüyse ses ilk parçada başlar, sonrakilerde sürer.
func _play_voice(key: String) -> void:
	if key == _voice_key:
		return
	_voice_key = key
	_voice.stop()
	var path: String = _voice_path(key) if key != "" else ""
	if path == "":
		_duck(false)
		return
	var stream: AudioStream = load(path)
	if stream is AudioStreamOggVorbis:
		(stream as AudioStreamOggVorbis).loop = false
	elif stream is AudioStreamMP3:
		(stream as AudioStreamMP3).loop = false
	_voice.stream = stream
	_voice.play()
	_duck(true)


func _on_voice_done() -> void:
	_duck(false)


## Konuşma sırasında müziği kısar.
func _duck(on: bool) -> void:
	var sfx: Node = get_node_or_null("/root/Sfx")
	if sfx and sfx.has_method("duck_music"):
		sfx.call("duck_music", on)


## Uzun sayfaları paragraf paragraf böler: her parça yazı paneline sığar.
func _paginate(pages: Array) -> Array:
	var font: Font = _body.get_theme_font("font")
	var fh: float = font.get_height(BODY_FONT) + LINE_SPACING
	var out: Array = []
	for p in pages:
		var paras: PackedStringArray = []
		for para in str(p[1]).split("\n"):
			if para.strip_edges() != "":
				paras.append(para.strip_edges())
		var chunk: Array = []
		var h: float = 0.0
		for para in paras:
			var lines: float = maxf(1.0, round(font.get_multiline_string_size(para, HORIZONTAL_ALIGNMENT_LEFT,
				BODY_W, BODY_FONT).y / font.get_height(BODY_FONT)))
			var cost: float = lines * fh + PARA_SPACING
			if not chunk.is_empty() and h + cost > BODY_MAX_H:
				out.append(_page_with(p, chunk))
				chunk = []
				h = 0.0
			chunk.append(para)
			h += cost
		out.append(_page_with(p, chunk))
	return out


func _page_with(p: Array, paras: Array) -> Array:
	var q: Array = p.duplicate()
	q[1] = "\n".join(PackedStringArray(paras))
	return q


func _show_page() -> void:
	var p: Array = _pages[_page]
	var tribe := Tribes.get_by_id(Campaign.player_tribe_id())
	var boy: String = tribe.display_name if tribe else "Göktürkler"
	_set_art(str(p[2]) if p.size() > 2 else "")
	_play_voice(str(p[3]) if p.size() > 3 and p[3] != null else "")
	_title.text = str(p[0])
	_body.text = str(p[1]).replace("{boy}", boy)
	_update_portraits(_body.text)
	_hint.text = tr("Devam  (Enter · Space · tık)      Atla  (Esc)") + "      %d / %d" % [_page + 1, _pages.size()]
	_body.modulate.a = 0.0
	var tw := create_tween()
	tw.tween_property(_body, "modulate:a", 1.0, 0.4)
	_sfx("beep", -16.0, 0.9)


## Sayfadaki "Ad: söz" satırlarından konuşanları bulur (en çok iki kişi).
func _update_portraits(text: String) -> void:
	var who: Array[String] = []
	for line in text.split("\n"):
		var i: int = line.find(":")
		if i < 2 or i > 22:
			continue
		var nm: String = line.substr(0, i).strip_edges()
		if nm.begins_with(">") or nm.begins_with("—") or nm.split(" ").size() > 3:
			continue
		if not who.has(nm):
			who.append(nm)
		if who.size() >= 2:
			break
	var left_on: bool = _portrait_l.call("set_speaker", who[0] if who.size() > 0 else "")
	var right_on: bool = _portrait_r.call("set_speaker", who[1] if who.size() > 1 else "")
	if not left_on and right_on:
		_portrait_r.call("set_speaker", "")
		_portrait_l.call("set_speaker", who[1])


func _next() -> void:
	if _choosing:
		return
	_page += 1
	if _page < _pages.size():
		_show_page()
	else:
		_finish()


func _finish() -> void:
	if Campaign.story_id == StoryData.CHOICE_AFTER and not _ending_shown:
		_show_choice()
		return
	if _ending_shown:
		get_tree().change_scene_to_file(Campaign.MENU_SCENE)
		return
	var next: String = Campaign.story_next if Campaign.story_next != "" else Campaign.MAP_SCENE
	get_tree().change_scene_to_file(next)


func _show_choice() -> void:
	_choosing = true
	_set_art("gizli")
	_title.text = "Ulu Pusat elinde"
	_title.visible = true
	_body.position.y = 740.0
	_portrait_l.call("set_speaker", "")
	_portrait_r.call("set_speaker", "")
	_body.text = "İnsanları korumak için onların özgürlüğünü elinden almaya hakkın var mı?"
	_hint.text = ""
	_choice_box.visible = true
	(_choice_box.get_child(0) as Button).grab_focus()


func _choose(ending_id: String) -> void:
	Campaign.set_ending({"ending_a": "A", "ending_b": "B", "ending_c": "C"}.get(ending_id, "A"))
	_choosing = false
	_choice_box.visible = false
	_ending_shown = true
	var sfx: Node = get_node_or_null("/root/Sfx")
	if sfx:
		sfx.call("play_music", _music_for(ending_id))
	_load_scene(ending_id)


func _unhandled_input(event: InputEvent) -> void:
	if _choosing:
		return
	var key := event as InputEventKey
	if key and key.pressed and not key.echo:
		match key.physical_keycode:
			KEY_ENTER, KEY_KP_ENTER, KEY_SPACE:
				_next()
			KEY_ESCAPE:
				_page = _pages.size()
				_finish()
		return
	var mb := event as InputEventMouseButton
	if mb and mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT:
		_next()


func _process(delta: float) -> void:
	_time += delta
	_backdrop.queue_redraw()


# ---------------------------------------------------------------- arayüz

func _build() -> void:
	var tribe := Tribes.get_by_id(Campaign.player_tribe_id())
	if tribe:
		_art_info = {"tribe_body": tribe.body_color, "tribe_acc": tribe.accent_color, "tribe_headgear": int(tribe.headgear)}

	var bg := ColorRect.new()
	bg.color = Color(0.05, 0.05, 0.07)
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bg)

	_backdrop = Control.new()
	_backdrop.position = ART_RECT.position
	_backdrop.size = ART_RECT.size
	_backdrop.clip_contents = true
	_backdrop.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_backdrop.draw.connect(_draw_backdrop)
	add_child(_backdrop)

	# Gerçek çizim varsa (assets/story/<ad>.png) kodla çizilen sahnenin yerine o gösterilir.
	# Resim tüm ekranı kaplar; yazının arkasına aşağı doğru koyulaşan gölge gelir.
	_picture = TextureRect.new()
	_picture.position = Vector2.ZERO
	_picture.size = Vector2(1920, 1080)
	_picture.pivot_offset = Vector2(960, 400)
	_picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	_picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_picture.visible = false
	add_child(_picture)

	var grad := Gradient.new()
	grad.offsets = PackedFloat32Array([0.0, 0.45, 0.62, 1.0])
	grad.colors = PackedColorArray([Color(0, 0, 0, 0), Color(0, 0, 0, 0), Color(0.02, 0.02, 0.03, 0.82),
		Color(0.02, 0.02, 0.03, 0.94)])
	var gtex := GradientTexture2D.new()
	gtex.gradient = grad
	gtex.fill_from = Vector2(0, 0)
	gtex.fill_to = Vector2(0, 1)
	gtex.width = 4
	gtex.height = 256
	_shade = TextureRect.new()
	_shade.texture = gtex
	_shade.position = Vector2.ZERO
	_shade.size = Vector2(1920, 1080)
	_shade.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_shade.stretch_mode = TextureRect.STRETCH_SCALE
	_shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_shade.visible = false
	add_child(_shade)

	_edge = ColorRect.new()
	var edge := _edge
	edge.color = Color(0.75, 0.6, 0.3)
	edge.position = Vector2(0, ART_RECT.end.y)
	edge.size = Vector2(1920, 4)
	add_child(edge)

	var panel := Panel.new()
	panel.position = PANEL_RECT.position
	panel.size = PANEL_RECT.size
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.03, 0.025, 0.03, 0.74)
	sb.border_color = Color(0.8, 0.63, 0.32, 0.55)
	sb.border_width_top = 2
	sb.set_corner_radius_all(12)
	sb.shadow_color = Color(0, 0, 0, 0.4)
	sb.shadow_size = 18
	panel.add_theme_stylebox_override("panel", sb)
	add_child(panel)

	_title = _label(Vector2(BODY_POS.x, 676), Vector2(BODY_W, 56), 40)
	_title.add_theme_color_override("font_color", Color(1.0, 0.85, 0.45))
	# Efecan: sayfa başlıklarına gerek yok (yalnızca son seçiminde görünür).
	_title.visible = false
	_portrait_l = SpeakerPortrait.new()
	_portrait_l.position = Vector2(30, 668)
	add_child(_portrait_l)
	_portrait_r = SpeakerPortrait.new()
	_portrait_r.position = Vector2(1686, 668)
	add_child(_portrait_r)
	_body = _label(BODY_POS, Vector2(BODY_W, BODY_MAX_H), BODY_FONT)
	_body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_body.add_theme_constant_override("line_spacing", LINE_SPACING)
	_body.add_theme_constant_override("paragraph_spacing", PARA_SPACING)
	_body.add_theme_color_override("font_color", Color(0.95, 0.93, 0.88))
	_hint = _label(Vector2(200, 1026), Vector2(1520, 36), 19)
	_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_hint.modulate = Color(0.75, 0.75, 0.8)
	for lb in [_title, _body, _hint]:
		lb.add_theme_constant_override("outline_size", 5)
		lb.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.7))

	_choice_box = VBoxContainer.new()
	_choice_box.position = Vector2(560, 790)
	_choice_box.add_theme_constant_override("separation", 16)
	_choice_box.visible = false
	add_child(_choice_box)
	var choices: Array = StoryData.CHOICES.duplicate()
	if Campaign.secret_unlocked():
		choices.append(StoryData.SECRET_CHOICE)
	for c in choices:
		var b := Button.new()
		b.text = str(c[0])
		b.custom_minimum_size = Vector2(800, 72)
		b.add_theme_font_size_override("font_size", 30)
		b.pressed.connect(_choose.bind(str(c[1])))
		_choice_box.add_child(b)


func _label(pos: Vector2, sz: Vector2, font_size: int) -> Label:
	var l := Label.new()
	l.position = pos
	l.size = sz
	l.add_theme_font_size_override("font_size", font_size)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(l)
	return l


func _set_art(id: String) -> void:
	if id == _art_id:
		return
	_art_id = id
	_picture.visible = false
	for ext in ["png", "jpg"]:
		var path: String = "res://assets/story/%s.%s" % [id, ext]
		if id != "" and ResourceLoader.exists(path):
			_picture.texture = load(path) as Texture2D
			_picture.visible = _picture.texture != null
			break
	_backdrop.visible = not _picture.visible
	_shade.visible = _picture.visible
	_edge.visible = not _picture.visible
	if _picture.visible:  # yavaş yakınlaşma (resme hayat verir)
		_picture.scale = Vector2.ONE
		create_tween().tween_property(_picture, "scale", Vector2.ONE * 1.06, 14.0).set_trans(Tween.TRANS_SINE)
	_backdrop.modulate.a = 0.0
	_picture.modulate.a = 0.0
	var tw := create_tween().set_parallel(true)
	tw.tween_property(_backdrop, "modulate:a", 1.0, 0.5)
	tw.tween_property(_picture, "modulate:a", 1.0, 0.5)


## Kodla çizilmiş sahne (story_art.gd).
func _draw_backdrop() -> void:
	StoryArt.draw_scene(_backdrop, _art_id, Rect2(Vector2.ZERO, ART_RECT.size), _time, _art_info)


func _sfx(sound: String, volume_db: float, pitch: float) -> void:
	var sfx: Node = get_node_or_null("/root/Sfx")
	if sfx:
		sfx.call("play", sound, volume_db, pitch)


func _exit_tree() -> void:
	_duck(false)
