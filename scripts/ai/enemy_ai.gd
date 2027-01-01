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
##   FEINT    aldatma: içeri adım at, hemen geri çık; rakip boşa savurursa karşı vur
##   COUNTER  rakip savururken geri kaç, savuruşu bitince hemen vur
##   JUMP_ATK zıplayıp havadan saldır

const CharacterPhysics := preload("res://scripts/character/character_physics.gd")

enum State { IDLE, OBSERVE, APPROACH, ATTACK, DEFEND, RECOVER, FEINT, COUNTER, JUMP_ATTACK }
const STATE_NAMES: Array[String] = ["Bekliyor", "Gözlüyor", "Yaklaşıyor", "Saldırıyor", "Savunuyor",
		"Toparlanıyor", "Aldatıyor", "Karşı vuruş", "Havadan saldırı"]
enum Plan { ATTACK, FEINT, JUMP }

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

@export_group("Çeşitlilik")
## Yaklaşırken aldatma (adım at, geri çık) olasılığı.
@export_range(0.0, 1.0) var feint_chance: float = 0.2
## Yaklaşırken zıplayıp havadan saldırma olasılığı.
@export_range(0.0, 1.0) var jump_attack_chance: float = 0.2
## Savunmaya geçmediğinde geri kaçıp karşı vuruş yapma olasılığı.
@export_range(0.0, 1.0) var counter_chance: float = 0.5
## Savunduktan sonra hemen karşı vurma olasılığı.
@export_range(0.0, 1.0) var punish_chance: float = 0.6
## Savunurken tam zamanlama (parry) deneme olasılığı: savunmayı vuruş anına kadar bekletir.
@export_range(0.0, 1.0) var parry_chance: float = 0.25
## Rakip savunuyorsa savunmayı kırmak için dolu güç biriktirme olasılığı.
@export_range(0.0, 1.0) var guard_break_chance: float = 0.5

## Uygun anda boy hareketini (tribe_move.gd) kullanma olasılığı (her 0.4 sn'lik düşünmede).
@export_range(0.0, 1.0) var move_chance: float = 0.3
## Rakip savururken alçak kaçışla altından geçip karşı vurma olasılığı.
@export_range(0.0, 1.0) var dodge_chance: float = 0.12

@export_group("Huy")
## Şampiyonun okunabilir dövüş huyu (Campaign.HABITS): chain, charge, dive, wait, parry, read, edge. "" yok.
@export var habit: String = ""

@export_group("Okuma")
## Oyuncunun tekrar ettiği saldırı türünü öğrenme hızı (0 = öğrenmez). Zorluğa göre (difficulty.gd LEARN_RATE).
@export var learn_rate: float = 1.0

@export_group("Mesafeler")
## Bu yatay mesafede savurmaya başlar (px).
@export var attack_range: float = 150.0
## Vuruştan sonra bu kadar süre geri çekilir (sn).
@export var retreat_time: float = 0.5

var state: State = State.IDLE
var target: CharacterPhysics

var _me: CharacterPhysics
var _parry_try: bool = false
var _stuck_time: float = 0.0
var _rng := RandomNumberGenerator.new()
var _cooldown: float = 0.5
var _state_time: float = 0.0
var _threat_time: float = 0.0     # rakibin savuruşunu ne zamandır görüyoruz
var _decided_block: bool = false
var _dodge_hooked: bool = false
var _dodge_punish: float = 0.0
var _want_dodge: float = 0.0
## Huy: açık verdiği soluklanma süresi, üçlü akın sayacı, bekleyiş süresi, rakibin art arda savuruşları.
signal habit_opening()
var _target_swing_t: float = 0.0
var _recover_guard_rolled: bool = false
var _recover_guard: bool = false
var _rest: float = 0.0
var _chain_n: int = 0
var _wait_t: float = 0.0
var _foe_streak: int = 0
var _foe_streak_t: float = 0.0
var _rhythm_think: float = 0.0
var _pre_guard: float = 0.0
var _last_charged: bool = false
var _was_jump: bool = false
var _charge_left: float = 0.0
var _jump_cooldown: float = 0.0
var _plan: Plan = Plan.ATTACK


