extends Node
## Settings (otomatik yüklenen düğüm, /root/Settings): oyuncu ayarları.
## Kayıt: user://settings.cfg  ([audio] master/music/sfx 0..1, [video] fullscreen, resolution, vsync,
##                               [keys] <eylem> = fiziksel tuş kodu)
## Ses veri yolları: Master, Music, SFX (yoksa açılışta oluşturulur; Sfx sesleri SFX yolundan çalar).
## Gamepad: tüm eylemlere varsayılan kol düğmeleri eklenir (sol çubuk hareket, A zıpla, X savur, RB/LT savun, B dalış).

const PATH := "user://settings.cfg"
const Controller := preload("res://scripts/character/character_controller.gd")

## Ayarlar menüsünde değiştirilebilen eylemler: [eylem, Türkçe ad, İngilizce ad].
const REBINDABLE := [
	["move_left", "Sola git", "Move left"],
	["move_right", "Sağa git", "Move right"],
	["jump", "Zıpla", "Jump"],
	["dive", "Kaçış (yerde) / Dalış (havada)", "Dodge (ground) / Dive (air)"],
	["swing", "Savur (basılı: güç topla)", "Swing (hold: charge)"],
	["guard", "Savun", "Guard"],
	["tribe_move", "Boy hareketi", "Tribe move"],
]
## Türkçe seçiliyken tuş adları da Türkçe görünsün.
const KEY_NAMES_TR := {"Space": "Boşluk", "Shift": "Shift", "Ctrl": "Ctrl", "Enter": "Enter", "Escape": "Esc",
	"Left": "Sol ok", "Right": "Sağ ok", "Up": "Yukarı ok", "Down": "Aşağı ok", "Tab": "Tab",
	"Backspace": "Geri sil", "Alt": "Alt"}
const RESOLUTIONS := [Vector2i(1280, 720), Vector2i(1600, 900), Vector2i(1920, 1080), Vector2i(2560, 1440)]

func rebindable() -> Array:
	return REBINDABLE


func resolutions() -> Array:
	return RESOLUTIONS


var master: float = 1.0
var music: float = 0.8
var sfx: float = 0.9
## Steam oyunları gibi ilk açılış tam ekran (ayarlardan kapatılabilir).
var fullscreen: bool = true
var resolution: int = 0
var vsync: bool = true
var language: String = "tr"  # "tr" ya da "en"
var difficulty: int = 1  # 0 Kolay, 1 Normal, 2 Zor (scripts/managers/difficulty.gd)
var graphics: int = 1  # 3D bölümler: 0 Düşük, 1 Orta, 2 Yüksek (scripts/world/world_quality.gd)
var opening_pictures: bool = false  # açılış resimli oynasın (3D yerine)
var look_speed: float = 0.5  # 3D bölümlerde bakış hızı (0.5 = olağan)
var look_flip: bool = false  # dikey bakış ters
var hold_once: bool = false  # basılı tutmak yerine bir kez basmak yeter
var talk_size: int = 1  # 3D konuşma kutusu: 0 Küçük, 1 Orta, 2 Büyük (scripts/world/speech_box.gd)
var _translations: Array = []
var _added: Dictionary = {}
var keys: Dictionary = {}  # eylem -> physical_keycode (birincil tuş)


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_ensure_buses()
	Controller._ensure_actions()
	_ensure_gamepad()
	load_settings()
	_load_translations()
	apply_all()
	preload("res://scripts/ui/ui_style.gd").apply_theme()
	if "--3d-test" in OS.get_cmdline_user_args():      # kendi kendine deneme ve akıcılık ölçümü
		add_child((load("res://scripts/world/ride_check.gd") as GDScript).new())


