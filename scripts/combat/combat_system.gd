extends Node
## CombatSystem (GDD §4.3–4.5, §9.2): vuruşları değerlendirir, puanı ve maç sonucunu tutar.
##
## İki puanlama biçimi var (score_mode):
##   CLEAN_HITS (varsayılan, Efecan'ın seçimi): savunulmayan her vuruş 1 puan, hızı strong_hit_speed
##     ve üstü olan güçlü vuruş 2 puan. Savunmaya (sağ tık) ya da kılıca gelen vuruş puan getirmez.
##   KNOCKDOWNS (eski): vuruşlar denge çubuğunu azaltır, çubuk biterse rakip yığılır = 1 puan.
## Her iki biçimde: aynı saldıran-hedef çifti kısa sürede tekrar sayılmaz, yerdekine vurmak puan
## getirmez, ilk knockdowns_to_win puana ulaşan kazanır.
## Kılıç kılıca çarparsa (savunma/çarpışma) hasar yoktur; yalnızca efekt çıkar.
## Savaşçılar "fighters" grubundan otomatik bulunur.

signal hit_landed(attacker: Node2D, target: Node2D, damage: float, point: Vector2, speed: float)
signal clash(point: Vector2, speed: float)
signal knockdown_scored(attacker: Node2D, target: Node2D)
## Puan kazanıldı (her iki biçimde). strong: güçlü vuruş (CLEAN_HITS) ya da yığılma (KNOCKDOWNS).
signal point_scored(attacker: Node2D, target: Node2D, points: int, strong: bool)
signal match_over(winner: Node2D)
## Savunma olayı: kind = "block" (saldıran kısa süre saldıramaz), "parry" (saldıran sersemler),
## "break" (dolu güçlü vuruş savunmayı kırdı, savunma bekleme süresine girdi).
## Puan yazan temiz isabet (vuruş noktasıyla): belirgin geri bildirim bunu dinler.
signal clean_hit(attacker: Node2D, target: Node2D, point: Vector2, strong: bool)
signal guard_event(kind: String, attacker: Node2D, defender: Node2D, point: Vector2)
## Boy töresi fazladan puan verdi (duyuru için).
signal rule_bonus(fighter: Node2D, text: String)

enum ScoreMode { CLEAN_HITS, KNOCKDOWNS }

@export var score_mode: ScoreMode = ScoreMode.CLEAN_HITS
## Maçı kazanmak için gereken puan.
@export var knockdowns_to_win: int = 20
## CLEAN_HITS: bu hız ve üstündeki vuruş "güçlü" sayılır ve strong_hit_points getirir (px/s).
@export var strong_hit_speed: float = 750.0
@export var strong_hit_points: int = 2
## Ulu Zırh'ı (final) güç biriktirmeden delen vuruş hızı.
@export var armor_pierce_speed: float = 900.0
## CLEAN_HITS: puan için en düşük vuruş hızı (kılıcı sürtmek puan getirmesin) (px/s).
@export var clean_hit_min_speed: float = 300.0
## CLEAN_HITS: aynı saldıran iki puan arasında en az bu kadar beklemeli (sn): tek savuruş = tek puan.
@export var point_cooldown: float = 0.5
## Bu hızın altındaki vuruşlar denge hasarı vermez (px/s).
@export var min_damage_speed: float = 150.0
## Bu hızdaki ve üstündeki vuruşlar en fazla hasarı verir (px/s).
@export var full_damage_speed: float = 1200.0
## Tek vuruşun en fazla denge hasarı (denge çubuğu 100).
@export var max_damage: float = 40.0
## Savunmadaki hedefe giden hasarın oranı.
@export_range(0.0, 1.0) var guard_damage_factor: float = 0.3
## Aynı saldıran aynı hedefi bu süre içinde tekrar vuramaz (sn) (GDD §4.3: tekrarlı çarpışma).
@export var pair_cooldown: float = 0.3
## Savunmayı kırmak için gereken güç (0..1; 1 = tam dolu güçlü vuruş).
@export_range(0.0, 1.0) var guard_break_charge: float = 0.95
## Temiz isabet yiyen savaşçının hamlesi kesilir ve bu kadar saldıramaz (oyun sn).
## Önce vuran kazanır: aynı anda karşılıklı vuruşma olmaz.
@export var hitstun_time: float = 0.4
## Temiz isabet yiyen bu kadar süre yeni puan vermez (oyun sn): sendelerken üst üste vurulmaz.
@export var hit_protect_time: float = 0.75

