extends Node
## EnemyAI (GDD §7): rakibin kararlarını verir.
##
## Hile yok: yapay zekâ karakteri doğrudan hareket ettirmez, oyuncunun klavyesinin
## doldurduğu GİRDİLERİN aynısını doldurur (move_input, jump_pressed, dive_held,
## swing_pressed, swing_held, guard_held, aim_point). Fizik, kılıç ve dövüş kuralları
## oyuncuyla birebir aynıdır. Bu düğümü rakip karakterin altına çocuk olarak ekle.
##
## Durum makinesi:
##   IDLE     maç başlamadı / bitti: hiçbir şey yapma
##   OBSERVE  vuruştan sonra kısa süre geri çekil ve rakibi izle
##   APPROACH rakibe yürü; çok yukarıdaysa zıpla, havada rakibin üstündeyse dal
##   ATTACK   menzildeyse savur; bazen güç biriktirerek
##   DEFEND   rakip savuruyorsa savunmaya geç (tepki süresiyle, belli bir olasılıkla)
##   RECOVER  yerdeyse ya da devrikse tuşları bırak (karakter kendiliğinden doğrulur)

const CharacterPhysics := preload("res://scripts/character/character_physics.gd")

enum State { IDLE, OBSERVE, APPROACH, ATTACK, DEFEND, RECOVER }
const STATE_NAMES: Array[String] = ["Bekliyor", "Gözlüyor", "Yaklaşıyor", "Saldırıyor", "Savunuyor", "Toparlanıyor"]

## Yapay zekâ açık mı? Kapalıysa karakter hareketsiz durur.
@export var enabled: bool = true

@export_group("Zorluk")
## Rakibin savuruşunu fark etme süresi (sn). Küçük = daha zor.
@export var reaction_time: float = 0.3
## Rakip savururken savunmaya geçme olasılığı (0..1).
@export_range(0.0, 1.0) var block_chance: float = 0.35
## Saldırılar arası bekleme (sn). Küçük = daha saldırgan.
@export var attack_cooldown: float = 0.9
## Saldırıda güç biriktirme olasılığı ve en fazla süresi.
@export_range(0.0, 1.0) var charge_chance: float = 0.35
@export var max_charge_time: float = 0.9

@export_group("Mesafeler")
## Bu yatay mesafede savurmaya başlar (px).
@export var attack_range: float = 150.0
## Vuruştan sonra bu kadar süre geri çekilir (sn).
@export var retreat_time: float = 0.5

var state: State = State.IDLE
var target: CharacterPhysics

var _me: CharacterPhysics
var _rng := RandomNumberGenerator.new()
var _cooldown: float = 0.5
var _state_time: float = 0.0
var _threat_time: float = 0.0     # rakibin savuruşunu ne zamandır görüyoruz
var _decided_block: bool = false
var _charge_left: float = 0.0
var _jump_cooldown: float = 0.0


var _was_enabled: bool = false


func _ready() -> void:
	_me = get_parent() as CharacterPhysics
	assert(_me != null, "EnemyAI bir CharacterPhysics gövdesinin altında olmalı.")
	_rng.randomize()
	# Karakterden önce çalışsın: girdiler aynı fizik adımında işlensin.
	process_physics_priority = -1
	_find_target.call_deferred()


func _find_target() -> void:
	for n in get_tree().get_nodes_in_group("fighters"):
		if n != _me:
			target = n as CharacterPhysics
			return


func get_state_name() -> String:
	return STATE_NAMES[state]


func _physics_process(delta: float) -> void:
	if not enabled or _me == null or target == null or not is_instance_valid(target):
		# Kapalıyken girdilere dokunma (oyun yöneticisi örn. G ile savunma verebilir);
		# yalnızca kapandığı an bir kez temizle.
		if _was_enabled:
			_clear_inputs()
			_was_enabled = false
		_set_state(State.IDLE)
		return
	_was_enabled = true
	_clear_inputs()
	_cooldown = maxf(_cooldown - delta, 0.0)
	_jump_cooldown = maxf(_jump_cooldown - delta, 0.0)
	_state_time += delta
	_me.aim_point = target.global_position

	# Toparlanma her şeyden önce gelir.
	if _me.is_down() or not _me.is_balanced:
		_set_state(State.RECOVER)
		return

	var to_target: Vector2 = target.global_position - _me.global_position
	var dist_x: float = absf(to_target.x)
	var dir: float = signf(to_target.x) if to_target.x != 0.0 else 1.0

	# Savunma: rakip yakında savuruyorsa (tepki süresinden sonra, olasılıkla).
	if _target_is_attacking() and to_target.length() < attack_range + 120.0 and state != State.ATTACK:
		_threat_time += delta
		if _threat_time >= reaction_time:
			if not _decided_block:
				_decided_block = true
				if _rng.randf() < block_chance:
					_set_state(State.DEFEND)
	else:
		_threat_time = 0.0
		_decided_block = false
		if state == State.DEFEND and _state_time > 0.15:
			_set_state(State.OBSERVE)

	match state:
		State.IDLE, State.RECOVER:
			_set_state(State.APPROACH)
		State.DEFEND:
			_me.guard_held = true
			if _state_time > 1.2:
				_set_state(State.OBSERVE)
		State.OBSERVE:
			# Vuruştan sonra biraz geri çekil, sonra yeniden yaklaş.
			if _state_time < retreat_time and dist_x < attack_range + 60.0:
				_me.move_input = -dir
			if _state_time > retreat_time + _rng.randf_range(0.0, 0.3):
				_set_state(State.APPROACH)
		State.APPROACH:
			_approach(to_target, dist_x, dir)
			if dist_x <= attack_range and _cooldown <= 0.0:
				_start_attack()
		State.ATTACK:
			# Güç biriktiriyorsa tuşu basılı tut; bitince bırak (vuruş bırakınca gelir).
			if _charge_left > 0.0:
				_charge_left -= delta
				_me.swing_held = true
			if _state_time > 0.2 and _charge_left <= 0.0 and not _me_swinging():
				_cooldown = attack_cooldown * _rng.randf_range(0.8, 1.3)
				_set_state(State.OBSERVE)


func _approach(to_target: Vector2, dist_x: float, dir: float) -> void:
	if dist_x > attack_range * 0.8:
		_me.move_input = dir
	# Rakip çok yukarıdaysa trambolinden zıpla.
	if to_target.y < -120.0 and _me.is_grounded and _jump_cooldown <= 0.0:
		_me.jump_pressed = true
		_jump_cooldown = 0.6
	# Havadayken rakibin üstündeysek üstüne dal.
	if not _me.is_grounded and to_target.y > 80.0 and dist_x < 120.0:
		_me.dive_held = true


func _start_attack() -> void:
	_me.swing_pressed = true
	_charge_left = _rng.randf_range(0.3, max_charge_time) if _rng.randf() < charge_chance else 0.0
	if _charge_left > 0.0:
		_me.swing_held = true
	_set_state(State.ATTACK)


func _target_is_attacking() -> bool:
	var s: Object = target.sword
	return s != null and s.has_method("is_swinging") and s.call("is_swinging")


func _me_swinging() -> bool:
	var s: Object = _me.sword
	return s != null and s.has_method("is_swinging") and s.call("is_swinging")


func _set_state(s: State) -> void:
	if state != s:
		state = s
		_state_time = 0.0


func _clear_inputs() -> void:
	if _me == null:
		return
	_me.move_input = 0.0
	_me.dive_held = false
	_me.guard_held = false
	_me.swing_held = false
	_me.attack_held = false
