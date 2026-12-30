extends Node2D
## Teçhizatın özel yetenekleri. FighterStats.apply her savaşçıya bir tane ekler (meta "gear").
## Dövüş sistemi (combat_system.gd) ve karakter (character_physics.gd) buraya sorar.
## Bütün sayılar aşağıdaki sabitlerde; dengeyi buradan değiştir.
##
##   double_jump   Peçenek deri zırhı: havada bir kez daha zıplanır.
##   scale_shield  Hun pullu zırhı: puanlık vuruşu pullar yutar (yeniden dolması SHIELD_RECHARGE sn).
##   quick_chain   Uygur hafif kabzası: puan alınca kısa süre savuruşlar hazırlıksız ve hızlı.
##   guard_breaker Karluk ağır kabzası: yarı dolu vuruş bile savunmayı kırar ve kırmak 1 puan.
##   wolf_howl     Göktürk kurt miğferi: güçlü vuruştan sonra uluma, birkaç saniye daha güçlü ve hızlı.
##   fearless      Kıpçak sivri miğferi: vurulunca kollar gevşemez, daha az savrulur.
##   falcon_dive   Selçuklu çakır miğferi: havadayken (yere basmadan) yapılan vuruş +1 puan.

const NAMES := {
	"double_jump": "Akıncı sıçrayışı",
	"scale_shield": "Pullu kalkan",
	"quick_chain": "Çifte vuruş",
	"guard_breaker": "Kalkan kıran",
	"wolf_howl": "Kurt uluması",
	"fearless": "Korkusuz",
	"falcon_dive": "Çakır dalışı",
}
const TEXTS := {
	"double_jump": "Havada W'ye bir kez daha basınca ikinci kez sıçrarsın.",
	"scale_shield": "Pullar puanlık bir vuruşu yutar. 7 saniyede yeniden dolar.",
	"quick_chain": "Puan aldıktan sonra 2,5 saniye savuruşların hazırlıksız ve hızlıdır.",
	"guard_breaker": "Üçte bir dolu güçlü vuruş da savunmayı kırar; kırmak 1 puan getirir.",
	"wolf_howl": "Güçlü vuruştan sonra ulursun: 6 saniye daha sert vurur, daha hızlı koşarsın.",
	"fearless": "Vurulunca kolların gevşemez ve çok daha az savrulursun.",
	"falcon_dive": "Havadayken (ayakların yere değmeden) vurursan 1 puan fazla alırsın.",
}

const AIR_JUMP_SPEED := 760.0
const SHIELD_RECHARGE := 7.0
const CHAIN_TIME := 2.5
const BREAK_CHARGE := 0.35
const HOWL_TIME := 6.0
const HOWL_POWER := 1.6
const HOWL_SPEED := 1.25
const FEARLESS_KNOCKBACK := 0.4

var abilities: Array[String] = []
var fighter: Node2D
var _shield_ready: float = 0.0  # >0: bu kadar sn sonra dolar
var _chain_left: float = 0.0
var _howl_left: float = 0.0
var _howl_base_power: float = 1.0
var _howl_base_speed: float = 0.0
var _air_jumps_left: int = 0
var _popup: String = ""
var _popup_left: float = 0.0
var _flash: float = 0.0
var _t: float = 0.0


static func ability_name(id: String) -> String:
	return str(NAMES.get(id, ""))


static func ability_text(id: String) -> String:
	return str(TEXTS.get(id, ""))


func setup(f: Node2D, items: Array) -> void:
	fighter = f
	abilities.clear()
	for it in items:
		if it == null:
			continue
		var a: String = str(it.get("ability")) if it.get("ability") != null else ""
		if a != "" and not abilities.has(a):
			abilities.append(a)
	f.set_meta("gear", self)
	top_level = true
	z_index = 40
	if has_ability("fearless"):
		f.set("knockback_taken", float(f.get("knockback_taken")) * FEARLESS_KNOCKBACK)
	reset()


func has_ability(a: String) -> bool:
	return abilities.has(a)


## Maç yeniden başlarken.
func reset() -> void:
	_shield_ready = 0.0
	_chain_left = 0.0
	_end_howl()
	_air_jumps_left = 1 if has_ability("double_jump") else 0
	_popup_left = 0.0


func _physics_process(delta: float) -> void:
	_t += delta
	if fighter == null or not is_instance_valid(fighter):
		return
	global_position = fighter.global_position
	if _shield_ready > 0.0:
		_shield_ready = maxf(_shield_ready - delta, 0.0)
		if _shield_ready == 0.0:
			_show("Pullar hazır", 0.8)
	if _chain_left > 0.0:
		_chain_left = maxf(_chain_left - delta, 0.0)
	if _howl_left > 0.0:
		_howl_left -= delta
		if _howl_left <= 0.0:
			_end_howl()
	if has_ability("double_jump") and bool(fighter.get("is_grounded")):
		_air_jumps_left = 1
	_popup_left = maxf(_popup_left - delta, 0.0)
	_flash = maxf(_flash - delta * 2.5, 0.0)
	queue_redraw()


# ---------------------------------------------------------------- karakterin sorduğu

## Havada zıplama hakkı varsa kullanır (karakter, havada W'ye basılınca çağırır).
func try_air_jump() -> bool:
	if not has_ability("double_jump") or _air_jumps_left <= 0:
		return false
	_air_jumps_left -= 1
	var rb := fighter as RigidBody2D
	if rb:
		rb.linear_velocity.y = minf(rb.linear_velocity.y, 0.0) - AIR_JUMP_SPEED
	_flash = 0.6
	_show("AKINCI SIÇRAYIŞI", 0.7)
	return true


