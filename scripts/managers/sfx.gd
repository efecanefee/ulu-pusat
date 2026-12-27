extends Node
## Sfx: geçici ses efektleri (otomatik yüklenen düğüm, /root/Sfx).
## Kullanım: Sfx.play("hit", ses_seviyesi_db, perde). Sesler assets/audio/sfx/*.wav.
## Sesler ve müzik program ile üretildi (kopuz teli ve kam davulu benzetimi).
## Müzik: Sfx.play_music("bozkir" | "savas" | "kut" | "hikaye") — assets/audio/music/<ad>.ogg, döngülü,
## yumuşak geçişli; aynı parça zaten çalıyorsa baştan başlamaz. Müzik "Music" veri yolundan çalar.
## Kendi müziğini koymak için: aynı adla .ogg, .mp3 ya da .wav dosyası (bkz. assets/audio/music/OKU_BENI.txt).
## Aynı adın birden çok türü varsa sıra: .mp3, .ogg, .wav.
## İkinci sürüm için <ad>_2 (ör. savas_2.mp3): parça her açılışta ve şarkı bitince sürümler arasında döner.
##
## Başka betikler bu düğüme doğrudan değil, şöyle ulaşır (ses yoksa sessizce geçer):
##   var sfx := get_node_or_null("/root/Sfx"); if sfx: sfx.play("hit")

const SOUNDS: Array[String] = [
	"hit", "clash", "bounce", "swing", "charge", "charge_full", "knockdown", "beep", "go",
	"swing_heavy", "block", "parry", "guard_break", "body_fall", "ui_hover", "ui_click", "nal", "ani", "ok", "saplan",
]
## Bir sesin çeşitleri: <ad>_1.wav, <ad>_2.wav ... Varsa her çalışta biri seçilir (aynısı üst üste gelmez),
## yoksa <ad>.wav çalar.
const MAX_VARIANTS: int = 8
const POOL_SIZE: int = 12

## Tüm efektlerin genel ses seviyesi (dB).
@export var master_db: float = -4.0

var _streams: Dictionary = {}
var _pool: Array[AudioStreamPlayer] = []
var _next: int = 0
## Aynı sesin çok sık üst üste çalmasını önlemek için son çalma zamanı.
var _last_play: Dictionary = {}
## Her ses için en son çalan çeşit.
var _last_variant: Dictionary = {}


## Müziğin genel ses seviyesi (dB).
@export var music_db: float = -8.0
var _music: Array[AudioStreamPlayer] = []
var _music_name: String = ""
var _music_cur: int = 0
## Birden çok sürümlü parçalarda sıradaki sürüm.
var _music_turn: Dictionary = {}
## Hikâye seslendirmesi sırasında müzik bu kadar kısılır (dB).
@export var duck_db: float = -10.0
var _ducked: bool = false
var _duck_tween: Tween


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for i in 2:
		var m := AudioStreamPlayer.new()
		m.bus = "Music" if AudioServer.get_bus_index("Music") != -1 else "Master"
		m.volume_db = -60.0
		m.finished.connect(_on_music_finished.bind(m))
		add_child(m)
		_music.append(m)
	for s in SOUNDS:
		var list: Array = []
		for i in range(1, MAX_VARIANTS + 1):
			var vp: String = "res://assets/audio/sfx/%s_%d.wav" % [s, i]
			if ResourceLoader.exists(vp):
				list.append(load(vp))
		if list.is_empty():
			var path: String = "res://assets/audio/sfx/%s.wav" % s
			if ResourceLoader.exists(path):
				list.append(load(path))
		if not list.is_empty():
			_streams[s] = list
	# Ekran geçişleri ve düğme sesleri/parlaması (tüm sahnelerde).
	var fx: CanvasLayer = (load("res://scripts/ui/ui_fx.gd") as GDScript).new()
	fx.name = "UiFx"
	add_child(fx)
	for i in POOL_SIZE:
		var p := AudioStreamPlayer.new()
		p.bus = "SFX" if AudioServer.get_bus_index("SFX") != -1 else "Master"
		add_child(p)
		_pool.append(p)