## Boy töresi (tribe_rules.gd): "" = töre yok.
var rule: String = ""
var _streak: Dictionary = {}      # savaşçı -> rakip puan almadan arka arkaya aldığı puan sayısı

var scores: Dictionary = {}       # savaşçı -> puan
var winner: Node2D = null

var _fighters: Array[Node2D] = []
var _last_pair_hit: Dictionary = {}  # "a_id:b_id" -> zaman
var _last_point: Dictionary = {}  # saldıran id -> son puan zamanı
var _last_taken: Dictionary = {}  # vurulan id -> son temiz isabet yediği zaman
var _last_guard_event: Dictionary = {}  # "a_id:b_id" -> zaman
var _clock: float = 0.0  # oyun zamanı (sn); hit-stop ve hızlı testlerde de doğru çalışır


func _ready() -> void:
	_register_all.call_deferred()


## Savunma dengesi (yalnız puanlı maçta): denge çubuğu savunmada erir, bitince savunma kırılır.
## Tam zamanında savuşturma, saldıranın dengesini bozar. Hepsi buradan ayarlanır.
# 2027-01-01: savunma kendi kendine erimez, sıradan blok dengeyi yemez ("savunurken de vuruyor").
# Savunmayı yalnızca dolu güçlü vuruş ve birkaç güçlü blok kırar.
const GUARD_DRAIN := 0.0           # savunmada saniyede
const GUARD_REGEN := 30.0          # savunma bırakılınca saniyede
const GUARD_BLOCK_COST := 0.0      # karşılanan her vuruş
const GUARD_BLOCK_COST_CHARGED := 0.0
const PARRY_POISE_DAMAGE := 40.0   # savuşturulan saldırganın dengesinden
const PARRY_BROKEN_STUN := 1.6     # dengesi biten saldırgan bu kadar sersem kalır
@export var guard_drain_enabled: bool = true


func _physics_process(delta: float) -> void:
	_clock += delta
	if not guard_drain_enabled or uses_poise():
		return
	# Savunmada beklerken denge bitti: savunma kırılır.
	for f in _fighters:
		if is_instance_valid(f) and _is_guarding(f) and float(f.get("poise")) <= 0.0:
			_break_by_poise(f)


func _break_by_poise(f: Node2D) -> void:
	if f.has_method("break_guard"):
		f.call("break_guard")
	guard_event.emit("break", f, f, f.global_position + Vector2(0, -60))


func _drain(f: Object, amount: float) -> void:
	if not guard_drain_enabled or uses_poise() or f == null:
		return
	f.set("poise", maxf(float(f.get("poise")) - amount, 0.0))


func _register_all() -> void:
	for n in get_tree().get_nodes_in_group("fighters"):
		register_fighter(n as Node2D)


func register_fighter(f: Node2D) -> void:
	if f == null or f in _fighters:
		return
	# Yalnızca ilk kayıtta: boy seçimleri bu değerleri sonradan değiştirebilir (tribe_choices.gd).
	if guard_drain_enabled and not uses_poise():
		f.set("guard_drain_enabled", true)
		f.set("guard_drain", GUARD_DRAIN)
		f.set("guard_regen", GUARD_REGEN)
	_fighters.append(f)
	scores[f] = 0
	f.connect("sword_hit", _on_sword_hit.bind(f))


func is_match_over() -> bool:
	return winner != null


func get_score(f: Node2D) -> int:
	return int(scores.get(f, 0))


func restart_match() -> void:
	winner = null
	_last_pair_hit.clear()
	_last_point.clear()
	_last_guard_event.clear()
	_streak.clear()
	for f in _fighters:
		scores[f] = 0
		if f.has_method("reset_combat_state"):
			f.call("reset_combat_state")


## Hızdan denge hasarı (savunma hariç).
func damage_for_speed(speed: float) -> float:
	if speed < min_damage_speed:
		return 0.0
	var t: float = clampf((speed - min_damage_speed) / (full_damage_speed - min_damage_speed), 0.0, 1.0)
	return lerpf(max_damage * 0.25, max_damage, t)


