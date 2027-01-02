extends Node2D
## Boy hareketleri: her boyun kendine has bir hareketi (Efecan seçti, 2.2).
## Oyuncu E (oyun kolunda Y) ile, rakipler yapay zekâyla kullanır. Kullanınca COOLDOWN sn bekler.
## Her hareketin bir karşılığı vardır; bitince yapan kısa bir an açıkta kalır (saldıramaz, savunamaz).
## FighterStats.apply her boylu savaşçıya bir tane ekler (meta "tribe_move").
## Dövüş sistemi (combat_system.gd) is_evading / try_counter / combo_active / on_guarded ile sorar.
## Bütün sayılar aşağıdaki sabitlerde; dengeyi buradan değiştir.
##
##   gokturk  Kurt Adımı        rakibe hızla atılıp dürter. Savunulursa Göktürk sendeler.
##   hun      Yer Sarsan        kılıcı davula vurur, yakında yerde duran rakip havaya sıçrar, savunması kırılır. Zıplayan kurtulur.
##   uygur    Yan Kayış         kısa süre vurulmaz, rakibin arkasına geçer.
##   kipcak   Çift Kesik        arka arkaya iki hızlı vuruş. İlki savunulursa ikincisi gelmez.
##   pecenek  Şahin Sıçrayışı   yükselir, rakibin üstüne yukarıdan dalar.
##   karluk   Kalkan Karşılığı  yarım saniyelik karşılama duruşu: bu arada vuran 1 sn sersemler.
##   selcuklu Mızrak Dürtüşü    kılıç %40 uzar, uzaktan dürter.

const UiStyle := preload("res://scripts/ui/ui_style.gd")
const COOLDOWN := 6.0

const KINDS := {
	"gokturk": "kurt_adimi",
	"hun": "yer_sarsan",
	"uygur": "yan_kayis",
	"kipcak": "cift_kesik",
	"pecenek": "sahin",
	"karluk": "kalkan",
	"selcuklu": "mizrak",
}
const NAMES := {
	"kurt_adimi": "Kurt Adımı",
	"yer_sarsan": "Yer Sarsan",
	"yan_kayis": "Yan Kayış",
	"cift_kesik": "Çift Kesik",
	"sahin": "Şahin Sıçrayışı",
	"kalkan": "Kalkan Karşılığı",
	"mizrak": "Mızrak Dürtüşü",
}
const TEXTS := {
	"kurt_adimi": "Rakibe hızla atılıp dürtersin. Savunulursa kısa bir an sendelersin.",
	"yer_sarsan": "Kılıcı davula vurursun: yakında yerde duran rakip havaya sıçrar, savunması kırılır. Zıplayan kurtulur.",
	"yan_kayis": "Kısa bir an vurulmazsın ve rakibin arkasına geçersin.",
	"cift_kesik": "Arka arkaya iki hızlı vuruş. İlki savunulursa ikincisi gelmez.",
	"sahin": "Yükseğe sıçrayıp rakibin üstüne yukarıdan dalarsın.",
	"kalkan": "Kısa bir karşılama duruşu: o arada sana vuran 1 saniye sersemler.",
	"mizrak": "Kılıcın bir anlığına %40 uzar; uzaktan dürtersin.",
}
const COLORS := {
	"kurt_adimi": Color(0.85, 0.85, 0.95),
	"yer_sarsan": Color(1.0, 0.45, 0.2),
	"yan_kayis": Color(0.45, 0.85, 1.0),
	"cift_kesik": Color(1.0, 0.3, 0.3),
	"sahin": Color(1.0, 0.85, 0.35),
	"kalkan": Color(0.5, 0.95, 0.7),
	"mizrak": Color(0.35, 0.95, 0.9),
}

# Kurt Adımı
const WOLF_SPEED := 820.0
const WOLF_TIME := 0.28
const WOLF_STAGGER := 0.7
# Yer Sarsan
const QUAKE_WINDUP := 0.28
const QUAKE_RANGE := 270.0
const QUAKE_POP := 560.0
const QUAKE_PUSH := 260.0
const QUAKE_GUARD_BREAK := 1.0
# Yan Kayış
const SLIP_TIME := 0.3
const SLIP_SPEED := 1150.0
const SLIP_PAST := 130.0
# Çift Kesik
const CUT_GAP := 0.3
# Şahin
const HAWK_RISE := 900.0
const HAWK_DIVE := 1050.0
const HAWK_MAX := 1.3
# Kalkan
const WARD_TIME := 0.6
const WARD_STUN := 1.0
# Mızrak
const SPEAR_REACH := 1.4
const SPEAR_TIME := 0.4
# Bitişte açık kalma (saldıramaz, savunamaz).
const RECOVER := {
	"kurt_adimi": 0.4, "yer_sarsan": 0.65, "yan_kayis": 0.9, "cift_kesik": 0.6,
	"sahin": 0.5, "kalkan": 0.55, "mizrak": 0.5,
}