var _was_enabled: bool = false
var _move_think: float = 0.0
## Okuma: saldırı türü -> tekrar sayısı (zamanla ve başka tür gelince azalır).
## Türler: "air" havadan, "charged" güç biriktirilmiş, "move" boy hareketi, "ground" düz savuruş.
signal read_player(kind: String)
var _read: Dictionary = {}
var _read_said: Dictionary = {}
var _saw_swing: bool = false
var _cur_kind: String = ""
var _aa_think: float = 0.0
## Rakip ne zamandır savunmada bekliyor (savunmaya gömülen oyuncuyu kırmak için).
var _foe_guard_time: float = 0.0
var _will_feint: bool = false


func _ready() -> void:
	_me = get_parent() as CharacterPhysics
	assert(_me != null, "EnemyAI bir CharacterPhysics gövdesinin altında olmalı.")
	_rng.randomize()
	# Karakterden önce çalışsın: girdiler aynı fizik adımında işlensin.
	process_physics_priority = -1
	_find_target.call_deferred()


## Rakibin sahte hamlelerini say: çok yaparsa hazırlığa değil, vuruşun kendisine tepki ver.
func _on_target_feint() -> void:
	_note_attack("feint")
	_decided_block = false
	_threat_time = 0.0


var _feint_hooked: Object = null


func _hook_feints() -> void:
	if _me and not _dodge_hooked and _me.has_signal("low_dodged"):
		_me.connect("low_dodged", _on_my_dodge)
		_dodge_hooked = true
	var sw: Object = target.sword if target else null
	if sw and sw != _feint_hooked and sw.has_signal("feinted"):
		sw.connect("feinted", _on_target_feint)
		_feint_hooked = sw


## Alçak kaçış bir savuruşun altından geçirdi: kaçış biter bitmez karşı vur.
func _on_my_dodge(_by_hit: bool) -> void:
	_dodge_punish = 0.6


func _find_target() -> void:
	for n in get_tree().get_nodes_in_group("fighters"):
		if n != _me:
			target = n as CharacterPhysics
			return


func get_state_name() -> String:
	return STATE_NAMES[state]


func _physics_process(delta: float) -> void:
	_think(delta)
	_air_balance()
	if target and is_instance_valid(target):
		_hook_feints()


## Havadayken yön tuşu gövdeyi de döndürür: çok eğildiyse ters yöne basıp doğrul
## (yoksa havada çevik boylar, örn. Peçenek, kendi kendine takla atıp yere sırtüstü düşüyordu).
func _air_balance() -> void:
	if not enabled or _me == null or _me.is_grounded or _me.is_down():
		return
	var tilt: float = wrapf(_me.rotation, -PI, PI)
	if absf(tilt) > deg_to_rad(25.0):
		_me.move_input = -signf(tilt)
	elif signf(_me.move_input) == signf(_me.angular_velocity) and absf(_me.angular_velocity) > 3.0:
		_me.move_input = 0.0


