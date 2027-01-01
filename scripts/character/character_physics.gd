extends "res://scripts/physics/test_body.gd"
## CharacterPhysics (GDD §5.1, §9.2): karakterin fiziksel davranışı.
##
## Karakter bir RigidBody2D'dir; konumu ASLA doğrudan değiştirilmez. Her şey kuvvet,
## tork ve impulsla yapılır. Kim kontrol ederse etsin (oyuncu ya da ileride yapay zekâ)
## yalnızca şu üç girdiyi doldurur:
##   move_input   : -1 (sol) ... +1 (sağ)
##   jump_pressed : W'ye basıldığı fizik adımında true (tek seferlik)
##   dive_held    : S basılı tutulduğu sürece true (aşağı dalış)
##   aim_point    : kılıcın yöneleceği dünya noktası (fare imleci)
##   attack_held  : sol tık (kılıçla güçlü savuruş)
##   guard_held   : sağ tık (savunma duruşu)
## Böylece oyuncu ve rakip aynı fizik kurallarını kullanır (GDD §7).

const TribeArt := preload("res://scripts/ui/tribe_art.gd")
const FighterArt := preload("res://scripts/ui/fighter_art.gd")
const Ragdoll := preload("res://scripts/character/ragdoll.gd")

signal balance_lost
signal sword_hit(target: Node2D, speed: float, point: Vector2)
## Denge çubuğu bitti, karakter yere yığıldı (Aşama 4).
signal knocked_down
signal got_up
signal balance_recovered

@export_group("Kılıç")
## Boş bırakılırsa karakter kılıçsızdır (ör. kukla).
@export var sword_scene: PackedScene
## Elin gövde merkezine göre konumu (yerel, piksel). Kılıç buraya PinJoint2D ile bağlanır.
@export var hand_offset: Vector2 = Vector2(0.0, -10.0)
@export_group("Beden hareketi (2027-01-01)")
## Kılıcı tutan el bir yol izler: hazırlıkta omzun gerisine kalkar, vuruşta öne uzanır. Kılıç elden sürülür.
@export var pose_enabled: bool = true
## El konumları (gövdeye göre, x yüz yönüne doğru).
@export var hand_rest: Vector2 = Vector2(9.0, -12.0)
@export var hand_windup: Vector2 = Vector2(-13.0, -31.0)
@export var hand_over: Vector2 = Vector2(8.0, -36.0)
@export var hand_strike: Vector2 = Vector2(27.0, -4.0)
@export var hand_guard: Vector2 = Vector2(2.0, -40.0)
@export var hand_hurt: Vector2 = Vector2(-4.0, -8.0)
## Gövdenin eğilmesi (derece, + öne): hazırlıkta geri, vuruşta öne, darbe yiyince geri sarsılır.
@export var lean_windup_deg: float = -11.0
@export var lean_strike_deg: float = 20.0
@export var lean_guard_deg: float = -4.0
@export var lean_hurt_deg: float = -22.0
## Düşerken yerçekimi çarpanı (zıplama yüksekliği değişmez, iniş hızlanır: süzülme azalır).
@export var fall_gravity_mult: float = 1.35
## Dürtüş (boy hareketi, dar yay): geri çekilen ve öne uzanan el, gövde eğilmesi.
@export var hand_thrust_back: Vector2 = Vector2(-8.0, -16.0)
@export var hand_thrust: Vector2 = Vector2(36.0, -14.0)
@export var lean_thrust_deg: float = 16.0
## Havadan vuruş: el öne-aşağı iner, gövde üstüne kapanır.
@export var hand_air_strike: Vector2 = Vector2(24.0, 10.0)
@export var lean_air_deg: float = 30.0
## Yerden kalkış: el aşağıda, gövde öne eğik; bu kadar sürede duruşa döner.
@export var hand_getup: Vector2 = Vector2(14.0, 8.0)
@export var lean_getup_deg: float = 26.0
@export var getup_time: float = 0.45

@export_group("Yerde hareket")
## Yerdeyken A/D ile verilen yatay ivme (px/s²).
@export var ground_accel: float = 1800.0
## Bu hızdan sonra A/D artık hızlandırmaz (px/s).
@export var max_ground_speed: float = 380.0
## A/D bırakılınca yerde yavaşlama (1/s). Büyüdükçe karakter daha çabuk durur.
@export var ground_brake: float = 5.0

@export_group("Zıplama")
## W'nin verdiği hız değişimi (px/s). Trambolinin geri itişine eklenir: doğru anda basılırsa
## (trambolin karakteri yukarı fırlatırken) karakter her seferinde daha yükseğe çıkar.
@export var jump_velocity: float = 560.0
## Zıplamanın ne kadarı karakterin kendi "yukarı" yönünde olsun (0 = hep dünya yukarısı,
## 1 = tamamen gövde ekseni). Eğik karakter çapraz zıplar.
@export_range(0.0, 1.0) var jump_body_axis: float = 0.5
@export var jump_cooldown: float = 0.25
## Tuş hafızası: W yere değmeden bu kadar önce basılsa da, yere değince zıplar (sn).
@export var jump_buffer_time: float = 0.15
## Kenar payı: yerden ayrıldıktan bu kadar sonrasına kadar hâlâ zıplanabilir (sn).
@export var coyote_time: float = 0.1
## Zıplamayla ulaşılabilecek en yüksek yukarı hız (px/s). Zamanlamalı zıplamalar
## sonsuza kadar büyümesin, karakter tavana çarpmasın diye sınır (~600 px yükseklik).
@export var max_launch_speed: float = 1100.0
## Savaşçıya özel yerçekimi çarpanı (proje yerçekimi 980 × bu). Süzülme hissini azaltır.
@export var gravity_multiplier: float = 1.0
## Vurulunca kenarların kırmızı yandığı süre (sn).
@export var hurt_flash_time: float = 0.45

@export_group("Havada kontrol")
## Havada A/D ile verilen küçük yatay ivme (px/s²).
@export var air_accel: float = 450.0
## Havada A/D ile verilen açısal ivme (rad/s²). Karakteri döndürür.
@export var air_spin_accel: float = 30.0
@export var max_spin_speed: float = 11.5

@export_group("Dalış (S)")
## Havadayken S basılıyken eklenen aşağı ivme (px/s²). Trambolinin üstündeyken etkisi yoktur.
@export var dive_accel: float = 1600.0
## Dalışla ulaşılabilecek en yüksek düşüş hızı (px/s). Tavana çarpmamak için sınır.
@export var max_dive_speed: float = 1200.0

@export_group("Denge çubuğu (dövüş)")
## Denge çubuğunun en yüksek değeri. Vuruşlar azaltır; sıfıra inince karakter yığılır.
@export var max_poise: float = 100.0
## Vurulmadan poise_regen_delay sn geçince saniyede bu kadar dolar.
@export var poise_regen: float = 20.0
@export var poise_regen_delay: float = 1.5
## Savunma dengesi (puanlı maçlarda, Efecan 2026-12-30): savunmada beklemek denge çubuğunu eritir,
## bitince savunma kırılır. Değerler combat_system'deki GUARD_* sabitlerinden gelir. false = kapalı.
var guard_drain_enabled: bool = false
var guard_drain: float = 0.0           # savunmada saniyede azalan denge
var guard_regen: float = 0.0           # savunma bırakılınca saniyede dolan denge
var guard_regen_delay: float = 0.6
var _since_guard: float = 99.0
## Yere yığılınca kontrolsüz kalma süresi (sn).
@export var knockdown_time: float = 1.5