var kind: String = ""
var fighter: RigidBody2D
var cooldown: float = 0.0
var _active: bool = false
var _t: float = 0.0
var _phase: int = 0
var _dir: float = 1.0
var _slip_target: float = 0.0
var _slip_foe: PhysicsBody2D
var _slip_mask: int = -1
var _slip_layer: int = -1
var _foe_sword_mask: int = -1
var _base_len: float = 0.0
var _anim: float = 0.0
var _flash: float = 0.0
var _ring: float = 0.0
var _ring_pos: Vector2 = Vector2.ZERO
var _popup_left: float = 0.0
var _hint_left: float = 0.0
var _clock: float = 0.0
var _armor_left: float = 0.0
var caught: bool = false              # Yer Sarsan: son vuruş rakibi yerde yakaladı mı (talim sorar)


static func kind_for(tribe_id: String) -> String:
	return str(KINDS.get(tribe_id, ""))


static func move_name(k: String) -> String:
	return str(NAMES.get(k, ""))


static func move_text(k: String) -> String:
	return str(TEXTS.get(k, ""))


func setup(f: RigidBody2D, tribe_id: String) -> void:
	fighter = f
	kind = kind_for(tribe_id)
	f.set_meta("tribe_move", self)
	top_level = true
	z_index = 41
	reset()


func reset() -> void:
	_end(false)
	cooldown = 2.0
	_flash = 0.0
	_ring = 0.0
	_popup_left = 0.0


func is_ready() -> bool:
	return kind != "" and cooldown <= 0.0 and not _active


func is_active() -> bool:
	return _active


## Karakter E'ye basılınca çağırır.
func try_use() -> bool:
	if not is_ready() or fighter == null:
		return false
	if fighter.has_method("is_down") and fighter.call("is_down"):
		return false
	if fighter.has_method("can_attack") and not fighter.call("can_attack"):
		return false
	var grounded: bool = bool(fighter.get("is_grounded"))
	if kind == "yer_sarsan" and not grounded:
		return false
	var foe: Node2D = _foe()
	_dir = signf(foe.global_position.x - fighter.global_position.x) if foe else float(fighter.get("facing"))
	if _dir == 0.0:
		_dir = 1.0
	_active = true
	_t = 0.0
	_phase = 0
	_flash = 1.0
	_popup_left = 1.1
	cooldown = COOLDOWN
	var sw: Object = _sword()
	if sw and sw.has_method("cancel_swing"):
		sw.call("cancel_swing")
	match kind:
		"kurt_adimi":
			fighter.linear_velocity = Vector2(_dir * WOLF_SPEED, minf(fighter.linear_velocity.y, -120.0))
			_special(75.0, 25.0, 0.16, 0.35)
			_sfx("swing_heavy", -2.0, 1.25)
		"yer_sarsan":
			_special(155.0, 75.0, 0.16, 0.85)
			_sfx("charge_full", -4.0, 0.7)
		"yan_kayis":
			var dist: float = absf(foe.global_position.x - fighter.global_position.x) if foe else 200.0
			_slip_target = fighter.global_position.x + _dir * minf(dist + SLIP_PAST, 430.0)
			if foe is PhysicsBody2D:
				_slip_foe = foe as PhysicsBody2D
				fighter.add_collision_exception_with(_slip_foe)
				var fs: Variant = _slip_foe.get("sword")
				if fs is PhysicsBody2D:
					fighter.add_collision_exception_with(fs as PhysicsBody2D)
					# Rakibin kılıcı kayanın kollarına/bacaklarına da değmesin (yoksa rakibi iter).
					_foe_sword_mask = (fs as PhysicsBody2D).collision_mask
					(fs as PhysicsBody2D).collision_mask = _foe_sword_mask & ~(1 << 4)
			# Kayarken kendi kılıcı da kimseye değmesin (rakibi süpürmesin).
			var own: Object = _sword()
			if own is CollisionObject2D:
				_slip_mask = (own as CollisionObject2D).collision_mask
				_slip_layer = (own as CollisionObject2D).collision_layer
				(own as CollisionObject2D).collision_mask = 0
				(own as CollisionObject2D).collision_layer = 0
			_sfx("swing", -4.0, 1.4)
		"cift_kesik":
			_special(125.0, 55.0, 0.12, 0.8)
		"sahin":
			if grounded:
				var dx: float = (foe.global_position.x - fighter.global_position.x) if foe else 0.0
				fighter.linear_velocity = Vector2(clampf(dx * 1.1, -480.0, 480.0), -HAWK_RISE)
			else:
				_phase = 1
			_sfx("swing", -4.0, 0.8)
		"kalkan":
			_sfx("parry", -6.0, 0.8)
		"mizrak":
			if sw and sw.has_method("set_length"):
				_base_len = float(sw.get("length"))
				sw.call("set_length", _base_len * SPEAR_REACH)
			fighter.linear_velocity.x = _dir * 420.0
			_special(95.0, 30.0, 0.15, 0.75)
			_sfx("swing_heavy", -3.0, 1.3)
	return true