func _on_sword_hit(target: Node2D, speed: float, point: Vector2, attacker: Node2D) -> void:
	# Kılıç kılıca çarptı: hasar yok.
	if not (target in _fighters):
		var owner: Variant = target.get("owner_body")
		if owner != null:
			clash.emit(point, speed)
			# Kılıç, savunan rakibin kılıcına geldi: blok.
			if owner is Node2D and owner in _fighters and owner != attacker and not is_match_over():
				var otm: Object = _tm(owner)
				var atm: Object = _tm(attacker)
				if otm and otm.call("try_counter", attacker):
					guard_event.emit("parry", attacker, owner, point)
				elif atm and atm.call("try_counter", owner):
					# Çarpışmayı karşılama duruşundaki taraf bildirdi: savuran rakip yine sersemler.
					guard_event.emit("parry", owner, attacker, point)
				elif _is_guarding(owner):
					_on_guarded(attacker, owner, point, speed)
		return
	if is_match_over():
		return
	# Geri sayımda / konuşmada (girdi kilitliyken) vuruş sayılmaz.
	if attacker.get("input_locked") == true or target.get("input_locked") == true:
		return
	if target.has_method("is_down") and target.call("is_down"):
		return  # Yerdekine vurmak puan getirmez.
	# Şampiyon gücü: kalkan küresi vuruşu yutar, karşı duruş saldıranı sersemletir.
	var shield: Variant = target.get("power_shield")
	if shield == "dome":
		clash.emit(point, speed)
		return
	if shield == "counter" and target.has_meta("power"):
		var sw: Variant = attacker.get("sword")
		var ch: float = 0.0
		if sw is Object and sw != null and (sw as Object).has_method("get_strike_charge"):
			ch = (sw as Object).call("get_strike_charge")
		if target.get_meta("power").call("on_counter_hit", attacker, ch, point):
			return
	# Alçak kaçış: savuruşun altından geçti, vuruş sayılmaz.
	if target.has_method("is_low_dodging") and target.call("is_low_dodging"):
		if target.call("on_dodged"):
			guard_event.emit("dodge", attacker, target, point)
		return
	# Boy hareketi: Uygur Yan Kayış'ta vurulmaz, Karluk Kalkan Karşılığı saldıranı sersemletir.
	var ttm: Object = _tm(target)
	if ttm:
		if ttm.call("is_evading"):
			return
		# Atılış hareketleri, rakibin boşta uzattığı kılıca koşarak puan vermez (savuruş ya da savunma gerekir).
		if ttm.call("dash_armor"):
			var asw: Variant = attacker.get("sword")
			if asw is Object and asw != null and (asw as Object).has_method("is_swinging") and not (asw as Object).call("is_swinging"):
				return
		if ttm.call("try_counter", attacker):
			guard_event.emit("parry", attacker, target, point)
			return

	# Hasarsız sürtünme bekleme süresini harcamasın: hemen ardından gelen gerçek vuruş sayılsın.
	if damage_for_speed(speed) <= 0.0 and not _is_guarding(target):
		return
	var key: String = "%d:%d" % [attacker.get_instance_id(), target.get_instance_id()]
	var ptm: Object = _tm(attacker)
	if _clock - float(_last_pair_hit.get(key, -10.0)) < pair_cooldown and not (ptm and ptm.call("combo_active") and _clock - float(_last_pair_hit.get(key, -10.0)) > 0.2):
		return
	_last_pair_hit[key] = _clock

	var guarded: bool = _is_guarding(target)
	if guarded:
		_on_guarded(attacker, target, point, speed)
	if guarded:
		return  # Savunma vuruşu tamamen durdurur; geri bildirimi "blok" olayı verir.
	# Sersemken / hamlesi kesilmişken sallanan kılıç vurmaz (önce vuran kazanır).
	if attacker.has_method("can_attack") and not attacker.call("can_attack"):
		return
	var damage: float = damage_for_speed(speed)
	if damage <= 0.0:
		return
	hit_landed.emit(attacker, target, damage, point, speed)
	if not guarded and target.has_method("flash_hurt"):
		target.call("flash_hurt")
	# Kollar/bacaklar yalnızca puanlık (savunmasız, yeterince hızlı) vuruşta kısa süre gevşer.
	if not guarded and speed >= clean_hit_min_speed and target.has_method("notify_hit"):
		target.call_deferred("notify_hit")

	if score_mode == ScoreMode.CLEAN_HITS:
		if guarded or speed < clean_hit_min_speed:
			return  # Savunmaya gelen ya da sürtme sayılacak kadar yavaş vuruş puan getirmez.
		# Yalnızca savrulan kılıç puan alır. Duran kılıca (ör. savunmada tutulan) koşarak çarpan
		# rakip itilir ama puan vermez (Efecan 2026-12-29: "sadece sağ tıkla herkesi yenebiliyoruz").
		if not _is_striking(attacker):
			return
		# Ulu Zırh (final): hafif vuruş zırhta seker, puan getirmez.
		if target.has_meta("ulu_zirh") and not _pierces_armor(attacker, target, speed):
			guard_event.emit("armor", attacker, target, point)
			return
		if _clock - float(_last_taken.get(target.get_instance_id(), -10.0)) < hit_protect_time:
			return
		var aid: int = attacker.get_instance_id()
		var atm: Object = _tm(attacker)
		if _clock - float(_last_point.get(aid, -10.0)) < point_cooldown and not (atm and atm.call("combo_active")):
			return
		_last_point[aid] = _clock
		# Teçhizat: Hun pullu zırhı puanlık vuruşu yutabilir.
		var tg: Object = _gear(target)
		if tg and tg.call("absorb_point"):
			# Teçhizatın pulları (Ulu Zırh değil: o yalnız finalde, Kara Tolun'da).
			guard_event.emit("scales", attacker, target, point)
			return
		var strong: bool = speed >= strong_hit_speed
		var pts: int = strong_hit_points if strong else 1
		var ag: Object = _gear(attacker)
		if ag:
			pts += int(ag.call("bonus_points"))
		pts += _rule_hit_bonus(attacker, target, strong)
		_last_taken[target.get_instance_id()] = _clock
		# Temiz isabet rakibin hamlesini keser.
		if target.has_method("lock_attack"):
			target.call("lock_attack", hitstun_time)
		clean_hit.emit(attacker, target, point, strong)
		_add_points(attacker, target, pts, strong)
		return

	var knocked: bool = target.call("take_balance_damage", damage)
	if knocked:
		knockdown_scored.emit(attacker, target)
		_add_points(attacker, target, 1, true)