func load_settings() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(PATH) != OK:
		return
	master = float(cfg.get_value("audio", "master", master))
	music = float(cfg.get_value("audio", "music", music))
	sfx = float(cfg.get_value("audio", "sfx", sfx))
	fullscreen = bool(cfg.get_value("video", "fullscreen", fullscreen))
	resolution = int(cfg.get_value("video", "resolution", resolution))
	vsync = bool(cfg.get_value("video", "vsync", vsync))
	language = str(cfg.get_value("general", "language", language))
	difficulty = clampi(int(cfg.get_value("general", "difficulty", difficulty)), 0, 2)
	graphics = clampi(int(cfg.get_value("video", "graphics", graphics)), 0, 2)
	opening_pictures = bool(cfg.get_value("general", "opening_pictures", opening_pictures))
	look_speed = clampf(float(cfg.get_value("general", "look_speed", look_speed)), 0.0, 1.0)
	look_flip = bool(cfg.get_value("general", "look_flip", look_flip))
	hold_once = bool(cfg.get_value("general", "hold_once", hold_once))
	talk_size = clampi(int(cfg.get_value("general", "talk_size", talk_size)), 0, 2)
	if cfg.has_section("keys"):
		for a in cfg.get_section_keys("keys"):
			keys[a] = int(cfg.get_value("keys", a))


func save_settings() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("audio", "master", master)
	cfg.set_value("audio", "music", music)
	cfg.set_value("audio", "sfx", sfx)
	cfg.set_value("video", "fullscreen", fullscreen)
	cfg.set_value("video", "resolution", resolution)
	cfg.set_value("video", "vsync", vsync)
	cfg.set_value("video", "graphics", graphics)
	cfg.set_value("general", "language", language)
	cfg.set_value("general", "difficulty", difficulty)
	cfg.set_value("general", "opening_pictures", opening_pictures)
	cfg.set_value("general", "look_speed", look_speed)
	cfg.set_value("general", "look_flip", look_flip)
	cfg.set_value("general", "hold_once", hold_once)
	cfg.set_value("general", "talk_size", talk_size)
	for a in keys:
		cfg.set_value("keys", a, keys[a])
	cfg.save(PATH)


## Fare ve çubukla bakışın çarpanı (x yatay, y dikey).
func look_scale() -> Vector2:
	var k: float = 0.4 + 1.2 * look_speed
	return Vector2(k, -k if look_flip else k)


func apply_all() -> void:
	apply_language()
	apply_audio()
	apply_video()
	for a in keys:
		_set_primary_key(a, int(keys[a]))


func apply_language() -> void:
	# Godot, seçili dilde çeviri bulamazsa yedek dile (İngilizce) düşer; Türkçe seçiliyken
	# İngilizce yazılar çıkmasın diye İngilizce çeviri yalnızca İngilizce seçiliyken yüklü kalır.
	for t in _translations:
		var tr_res: Translation = t
		var want: bool = tr_res.locale == language
		var has: bool = _added.has(tr_res.locale)
		if want and not has:
			TranslationServer.add_translation(tr_res)
			_added[tr_res.locale] = true
		elif not want and has:
			TranslationServer.remove_translation(tr_res)
			_added.erase(tr_res.locale)
	TranslationServer.set_locale(language)


## data/lang/<dil>.txt dosyalarından çeviri yükler ("Türkçe = English" satırları). Türkçe metin anahtardır.
func _load_translations() -> void:
	for lang in ["en"]:
		var f := FileAccess.open("res://data/lang/%s.txt" % lang, FileAccess.READ)
		if f == null:
			continue
		var t := Translation.new()
		t.locale = lang
		for raw in f.get_as_text().split("\n"):
			var line: String = raw.strip_edges()
			if line == "" or line.begins_with("//"):
				continue
			var i := line.find(" = ")
			if i <= 0:
				continue
			t.add_message(line.substr(0, i).replace("\\n", "\n"), line.substr(i + 3).replace("\\n", "\n"))
		_translations.append(t)


func apply_audio() -> void:
	_set_bus("Master", master)
	_set_bus("Music", music)
	_set_bus("SFX", sfx)


func apply_video() -> void:
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_ENABLED if vsync else DisplayServer.VSYNC_DISABLED)
	# Bazı dizüstülerde (NVIDIA Optimus) dikey eşitleme yok sayılıyor ve oyun binlerce FPS'e çıkıyor:
	# ekran kartı tam yükte çalışıp kare sunumu düzensizleşiyor. Kareyi ekran yenileme hızıyla sınırla.
	var hz: float = DisplayServer.screen_get_refresh_rate()
	if hz < 30.0:
		hz = 60.0
	Engine.max_fps = int(roundf(hz)) if vsync else maxi(int(roundf(hz)) * 2, 240)
	if fullscreen:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)
	else:
		if DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_FULLSCREEN:
			DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
		var size: Vector2i = RESOLUTIONS[clampi(resolution, 0, RESOLUTIONS.size() - 1)]
		var screen: Vector2i = DisplayServer.screen_get_size()
		size = Vector2i(mini(size.x, screen.x), mini(size.y, screen.y))
		DisplayServer.window_set_size(size)
		DisplayServer.window_set_position(DisplayServer.screen_get_position() + (screen - size) / 2)


