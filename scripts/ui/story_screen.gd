extends Control
## Hikâye ekranı: ozanın anlattığı destan, sinematik ve adım adım.
## Sahne ağacı (kodla kurulur, .tscn'de yalnızca bu betik var):
##   StoryScreen (Control)
##   ├─ Backdrop      (story/cinematic_backdrop.gd)  görsel + Ken Burns + kıvılcım/toz + alt gölge
##   ├─ PortraitLeft  (speaker_portrait.gd)          sahnede ilk konuşan
##   ├─ PortraitRight (speaker_portrait.gd)          ikinci konuşan
##   ├─ DialogueBox   (story/dialogue_box.gd)        bronz çerçeveli kutu, daktilo yazısı
##   ├─ Hint (Label)                                 "Devam · Atla · 3 / 40"
##   ├─ ChoiceBox (VBoxContainer)                    finalden sonraki son seçimi
##   └─ VoicePlayer (AudioStreamPlayer)              adımın seslendirmesi
## Metinler data/story/hikaye.txt (İngilizcesi hikaye_en.txt). Her paragraf bir adım: "Ad: söz" diyalog, gerisi anlatıcı.
## Yeni sahne eklemek için yalnızca hikaye.txt'ye "=== sahne_adı ===" bölümü yazılır (bkz. dosyanın başı).
## Tuşlar: Enter / Space / sol tık → yazı akıyorsa tamamla, bittiyse sonraki adım · Esc sahneyi atla.
## Gösterilecek sahne Campaign.story_id, bitince açılacak sahne Campaign.story_next.

const Campaign := preload("res://scripts/progression/campaign.gd")
const RoadTrip := preload("res://scripts/progression/road_trip.gd")
const TribeChoices := preload("res://scripts/progression/tribe_choices.gd")
const Cinematic := preload("res://scripts/ui/story/cinematic.gd")
const StoryData := preload("res://scripts/progression/story_data.gd")
const FriendStory := preload("res://scripts/progression/friend_story.gd")
const Tribes := preload("res://scripts/progression/tribes.gd")
const SpeakerPortrait := preload("res://scripts/ui/speaker_portrait.gd")
const StorySteps := preload("res://scripts/ui/story/story_steps.gd")
const CinematicBackdrop := preload("res://scripts/ui/story/cinematic_backdrop.gd")
const DialogueBox := preload("res://scripts/ui/story/dialogue_box.gd")

## Hüzünlü hikâye müziği (assets/audio/music/hikaye_huzunlu) çalan sahneler; diğerlerinde "hikaye".
const SAD_SCENES: Array[String] = ["ara_6", "final_win", "ending_a", "ending_b", "ending_c"]
## Eski sayfa başına seslendirme klasörü (assets/voice/<sahne>_<sayfa>); adım sesi yoksa sayfanın ilk adımında çalar.
const PAGE_VOICE_DIR := "res://assets/voice/"

var _steps: Array = []
var _step: int = 0
var _scene_id: String = ""
var _choosing: bool = false
var _ending_shown: bool = false
var _leaving: bool = false  # sahneden çıkılıyor: başka girdi işlenmez
var _backdrop: Control
var _box: Control
var _portrait_l: Control
var _portrait_r: Control
var _hint: Label
var _title: Label
var _question: Label
var _choice_box: VBoxContainer
var _cine: Control
var _voice: AudioStreamPlayer
var _art_info: Dictionary = {}


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	# Kök Control tıkı yutmasın: fare tıkı _unhandled_input'a ulaşıp sayfayı ilerletsin.
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	get_tree().paused = false
	Engine.time_scale = 1.0
	_build()
	Campaign.block_input(get_tree(), 0.35)
	# 2.0: bazı sahnelerden önce kısa sinematik (atlanabilir).
	if Cinematic.has_clip(Campaign.story_id):
		_cine = Cinematic.new()
		_cine.name = "Cinematic"
		add_child(_cine)
		_cine.finished.connect(_start_story)
		_cine.play(Campaign.story_id)
		return
	_start_story()


func _start_story() -> void:
	_cine = null
	if get_node_or_null("/root/Sfx"):
		get_node("/root/Sfx").call("play_music", _music_for(Campaign.story_id))
	Campaign.block_input(get_tree(), 0.3)
	_load_scene(Campaign.story_id)


