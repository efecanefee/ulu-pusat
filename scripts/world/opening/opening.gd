extends Node3D
## 3D açılış: hikâyenin ilk on sahnesi sırayla. Sözler hikaye.txt / hikaye_en.txt dosyasından gelir; burada söz yazılmaz.
## Her sahne scripts/world/opening/<resim adı>.gd dosyasındadır ve opening_scene.gd'yi genişletir.
## Bu betik sırayı, perdeyi, duraklatma menüsünü, atlamayı ve kaldığın yeri yönetir; bitince boy seçimi açılır.

signal scene_started(id: String)

const Campaign := preload("res://scripts/progression/campaign.gd")
const StoryData := preload("res://scripts/progression/story_data.gd")
const StorySteps := preload("res://scripts/ui/story/story_steps.gd")
const Quality := preload("res://scripts/world/world_quality.gd")
const Kit := preload("res://scripts/world/world_kit.gd")
const TalkBox := preload("res://scripts/world/talk_box.gd")
const Hud := preload("res://scripts/world/opening/opening_hud.gd")
const PauseMenu := preload("res://scripts/ui/pause_menu.gd")

const SCENE := "res://scenes/world/opening.tscn"
const SAVE := "user://acilis.cfg"
## true: "Destan" düğmesi 3D açılışla başlar (ayar "Resimli" ise resimli açılışla). false: her zaman resimli açılış.
const READY := true
const ORDER: Array[String] = ["kirik_hatira", "ruya", "ozan", "oba", "bir_soru", "bekci_sandigi", "baskin", "fidye", "usta", "kilic"]
## Sahneden önce oynayan sözsüz film: köy baskını.
const FILM := {"baskin": "akin"}

static var any_card: bool = false         # otomatik deneme: ekran kartı aranmaz
static var start_at: int = 0              # menüden "kaldığın yerden" açılırken

var index: int = -1
var scene: Node3D                         # oynayan sahne
var talk: TalkBox
var hud: Hud
var pause: PauseMenu
var level: int = 1
var secret: bool = false                  # gizli yol açık: ilk iki sahne değişir
var my_arrows: Array = []                 # oyuncunun hedefe sapladığı oklar; baskın sahnesinde hâlâ oradadır
var bot_lift: bool = false                # otomatik deneme: Savur basılı
var bot_back: bool = false                # otomatik deneme: S basılı
var film: bool = false                    # şu an oynayan, sahnenin önündeki film
var _pages: Array = []
var _leaving: bool = false
var _voice := AudioStreamPlayer.new()       # anlatıcının sesi
var _kept: bool = false
var _was_down: bool = false


## Bu bilgisayar 3D açılışı açabilir mi? Açamıyorsa ya da oyuncu istemezse resimli açılış oynar.
static func wanted() -> bool:
	var st: Node = (Engine.get_main_loop() as SceneTree).root.get_node_or_null("Settings")
	return (any_card or Quality.advanced()) and not (st and bool(st.get("opening_pictures")))


## Yarım kalan açılışın sahnesi; yoksa -1.
static func saved() -> int:
	var c := ConfigFile.new()
	if c.load(SAVE) != OK:
		return -1
	return clampi(int(c.get_value("acilis", "sahne", -1)), -1, ORDER.size() - 1)


static func _save(i: int) -> void:
	var c := ConfigFile.new()
	c.set_value("acilis", "sahne", i)
	c.save(SAVE)


static func clear_save() -> void:
	if FileAccess.file_exists(SAVE):
		DirAccess.remove_absolute(SAVE)


func _ready() -> void:
	get_tree().paused = false
	Engine.time_scale = 1.0
	hud = Hud.new()
	add_child(hud)
	talk = TalkBox.new()
	add_child(talk)
	talk.clues_visible(false)
	pause = PauseMenu.new()
	pause.tribe_scene_path = ""
	pause.equipment_scene_path = ""
	pause.items = [["Bu sahneyi atla", skip_scene], ["Açılışı atla", finish]]
	add_child(pause)
	pause.opened.connect(func() -> void: Input.mouse_mode = Input.MOUSE_MODE_VISIBLE)
	pause.closed.connect(_grab_mouse)
	var st: Node = get_node_or_null("/root/Settings")
	level = int(st.get("graphics")) if st else 1
	secret = Campaign.secret_unlocked()
	_voice.finished.connect(_duck.bind(false))
	add_child(_voice)
	_pages = _numbered(StoryData.get_scene("intro"), "intro")
	if secret:
		var s: Array = _numbered(StoryData.get_scene(StoryData.SECRET_INTRO), StoryData.SECRET_INTRO)
		if not s.is_empty():
			_pages = s + _pages.slice(StoryData.SECRET_INTRO_REPLACES)
	if _pages.size() != ORDER.size():
		push_error("Açılış metni %d sayfa, sahne sayısı %d" % [_pages.size(), ORDER.size()])
	hud.black(1.0)
	go(clampi(start_at, 0, ORDER.size() - 1))
	start_at = 0