func _think(delta: float) -> void:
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
	_foe_streak_t += delta
	if _foe_streak_t > 1.6:
		_foe_streak = 0
	# Huy: soluklanırken saldırmaz, savunmaz (okunabilir açık).
	if _rest > 0.0:
		_rest -= delta
		_set_state(State.OBSERVE)
		return
	if _want_dodge > 0.0:
		_want_dodge -= delta
		var tsw: Object = target.sword
		if tsw and tsw.has_method("is_striking") and tsw.call("is_striking", 0):
			_want_dodge = 0.0
			_me.set("dodge_pressed", true)
	if _dodge_punish > 0.0:
		_dodge_punish -= delta
		if not bool(_me.call("is_low_dodging")) and not _me_swinging():
			_dodge_punish = 0.0
			_start_attack(true)
	_move_think = maxf(_move_think - delta, 0.0)
	_aa_think = maxf(_aa_think - delta, 0.0)
	for k in _read:
		_read[k] = maxf(float(_read[k]) - delta * 0.06, 0.0)
	_state_time += delta
	_me.aim_point = target.global_position

	# Toparlanma her şeyden önce gelir.
	if _me.is_down() or not _me.is_balanced:
		_set_state(State.RECOVER)
		# Sendelerken de kılıcını kaldırabilir: yakında savuran rakibe karşı savunur (üst üste vurulmasın).
		if not _me.is_down() and _target_is_attacking() \
				and absf(target.global_position.x - _me.global_position.x) < attack_range + 120.0:
			if not _recover_guard_rolled:
				_recover_guard_rolled = true
				_recover_guard = _rng.randf() < clampf(block_chance + 0.3 + _spam_read(), 0.0, 0.9)
			_me.guard_held = _recover_guard
		else:
			_recover_guard_rolled = false
		return

	var to_target: Vector2 = target.global_position - _me.global_position
	var dist_x: float = absf(to_target.x)
	var dir: float = signf(to_target.x) if to_target.x != 0.0 else 1.0

	# Okuma: rakibin her yeni savuruşunu türüne göre say.
	var attacking: bool = _target_is_attacking()
	_target_swing_t = _target_swing_t + delta if attacking else 0.0
	if attacking and not _saw_swing:
		_note_attack(_attack_kind())
	_saw_swing = attacking
	var rd: float = _read_factor(_cur_kind) if attacking else 0.0

	# Savunmaya gömülen rakip: savunması kırılınca hemen vur; uzun süre savunursa dolu güçle kır.
	var foe_guarding: bool = target.has_method("is_guarding") and bool(target.call("is_guarding"))
	_foe_guard_time = _foe_guard_time + delta if foe_guarding else maxf(_foe_guard_time - delta * 2.0, 0.0)
	var foe_broken: bool = float(target.get("guard_cooldown")) > 0.0 and not target.is_down()
	if foe_broken and dist_x < attack_range + 70.0 and state != State.ATTACK and not _me_swinging():
		_start_attack(true)

	# Okunan hava saldırısı: rakip havadan yaklaşırken önden karşıla.
	if _aa_think <= 0.0 and not target.is_grounded and dist_x < attack_range + 90.0 and state != State.ATTACK \
			and _cooldown <= 0.0 and to_target.y < -30.0:
		_aa_think = 0.3
		if _rng.randf() < _read_factor("air") * 0.8:
			_start_attack(true)

	# Okunan düz savuruş: rakip hazırlanırken (tepki beklemeden) savunmaya geç, çoğu zaman karşıla.
	if attacking and _cur_kind == "ground" and state != State.ATTACK and state != State.DEFEND \
			and dist_x < attack_range + 80.0 and _target_winding_up() and not _decided_block:
		if _rng.randf() < _read_factor("ground") * 0.7:
			_decided_block = true
			_set_state(State.DEFEND)

	# Ritim okuma: rakip art arda savuruyorsa (seri), bir sonrakini beklemeden gardı önceden alır;
	# gelen vuruş bloklanınca saldıran 0,4 sn açık kalır ve cezalandırılır. Uyarı ya da işaret yok.
	_rhythm_think = maxf(_rhythm_think - delta, 0.0)
	if not attacking and _foe_streak >= 2 and _foe_streak_t < 0.7 and dist_x < attack_range + 100.0 \
			and state != State.ATTACK and state != State.DEFEND and _rhythm_think <= 0.0:
		_rhythm_think = 0.25
		if _rng.randf() < clampf(_spam_read() * 1.6, 0.0, 0.85) * _poise_ok():
			_decided_block = true
			_pre_guard = 0.6
			_set_state(State.DEFEND)
	_pre_guard = maxf(_pre_guard - delta, 0.0)

	# Savunma: rakip yakında savuruyorsa (tepki süresinden sonra, olasılıkla).
	var feint_wary: bool = attacking and _rng.randf() < 0.9 and _read_factor("feint") > 0.3 \
			and not (target.sword and target.sword.has_method("is_striking") and target.sword.call("is_striking"))
	if attacking and feint_wary:
		pass  # Sahte hamleye alışık: hazırlığa değil, vuruşa tepki verir.
	elif attacking and to_target.length() < attack_range + 120.0 and state != State.ATTACK:
		_threat_time += delta
		# 1.0 hızındaki savuruş ~0.2 sn'de vurur: savunma kararı tam tepki süresini bekleyemez.
		if _threat_time >= reaction_time * 0.55 * (1.0 - 0.45 * rd):
			if not _decided_block:
				_decided_block = true
				var tm: Object = _me.get_meta("tribe_move") if _me.has_meta("tribe_move") else null
				if habit == "parry" and _foe_streak >= 3 and _poise_ok() > 0.4 and _rng.randf() < 0.85:
					_set_state(State.DEFEND)
				elif tm and tm.call("ai_defense_ok", target) and _rng.randf() < move_chance * 1.5:
					_me.move_pressed = true
				elif _me.is_grounded and _me.has_method("get_dodge_ready") and float(_me.call("get_dodge_ready")) >= 1.0 \
						and _rng.randf() < dodge_chance * (1.0 + 1.2 * (1.0 - _poise_ok())):
					_want_dodge = 0.7  # Vuruş anını bekle, o an altından geç.
				elif _rng.randf() < (block_chance + 0.4 * rd + _spam_read()) * (_poise_ok()):
					_set_state(State.DEFEND)
				elif state != State.COUNTER and _rng.randf() < counter_chance:
					_set_state(State.COUNTER)
	else:
		_threat_time = 0.0
		_decided_block = false
		if state == State.DEFEND and _state_time > 0.15 and _pre_guard <= 0.0:
			# Savuruşu karşıladı: çoğu zaman hemen karşı vurur.
			if dist_x < attack_range + 40.0 and _rng.randf() < punish_chance + 0.3 * _read_factor(_cur_kind) + _spam_read():
				_start_attack(true)
			else:
				_set_state(State.OBSERVE)

	# Kendi hazırlığı sürerken rakip de savuruyor: temiz isabet hamleyi kestiği için önce vuran kazanır.
	# Rakip önde ise çoğu zaman vazgeçip savunur (karar, tepki süresinden sonra bir kez).
	if state == State.ATTACK and attacking and not _decided_block and _me_swinging() and not _me_striking() \
			and dist_x < attack_range + 80.0 and _swing_age() > reaction_time * 0.6:
		_decided_block = true
		if _rng.randf() < clampf(block_chance + 0.25 + 0.3 * rd + _spam_read(), 0.0, 0.9):
			var sw: Object = _me.sword
			if sw and sw.has_method("cancel_swing"):
				sw.call("cancel_swing")
			_charge_left = 0.0
			_will_feint = false
			_set_state(State.DEFEND)

	match state:
		State.IDLE, State.RECOVER:
			_set_state(State.APPROACH)
		State.DEFEND:
			if _me.guard_cooldown > 0.0 or (_me.guard_drain_enabled and _me.poise < 18.0):
				_me.move_input = -dir  # Savunması kırıldı ya da dengesi bitmek üzere: geri çekil.
			elif _parry_try and _target_winding_up():
				pass  # Parry için vuruş anını bekle.
			else:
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
			if habit == "wait" and dist_x < attack_range + 110.0 and _wait_t < 2.2:
				# Bitig Er: yakında savunmada bekler; sen gelmezsen sıçrayıp vurur.
				_wait_t += delta
				_me.move_input = 0.0
				_me.guard_held = not (_me.guard_drain_enabled and _me.poise < 30.0)
				if _wait_t >= 2.2:
					_start_attack(true)
			elif _cooldown > 0.0:
				pass
			elif _try_tribe_move():
				_cooldown = attack_cooldown * _rng.randf_range(0.8, 1.2)
				_set_state(State.OBSERVE)
			elif _plan == Plan.JUMP and _me.is_grounded and dist_x < 420.0 and dist_x > attack_range * 0.7:
				_me.jump_pressed = true
				_jump_cooldown = 0.6
				_set_state(State.JUMP_ATTACK)
			elif _plan == Plan.FEINT and dist_x <= attack_range + 60.0:
				_set_state(State.FEINT)
			elif dist_x <= attack_range:
				_start_attack()
		State.FEINT:
			# İçeri kısa adım, sonra geri. Rakip boşa savurursa savunma kodu COUNTER'a geçirir.
			_me.move_input = dir if _state_time < 0.15 else -dir
			if _state_time > 0.45:
				_plan = Plan.ATTACK
				_set_state(State.APPROACH, false)
		State.COUNTER:
			if _target_is_attacking():
				_me.move_input = -dir  # Menzilden çık.
			elif _state_time > 0.1:
				if dist_x < attack_range + 80.0:
					_start_attack(true)
				else:
					_set_state(State.APPROACH)
			if _state_time > 1.2:
				_set_state(State.OBSERVE)
		State.JUMP_ATTACK:
			_was_jump = true
			_me.move_input = dir
			if not _me.is_grounded and to_target.length() < attack_range + 50.0:
				_start_attack(true)
			elif _state_time > 1.2 or (_me.is_grounded and _state_time > 0.35):
				_plan = Plan.ATTACK
				_set_state(State.APPROACH, false)
		State.ATTACK:
			# Sahte hamle: hazırlıkta savunmaya basıp savuruşu bırak, hemen yeniden gel.
			if _will_feint and _state_time > 0.16 and _me_swinging() and not _me_striking():
				_will_feint = false
				_charge_left = 0.0
				_me.guard_held = true
				_cooldown = 0.12
				_set_state(State.APPROACH)
				return
			# Güç biriktiriyorsa tuşu basılı tut; bitince bırak (vuruş bırakınca gelir).
			if _charge_left > 0.0:
				_charge_left -= delta
				_me.swing_held = true
			if _state_time > 0.2 and _charge_left <= 0.0 and not _me_swinging():
				_cooldown = attack_cooldown * _rng.randf_range(0.8, 1.3)
				_set_state(State.OBSERVE)
				_after_attack_habit()