@export_group("Savunma (blok, parry, kırılma)")
## Savunma tuşuna vuruştan en fazla bu kadar önce basıldıysa "parry" olur (sn).
@export var parry_window: float = 0.2
## Savunmayı bırakıp hemen yeniden basmak parry vermez: arada en az bu kadar beklenmeli (sn).
@export var parry_rearm_time: float = 0.35
## Normal blokta saldıran bu kadar süre saldıramaz (sn).
@export var block_lock_time: float = 0.4
## Kilit (savunulma, sersemleme) sırasında basılan savuruş bu kadar süre hatırlanır (sn).
@export var swing_press_buffer: float = 0.3
var _swing_press_buf: float = 0.0
## Parry yiyen saldıran bu kadar süre sersem kalır: saldıramaz, savunamaz (sn).
@export var parry_stun_time: float = 0.8
## Dolu güçlü vuruş savunmayı kırar: savunma bu kadar süre kullanılamaz (sn).
@export var guard_break_time: float = 0.6
## Savunurken yürüme hızı çarpanı.
@export var guard_move_mult: float = 0.6

@export_group("Güvenlik")
## Karakterin merkezi bu dikdörtgenin dışına çıkarsa (duvarı delme gibi bir fizik hatası)
## içeri geri konur. Boyutu 0 ise kapalı.
@export var arena_bounds: Rect2 = Rect2(170, 30, 1580, 1040)

@export_group("Kafa üstü düşmeyi önleme")
## Düşerken yere çarpmaya bu kadar süre kala (sn) karakter kendini ayaklarının üstüne çevirir.
@export var landing_assist_enabled: bool = true
@export var landing_assist_time: float = 0.22
@export var landing_assist_stiffness: float = 150.0
@export var landing_assist_damping: float = 18.0
## Yerdeyken bu açıdan fazla ters dönmüşse (kafa yere değiyorsa) hemen doğrulur (derece).
@export var head_flip_enabled: bool = true
@export var head_flip_angle_deg: float = 110.0
@export var head_flip_stiffness: float = 160.0
@export var head_flip_damping: float = 18.0

@export_group("Denge")
## Gövde dikeyden bu açıdan fazla eğilirse "devrik" sayılır (derece). Ceza yoktur; yalnızca
## yerdeki anlık dik durma kapanır, karakter boşta kalınca (auto_right_delay) doğrulur. (Aşama 4'te düşürme puanı
## için kullanılabilir.)
@export var balance_lost_angle_deg: float = 65.0
## Yeniden dengede sayılmak için bu açının altında kalmak gerekir (derece)...
@export var balance_ok_angle_deg: float = 20.0
## ...ve bu kadar süre (sn).
@export var balance_ok_time: float = 0.35
## Dengedeyken yerde kendiliğinden dik durma gücü (açısal yay sertliği, 1/s²).
@export var upright_stiffness: float = 70.0
@export var upright_damping: float = 12.0
## Bir süre hiç tuşa basılmayınca karakter kendiliğinden doğrulur (havada ve yerde).
## Kaç saniye boşta kalınca başlasın:
@export var auto_right_delay: float = 0.8
## Kendiliğinden doğrulma gücü.
@export var recover_stiffness: float = 55.0
@export var recover_damping: float = 10.0

## Yerde sayılmak için alt ucun yüzeye en fazla bu kadar uzak olması gerekir (piksel).
@export var ground_tolerance: float = 12.0

# --- Kontrol girdileri ---
var move_input: float = 0.0
var jump_pressed: bool = false
var dive_held: bool = false
var aim_point: Vector2 = Vector2.ZERO
var attack_held: bool = false
var guard_held: bool = false
## Space: otomatik kılıç savuruşu (tek seferlik; kılıç okuyup sıfırlar).
var swing_pressed: bool = false
## Space / sol tık basılı tutuluyor mu (güç biriktirme). Yapay zekâ kullanmazsa normal savuruş.
var swing_held: bool = false
## Boy hareketi tuşu (E / Y) basıldı (tek seferlik; tribe_move.gd).
var move_pressed: bool = false
const MOVE_BUFFER_TIME := 0.3
var _move_buffer: float = 0.0
## Kavim çarpanları (TribeData.apply_to doldurur; 1 = Göktürk / nötr).
## Vurduğun rakibi ne kadar savurduğun:
var knockback_dealt: float = 1.0
## Vurulunca ne kadar savrulduğun (küçük = daha dirençli):
var knockback_taken: float = 1.0
## Savunurken ne kadar itildiğin:
var guard_push_taken: float = 1.0
## Kavim kimliği ve başlık şekli (çizim için).
var tribe_id: String = ""
var headgear: int = 0
## Aşama 9: kişiye özel saç ve sakal (FighterArt look anahtarları). 0 yok, 1 kısa, 2 uzun, 3 örgü / 0, 1 bıyık, 2 sakal.
var hair_style: int = 1
## Boyalı parçalı görünüş: assets/fighters/<id>. Boşsa kavim kimliği (tribe_id) kullanılır.
var sprite_set: String = ""
## Boyalı resimlerin renk tonu (aynı boydan rakip koyu görünsün).
var sprite_tint: Color = Color.WHITE
var hair_color: Color = Color(0.12, 0.09, 0.07)
var beard_style: int = 0
var beard_color: Color = Color(0.12, 0.09, 0.07)
var accent_color: Color = Color(0.8, 0.7, 0.3)
## Zırh görünüşü (pusat): 0 oba, 1 hafif deri, 2 ağır pullu.
var armor_style: int = 0
## Kuşanılan miğfer (TribeData.Headgear; -1 = oba başlığı, boyalı başın üstüne çizilmez).
var helmet_style: int = -1
## Kol ve bacak çizimi (görünüş). false: eski dikdörtgen.
@export var limbs_enabled: bool = true
## Kol ve bacaklar fiziksel parçalar olsun (ragdoll). false: yalnızca çizim.
@export var ragdoll_enabled: bool = true
var ragdoll: Node2D
var _hurt: float = 0.0
## Savunma durumu (dövüş sistemi ve kılıç okur).
var attack_lock: float = 0.0
## Şampiyon gücü kalkanı: "" yok, "dome" hasar almaz, "counter" karşı duruş (champion_power.gd).
var power_shield: String = ""
## Görünüş ölçeği (Kara Tolun 1.22): ayaklar yerinde kalır, gövde ve kol/bacaklar büyür. Ragdoll kurulmadan önce ayarlanmalı.
var body_scale: float = 1.0
var stun_time: float = 0.0
var guard_cooldown: float = 0.0
## Alçak kaçış (yerde S): kısa süre geriye eğilip kayar, savuruşların altından geçer.
const DODGE_TIME := 0.28
const DODGE_COOLDOWN := 1.1
## Boy seçimi (Peçenek) kaçış bekleme süresini kısaltabilir.
var dodge_cooldown_mult: float = 1.0
const DODGE_WHIFF_LOCK := 0.2
const DODGE_LEAN := 0.62
const DODGE_SLIDE := 240.0
var dodge_pressed: bool = false
var dodge_enabled: bool = true
var _dodge_t: float = 0.0
var _dodge_cd: float = 0.0
var _dodge_hit: bool = false
var _dodge_shown: bool = false
var _dodge_dir: float = 1.0
signal low_dodged(by_hit: bool)
var _guard_age: float = 99.0
var _guard_was_held: bool = false
var _guard_released_age: float = 99.0
var _guard_parry_ok: bool = true
var _hurt_outline: Node2D
var _look_face: float = 1.0
var _walk_phase: float = 0.0
var _air_blend: float = 0.0
var _foot_back := Vector2(-6, 40)
var _foot_front := Vector2(7, 40)
var _hand_main := Vector2(12, -6)
var _hand_free := Vector2(-8, 4)
## true iken tüm girdiler yok sayılır (geri sayım, ara sahne vb.). Fizik çalışmaya devam eder.
var input_locked: bool = false
## Denge çubuğu (dövüş) ve yığılma süresi.
var poise: float = 100.0
var down_time: float = 0.0
var _since_hit: float = 99.0

