extends Node3D
## Konuşma ışığı (üç nokta): yandan ve biraz yukarıdan ana ışık, karşı yandan yumuşak dolgu, arkadan soğuk kenar ışığı.
## Yalnızca insanları aydınlatır (Folk.LAYER); duvarlar ve zemin sahnenin kendi ışığında kalır.

const LAYER := 1 << 11

var strength: float = 0.0              # 0-1, konuşma başlayınca açılır
var _want: float = 0.0
var _key := SpotLight3D.new()
var _fill := OmniLight3D.new()
var _rim := SpotLight3D.new()
var _power := Vector3(1.0, 0.3, 1.6)


func _init() -> void:
	for l: Light3D in [_key, _fill, _rim]:
		add_child(l)
		l.light_cull_mask = LAYER
		l.light_volumetric_fog_energy = 0.0
		l.light_energy = 0.0
		l.visible = false
	for l: SpotLight3D in [_key, _rim]:
		l.spot_range = 3.2
		l.spot_angle = 30.0
		l.spot_angle_attenuation = 0.6
		l.spot_attenuation = 0.8
	_key.light_size = 0.35
	_fill.omni_range = 3.0
	_fill.light_specular = 0.15
	_rim.light_specular = 0.8


## Işıkların rengi ve gücü (ana, dolgu, kenar). Orta kalitede kenar ışığı, Yüksekte ana ışık da gölge düşürür.
func look(key: Color, fill: Color, rim: Color, power: Vector3, level: int = 1) -> void:
	_key.light_color = key
	_fill.light_color = fill
	_rim.light_color = rim
	_power = power
	_key.shadow_enabled = level >= 2
	_rim.shadow_enabled = level >= 1          # ışık başın içinden geçip dudak arasında parlamasın
	_rim.shadow_bias = 0.02
	_key.shadow_bias = 0.02


## head: konuşanın başı, eye: kameranın yeri, side: ana ışığın yanı (1 = kameranın sağı).
func aim(head: Vector3, eye: Vector3, side: float = -1.0) -> void:
	var f: Vector3 = eye - head
	f.y = 0.0
	f = f.normalized()
	var r: Vector3 = Vector3.UP.cross(f) * side
	_key.look_at_from_position(head + f * 1.05 + r * 1.0 + Vector3.UP * 0.75, head)
	_fill.position = head + f * 1.1 - r * 0.9 + Vector3.UP * 0.05
	_rim.look_at_from_position(head - f * 0.95 - r * 0.75 + Vector3.UP * 0.65, head)
	_want = 1.0


func off() -> void:
	_want = 0.0


func snap() -> void:
	strength = _want
	_apply()


func _process(delta: float) -> void:
	if strength != _want:
		strength = move_toward(strength, _want, delta * 2.5)
		_apply()


func _apply() -> void:
	var k: float = smoothstep(0.0, 1.0, strength)
	for i in 3:
		var l: Light3D = [_key, _fill, _rim][i]
		l.visible = k > 0.0
		l.light_energy = _power[i] * k