## Saldırı için boy hareketi: uygun anda, düşünme aralığında bir kez zar atılır.
func _try_tribe_move() -> bool:
	if _move_think > 0.0 or not _me.has_meta("tribe_move"):
		return false
	_move_think = 0.4
	var tm: Object = _me.get_meta("tribe_move")
	if tm.call("ai_offense_ok", target) and _rng.randf() < move_chance:
		_me.move_pressed = true
		return true
	return false


func _approach(to_target: Vector2, dist_x: float, dir: float) -> void:
	if dist_x > attack_range * 0.8:
		_me.move_input = dir
		# Önünde engel var (ör. balbal taşı): yürüyemiyorsa üstünden zıpla.
		if _me.is_grounded and absf(_me.linear_velocity.x) < 25.0:
			_stuck_time += get_physics_process_delta_time()
			if _stuck_time > 0.5 and _jump_cooldown <= 0.0:
				_me.jump_pressed = true
				_jump_cooldown = 0.8
				_stuck_time = 0.0
		else:
			_stuck_time = 0.0
	# Rakip çok yukarıdaysa trambolinden zıpla.
	if to_target.y < -120.0 and _me.is_grounded and _jump_cooldown <= 0.0:
		_me.jump_pressed = true
		_jump_cooldown = 0.6
	# Havadayken rakibin üstündeysek üstüne dal.
	if not _me.is_grounded and to_target.y > 80.0 and dist_x < 120.0:
		_me.dive_held = true