## Son yürünen yön (+1 sağ, -1 sol).
var facing: float = 1.0

## Karakterin kılıcı (yoksa null) ve el bağlantısı.
var sword: RigidBody2D
var sword_joint: PinJoint2D
var hand_body: Node2D
var _hand_pos: Vector2 = Vector2.INF
var _last_thrust: bool = false
var _last_air: bool = false
var _getup_t: float = 0.0
var _pose_lean: float = 0.0
var hand_anchor: Node2D

# --- Durum (okunur) ---
var is_grounded: bool = false
## Aşama 9: sert inişte ayakların altından toz kalkar (yalnızca görüntü).
@export var landing_dust_speed: float = 520.0
var _dust_fall_speed: float = 0.0
var is_balanced: bool = true
## Denge kaybından bu yana geçen süre (sn). Aşama 4'te düşürme puanı için kullanılacak.
var unbalanced_time: float = 0.0

var _upright_timer: float = 0.0
var _jump_timer: float = 0.0
var _jump_buffer: float = 0.0
var _air_time: float = 0.0
var _coyote_used: bool = false
## Hiç tuşa basılmadan geçen süre (sn).
var _idle_time: float = 0.0
## En son hangi fizik adımında bir trambolin bu gövdeyi itti ve o trambolinin "yukarısı".
var _contact_frame: int = -100
var _contact_up: Vector2 = Vector2.UP


## Trambolinler her fizik adımında temas varsa bunu çağırır (açılı trambolinler dahil).
func notify_trampoline_contact(up: Vector2) -> void:
	_contact_frame = Engine.get_physics_frames()
	_contact_up = up


func _ready() -> void:
	super._ready()
	add_to_group("fighters")
	aim_point = global_position + Vector2(100.0, 0.0)
	poise = max_poise
	gravity_scale *= gravity_multiplier
	# Savaşçılar arenanın (arka plan z 0) önünde çizilsin; arkadaki kol/bacak (-1) ve kırmızı
	# silüet (-5) de böylece arka planın arkasında kaybolmaz.
	z_index = 10
	# Vurulma silüeti: bütün parçaların arkasında, biraz büyütülmüş kırmızı kopya.
	_hurt_outline = Node2D.new()
	_hurt_outline.name = "HurtOutline"
	_hurt_outline.z_index = -5
	_hurt_outline.visible = false
	_hurt_outline.draw.connect(_draw_hurt_outline)
	add_child(_hurt_outline)
	if sword_scene:
		_attach_sword()
	if limbs_enabled and ragdoll_enabled:
		ragdoll = Ragdoll.new()
		ragdoll.name = "Ragdoll"
		add_child(ragdoll)


## GDD §9.3'teki yapı: HandAnchor, SwordJoint ve Sword karakterin altında oluşturulur.
## Kılıç top_level'dır: karakterle birlikte taşınmaz, yalnızca eklem onu ele bağlar.
func _attach_sword() -> void:
	hand_anchor = Node2D.new()
	hand_anchor.name = "HandAnchor"
	hand_anchor.position = hand_offset
	add_child(hand_anchor)

	sword = sword_scene.instantiate()
	sword.name = "Sword"
	sword.top_level = true
	# top_level: z sırası miras kalmaz. Kılıç gövdenin ve bacağın önünde, kılıç kolunun arkasında çizilir.
	sword.z_as_relative = false
	sword.z_index = z_index + 1
	sword.set("owner_body", self)
	add_child(sword)
	sword.global_transform = Transform2D(rotation, hand_anchor.global_position)
	sword.add_collision_exception_with(self)
	# Kılıç rakiplerin kol ve bacaklarına da çarpsın (katman 5).
	sword.collision_mask |= 1 << 4
	add_collision_exception_with(sword)
	sword.connect("hit", func(t: Node2D, spd: float, pt: Vector2) -> void: sword_hit.emit(t, spd, pt))

	sword_joint = PinJoint2D.new()
	sword_joint.name = "SwordJoint"
	sword_joint.disable_collision = true
	if pose_enabled:
		# Kılıç gövdeye eklemle bağlanmaz: kabzası her fizik adımında hareket eden ele çekilir
		# (sword.gd _integrate_forces). El bir yol izler, kılıç ondan sürülür; dönüşü yine kuvvetle.
		hand_body = Node2D.new()
		hand_body.name = "HandPoint"
		hand_body.top_level = true
		add_child(hand_body)
		_hand_pos = hand_offset
		hand_body.global_position = global_transform * hand_offset
		sword_joint.free()
		sword_joint = null
	else:
		sword_joint.position = hand_offset
		add_child(sword_joint)
		sword_joint.node_a = sword_joint.get_path_to(self)
		sword_joint.node_b = sword_joint.get_path_to(sword)


## Karakter ışınlanırken kılıç da aynı adımda ele ışınlanır (eklem onu savurmasın).
func request_teleport(xf: Transform2D, linear: Vector2 = Vector2.ZERO, angular: float = 0.0) -> void:
	super.request_teleport(xf, linear, angular)
	if ragdoll:
		ragdoll.call("snap", xf, linear)
	if sword:
		var hp: Vector2 = _hand_pos if (hand_body and _hand_pos != Vector2.INF) else hand_offset
		if hand_body:
			hand_body.global_position = xf * hp
		sword.call("request_snap", Transform2D(xf.get_rotation(), xf * hp), linear)


func _keep_inside_arena() -> void:
	if arena_bounds.size == Vector2.ZERO or _reset_pending:
		return
	var p: Vector2 = global_position
	if arena_bounds.has_point(p) and p.is_finite():
		return
	var inside := Vector2(
		clampf(p.x if is_finite(p.x) else arena_bounds.get_center().x, arena_bounds.position.x + 60.0, arena_bounds.end.x - 60.0),
		clampf(p.y if is_finite(p.y) else arena_bounds.position.y, arena_bounds.position.y + 60.0, surface_y - 120.0))
	request_teleport(Transform2D(0.0, inside))


