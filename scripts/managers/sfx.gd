extends Node
## Sfx: geçici ses efektleri (otomatik yüklenen düğüm, /root/Sfx).
## Kullanım: Sfx.play("hit", ses_seviyesi_db, perde). Sesler assets/audio/sfx/*.wav.
## Sesler ve müzik program ile üretildi (kopuz teli ve kam davulu benzetimi).
## Müzik: Sfx.play_music("bozkir" | "savas" | "kut" | "hikaye") — assets/audio/music/<ad>.ogg, döngülü,
## yumuşak geçişli; aynı parça zaten çalıyorsa baştan başlamaz. Müzik "Music" veri yolundan çalar.
##
## Başka betikler bu düğüme doğrudan değil, şöyle ulaşır (ses yoksa sessizce geçer):
##   var sfx := get_node_or_null("/root/Sfx"); if sfx: sfx.play("hit")

const SOUNDS: Array[String] = [
	"hit", "clash", "bounce", "swing", "charge", "charge_full", "knockdown", "beep", "go",
]
const POOL_SIZE: int = 12

## Tüm efektlerin genel ses seviyesi (dB).
@export var master_db: float = -4.0

var _streams: Dictionary = {}
var _pool: Array[AudioStreamPlayer] = []
var _next: int = 0
## Aynı sesin çok sık üst üste çalmasını önlemek için son çalma zamanı.
var _last_play: Dictionary = {}


## Müziğin genel ses seviyesi (dB).
@export var music_db: float = -8.0
var _music: Array[AudioStreamPlayer] = []
var _music_name: String = ""
var _music_cur: int = 0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for i in 2:
		var m := AudioStreamPlayer.new()
		m.bus = "Music" if AudioServer.get_bus_index("Music") != -1 else "Master"
		m.volume_db = -60.0
		add_child(m)
		_music.append(m)
	for s in SOUNDS:
		var path: String = "res://assets/audio/sfx/%s.wav" % s
		if ResourceLoader.exists(path):
			_streams[s] = load(path)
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
	p.stream = _streams[sound]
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
	var path := "res://assets/audio/music/%s.ogg" % track
	if not ResourceLoader.exists(path):
		return
	var stream: AudioStream = load(path)
	if stream is AudioStreamOggVorbis:
		(stream as AudioStreamOggVorbis).loop = true
	_music_cur = 1 - _music_cur
	var p: AudioStreamPlayer = _music[_music_cur]
	p.stream = stream
	p.volume_db = -40.0
	p.play()
	var tw2 := create_tween()
	tw2.set_ignore_time_scale(true)
	tw2.tween_property(p, "volume_db", music_db, fade)