## quick: karşı vuruş ve havadan saldırıda güç biriktirmeden hemen vur.
func _start_attack(quick: bool = false) -> void:
	_me.swing_pressed = true
	_charge_left = _rng.randf_range(0.3, max_charge_time) if (not quick and _rng.randf() < charge_chance) else 0.0
	# Rakip savunmada bekliyorsa: dolu güçle savunmasını kır.
	var turtle: float = clampf((_foe_guard_time - 0.6) / 1.5, 0.0, 1.0) * clampf(learn_rate, 0.0, 1.5)
	if not quick and target.has_method("is_guarding") and target.call("is_guarding") and _rng.randf() < guard_break_chance + turtle:
		_charge_left = 1.2
	if habit == "charge" and not quick and _rng.randf() < 0.65:
		_charge_left = max_charge_time + 0.1
	_last_charged = _charge_left > 0.5
	if _charge_left > 0.0:
		_me.swing_held = true
	# Savunan rakibe ara sıra sahte hamle (dengesini eritir, savuşturmasını boşa çıkarır).
	_will_feint = not quick and _rng.randf() < feint_chance * (0.4 + 0.6 * clampf(_foe_guard_time, 0.0, 1.0))
	_set_state(State.ATTACK)


## Huy: bir saldırı bittiğinde.
func _after_attack_habit() -> void:
	match habit:
		"chain":
			# Kurtbay: üç vuruşu art arda getirir, sonra soluklanır.
			_chain_n += 1
			if _chain_n < 3:
				_cooldown = 0.08
				_set_state(State.APPROACH)
			else:
				_chain_n = 0
				_open(1.1)
		"charge":
			# Dağbars: dolu güçlü vuruştan sonra ağır toparlanır.
			if _last_charged:
				_open(0.85)
		"dive", "edge":
			# Kangar Alp / Ilgaz Bey: havadan inişten sonra bir an açık.
			if _was_jump:
				_open(0.6)
	_last_charged = false
	_was_jump = false