## Ulu Zırh'ı delen vuruş: güç biriktirilmiş (yarıdan fazla), çok hızlı ya da hedef sersem/yerde/yorgunken.
func _pierces_armor(attacker: Node2D, target: Node2D, speed: float) -> bool:
	if speed >= armor_pierce_speed:
		return true
	var st: Variant = target.get("stun_time")
	var gc: Variant = target.get("guard_cooldown")
	if (st is float and st > 0.0) or (gc is float and gc > 0.5):
		return true
	var sw: Variant = attacker.get("sword")
	if sw is Object and sw != null and (sw as Object).has_method("get_strike_charge"):
		if float((sw as Object).call("get_strike_charge")) >= 0.5:
			return true
	return false


func _is_guarding(f: Object) -> bool:
	if f.has_method("is_guarding"):
		return f.call("is_guarding")
	return f.get("guard_held") == true


## Savunmaya gelen vuruş: dolu güç savunmayı kırar, tam zamanlı savunma parry olur, gerisi bloktur.
func _on_guarded(attacker: Node2D, defender: Node2D, point: Vector2, speed: float) -> void:
	if speed < min_damage_speed:
		return
	# Hazırlıktaki / güç biriktiren kılıç savunmaya değerse blok sayılmaz (saldırı kilitlenmez).
	var asw: Variant = attacker.get("sword")
	if asw is Object and asw != null and (asw as Object).has_method("is_striking") \
			and not (asw as Object).call("is_striking") and not (asw as Object).call("is_special_swing"):
		return
	var key: String = "%d:%d" % [attacker.get_instance_id(), defender.get_instance_id()]
	if _clock - float(_last_guard_event.get(key, -10.0)) < pair_cooldown:
		return
	_last_guard_event[key] = _clock
	var sword: Variant = attacker.get("sword")
	var charge: float = 0.0
	if sword is Object and sword != null and (sword as Object).has_method("get_strike_charge"):
		charge = (sword as Object).call("get_strike_charge")
	var ag: Object = _gear(attacker)
	var need: float = float(ag.call("guard_break_charge", guard_break_charge)) if ag else guard_break_charge
	if charge >= need:
		if defender.has_method("break_guard"):
			defender.call("break_guard")
		if defender.has_method("notify_hit"):
			defender.call_deferred("notify_hit")
		guard_event.emit("break", attacker, defender, point)
		# Karluk ağır kabzası: savunmayı kırmak puan getirir. Hun töresi: kırmak 2 puan.
		var bp: int = 1 if (ag and ag.call("break_scores")) else 0
		if rule == "break_two":
			bp += 2
			rule_bonus.emit(attacker, "Ordugâh töresi: savunma kırıldı +2")
		if bp > 0 and not is_match_over():
			_add_points(attacker, defender, bp, false)
	elif defender.has_method("in_parry_window") and defender.call("in_parry_window"):
		if attacker.has_method("stun"):
			attacker.call("stun")
		# Tam zamanında savuşturma saldıranın dengesini bozar; biterse daha uzun sersemler.
		_drain(attacker, PARRY_POISE_DAMAGE)
		if guard_drain_enabled and not uses_poise() and float(attacker.get("poise")) <= 0.0 and attacker.has_method("stun"):
			attacker.call("stun", PARRY_BROKEN_STUN)
			attacker.set("poise", 35.0)
		# Saldıranın kılıcı geri savrulur.
		if sword is RigidBody2D:
			var away: Vector2 = ((sword as RigidBody2D).global_position - defender.global_position).normalized()
			(sword as RigidBody2D).call_deferred("apply_central_impulse", away * 900.0 * (sword as RigidBody2D).mass)
		guard_event.emit("parry", attacker, defender, point)
		if rule == "parry_point" and not is_match_over():
			rule_bonus.emit(defender, "Bilge töresi: savuşturma +1")
			_add_points(defender, attacker, 1, false)
	else:
		_drain(defender, GUARD_BLOCK_COST_CHARGED if charge > 0.5 else GUARD_BLOCK_COST)
		if attacker.has_method("lock_attack"):
			attacker.call("lock_attack")
		var gtm: Object = _tm(attacker)
		if gtm:
			gtm.call("on_guarded")
		guard_event.emit("block", attacker, defender, point)