func _physics_process(delta: float) -> void:
	_clock += delta
	if fighter == null or not is_instance_valid(fighter):
		return
	global_position = fighter.global_position
	cooldown = maxf(cooldown - delta, 0.0)
	_flash = maxf(_flash - delta * 2.0, 0.0)
	_ring = maxf(_ring - delta * 2.2, 0.0)
	_popup_left = maxf(_popup_left - delta, 0.0)
	_armor_left = maxf(_armor_left - delta, 0.0)
	if _active:
		_t += delta
		if fighter.has_method("is_down") and fighter.call("is_down"):
			_end(false)
		else:
			_tick(delta)
	queue_redraw()


func _tick(_delta: float) -> void:
	var foe: Node2D = _foe()
	match kind:
		"kurt_adimi":
			if _t < WOLF_TIME:
				fighter.linear_velocity.x = _dir * WOLF_SPEED
			else:
				_end(true)
		"yer_sarsan":
			if _phase == 0 and _t >= QUAKE_WINDUP:
				_phase = 1
				_quake(foe)
			elif _t >= QUAKE_WINDUP + 0.15:
				_end(true)
		"yan_kayis":
			var left: float = _slip_target - fighter.global_position.x
			if _t < SLIP_TIME and signf(left) == _dir and absf(left) > 8.0:
				fighter.linear_velocity.x = _dir * SLIP_SPEED
			else:
				fighter.linear_velocity.x *= 0.3
				_end(true)
		"cift_kesik":
			if _phase == 0 and _t >= CUT_GAP:
				_phase = 1
				if fighter.has_method("can_attack") and fighter.call("can_attack"):
					_special(125.0, 55.0, 0.12, 0.8)
				else:
					_end(true)  # ilki savunuldu: ikincisi gelmez
			elif _phase == 1 and _t >= CUT_GAP + 0.3:
				_end(true)
		"sahin":
			if _phase == 0 and (_t > 0.32 or fighter.linear_velocity.y > -60.0):
				_phase = 1
				_t = 0.0
			if _phase == 1:
				_phase = 2
				_t = 0.0
				var to: Vector2 = (foe.global_position - fighter.global_position) if foe else Vector2(_dir, 1.0)
				to.y = maxf(to.y, 60.0)
				fighter.linear_velocity = to.normalized() * HAWK_DIVE
				_special(150.0, 25.0, 0.22, 0.6)
			elif _phase == 2:
				if bool(fighter.get("is_grounded")) and _t > 0.08:
					_end(true)
				elif _t > HAWK_MAX:
					_end(true)
		"kalkan":
			if _t >= WARD_TIME:
				_end(true)
		"mizrak":
			if _t >= SPEAR_TIME:
				_end(true)


func _quake(foe: Node2D) -> void:
	caught = false
	_ring = 1.0
	_ring_pos = Vector2(fighter.global_position.x + _dir * 60.0, fighter.global_position.y + 40.0)
	_sfx("body_fall", 0.0, 0.7)
	var fb: Node = get_tree().get_first_node_in_group("hit_feedback") if is_inside_tree() else null
	if fb and fb.has_method("shake"):
		fb.call("shake", 10.0)
	if foe == null or not (foe is RigidBody2D):
		return
	var rb := foe as RigidBody2D
	if absf(rb.global_position.x - fighter.global_position.x) > QUAKE_RANGE:
		return
	if not bool(rb.get("is_grounded")):
		return  # zıplayan kurtulur
	caught = true
	var away: float = signf(rb.global_position.x - fighter.global_position.x)
	if away == 0.0:
		away = _dir
	rb.linear_velocity = Vector2(away * QUAKE_PUSH, -QUAKE_POP)
	rb.angular_velocity += away * 5.0
	if rb.has_method("break_guard"):
		rb.call("break_guard", QUAKE_GUARD_BREAK)
	if rb.has_method("notify_hit"):
		rb.call_deferred("notify_hit")


