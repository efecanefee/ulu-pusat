extends Node
## Sfx: geçici ses efektleri (otomatik yüklenen düğüm, /root/Sfx).
## Kullanım: Sfx.play("hit", ses_seviyesi_db, perde). Sesler assets/audio/sfx/*.wav.
## Bu sesler program ile üretilmiş yer tutuculardır; asıl ses tasarımı Aşama 9'da.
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


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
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