## Sahneyi açar: eskisi silinir, yenisi perde kapalıyken kurulur, sonra kendi akışını oynatır.
func go(i: int, with_film: bool = true) -> void:
	if _leaving:
		return
	if i >= ORDER.size():
		finish()
		return
	index = i
	_save(i)
	hud.reset()
	hush_voice()
	_hush()
	_kept = false
	if scene:
		scene.queue_free()
	film = with_film and FILM.has(ORDER[i])
	scene = (load("res://scripts/world/opening/%s.gd" % (FILM[ORDER[i]] if film else ORDER[i])) as GDScript).new()
	scene.d = self
	scene.steps = [] if film else _steps(i)
	add_child(scene)
	apply_quality(level)
	_grab_mouse()
	scene_started.emit(ORDER[i])
	scene.start()


## Yarım kalan konuşmayı kapatır (sahne atlanınca).
func _hush() -> void:
	if talk.asking():
		talk.pick(0)
	talk.active = false
	talk._panel.visible = false
	talk.hint("")


## Sayfalara ses numarası için sahne adını ve kendinden önceki söz sayısını ekler.
static func _numbered(pages: Array, from: String) -> Array:
	var out: Array = []
	var paras: int = 0
	for p: Array in pages:
		var q: Array = p.duplicate()
		q.resize(6)
		q[3] = ""
		q[4] = from
		q[5] = paras
		paras += StorySteps.count_paras(str(q[1]))
		out.append(q)
	return out


## Anlatıcının sözünü okutur; ekranda kalacağı süreyi döndürür (ses yoksa 0).
func read_aloud(s: Dictionary) -> float:
	var path: String = str(s.get("audio_path", ""))
	if path == "" and not bool(s.get("continues", false)) or path == "" and _voice.stream == null:
		hush_voice()
		return 0.0
	if path != "":
		_voice.stream = load(path)
		_voice.play()
		_duck(true)
	else:                                            # uzun sözün devamı: oyuncu ilk parçayı kestiyse buradan sürer
		var at: float = float(s["voice_from"]) * _voice.stream.get_length()
		if not _voice.playing or _voice.get_playback_position() < at - 0.8:
			_voice.play(at)
			_duck(true)
	return _voice.stream.get_length() * float(s["voice_share"]) + 0.5


## keep: söz sürüyor, yalnızca ses kesildi (devamı okunabilir).
func hush_voice(keep: bool = false) -> void:
	_voice.stop()
	if not keep:
		_voice.stream = null
	_duck(false)


## Anlatıcı konuşurken müzik kısılır.
func _duck(on: bool) -> void:
	var sfx: Node = get_node_or_null("/root/Sfx")
	if sfx and sfx.has_method("duck_music"):
		sfx.call("duck_music", on)


func _steps(i: int) -> Array:
	if i >= _pages.size():
		return []
	return StorySteps.build("intro", [_pages[i]], "", hud.fits)


## Sahne kendi bitişini bildirir.
func done(from: Node3D) -> void:
	if from == scene:
		go.call_deferred(index if film else index + 1, not film)


func skip_scene() -> void:
	pause.close()
	hud.black(1.0)
	go(index if film else index + 1, not film)


## Açılış biter (ya da atlanır): boy seçimi bugünkü gibi açılır. Eski destan, yemin edilene kadar silinmez.
func finish() -> void:
	if _leaving:
		return
	_leaving = true
	hush_voice()
	clear_save()
	get_tree().paused = false
	Campaign.choosing_tribe = true
	Campaign.block_input(get_tree())
	get_tree().change_scene_to_file(Campaign.TRIBE_SCENE)


func apply_quality(l: int) -> void:
	level = l
	if scene:
		scene.quality(l)


func use() -> void:
	if talk.active:
		talk.advance()
	elif scene:
		scene.use()


## Savur tuşu basılı mı (yayı germe, kılıcı kaldırma).
func lifting() -> bool:
	var down: bool = Input.is_action_pressed("swing") or Input.is_physical_key_pressed(KEY_SPACE)
	var st: Node = get_node_or_null("/root/Settings")
	if st and bool(st.get("hold_once")):      # bir kez bas: başlar, yeniden bas: bırakır
		if down and not _was_down:
			_kept = not _kept
		_was_down = down
		down = _kept
	return bot_lift or down


func pulling() -> bool:
	return bot_back or Input.is_physical_key_pressed(KEY_S) or Input.is_physical_key_pressed(KEY_DOWN) or Input.get_joy_axis(0, JOY_AXIS_LEFT_Y) > 0.5


## Ayarlardaki bakış hızı (x yatay, y dikey).
func look_scale() -> Vector2:
	var st: Node = get_node_or_null("/root/Settings")
	return st.look_scale() if st else Vector2.ONE


func _grab_mouse() -> void:
	if DisplayServer.get_name() != "headless":
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _process(_delta: float) -> void:
	var st: Node = get_node_or_null("/root/Settings")       # ayar duraklatma menüsünden değişebilir
	if st and int(st.get("graphics")) != level:
		apply_quality(int(st.get("graphics")))


func _unhandled_input(event: InputEvent) -> void:
	if event.is_echo() or not event.is_pressed():
		return
	var ok: bool = event is InputEventKey and event.physical_keycode in [KEY_E, KEY_ENTER, KEY_KP_ENTER]
	ok = ok or event is InputEventJoypadButton and event.button_index == JOY_BUTTON_A
	ok = ok or event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and (talk.active or hud.telling())
	if ok:
		get_viewport().set_input_as_handled()
		use()


func _exit_tree() -> void:
	_duck(false)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	Quality.restore(get_viewport())
	Kit.clear()