func _end(recover: bool) -> void:
	if not _active:
		return
	_active = false
	if kind == "yan_kayis" and _slip_foe and is_instance_valid(_slip_foe) and fighter:
		fighter.remove_collision_exception_with(_slip_foe)
		var fs: Variant = _slip_foe.get("sword")
		if fs is PhysicsBody2D and is_instance_valid(fs):
			fighter.remove_collision_exception_with(fs as PhysicsBody2D)
			if _foe_sword_mask >= 0:
				(fs as PhysicsBody2D).collision_mask = _foe_sword_mask
	_foe_sword_mask = -1
	_slip_foe = null
	if _slip_mask >= 0:
		var own: Object = _sword()
		if own is CollisionObject2D:
			(own as CollisionObject2D).collision_mask = _slip_mask
			(own as CollisionObject2D).collision_layer = _slip_layer
		_slip_mask = -1
	if kind == "mizrak" and _base_len > 0.0:
		var sw: Object = _sword()
		if sw and sw.has_method("set_length"):
			sw.call("set_length", _base_len)
		_base_len = 0.0
	_armor_left = 0.35 if recover else 0.0
	if recover and fighter and is_instance_valid(fighter):
		var r: float = float(RECOVER.get(kind, 0.4))
		fighter.set("attack_lock", maxf(float(fighter.get("attack_lock")), r))
		fighter.set("guard_cooldown", maxf(float(fighter.get("guard_cooldown")), r))


# ---------------------------------------------------------------- dövüş sisteminin sorduğu

## Uygur Yan Kayış: vurulmaz.
func is_evading() -> bool:
	return _active and kind == "yan_kayis"


## Karluk Kalkan Karşılığı: duruştayken gelen vuruş saldıranı sersemletir (true = vuruş sayılmaz).
func try_counter(attacker: Node) -> bool:
	if not (_active and kind == "kalkan"):
		return false
	# Yalnızca gerçek bir savuruş karşılanır: rakibin boştaki kılıcı değince duruş harcanmaz.
	var asw: Variant = attacker.get("sword") if attacker else null
	if asw is Object and asw != null and (asw as Object).has_method("is_swinging_or_just_struck") and not (asw as Object).call("is_swinging_or_just_struck"):
		return false
	if attacker and attacker.has_method("stun"):
		attacker.call("stun", WARD_STUN)
	_flash = 1.0
	_ring = 1.0
	_ring_pos = fighter.global_position
	_sfx("parry", 0.0, 1.0)
	_active = false  # karşıladı: açık kalma yok
	return true


## Kurt Adımı, Şahin, Mızrak: rakibin boştaki kılıcına çarpmak puan vermez.
func dash_armor() -> bool:
	return (_active or _armor_left > 0.0) and (kind == "kurt_adimi" or kind == "sahin" or kind == "mizrak")


## Çift Kesik: ikinci kesik puan bekleme süresine takılmasın.
func combo_active() -> bool:
	return _active and kind == "cift_kesik"


## Bu savaşçının hareketi savunmaya geldi.
func on_guarded() -> void:
	if not _active:
		return
	if kind == "kurt_adimi":
		_end(false)
		if fighter.has_method("stun"):
			fighter.call("stun", WOLF_STAGGER)
		fighter.linear_velocity.x *= -0.4


# ---------------------------------------------------------------- yapay zekâ

## Saldırırken bu an hareket için uygun mu?
func ai_offense_ok(foe: Node2D) -> bool:
	if not is_ready() or foe == null:
		return false
	var dx: float = absf(foe.global_position.x - fighter.global_position.x)
	var grounded: bool = bool(fighter.get("is_grounded"))
	match kind:
		"kurt_adimi":
			return grounded and dx > 140.0 and dx < 380.0
		"yer_sarsan":
			return grounded and dx < 230.0 and bool(foe.get("is_grounded"))
		"cift_kesik":
			return dx < 170.0
		"sahin":
			return grounded and dx > 180.0 and dx < 480.0
		"mizrak":
			return dx > 130.0 and dx < 235.0
	return false


## Rakip saldırırken bu an hareket için uygun mu (Uygur, Karluk)?
func ai_defense_ok(foe: Node2D) -> bool:
	if not is_ready() or foe == null:
		return false
	var dx: float = absf(foe.global_position.x - fighter.global_position.x)
	return (kind == "yan_kayis" or kind == "kalkan") and dx < 260.0


# ---------------------------------------------------------------- yardımcılar