func _load_scene(id: String) -> void:
	_scene_id = id
	var pages: Array = _tag_page_voice(FriendStory.merge(id, StoryData.get_scene(id), Campaign.tournament_order()), id)
	pages = RoadTrip.take(pages)               # boylar arası yolda sahnenin yalnız o bölümü okunur
	if id == "intro" and Campaign.secret_unlocked():
		var secret: Array = _tag_page_voice(StoryData.get_scene(StoryData.SECRET_INTRO), StoryData.SECRET_INTRO)
		if not secret.is_empty():
			pages = secret + pages.slice(StoryData.SECRET_INTRO_REPLACES)
	if id in ["ending_a", "ending_b", "ending_c"]:
		# Boy seçimlerine göre "Yedi boyun hâli" sayfası (tribe_choices.gd).
		var epi: Array = TribeChoices.epilogue_page(Campaign.tournament_order(Campaign.player_tribe_id()))
		if not epi.is_empty():
			# "— SON —" sayfasından önce gelsin.
			var last: String = str(pages[-1][1]) if not pages.is_empty() else ""
			if last.length() < 20 and (last.contains("SON") or last.contains("END")):
				pages = pages.slice(0, pages.size() - 1) + [epi] + [pages[-1]]
			else:
				pages = pages + [epi]
	var tribe := Tribes.get_by_id(Campaign.player_tribe_id())
	var boy: String = tr(tribe.display_name) if tribe else tr("Göktürkler")
	_steps = StorySteps.build(id, pages, boy, Callable(_box, "fits"), Campaign.player_tribe_id())
	_step = 0
	_portrait_l.call("set_speaker", "")
	_portrait_r.call("set_speaker", "")
	if _steps.is_empty():
		_finish()
		return
	_show_step()


func _music_for(id: String) -> String:
	var sfx: Node = get_node_or_null("/root/Sfx")
	if id in SAD_SCENES and sfx and sfx.has_method("has_music") and sfx.call("has_music", "hikaye_huzunlu"):
		return "hikaye_huzunlu"
	return "hikaye"


## Sayfalara seslendirme bilgisini ekler: eski sayfa anahtarı "<sahne>_<sayfa no>", kaynak sahne ve
## o sahnede bu sayfadan önceki paragraf sayısı (adım sesi numarası bununla hesaplanır).
func _tag_page_voice(pages: Array, scene: String) -> Array:
	var out: Array = []
	var paras: int = 0
	var no: int = 0  # sahnenin kendi sayfa numarası (araya giren arkadaş sayfaları sayılmaz)
	for i in pages.size():
		var q: Array = (pages[i] as Array).duplicate()
		while q.size() < 3:
			q.append("")
		if q.size() > 3 and str(q[3]) != "":  # arkadaş sayfası: kendi ses anahtarı var
			q.resize(6)
			q[4] = q[3]
			q[5] = 0
			out.append(q)
			continue
		no += 1
		q.resize(6)
		q[3] = "%s_%d" % [scene, no]
		q[4] = scene
		q[5] = paras
		paras += StorySteps.count_paras(str(q[1]))
		out.append(q)
	return out


# ---------------------------------------------------------------- akış

func _show_step() -> void:
	var s: Dictionary = _steps[_step]
	_backdrop.call("set_art", str(s.get("art", "")))
	var has_portrait: bool = _update_portraits(s)
	_box.call("show_step", s, not has_portrait)
	_play_voice(s)
	_hint.text = tr("Devam  (Enter · Boşluk · tık)      Atla  (Esc)") + "      %d / %d" % [_step + 1, _steps.size()]


## Konuşanı portre yuvasına yerleştirir: ilk gelen sola, ikinci sağa; üçüncü kişi en uzun süredir
## konuşmayanın yerine geçer. Konuşan parlar, öteki kararır; anlatıcıda ikisi de kararır.
## true = konuşanın portresi var (adı portrenin altında yazar).
var _last_slot: Control