## Güvenlik sınırı: hiçbir şey savaşçıyı bu hızların üstüne çıkaramaz (fizik patlamalarını,
## duvardan geçmeyi ve kontrolsüz dönmeyi önler). Normal oyunda bu sınırlara varılmaz.
const SAFE_MAX_SPEED := 1500.0
const SAFE_MAX_SPIN := 16.0


func _integrate_forces(state: PhysicsDirectBodyState2D) -> void:
	super._integrate_forces(state)
	if state.linear_velocity.length() > SAFE_MAX_SPEED:
		state.linear_velocity = state.linear_velocity.limit_length(SAFE_MAX_SPEED)
	if absf(state.angular_velocity) > SAFE_MAX_SPIN:
		state.angular_velocity = clampf(state.angular_velocity, -SAFE_MAX_SPIN, SAFE_MAX_SPIN)


## Dövüş sistemi çağırır: savunmasız vuruş aldı, kenarlar kısa süre kırmızı yanar.
func flash_hurt() -> void:
	_hurt = hurt_flash_time


## Kırmızı parlamanın gücü (0..1).
func get_hurt() -> float:
	return clampf(_hurt / maxf(hurt_flash_time, 0.001), 0.0, 1.0)


## Kılıç bu savaşçıya (gövde, kol ya da bacak) değdi: kaslar kısa süre gevşer.
func notify_hit() -> void:
	if has_meta("gear") and not get_meta("gear").call("allows_limp"):
		return  # Korkusuz (Kıpçak miğferi): kollar gevşemez.
	if ragdoll:
		ragdoll.call("go_limp")


## Yere yığılmış mı (kontrol yok)?
func is_down() -> bool:
	return down_time > 0.0


## Dövüş sistemi çağırır. Denge çubuğunu azaltır; bitti ise yığılır ve true döner.
func take_balance_damage(amount: float) -> bool:
	if is_down() or amount <= 0.0:
		return false
	poise -= amount
	_since_hit = 0.0
	if poise <= 0.0:
		poise = 0.0
		down_time = knockdown_time
		_idle_time = 0.0
		knocked_down.emit()
		return true
	return false


## Gerçekten savunuyor mu (tuş basılı, savunma kırık değil, sersem değil)?
func is_guarding() -> bool:
	return guard_held and guard_cooldown <= 0.0 and stun_time <= 0.0 and not is_down()


## Savunmaya az önce mi geçti (parry penceresi)?
func in_parry_window() -> bool:
	return is_guarding() and _guard_parry_ok and _guard_age <= parry_window


## Saldırabilir mi (blok kilidi ya da sersemlik yok)?
func can_attack() -> bool:
	return attack_lock <= 0.0 and stun_time <= 0.0


## Dövüş sistemi çağırır: saldırısı bloklandı.
func lock_attack(t: float = -1.0) -> void:
	attack_lock = maxf(attack_lock, block_lock_time if t < 0.0 else t)
	_cancel_swing()


## Dövüş sistemi çağırır: parry yedi, sersemledi.
func stun(t: float = -1.0) -> void:
	stun_time = maxf(stun_time, parry_stun_time if t < 0.0 else t)
	attack_lock = maxf(attack_lock, stun_time)
	_cancel_swing()


## Dövüş sistemi çağırır: savunması dolu güçlü vuruşla kırıldı.
func break_guard(t: float = -1.0) -> void:
	guard_cooldown = maxf(guard_cooldown, guard_break_time if t < 0.0 else t)
	guard_held = false


## Savunma kırık mı (0..1 kalan süre)?
func get_guard_break() -> float:
	return clampf(guard_cooldown / maxf(guard_break_time, 0.001), 0.0, 1.0)


func _cancel_swing() -> void:
	swing_pressed = false
	swing_held = false
	move_pressed = false
	_move_buffer = 0.0
	if sword and sword.has_method("cancel_swing"):
		sword.call("cancel_swing")


func _update_guard(delta: float) -> void:
	attack_lock = maxf(attack_lock - delta, 0.0)
	stun_time = maxf(stun_time - delta, 0.0)
	guard_cooldown = maxf(guard_cooldown - delta, 0.0)
	if guard_held and not _guard_was_held:
		_guard_age = 0.0
		_guard_parry_ok = _guard_released_age >= parry_rearm_time
	elif guard_held:
		_guard_age += delta
	else:
		if _guard_was_held:
			_guard_released_age = 0.0
		_guard_released_age += delta
	_guard_was_held = guard_held
	if guard_cooldown > 0.0 or stun_time > 0.0:
		guard_held = false
	if attack_lock > 0.0 or stun_time > 0.0:
		# Kilitliyken basılan savuruş kaybolmaz: kilit biter bitmez gelir (tuş hafızası).
		if swing_pressed:
			_swing_press_buf = swing_press_buffer
		swing_pressed = false
		swing_held = false
	elif _swing_press_buf > 0.0:
		swing_pressed = true
		_swing_press_buf = 0.0
	_swing_press_buf = maxf(_swing_press_buf - delta, 0.0)


func reset_combat_state() -> void:
	_dodge_t = 0.0
	_dodge_cd = 0.0
	dodge_pressed = false
	attack_lock = 0.0
	stun_time = 0.0
	guard_cooldown = 0.0
	poise = max_poise
	down_time = 0.0
	_since_hit = 99.0
	_since_guard = 99.0


func _on_teleported() -> void:
	reset_combat_state()
	is_balanced = true
	unbalanced_time = 0.0
	_upright_timer = 0.0
	_jump_timer = 0.0
	_idle_time = 0.0
	queue_redraw()


## Dikeyden sapma açısı (radyan, -PI..PI). 0 = dik.
func get_tilt() -> float:
	return wrapf(rotation, -PI, PI)


func get_moment_of_inertia() -> float:
	# inertia = 0 ise Godot şekilden hesaplar; dikdörtgen için aynı formül.
	if inertia > 0.0:
		return inertia
	return mass * (size.x * size.x + size.y * size.y) / 12.0