func _special(before: float, after: float, t: float, charge: float) -> void:
	var sw: Object = _sword()
	if sw and sw.has_method("special_swing"):
		sw.call("special_swing", before, after, t, charge)


func _sword() -> Object:
	var s: Variant = fighter.get("sword") if fighter else null
	return s as Object if s is Object else null


func _foe() -> Node2D:
	if not is_inside_tree():
		return null
	var best: Node2D = null
	var best_d: float = INF
	for n in get_tree().get_nodes_in_group("fighters"):
		var f := n as Node2D
		if f == null or f == fighter:
			continue
		var d: float = f.global_position.distance_to(fighter.global_position)
		if d < best_d:
			best_d = d
			best = f
	return best


func _sfx(sound: String, db: float, pitch: float) -> void:
	var sfx: Node = get_node_or_null("/root/Sfx")
	if sfx:
		sfx.call("play", sound, db, pitch)


func _is_player() -> bool:
	return fighter != null and fighter.get_node_or_null("CharacterController") != null


# ---------------------------------------------------------------- çizim

func _draw() -> void:
	if fighter == null or kind == "":
		return
	var col: Color = COLORS.get(kind, Color.WHITE)
	# Hazır göstergesi: başın üstünde küçük elmas; dolarken yay.
	var c := Vector2(36, -112)
	var pts := PackedVector2Array([c + Vector2(0, -8), c + Vector2(8, 0), c + Vector2(0, 8), c + Vector2(-8, 0)])
	if is_ready():
		var p: float = 0.75 + 0.25 * sin(_clock * 4.0)
		draw_colored_polygon(pts, Color(col.r, col.g, col.b, p))
		draw_polyline(pts + PackedVector2Array([pts[0]]), Color(0, 0, 0, 0.8), 1.5)
		if _is_player():
			var font: Font = ThemeDB.fallback_font
			draw_string_outline(font, c + Vector2(11, 6), "E", HORIZONTAL_ALIGNMENT_LEFT, -1, 15, 4, Color(0, 0, 0, 0.9))
			draw_string(font, c + Vector2(11, 6), "E", HORIZONTAL_ALIGNMENT_LEFT, -1, 15, col)
	else:
		draw_polyline(pts + PackedVector2Array([pts[0]]), Color(0, 0, 0, 0.55), 1.5)
		var frac: float = 1.0 - cooldown / COOLDOWN
		if not _active:
			draw_arc(c, 11.0, -PI * 0.5, -PI * 0.5 + TAU * frac, 20, Color(col.r, col.g, col.b, 0.55), 2.0)
	# Hareket sürerken: boyun renginde hale.
	if _active:
		var a: float = 0.35 + 0.2 * sin(_clock * 20.0)
		match kind:
			"yan_kayis":
				draw_circle(Vector2(0, -10), 50.0, Color(col.r, col.g, col.b, a * 0.35))
			"kalkan":
				draw_arc(Vector2(0, -10), 58.0, 0.0, TAU, 40, Color(col.r, col.g, col.b, a + 0.3), 4.0)
				draw_circle(Vector2(0, -10), 56.0, Color(col.r, col.g, col.b, 0.12))
			_:
				draw_arc(Vector2(0, -10), 52.0, 0.0, TAU, 32, Color(col.r, col.g, col.b, a), 2.5)
	if _flash > 0.0:
		draw_circle(Vector2(0, -10), 34.0 + 40.0 * (1.0 - _flash), Color(col.r, col.g, col.b, _flash * 0.3))
	# Yer Sarsan / karşılama dalgası (dünya konumu).
	if _ring > 0.0:
		var lp: Vector2 = _ring_pos - global_position
		var r: float = 30.0 + (1.0 - _ring) * QUAKE_RANGE
		draw_arc(lp, r, PI, TAU, 36, Color(col.r, col.g, col.b, _ring * 0.9), 5.0)
		draw_arc(lp, r * 0.7, PI, TAU, 30, Color(1, 1, 1, _ring * 0.5), 3.0)
	if _popup_left > 0.0:
		var font2: Font = ThemeDB.fallback_font
		var txt: String = UiStyle.upper(tr(move_name(kind)))
		var a2: float = clampf(_popup_left * 2.0, 0.0, 1.0)
		var y: float = -210.0 - (1.0 - a2) * 14.0
		var w: float = font2.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 24).x
		draw_string_outline(font2, Vector2(-w * 0.5, y), txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 24, 7, Color(0, 0, 0, a2))
		draw_string(font2, Vector2(-w * 0.5, y), txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 24, Color(col.r, col.g, col.b, a2))