## Sesi çalar. Çalan oynatıcıyı döndürür (durdurmak için), yoksa null.
func play(sound: String, volume_db: float = 0.0, pitch: float = 1.0, min_gap: float = 0.03) -> AudioStreamPlayer:
	if not _streams.has(sound):
		return null
	var now: float = Time.get_ticks_msec() / 1000.0
	if now - float(_last_play.get(sound, -10.0)) < min_gap:
		return null
	_last_play[sound] = now
	var p: AudioStreamPlayer = _pool[_next]
	_next = (_next + 1) % _pool.size()
	var list: Array = _streams[sound]
	var idx: int = randi() % list.size()
	if list.size() > 1 and idx == int(_last_variant.get(sound, -1)):
		idx = (idx + 1) % list.size()
	_last_variant[sound] = idx
	p.stream = list[idx]
	p.volume_db = master_db + volume_db
	p.pitch_scale = clampf(pitch, 0.3, 3.0)
	p.play()
	return p


## Müziği değiştirir (yumuşak geçiş). name "" ise müzik susar.
func play_music(track: String, fade: float = 1.2) -> void:
	if track == _music_name:
		return
	_music_name = track
	var old: AudioStreamPlayer = _music[_music_cur]
	if old.playing:
		var tw := create_tween()
		tw.set_ignore_time_scale(true)
		tw.tween_property(old, "volume_db", -60.0, fade)
		tw.tween_callback(old.stop)
	if track == "":
		return
	var variants: Array[String] = _music_variants(track)
	if variants.is_empty():
		return
	# Birden çok sürümü olan parça (savas, savas_2...) her açılışta sıradakiyle çalar.
	var turn: int = int(_music_turn.get(track, -1)) + 1
	_music_turn[track] = turn
	_start_music(variants[turn % variants.size()], fade)


## Parçanın dosyaları: <ad>, <ad>_2, <ad>_3 ... (her biri .ogg / .mp3 / .wav).
func _music_variants(track: String) -> Array[String]:
	var out: Array[String] = []
	for i in range(1, 10):
		var nm: String = track if i == 1 else "%s_%d" % [track, i]
		var found: String = ""
		for ext in ["mp3", "ogg", "wav"]:
			var try_path := "res://assets/audio/music/%s.%s" % [nm, ext]
			if ResourceLoader.exists(try_path):
				found = try_path
				break
		if found == "":
			if i > 1:
				break
			continue
		out.append(found)
	return out


## Parçanın en az bir dosyası var mı?
func has_music(track: String) -> bool:
	return not _music_variants(track).is_empty()


func _start_music(path: String, fade: float) -> void:
	var stream: AudioStream = load(path)
	# Döngü kapalı: şarkı bitince _on_music_finished sıradaki sürümü (ya da aynısını) baştan çalar.
	if stream is AudioStreamOggVorbis:
		(stream as AudioStreamOggVorbis).loop = false
	elif stream is AudioStreamMP3:
		(stream as AudioStreamMP3).loop = false
	_music_cur = 1 - _music_cur
	var p: AudioStreamPlayer = _music[_music_cur]
	p.stream = stream
	p.volume_db = -40.0
	p.play()
	var tw2 := create_tween()
	tw2.set_ignore_time_scale(true)
	tw2.tween_property(p, "volume_db", _music_target_db(), fade)


func _music_target_db() -> float:
	return music_db + (duck_db if _ducked else 0.0)


## Şarkı bitince: parçanın başka sürümü varsa ona geçer, yoksa aynısını baştan çalar.
func _on_music_finished(m: AudioStreamPlayer) -> void:
	if m != _music[_music_cur] or _music_name == "":
		return
	var variants: Array[String] = _music_variants(_music_name)
	if variants.size() <= 1:
		m.play()
		return
	var turn: int = int(_music_turn.get(_music_name, 0)) + 1
	_music_turn[_music_name] = turn
	_start_music(variants[turn % variants.size()], 1.5)


## Konuşma sırasında müziği kısar (on = true) ya da eski seviyesine getirir.
func duck_music(on: bool) -> void:
	if on == _ducked:
		return
	_ducked = on
	var p: AudioStreamPlayer = _music[_music_cur]
	if not p.playing:
		return
	if _duck_tween and _duck_tween.is_valid():
		_duck_tween.kill()
	_duck_tween = create_tween()
	_duck_tween.set_ignore_time_scale(true)
	_duck_tween.tween_property(p, "volume_db", _music_target_db(), 0.4)