func _update_portraits(s: Dictionary) -> bool:
	if str(s.get("type")) != "dialogue":
		for p in [_portrait_l, _portrait_r]:
			p.call("set_mood", "narrator")
		return false
	var who: String = str(s.get("speaker", ""))
	var slot: Control = null
	for p in [_portrait_l, _portrait_r]:
		if str(p.get("speaker")) == who and p.visible:
			slot = p
	# Ozan'ın kim olduğu yalnız Destan Sonu'nda görünür; açılışta yüzü gösterilmez, Karanlık Son'da ozan Umay'dır.
	if slot == null and (not SpeakerPortrait.has_portrait(who) or (who == "Ozan" and _scene_id != "ending_a")):
		for p in [_portrait_l, _portrait_r]:
			p.call("set_mood", "listening")
		return false
	if slot == null:
		if not _portrait_l.visible:
			slot = _portrait_l
		elif not _portrait_r.visible:
			slot = _portrait_r
		else:
			slot = _portrait_r if _last_slot == _portrait_l else _portrait_l
		slot.call("set_speaker", who)
	_last_slot = slot
	for p in [_portrait_l, _portrait_r]:
		p.call("set_mood", "speaking" if p == slot else "listening")
	return true


func _advance() -> void:
	if _choosing:
		return
	if _box.call("is_typing"):
		_box.call("complete")
		return
	_goto(_step + 1)


## Belirli adıma git (testler de kullanır).
func _goto(i: int) -> void:
	_step = i
	if _step < _steps.size():
		_sfx("beep", -20.0, 0.85)
		_show_step()
	else:
		_finish()


func _finish() -> void:
	if _leaving:
		return
	_voice.stop()
	_duck(false)
	if Campaign.story_id == StoryData.CHOICE_AFTER and not _ending_shown:
		_show_choice()
		return
	_leaving = true
	Campaign.block_input(get_tree())
	if _ending_shown:
		get_tree().change_scene_to_file(Campaign.MENU_SCENE)
		return
	var next: String = Campaign.story_next if Campaign.story_next != "" else Campaign.MAP_SCENE
	get_tree().change_scene_to_file(next)


func _show_choice() -> void:
	_choosing = true
	_backdrop.call("set_art", "gizli")
	for p in [_portrait_l, _portrait_r]:
		p.call("set_speaker", "")
	_box.visible = false
	_hint.text = ""
	_title.text = tr("Ulu Pusat elinde")
	_question.text = tr("Sevdiklerini ve halkını korumak uğruna onların seçim hakkını elinden alır mısın?")
	_title.visible = true
	_question.visible = true
	_choice_box.visible = true
	(_choice_box.get_child(0) as Button).grab_focus()


func _choose(ending_id: String) -> void:
	Campaign.set_ending({"ending_a": "A", "ending_b": "B", "ending_c": "C"}.get(ending_id, "A"))
	_choosing = false
	_choice_box.visible = false
	_title.visible = false
	_question.visible = false
	_box.visible = true
	_ending_shown = true
	var sfx: Node = get_node_or_null("/root/Sfx")
	if sfx:
		sfx.call("play_music", _music_for(ending_id))
	_load_scene(ending_id)


func _unhandled_input(event: InputEvent) -> void:
	if _choosing or _leaving or _cine != null or not is_inside_tree():
		return
	if Campaign.input_blocked():  # önceki ekrandan taşan basışlar sayfa atlatmasın
		get_viewport().set_input_as_handled()
		return
	var key := event as InputEventKey
	if key and key.pressed and not key.echo:
		match key.physical_keycode:
			KEY_ENTER, KEY_KP_ENTER, KEY_SPACE:
				get_viewport().set_input_as_handled()  # sahne değişmeden önce (sonra görüntü alanı yok)
				_advance()
			KEY_ESCAPE:
				get_viewport().set_input_as_handled()
				_step = _steps.size()
				_finish()
		return
	var mb := event as InputEventMouseButton
	if mb and mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT:
		get_viewport().set_input_as_handled()
		_advance()


# ---------------------------------------------------------------- seslendirme