## Saldıran gerçekten vuruyor mu: kılıcı savruluyor / az önce vurdu ya da boy hareketi sürüyor.
func _is_striking(attacker: Object) -> bool:
	var tm: Object = _tm(attacker)
	if tm and tm.call("is_active"):
		return true
	var sw: Variant = attacker.get("sword")
	if not (sw is Object) or sw == null:
		return true
	if not (sw as Object).has_method("is_swinging_or_just_struck"):
		return true
	# Yalnızca savrulan (ya da az önce vuran) kılıç puan alır: duran ya da savunmada tutulan kılıca
	# koşan rakip itilir ama puan vermez.
	return bool((sw as Object).call("is_swinging_or_just_struck", 12))


func uses_poise() -> bool:
	return score_mode == ScoreMode.KNOCKDOWNS


## Boy töresinin puanlık vuruşa eklediği puan.
func _rule_hit_bonus(attacker: Node2D, target: Node2D, strong: bool) -> int:
	match rule:
		"air_bonus":
			if not bool(attacker.get("is_grounded")):
				rule_bonus.emit(attacker, "Sal töresi: havadan +1")
				return 1
		"heavy_three":
			if strong:
				return 1  # güçlü vuruş 2 + 1 = 3
		"comeback":
			if get_score(target) - get_score(attacker) >= 3:
				rule_bonus.emit(attacker, "Kale töresi: geriden gelen +1")
				return 1
		"chain_bonus":
			if int(_streak.get(attacker, 0)) == 2:
				rule_bonus.emit(attacker, "Kurt sürüsü: üçüncü vuruş +1")
				return 1
	return 0


## Süre töresi bitti: önde olan kazanır; eşitse ilk puan kazanır (true = maç bitti).
func end_by_time() -> bool:
	if is_match_over() or _fighters.size() < 2:
		return is_match_over()
	var a: Node2D = _fighters[0]
	var b: Node2D = _fighters[1]
	if get_score(a) == get_score(b):
		knockdowns_to_win = get_score(a) + 1
		return false
	winner = a if get_score(a) > get_score(b) else b
	match_over.emit(winner)
	return true


## Savaşçının boy hareketi (tribe_move.gd) ya da null.
func _tm(f: Object) -> Object:
	if f != null and f.has_meta("tribe_move"):
		return f.get_meta("tribe_move")
	return null


## Savaşçının teçhizat yetenekleri (gear_abilities.gd) ya da null.
func _gear(f: Object) -> Object:
	if f != null and f.has_meta("gear"):
		return f.get_meta("gear")
	return null


func _add_points(attacker: Node2D, target: Node2D, points: int, strong: bool) -> void:
	scores[attacker] = mini(get_score(attacker) + points, knockdowns_to_win)
	_streak[attacker] = int(_streak.get(attacker, 0)) + 1
	_streak[target] = 0
	var ag: Object = _gear(attacker)
	if ag:
		ag.call("on_scored", strong)
	point_scored.emit(attacker, target, points, strong)
	if get_score(attacker) >= knockdowns_to_win:
		winner = attacker
		match_over.emit(attacker)