func _physics_process(delta: float) -> void:
	super._physics_process(delta)
	_keep_inside_arena()
	var touching_pad: bool = Engine.get_physics_frames() - _contact_frame <= 2 * maxi(1, Engine.physics_ticks_per_second / 60)
	var was_grounded: bool = is_grounded
	is_grounded = touching_pad or get_bottom_y() >= surface_y - ground_tolerance
	if is_grounded and not was_grounded and _dust_fall_speed >= landing_dust_speed:
		_spawn_dust(Vector2(global_position.x, get_bottom_y()), clampf(_dust_fall_speed / 1200.0, 0.3, 1.0))
	_dust_fall_speed = maxf(linear_velocity.y, 0.0)
	if not touching_pad:
		_contact_up = Vector2.UP
	_jump_timer = maxf(_jump_timer - delta, 0.0)
	if is_grounded:
		_air_time = 0.0
		_coyote_used = false
	else:
		_air_time += delta
	if input_locked:
		_clear_control_inputs()
	_update_guard(delta)
	if move_input != 0.0:
		facing = signf(move_input)
	_update_balance(delta)

	# Denge çubuğu: yığılma süresi ve dolma.
	_since_hit += delta
	if is_down():
		down_time -= delta
		if down_time <= 0.0:
			down_time = 0.0
			poise = max_poise
			got_up.emit()
		else:
			# Yığılmışken hiçbir kontrol, kendini toparlama ya da zıplama yok: gövde serbestçe savrulur.
			jump_pressed = false
			swing_pressed = false
			move_pressed = false
			_move_buffer = 0.0
			_update_pose(delta)  # el (ve kılıç) yığılmış bedenle birlikte gider
			return
	elif guard_drain_enabled:
		if is_guarding():
			poise = maxf(poise - guard_drain * delta, 0.0)
			_since_guard = 0.0
		else:
			_since_guard += delta
			if _since_guard > guard_regen_delay:
				poise = minf(poise + guard_regen * delta, max_poise)
	elif _since_hit > poise_regen_delay:
		poise = minf(poise + poise_regen * delta, max_poise)

	if move_pressed:
		move_pressed = false
		_move_buffer = MOVE_BUFFER_TIME
	if _move_buffer > 0.0:
		# Basış kısa bir süre saklanır: trambolinde sekerken ya da kısa bir kilitte basılan E kaybolmaz.
		_move_buffer -= delta
		var tm: Object = get_meta("tribe_move") if has_meta("tribe_move") else null
		if tm == null or not bool(tm.call("is_ready")) or bool(tm.call("try_use")):
			_move_buffer = 0.0

	var inertia_now: float = get_moment_of_inertia()
	var tilt: float = get_tilt()
	_update_dodge(delta)

	if is_grounded:
		if _dodge_t <= 0.0:
			_apply_ground_move()
		if is_balanced or _dodge_t > 0.0:
			# Yerde, dengedeyken karakter kendini dik tutmaya çalışır (kas gücü gibi).
			# Alçak kaçışta hedef dik değil, rakipten geriye eğik duruştur.
			var lean: float = -_dodge_dir * DODGE_LEAN if _dodge_t > 0.0 else 0.0
			# Beden hareketi: vuruşta öne, hazırlıkta geri eğilir (bel ve omuz vuruşa katılır).
			var pl: float = _look_face * _pose_lean
			apply_torque(inertia_now * (-upright_stiffness * 1.6 * (tilt - lean) - upright_damping * angular_velocity) if _dodge_t > 0.0 \
				else inertia_now * (-upright_stiffness * 1.5 * (tilt - pl) - upright_damping * angular_velocity))
	elif _landing_assist_active(tilt):
		# Yere çok yaklaştı ve ters: kedi gibi dönüp ayaklarının üstüne in (oyuncu dönüşünü geçersiz kılar).
		apply_torque(inertia_now * (-landing_assist_stiffness * tilt - landing_assist_damping * angular_velocity))
		_apply_air_control(inertia_now, false)
	else:
		_apply_air_control(inertia_now)

	# Zıplama: basış kısa süre hatırlanır; kenardan düşer düşmez de zıplanabilir.
	if jump_pressed:
		_jump_buffer = jump_buffer_time
	var can_jump: bool = is_grounded or (_air_time < coyote_time and not _coyote_used)
	if _jump_buffer > 0.0 and _jump_timer <= 0.0 and can_jump:
		_jump_buffer = 0.0
		_coyote_used = true
		_jump()
	elif jump_pressed and not can_jump and _air_time > 0.12 and has_meta("gear"):
		# Teçhizat yeteneği (Peçenek deri zırhı): havada ikinci sıçrayış.
		if get_meta("gear").call("try_air_jump"):
			_jump_buffer = 0.0
	_jump_buffer = maxf(_jump_buffer - delta, 0.0)
	# Düşerken biraz daha çabuk in (zıplama yüksekliği aynı; havada süzülme azalır).
	if not is_grounded and linear_velocity.y > 0.0 and fall_gravity_mult > 1.0 and not is_down():
		var g: float = float(ProjectSettings.get_setting("physics/2d/default_gravity", 980.0))
		apply_central_force(Vector2(0.0, g * gravity_scale * mass * (fall_gravity_mult - 1.0)))
	_update_pose(delta)

	# Kafa yere değdiyse hemen ayağa çevir.
	if head_flip_enabled and is_grounded and absf(tilt) > deg_to_rad(head_flip_angle_deg):
		apply_torque(inertia_now * (-head_flip_stiffness * tilt - head_flip_damping * angular_velocity))

	# Dalış yalnızca havada: trambolindeyken S işlevsizdir, oradan yükselmenin yolu W'dir.
	if dive_held and not is_grounded and linear_velocity.y < max_dive_speed:
		apply_central_force(Vector2(0.0, dive_accel * mass))

	# Kendiliğinden doğrulma: oyuncu bir süre hiçbir tuşa basmazsa.
	if move_input == 0.0 and not dive_held and not jump_pressed and not attack_held and not guard_held \
			and not swing_pressed and not swing_held and not (sword and sword.has_method("is_swinging") and sword.call("is_swinging")):
		_idle_time += delta
	else:
		_idle_time = 0.0
	if _idle_time >= auto_right_delay and not (is_grounded and is_balanced):
		apply_torque(inertia_now * (-recover_stiffness * tilt - recover_damping * angular_velocity))

	jump_pressed = false  # Tek seferlik girdi.


## Alçak kaçış: yerde, dengede, savuruş ve sersemleme yokken S'ye basınca başlar.
func _update_dodge(delta: float) -> void:
	_dodge_cd = maxf(_dodge_cd - delta, 0.0)
	if _dodge_t > 0.0:
		_dodge_t = maxf(_dodge_t - delta, 0.0)
		if _dodge_t == 0.0:
			_dodge_cd = DODGE_COOLDOWN * dodge_cooldown_mult
			if not _dodge_hit:
				# Boşa kaçış: kısa süre saldıramaz ve savunamaz (rakip cezalandırabilir).
				attack_lock = maxf(attack_lock, DODGE_WHIFF_LOCK)
				guard_cooldown = maxf(guard_cooldown, DODGE_WHIFF_LOCK * 0.6)
	if dodge_pressed:
		dodge_pressed = false
		if dodge_enabled and _dodge_t <= 0.0 and _dodge_cd <= 0.0 and is_grounded and absf(get_tilt()) < 0.7 \
				and not is_down() and stun_time <= 0.0 and not input_locked \
				and not (sword and sword.has_method("is_swinging") and sword.call("is_swinging")):
			_dodge_t = DODGE_TIME
			_dodge_hit = false
			_dodge_shown = false
			_dodge_dir = _look_face
			guard_held = false
			swing_pressed = false
			swing_held = false
			var away: float = -_dodge_dir
			if move_input != 0.0:
				away = signf(move_input)
			linear_velocity.x = away * DODGE_SLIDE
			_spawn_dust(Vector2(global_position.x, get_bottom_y()), 0.35)
	if _dodge_t > 0.0:
		guard_held = false
		swing_pressed = false
		swing_held = false
		# Yakındaki rakip tam bu sırada vurduysa kaçış boşa sayılmaz (kılıç değmeden geçse bile).
		if not _dodge_hit:
			for f in get_tree().get_nodes_in_group("fighters"):
				if f == self or not (f is Node2D):
					continue
				var fsw: Variant = f.get("sword")
				if absf((f as Node2D).global_position.x - global_position.x) < 260.0 and fsw is Object and fsw != null \
						and (fsw as Object).has_method("is_striking") and (fsw as Object).call("is_striking", 0):
					_dodge_hit = true
					low_dodged.emit(false)
					break