## Adımın sesini çalar; önceki ses kesilir. Adım sesi yoksa sayfanın ilk adımında eski sayfa sesi denenir.
func _play_voice(s: Dictionary) -> void:
	var path: String = str(s.get("audio_path", ""))
	if path == "" and str(s.get("page_voice", "")) != "":
		path = StorySteps.voice_path(str(s["page_voice"]), PAGE_VOICE_DIR)
	if path == "":
		if bool(s.get("continues", false)):
			return  # bölünmüş paragrafın devamı: ses sürsün
		# Sayfa sesi sürüyorsa (aynı sayfanın sonraki adımları) kesme.
		if str(s.get("page_voice", "")) != "" or _voice_from_page == "":
			_voice.stop()
			_voice_from_page = ""
			_duck(false)
		return
	_voice_from_page = path if str(s.get("audio_path", "")) == "" else ""
	var stream: AudioStream = load(path)
	if stream is AudioStreamOggVorbis:
		(stream as AudioStreamOggVorbis).loop = false
	elif stream is AudioStreamMP3:
		(stream as AudioStreamMP3).loop = false
	_voice.stop()
	_voice.stream = stream
	_voice.play()
	_duck(true)


var _voice_from_page: String = ""


## Konuşma sırasında müziği kısar.
func _duck(on: bool) -> void:
	var sfx: Node = get_node_or_null("/root/Sfx")
	if sfx and sfx.has_method("duck_music"):
		sfx.call("duck_music", on)


# ---------------------------------------------------------------- arayüz

func _build() -> void:
	var tribe := Tribes.get_by_id(Campaign.player_tribe_id())
	if tribe:
		_art_info = {"tribe_body": tribe.body_color, "tribe_acc": tribe.accent_color, "tribe_headgear": int(tribe.headgear)}

	_backdrop = CinematicBackdrop.new()
	_backdrop.name = "Backdrop"
	_backdrop.set("art_info", _art_info)
	add_child(_backdrop)

	_portrait_l = SpeakerPortrait.new()
	_portrait_l.name = "PortraitLeft"
	_portrait_l.position = Vector2(48, 786)
	add_child(_portrait_l)
	_portrait_r = SpeakerPortrait.new()
	_portrait_r.name = "PortraitRight"
	_portrait_r.position = Vector2(1668, 786)
	add_child(_portrait_r)

	_box = DialogueBox.new()
	_box.name = "DialogueBox"
	add_child(_box)

	_hint = _label(Vector2(200, 1040), Vector2(1520, 32), 18)
	_hint.name = "Hint"
	_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_hint.modulate = Color(0.78, 0.74, 0.66, 0.8)

	_title = _label(Vector2(0, 640), Vector2(1920, 60), 46)
	_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_title.add_theme_color_override("font_color", Color("#C89D54").lightened(0.2))
	if ResourceLoader.exists("res://assets/fonts/Cinzel.ttf"):
		_title.add_theme_font_override("font", load("res://assets/fonts/Cinzel.ttf"))
	_title.visible = false
	_question = _label(Vector2(260, 712), Vector2(1400, 70), 30)
	_question.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_question.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_question.visible = false
	for lb in [_hint, _title, _question]:
		lb.add_theme_constant_override("outline_size", 6)
		lb.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.8))

	_choice_box = VBoxContainer.new()
	_choice_box.name = "ChoiceBox"
	_choice_box.position = Vector2(560, 800)
	_choice_box.add_theme_constant_override("separation", 16)
	_choice_box.visible = false
	add_child(_choice_box)
	var choices: Array = StoryData.CHOICES.duplicate()
	if Campaign.secret_unlocked():
		choices.append(StoryData.SECRET_CHOICE)
	for c in choices:
		var b := Button.new()
		b.text = str(c[0])
		b.custom_minimum_size = Vector2(800, 64)
		b.add_theme_font_size_override("font_size", 28)
		b.pressed.connect(_choose.bind(str(c[1])))
		_choice_box.add_child(b)

	_voice = AudioStreamPlayer.new()
	_voice.name = "VoicePlayer"
	for bus in ["Voice", "SFX", "Master"]:
		if AudioServer.get_bus_index(bus) != -1:
			_voice.bus = bus
			break
	_voice.finished.connect(func() -> void: _duck(false))
	add_child(_voice)


func _label(pos: Vector2, sz: Vector2, font_size: int) -> Label:
	var l := Label.new()
	l.position = pos
	l.size = sz
	l.add_theme_font_size_override("font_size", font_size)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(l)
	return l


func _sfx(sound: String, volume_db: float, pitch: float) -> void:
	var sfx: Node = get_node_or_null("/root/Sfx")
	if sfx:
		sfx.call("play", sound, volume_db, pitch)


func _exit_tree() -> void:
	_duck(false)