func _open(t: float) -> void:
	_rest = t
	_cooldown = maxf(_cooldown, t)
	habit_opening.emit()


func _target_winding_up() -> bool:
	var s: Object = target.sword
	return s != null and s.has_method("is_winding_up") and s.call("is_winding_up")


func _target_is_attacking() -> bool:
	var s: Object = target.sword
	return s != null and s.has_method("is_swinging") and s.call("is_swinging")


## Rakibin şu anki savuruşu ne kadar süredir sürüyor (oyun sn).
func _swing_age() -> float:
	return _target_swing_t


func _me_striking() -> bool:
	var s: Object = _me.sword
	return s != null and s.has_method("is_striking") and s.call("is_striking")


func _me_swinging() -> bool:
	var s: Object = _me.sword
	return s != null and s.has_method("is_swinging") and s.call("is_swinging")


## new_plan: APPROACH'a girerken bu yaklaşımda ne yapacağını (saldırı, aldatma, havadan) seçer.
func _set_state(s: State, new_plan: bool = true) -> void:
	if state != s:
		state = s
		_state_time = 0.0
		if s == State.DEFEND:
			_parry_try = _rng.randf() < parry_chance + 0.3 * _read_factor(_cur_kind)
			if habit == "parry" and _foe_streak >= 2:
				_parry_try = true  # Aybike: art arda gelen üçüncü savuruşu savuşturur.
		if s == State.APPROACH and new_plan:
			var r: float = _rng.randf()
			if _foe_guard_time > 1.0:
				_plan = Plan.ATTACK  # Savunmaya gömülene aldatma/havadan değil, dolu güçle kırıcı vuruş.
			elif r < feint_chance:
				_plan = Plan.FEINT
			elif r < feint_chance + jump_attack_chance:
				_plan = Plan.JUMP
			else:
				_plan = Plan.ATTACK


func _clear_inputs() -> void:
	if _me == null:
		return
	_me.move_input = 0.0
	_me.dive_held = false
	_me.guard_held = false
	_me.swing_held = false
	_me.attack_held = false


## Rakibin şu anki saldırısının türü.
func _attack_kind() -> String:
	var tm: Object = target.get_meta("tribe_move") if target.has_meta("tribe_move") else null
	if tm and tm.call("is_active"):
		return "move"
	if not target.is_grounded:
		return "air"
	var s: Object = target.sword
	if s and s.has_method("get_charge") and float(s.call("get_charge")) > 0.4:
		return "charged"
	return "ground"


func _note_attack(kind: String) -> void:
	_cur_kind = kind
	_foe_streak = _foe_streak + 1 if _foe_streak_t < 1.6 else 1
	_foe_streak_t = 0.0
	if habit == "wait":
		_wait_t = 0.0
	for k in _read:
		if k != kind:
			_read[k] = float(_read[k]) * 0.6
	_read[kind] = float(_read.get(kind, 0.0)) + 1.0
	# İlk kez iyice okuduğunda söyler (her tür için bir kez).
	if learn_rate > 0.0 and _read_factor(kind) >= 0.5 and not _read_said.has(kind):
		_read_said[kind] = true
		read_player.emit(kind)


## 0..1: bu tür ne kadar okundu. 2 tekrardan sonra başlar, ~5 tekrarda tam.
## Art arda savuran rakibi okur: her ek savuruşta savunma ve karşı vuruş olasılığı artar
## (durmadan tıklamak kazandırmasın; zorluk rakibin kararından gelsin).
func _spam_read() -> float:
	return 0.12 * clampf(float(_foe_streak - 1), 0.0, 4.0) * clampf(learn_rate, 0.0, 1.5)


func _read_factor(kind: String) -> float:
	if kind == "":
		return 0.0
	return clampf((float(_read.get(kind, 0.0)) - 1.5) / 3.0, 0.0, 1.0) * clampf(learn_rate, 0.0, 1.5)


## Yeni raunt / yeni maç: okuma sıfırlanmaz (rakip seni hatırlar), yalnız söz tekrarlanmaz.
func forget() -> void:
	_read.clear()
	_read_said.clear()


## Savunma dengesi azaldıkça savunmaya daha az güven (0..1).
func _poise_ok() -> float:
	if not _me.guard_drain_enabled:
		return 1.0
	return clampf(_me.poise / 45.0, 0.25, 1.0)