## Dövüş sistemi sorar: alçak kaçışın içinde mi (savuruşlar altından geçer).
func is_low_dodging() -> bool:
	return _dodge_t > 0.0


## Dövüş sistemi çağırır: kaçış bir vuruştan kurtardı (boşa kaçış cezası kalkar).
func on_dodged() -> bool:
	if _dodge_shown:
		return false
	_dodge_shown = true
	if not _dodge_hit:
		_dodge_hit = true
		low_dodged.emit(true)
	return true


func get_dodge_ready() -> float:
	return 1.0 - clampf(_dodge_cd / (DODGE_COOLDOWN * dodge_cooldown_mult), 0.0, 1.0)


func _clear_control_inputs() -> void:
	dodge_pressed = false
	move_input = 0.0
	jump_pressed = false
	dive_held = false
	attack_held = false
	guard_held = false
	swing_pressed = false
	swing_held = false


func _apply_ground_move() -> void:
	var vx: float = linear_velocity.x
	if move_input == 0.0:
		# Ayaklar zemine basıyor: tuş bırakılınca karakter yavaşlar.
		if is_balanced:
			apply_central_force(Vector2(-vx * ground_brake * mass, 0.0))
		return
	# Hız sınırına ulaşıldıysa aynı yönde daha fazla itme yok; ters yöne her zaman izin var.
	if signf(vx) == signf(move_input) and absf(vx) >= max_ground_speed:
		return
	var mult: float = guard_move_mult if is_guarding() else 1.0
	if mult < 1.0 and absf(vx) >= max_ground_speed * mult and signf(vx) == signf(move_input):
		return
	apply_central_force(Vector2(move_input * ground_accel * mass * mult, 0.0))


## Düşüyor mu, yere çarpmaya landing_assist_time'dan az mı kaldı ve gövde eğik mi?
func _landing_assist_active(tilt: float) -> bool:
	if not landing_assist_enabled or linear_velocity.y <= 0.0 or absf(tilt) < deg_to_rad(30.0):
		return false
	var height: float = surface_y - get_bottom_y()
	return height / linear_velocity.y < landing_assist_time


func _apply_air_control(inertia_now: float, allow_spin: bool = true) -> void:
	if move_input == 0.0:
		return
	apply_central_force(Vector2(move_input * air_accel * mass, 0.0))
	if not allow_spin:
		return
	# Aynı yönde zaten çok hızlı dönüyorsa daha fazla tork yok.
	if not (signf(angular_velocity) == signf(move_input) and absf(angular_velocity) >= max_spin_speed):
		apply_torque(move_input * air_spin_accel * inertia_now)


func _jump() -> void:
	_jump_timer = jump_cooldown
	var body_up: Vector2 = -global_transform.y.normalized()
	# Düz zeminde: dünya yukarısı ile gövde ekseninin karışımı (eğik karakter çapraz zıplar).
	var dir: Vector2 = Vector2.UP.lerp(body_up, jump_body_axis).normalized()
	if _contact_up.dot(Vector2.UP) < 0.97:
		# Açılı trambolindeyken zıplama tamamen trambolinin yönünde: ortaya doğru.
		dir = _contact_up
	var rising: float = maxf(linear_velocity.dot(dir), 0.0)
	var boost: float = clampf(max_launch_speed - rising, 0.0, jump_velocity)
	apply_central_impulse(dir * boost * mass)


func _update_balance(delta: float) -> void:
	var tilt_abs: float = absf(get_tilt())
	if is_balanced:
		if tilt_abs > deg_to_rad(balance_lost_angle_deg):
			is_balanced = false
			unbalanced_time = 0.0
			_upright_timer = 0.0
			balance_lost.emit()
			queue_redraw()
	else:
		unbalanced_time += delta
		if tilt_abs < deg_to_rad(balance_ok_angle_deg) and absf(angular_velocity) < 3.0:
			_upright_timer += delta
			if _upright_timer >= balance_ok_time:
				is_balanced = true
				unbalanced_time = 0.0
				balance_recovered.emit()
				queue_redraw()
		else:
			_upright_timer = 0.0


func _draw() -> void:
	if not limbs_enabled:
		_draw_box()
		return
	FighterArt.draw_fighter(self, {
		"face": _look_face, "foot_back": _foot_back, "foot_front": _foot_front,
		"hand_main": FighterArt.unvis(_hand_main), "hand_free": _hand_free, "down": is_down(),
		"no_limbs": ragdoll != null, "xf": _scale_xf(),
		"breath": sin(_living_t) * (0.0 if is_down() else 1.0), "sway": _sway,
	}, {
		"body_color": body_color, "accent": accent_color,
		"headgear": headgear if tribe_id != "" else -1, "armor": armor_style, "helmet": helmet_style,
		"hair": hair_style, "hair_color": hair_color, "beard": beard_style, "beard_color": beard_color,
		"sprite_id": get_sprite_id(), "sprite_tint": sprite_tint,
	})
	# Ad, başın üstündeki etikette yazar (fighter_overhead); gövdeye ayrıca yazılmaz.


func get_sprite_id() -> String:
	return sprite_set if sprite_set != "" else tribe_id


## Görünüşü değiştirir (kol ve bacak resimleri de güncellenir).
func set_sprite_set(id: String, tint: Color = Color.WHITE) -> void:
	sprite_set = id
	sprite_tint = tint
	if ragdoll and ragdoll.has_method("apply_sprites"):
		ragdoll.call("apply_sprites", get_sprite_id())
	queue_redraw()


## Kırmızı silüet: gövde, baş ve kol/bacak parçaları kalınlaştırılarak arkaya çizilir; üstlerine
## normal parçalar gelince yalnızca dış kenar kırmızı görünür. Saydamlık düğümün modulate'iyle verilir.
## body_scale için çizim dönüşümü: ayak hizası (FOOT_Y) sabit kalır.
func _scale_xf() -> Transform2D:
	if is_equal_approx(body_scale, 1.0):
		return Transform2D.IDENTITY
	return Transform2D(0.0, Vector2.ONE * body_scale, 0.0, Vector2(0.0, FighterArt.FOOT_Y * (1.0 - body_scale)))


func _draw_hurt_outline() -> void:
	var o: Node2D = _hurt_outline
	var red := Color(1.0, 0.12, 0.08)
	var pad: float = 3.0
	o.draw_set_transform_matrix(_scale_xf() * FighterArt.vis_xf() * Transform2D(0.0, Vector2(0.0, -FighterArt.BODY_LIFT)))
	o.draw_rect(Rect2(-14, -17, 28, 29).grow(pad / FighterArt.VIS_SCALE), red)
	o.draw_circle(FighterArt.HEAD_C0, FighterArt.HEAD_R + pad / FighterArt.VIS_SCALE, red)
	o.draw_set_transform_matrix(Transform2D.IDENTITY)
	if ragdoll == null:
		return
	for seg in ragdoll.get("segments"):
		if not seg.get("draw_enabled"):
			continue
		var w: float = seg.get("width")
		var a: Vector2 = to_local(seg.global_position)
		var b: Vector2 = to_local(seg.global_transform * Vector2(float(seg.get("length")), 0.0))
		o.draw_line(a, b, red, w + pad * 2.0)
		o.draw_circle(a, w * 0.5 + pad, red)
		var end_r: float = w * 0.5
		if Color(seg.get("end_color")).a > 0.0:
			end_r = maxf(end_r, float(seg.get("end_radius")))
		o.draw_circle(b, end_r + pad, red)