## Kollar gevşesin mi (Korkusuz: hayır).
func allows_limp() -> bool:
	return not has_ability("fearless")


## Uygur kabzası: hazırlık ve vuruş süresi çarpanı.
func swing_time_mult() -> float:
	return 0.5 if _chain_left > 0.0 else 1.0


# ---------------------------------------------------------------- dövüş sisteminin sorduğu

## Puanlık vuruş geldi: pullar yutarsa true (puan yok).
func absorb_point() -> bool:
	if not has_ability("scale_shield") or _shield_ready > 0.0:
		return false
	_shield_ready = SHIELD_RECHARGE
	_flash = 1.0
	_show("PULLU KALKAN!", 1.0)
	return true


## Vuran bu teçhizatla fazladan kaç puan alır.
func bonus_points() -> int:
	if has_ability("falcon_dive") and not bool(fighter.get("is_grounded")):
		_show("ÇAKIR DALIŞI +1", 1.0)
		return 1
	return 0


## Savunma kırmak için gereken güç (0..1).
func guard_break_charge(default_charge: float) -> float:
	return minf(default_charge, BREAK_CHARGE) if has_ability("guard_breaker") else default_charge


func break_scores() -> bool:
	if has_ability("guard_breaker"):
		_show("KALKAN KIRAN +1", 1.0)
		return true
	return false


## Bu savaşçı puan aldı.
func on_scored(strong: bool) -> void:
	if has_ability("quick_chain"):
		_chain_left = CHAIN_TIME
		_show("ÇİFTE VURUŞ!", 0.9)
	if has_ability("wolf_howl") and strong and _howl_left <= 0.0:
		_start_howl()


func _start_howl() -> void:
	_howl_left = HOWL_TIME
	_howl_base_power = float(fighter.get("knockback_dealt"))
	_howl_base_speed = float(fighter.get("max_ground_speed"))
	fighter.set("knockback_dealt", _howl_base_power * HOWL_POWER)
	fighter.set("max_ground_speed", _howl_base_speed * HOWL_SPEED)
	_flash = 1.0
	_show("KURT ULUMASI!", 1.4)
	var sfx: Node = get_node_or_null("/root/Sfx")
	if sfx:
		sfx.call("play", "guard_break", -6.0, 0.6)


func _end_howl() -> void:
	if _howl_left > 0.0 or _howl_base_speed > 0.0:
		if fighter and is_instance_valid(fighter) and _howl_base_speed > 0.0:
			fighter.set("knockback_dealt", _howl_base_power)
			fighter.set("max_ground_speed", _howl_base_speed)
	_howl_left = 0.0
	_howl_base_speed = 0.0


func is_howling() -> bool:
	return _howl_left > 0.0


func _show(text: String, secs: float) -> void:
	_popup = tr(text)
	_popup_left = secs


# ---------------------------------------------------------------- çizim

func _draw() -> void:
	if fighter == null:
		return
	# Kurt uluması: kızıl hale.
	if _howl_left > 0.0:
		var a: float = 0.25 + 0.15 * sin(_t * 9.0)
		draw_circle(Vector2(0, -10), 62.0, Color(0.9, 0.15, 0.08, a * 0.35))
		draw_arc(Vector2(0, -10), 64.0, 0.0, TAU, 40, Color(1.0, 0.3, 0.1, a + 0.2), 3.0)
	# Pullu kalkan hazır: ince altın halka; kullanılınca parlar.
	if has_ability("scale_shield"):
		if _shield_ready <= 0.0:
			var p: float = 0.35 + 0.15 * sin(_t * 3.0)
			draw_arc(Vector2(0, -8), 56.0, -PI * 0.9, -PI * 0.1, 24, Color(0.95, 0.78, 0.35, p), 2.0)
		else:
			var frac: float = 1.0 - _shield_ready / SHIELD_RECHARGE
			draw_arc(Vector2(0, -8), 56.0, -PI * 0.9, -PI * 0.9 + PI * 0.8 * frac, 24, Color(0.6, 0.55, 0.45, 0.35), 2.0)
	if _flash > 0.0:
		draw_circle(Vector2(0, -10), 40.0 + 40.0 * (1.0 - _flash), Color(1.0, 0.85, 0.5, _flash * 0.35))
	# Uygur zinciri: kılıç kolunda mavi kıvılcım halkası.
	if _chain_left > 0.0:
		draw_arc(Vector2(0, -10), 48.0, _t * 8.0, _t * 8.0 + PI, 16, Color(0.4, 0.8, 1.0, 0.7), 3.0)
	if _popup_left > 0.0 and _popup != "":
		var font: Font = ThemeDB.fallback_font
		var a2: float = clampf(_popup_left * 2.0, 0.0, 1.0)
		var y: float = -150.0 - (1.0 - a2) * 20.0
		var w: float = font.get_string_size(_popup, HORIZONTAL_ALIGNMENT_LEFT, -1, 26).x
		draw_string_outline(font, Vector2(-w * 0.5, y), _popup, HORIZONTAL_ALIGNMENT_LEFT, -1, 26, 7, Color(0, 0, 0, a2))
		draw_string(font, Vector2(-w * 0.5, y), _popup, HORIZONTAL_ALIGNMENT_LEFT, -1, 26, Color(1.0, 0.85, 0.45, a2))