## Eylemin birincil klavye tuşunu değiştirir (fare ve gamepad atamaları kalır).
func rebind(action: String, physical_keycode: int) -> void:
	keys[action] = physical_keycode
	_set_primary_key(action, physical_keycode)
	save_settings()


func reset_keys() -> void:
	keys.clear()
	for a in Controller.ACTIONS:
		_set_primary_key(a, int(Controller.ACTIONS[a][0]))
	save_settings()


func key_name(action: String) -> String:
	for ev in InputMap.action_get_events(action):
		var k := ev as InputEventKey
		if k:
			var n: String = OS.get_keycode_string(k.physical_keycode)
			if language == "tr":
				n = KEY_NAMES_TR.get(n, n)
			return n
	return "-"


func _set_primary_key(action: String, physical_keycode: int) -> void:
	if not InputMap.has_action(action):
		return
	var first: InputEventKey = null
	for ev in InputMap.action_get_events(action):
		if ev is InputEventKey:
			first = ev
			break
	if first:
		InputMap.action_erase_event(action, first)
	var ne := InputEventKey.new()
	ne.physical_keycode = physical_keycode as Key
	InputMap.action_add_event(action, ne)


func _ensure_buses() -> void:
	for bus in ["Music", "SFX"]:
		if AudioServer.get_bus_index(bus) == -1:
			AudioServer.add_bus()
			var i := AudioServer.bus_count - 1
			AudioServer.set_bus_name(i, bus)
			AudioServer.set_bus_send(i, "Master")


func _set_bus(bus: String, v: float) -> void:
	var i := AudioServer.get_bus_index(bus)
	if i == -1:
		return
	AudioServer.set_bus_volume_db(i, linear_to_db(maxf(v, 0.0001)))
	AudioServer.set_bus_mute(i, v <= 0.001)


func _ensure_gamepad() -> void:
	_add_joy_axis("move_left", JOY_AXIS_LEFT_X, -1.0)
	_add_joy_axis("move_right", JOY_AXIS_LEFT_X, 1.0)
	_add_joy_axis("dive", JOY_AXIS_LEFT_Y, 1.0)
	_add_joy_button("move_left", JOY_BUTTON_DPAD_LEFT)
	_add_joy_button("move_right", JOY_BUTTON_DPAD_RIGHT)
	_add_joy_button("jump", JOY_BUTTON_A)
	_add_joy_button("dive", JOY_BUTTON_B)
	_add_joy_button("swing", JOY_BUTTON_X)
	_add_joy_button("guard", JOY_BUTTON_RIGHT_SHOULDER)
	_add_joy_button("tribe_move", JOY_BUTTON_Y)
	_add_joy_axis("guard", JOY_AXIS_TRIGGER_LEFT, 1.0)
	_add_joy_axis("swing", JOY_AXIS_TRIGGER_RIGHT, 1.0)


func _add_joy_button(action: String, button: JoyButton) -> void:
	if not InputMap.has_action(action):
		InputMap.add_action(action)
	var ev := InputEventJoypadButton.new()
	ev.button_index = button
	InputMap.action_add_event(action, ev)


func _add_joy_axis(action: String, axis: JoyAxis, dir: float) -> void:
	if not InputMap.has_action(action):
		InputMap.add_action(action)
	InputMap.action_set_deadzone(action, 0.35)
	var ev := InputEventJoypadMotion.new()
	ev.axis = axis
	ev.axis_value = dir
	InputMap.action_add_event(action, ev)


## Oyun kapanırken sebebi kayda yazılsın (beklenmedik kapanmaları ayırt etmek için).
func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST:
		print("[ULU] Çıkış: pencere kapatma isteği (Alt+F4 / X / sistem)")
	elif what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		print("[ULU] Pencere odağı kaybetti")