## Eski kutu görünüşü (limbs_enabled = false).
func _draw_box() -> void:
	if _hurt > 0.0:
		var g: Vector2 = size * 0.5 + Vector2(4.0, 4.0)
		draw_rect(Rect2(-g, g * 2.0), Color(1.0, 0.12, 0.08, get_hurt()))
	super._draw()
	var h: Vector2 = size * 0.5
	var face: float = 1.0 if linear_velocity.x >= 0.0 else -1.0
	var eye := Vector2(face * h.x * 0.45, -h.y + 20.0)
	if tribe_id != "":
		_draw_tribe(h, face)
	if is_down():
		var c := Color(0.05, 0.05, 0.08)
		draw_line(eye + Vector2(-5, -5), eye + Vector2(5, 5), c, 2.5)
		draw_line(eye + Vector2(-5, 5), eye + Vector2(5, -5), c, 2.5)
	else:
		draw_circle(eye, 4.0, Color(0.05, 0.05, 0.08))


func _process(delta: float) -> void:
	if _hurt > 0.0:
		_hurt = maxf(_hurt - delta, 0.0)
	if _hurt_outline:
		_hurt_outline.visible = _hurt > 0.0 and limbs_enabled
		if _hurt_outline.visible:
			_hurt_outline.modulate.a = get_hurt()
			_hurt_outline.queue_redraw()
	if limbs_enabled:
		_update_limb_pose(delta)
	_update_living(delta)
	queue_redraw()


## 2.0 canlılık: nefes alma ve kumaş/zırh eteğinin harekete göre geride kalması (yalnızca görünüş).
var _living_t: float = 0.0
var _sway: Vector2 = Vector2.ZERO
var _sway_v: Vector2 = Vector2.ZERO


func _update_living(delta: float) -> void:
	var speed: float = linear_velocity.length()
	# Dinlenirken yavaş, koşarken/dövüşürken hızlı nefes.
	_living_t += delta * lerpf(1.6, 3.4, clampf(speed / 500.0, 0.0, 1.0))
	# Etek, gövdenin yerel uzayında hızın tersine savrulur (yay + sönüm).
	var local_v: Vector2 = linear_velocity.rotated(-rotation)
	var target: Vector2 = (-local_v * 0.012).limit_length(7.0)
	_sway_v += ((target - _sway) * 60.0 - _sway_v * 9.0) * delta
	_sway += _sway_v * delta
	_sway = _sway.limit_length(9.0)


## Kol ve bacakların nereye uzanacağını hesaplar (yalnızca görünüş; fiziğe etkisi yok).
## Bekleme ve yerde nefes hareketi için zaman.
var _breath_t: float = 0.0


func _update_limb_pose(delta: float) -> void:
	# Kılıcın gösterdiği yöne bak (kılıç boştayken rakibe döner).
	if sword and sword.has_method("get_tip_position"):
		var tip_local: Vector2 = to_local(sword.call("get_tip_position"))
		if absf(tip_local.x) > 6.0:
			_look_face = signf(tip_local.x)
	var face: float = _look_face
	var vx: float = linear_velocity.x
	var speed_k: float = clampf(absf(vx) / 160.0, 0.0, 1.0)
	_walk_phase = fmod(_walk_phase + vx * delta / 18.0, TAU)
	var on_ground: bool = is_grounded and absf(get_tilt()) < 0.7
	_air_blend = move_toward(_air_blend, 0.0 if on_ground else 1.0, delta * 7.0)

	var foot_y: float = size.y * 0.5
	_breath_t += delta
	# Dururken dövüş duruşu: ayaklar açık, ağırlık hafifçe öne-arkaya kayar (canlı bekleme).
	var idle_k: float = 1.0 - speed_k
	var shift: float = sin(_breath_t * 2.3) * 1.5 * idle_k
	var stride: float = 11.0 * speed_k
	var lift_a: float = maxf(0.0, cos(_walk_phase)) * 8.0 * speed_k
	var lift_b: float = maxf(0.0, -cos(_walk_phase)) * 8.0 * speed_k
	var g_back := Vector2(-face * (6.0 + 5.0 * idle_k) + sin(_walk_phase) * stride + shift, foot_y - lift_a)
	var g_front := Vector2(face * (7.0 + 4.0 * idle_k) - sin(_walk_phase) * stride + shift, foot_y - lift_b)
	# Beden hareketi: vuruşta ön ayak ileri adım atar, arka ayak iter; savunmada duruş genişler.
	var ph: Vector2 = sword.call("get_swing_phase") if (pose_enabled and sword and sword.has_method("get_swing_phase")) else Vector2.ZERO
	var step: float = 0.0
	match int(ph.x):
		1:
			step = -3.0 * smoothstep(0.0, 1.0, clampf(ph.y * 2.2, 0.0, 1.0))
		2:
			step = lerpf(-3.0, 10.0, smoothstep(0.0, 1.0, ph.y))
		3:
			step = 10.0 * (1.0 - ph.y)
	if pose_enabled and is_guarding():
		step = -2.0
		g_back.x -= face * 4.0
	g_front.x += face * maxf(step, 0.0) + face * minf(step, 0.0) * 0.5
	g_back.x -= face * maxf(step, 0.0) * 0.45
	if _getup_t > 0.0:
		# Kalkarken ayaklar açık basar (dizler kırık, ağırlık öne).
		var gk: float = _getup_t / maxf(getup_time, 0.001)
		g_back.x -= face * 7.0 * gk
		g_front.x += face * 6.0 * gk
		g_back.y -= 3.0 * gk
		g_front.y -= 5.0 * gk
	# Havada: dizler öne toplanır.
	var a_back := Vector2(face * 2.0, foot_y - 12.0)
	var a_front := Vector2(face * 9.0, foot_y - 15.0)
	_foot_back = g_back.lerp(a_back, _air_blend)
	_foot_front = g_front.lerp(a_front, _air_blend)

	# Kılıç eli: kılıcın kabzası (bıçağın başından biraz içeri).
	if sword:
		var grip: Vector2 = sword.global_position + Vector2.from_angle(sword.global_rotation) * 14.0
		_hand_main = to_local(grip)
	else:
		_hand_main = Vector2(face * 12.0, -6.0 - FighterArt.BODY_LIFT)
	# Boştaki el: yürürken sallanır, havada dengeye açılır, savunmada kabzaya gelir.
	# Yandan görünüşte arka kol da önde: yumruk göğsün önünde, dirsek aşağıda (dövüş duruşu).
	var g_free := Vector2(face * (14.0 + 1.0 * idle_k) - sin(_walk_phase) * 3.0 * speed_k,
		-1.0 - FighterArt.BODY_LIFT + sin(_breath_t * 2.3 + 0.8) * 1.2 * idle_k)
	var a_free := Vector2(face * 13.0, -8.0 - FighterArt.BODY_LIFT)
	var free: Vector2 = g_free.lerp(a_free, _air_blend)
	# Boştaki kol vuruşa karşı denge verir: hazırlıkta öne uzanır, vuruşta kalçaya çekilir.
	match int(ph.x):
		1:
			free = free.lerp(Vector2(face * 21.0, -16.0 - FighterArt.BODY_LIFT), smoothstep(0.0, 1.0, clampf(ph.y * 2.2, 0.0, 1.0)))
		2:
			free = Vector2(face * 21.0, -16.0 - FighterArt.BODY_LIFT).lerp(Vector2(-face * 9.0, 4.0 - FighterArt.BODY_LIFT), ph.y)
		3:
			free = Vector2(-face * 9.0, 4.0 - FighterArt.BODY_LIFT).lerp(free, ph.y)
	if guard_held:
		free = _hand_main + Vector2(-face * 4.0, 5.0)
	_hand_free = _hand_free.lerp(free, clampf(delta * 14.0, 0.0, 1.0))

	if is_down():
		# Yere yığılınca: bacaklar dağınık, boştaki kol yana düşer; nefes alıp verir gibi hafif kıpırdar.
		var heave: float = sin(_breath_t * 3.0) * 1.2
		_foot_back = Vector2(-16.0, foot_y - 2.0 + heave * 0.3)
		_foot_front = Vector2(17.0, foot_y - 6.0)
		_hand_free = Vector2(-face * 22.0, 10.0 - FighterArt.BODY_LIFT + heave)


## Beden hareketi: kılıç elinin yolu ve gövdenin eğilmesi savuruşun evresinden gelir.
func _update_pose(delta: float) -> void:
	if not pose_enabled or hand_body == null or sword == null:
		return
	var face: float = _look_face
	var ph: Vector2 = sword.call("get_swing_phase") if sword.has_method("get_swing_phase") else Vector2.ZERO
	var hand: Vector2 = hand_rest
	var lean: float = 0.0
	var fast: bool = false
	var hurt: bool = _hurt > 0.0 and attack_lock > 0.0
	# Savuruşun biçimi: dürtüş (boy hareketinde dar yay), havadan iniş ya da olağan tepeden vuruş.
	var thrust: bool = false
	if sword.has_method("is_special_swing") and sword.call("is_special_swing") or int(ph.x) == 3 and _last_thrust:
		var ob: float = float(sword.get("_ov_before"))
		var oa: float = float(sword.get("_ov_after"))
		thrust = ob >= 0.0 and ob + maxf(oa, 0.0) < 70.0 or (int(ph.x) == 3 and _last_thrust)
	if int(ph.x) == 1 or int(ph.x) == 2:
		_last_thrust = thrust
		_last_air = not is_grounded
	var w_pos: Vector2 = hand_thrust_back if thrust else hand_windup
	var s_pos: Vector2 = hand_thrust if thrust else (hand_air_strike if _last_air else hand_strike)
	var s_lean: float = lean_thrust_deg if thrust else (lean_air_deg if _last_air else lean_strike_deg)
	match int(ph.x):
		1:
			var k: float = smoothstep(0.0, 1.0, clampf(ph.y * 2.2, 0.0, 1.0))
			hand = hand_rest.lerp(w_pos, k)
			lean = lean_windup_deg * k
		2:
			var t: float = ph.y * ph.y * (2.2 - 1.2 * ph.y)  # kılıçla aynı ağırlık eğrisi
			if thrust:
				# Dürtüş: kol geriden düz öne uzanır, gövde arkasından gelir.
				hand = w_pos.lerp(s_pos, t)
			else:
				# Tepeden öne: hazırlık → omzun üstü → öne (havadan: aşağı) uzanmış kol.
				var a: Vector2 = w_pos.lerp(hand_over, t)
				var b: Vector2 = hand_over.lerp(s_pos, t)
				hand = a.lerp(b, t)
			lean = lerpf(lean_windup_deg, s_lean, smoothstep(0.0, 1.0, t))
			fast = true
		3:
			# Takip: kol önce vuruş yönünde kalır, sonra yavaşça toparlanır.
			var r: float = smoothstep(0.5, 1.0, ph.y)
			hand = s_pos.lerp(hand_rest, r)
			lean = s_lean * (1.0 - r)
			fast = true
	if is_guarding():
		hand = hand_guard
		lean = lean_guard_deg
	if hurt:
		hand = hand_hurt
		lean = lean_hurt_deg
	if is_down():
		hand = hand_hurt
		lean = 0.0
		_getup_t = getup_time
	elif _getup_t > 0.0:
		# Kalkış: önce öne eğilip el aşağıda dengelenir, sonra duruşa döner.
		_getup_t = maxf(_getup_t - delta, 0.0)
		var g: float = _getup_t / maxf(getup_time, 0.001)
		hand = hand.lerp(hand_getup, g)
		lean = lerpf(lean, lean_getup_deg, g)
	hand.x *= face
	hand.y -= FighterArt.BODY_LIFT * 0.0
	if _hand_pos == Vector2.INF:
		_hand_pos = hand
	_hand_pos = hand if fast else _hand_pos.lerp(hand, clampf(delta * 16.0, 0.0, 1.0))
	hand_body.global_position = global_transform * _hand_pos
	_pose_lean = move_toward(_pose_lean, deg_to_rad(lean), delta * (9.0 if fast or hurt else 4.0))


func _show_body_name() -> bool:
	return tribe_id == "" and not limbs_enabled


## Kavim görünüşü: göğüste kuşak ve başta boyun başlığı (Aşama 9'da gerçek çizimlerle değişecek).
func _draw_tribe(h: Vector2, face: float) -> void:
	TribeArt.draw_gear(self, h, face, headgear, accent_color, body_color)


func _spawn_dust(point: Vector2, strength: float) -> void:
	var p := CPUParticles2D.new()
	p.one_shot = true
	p.explosiveness = 0.9
	p.amount = int(10 + 14 * strength)
	p.lifetime = 0.55
	p.direction = Vector2.UP
	p.spread = 80.0
	p.initial_velocity_min = 60.0
	p.initial_velocity_max = 140.0 + 160.0 * strength
	p.gravity = Vector2(0.0, 120.0)
	p.damping_min = 120.0
	p.damping_max = 220.0
	p.scale_amount_min = 4.0
	p.scale_amount_max = 9.0 + 6.0 * strength
	var ramp := Gradient.new()
	ramp.set_color(0, Color(0.85, 0.78, 0.65, 0.55))
	ramp.set_color(1, Color(0.75, 0.68, 0.55, 0.0))
	p.color_ramp = ramp
	p.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	p.emission_rect_extents = Vector2(22.0, 2.0)
	p.top_level = true
	p.global_position = point
	p.z_index = 12
	add_child(p)
	p.emitting = true
	get_tree().create_timer(1.2, true, false, true).timeout.connect(p.queue_free)
