extends RigidBody2D

const SwordPaint := preload("res://scripts/combat/sword_paint.gd")
const TribeMoveColors: Dictionary = preload("res://scripts/combat/tribe_move.gd").COLORS
## Kılıç (GDD §5.3): karakterden bağımsız fiziksel nesne.
##
## Kılıcın yerel +x ekseni bıçak boyuncadır; orijini (0,0) kabzadır ve karakterin eline
## bir PinJoint2D ile bağlanır. Kılıç asla doğrudan döndürülmez: hedef açıya doğru TORK
## uygulanır, aynı torkun tersi (reaction_factor kadar) karakterin gövdesine uygulanır.
## Böylece kılıç momentumunu korur ve güçlü bir savuruş karakteri de döndürür.
##
## Kılıcı süren karakterin girdileri (CharacterPhysics):
##   aim_point   : imlecin dünya konumu
##   attack_held : sol tık basılı (hızlı, güçlü savuruş)
##   guard_held  : sağ tık basılı (önde dik savunma duruşu)
##   swing_pressed: Space'e basıldı (otomatik savuruş; kılıç bunu okuyup sıfırlar).
##                  İmleçten bağımsızdır, rakibe odaklıdır: yay her seferinde aynı şekildedir
##                  ama rakibin (en yakın diğer savaşçı) yönüne çevrilir; kılıç tepeden gelip
##                  tam rakibin üstünden geçer. Rakip yoksa son yürünen yöne yatay savurur.

signal hit(target: Node2D, speed: float, point: Vector2)
## Sahte hamle: savuruş hazırlıkta savunmaya basılarak bırakıldı.
signal feinted()

enum Stance { IDLE, ATTACK, GUARD }

@export var length: float = 110.0
@export var blade_width: float = 8.0
## Vuruş alanının kalınlığı (çizilen bıçaktan kalın: isabet etmek kolaylaşsın).
@export var hit_width: float = 16.0
## Kabza görünüşü (pusat): 0 oba, 1 hafif (Uygur), 2 ağır (Karluk).
var hilt_style: int = 0
## Silah görünüşü: 0 kılıç (Pusat), 1 çift taraflı balta (Kara Tolun).
var weapon_style: int = 0
## Destan'da kazanılan tamgalar (boy kimlikleri): Pusat'ın bıçağında altın işaretler olarak parlar.
var tamga_marks: Array = []
var _swing_buffer: float = 0.0

@export_group("Boşta (imleci yavaşça izler)")
## Açısal yay sertliği (1/s²) ve sönüm (1/s).
@export var idle_stiffness: float = 45.0
@export var idle_damping: float = 13.5
## En fazla açısal ivme (rad/s²): kol gücü sınırı.
@export var idle_max_accel: float = 150.0

@export_group("Saldırı (sol tık)")
@export var attack_stiffness: float = 260.0
@export var attack_damping: float = 14.0
@export var attack_max_accel: float = 900.0

@export_group("Otomatik savuruş (Space)")
## Kılıcın arkaya-yukarı kalkma (hazırlık) süresi ve öne-aşağı savrulma süresi (sn).
## Hazırlık: kılıç başlangıç açısına varana kadar bekler (en az / en fazla, sn). Böylece
## kılıç nerede olursa olsun vuruş hep aynı yerden başlar.
## Art arda savurma yorgunluğu (zorluk ayarlar; 0 = yok): her savuruş ısı ekler, ısı yüksekse hazırlık uzar.
@export var spam_fatigue: float = 0.0
var _spam_heat: float = 0.0
## 2027-01-01 Efecan: 1.0'ın kılıç hissi geri geldi (aynı süreler ve kuvvetler).
@export var swing_windup_min: float = 0.06
@export var swing_windup_max: float = 0.25
## Başlangıç açısına "vardı" sayılma toleransı (derece).
@export var swing_windup_tolerance_deg: float = 25.0
@export var swing_strike_time: float = 0.18
## Bütün savuruşun hız çarpanı (1 = yukarıdaki süreler; 1.2 = %20 daha hızlı). Ayar için tek düğme.
@export_range(0.5, 2.0) var swing_speed: float = 1.0
## Art arda savurma yorgunluğu bu kadar hızlı savuruştan sonra başlar.
@export var spam_fatigue_start: float = 2.6

@export_group("Güç biriktirme (Space / sol tık basılı tut)")
## Basılı tutuldukça güç birikir; bu sürede tam güce ulaşır (sn).
@export var charge_full_time: float = 0.9
## Tam güçte vuruş süresi (daha kısa = daha hızlı, daha sert).
@export var charged_strike_time: float = 0.11
## Tam güçte kılıç kuvveti çarpanı.
@export var charged_strength_mult: float = 1.8
## Güç dolarken çıkan efektin rengi.
@export var charge_color: Color = Color(1.0, 0.6, 0.15)
## Vuruş başlarken rakip bu mesafedeyse karakter ona doğru küçük bir adım atar (px, 0 = kapalı).
@export var swing_lunge_range: float = 340.0
## Rakip bundan yakınsa atılma yapılmaz (px).
@export var swing_lunge_min: float = 0.0
## Boştaki kılıcı ağırlığına karşı yukarıda tut (1.0'da yoktu; kılıç serbestçe sarkar).
@export var idle_hold_up: bool = true
## Boşta gard duruşu: kılıç rakibe doğru, ucu bu kadar derece yukarıda (2027-01-01: kılıç zemine girmesin).
@export var idle_guard_up_deg: float = 38.0
@export var swing_lunge_speed: float = 320.0
## Savuruş sırasında kılıcın gücü: her seferinde aynı yayı izleyebilmesi için yüksek.
@export var swing_stiffness: float = 520.0
@export var swing_damping: float = 24.0
@export var swing_max_accel: float = 1900.0
## Savuruş rakip yönünün bu kadar gerisinden (tepeden) başlar (derece).
@export var swing_arc_before_deg: float = 125.0
## ...ve rakip yönünü bu kadar geçince biter (derece).
@export var swing_arc_after_deg: float = 60.0
## Vuruşun bitişi yatayın en çok bu kadar altına iner (kılıç zemine girmesin).
@export var swing_floor_limit_deg: float = 35.0
## Bu mesafeden uzaktaki savaşçılar rakip sayılmaz (piksel).
@export var swing_target_range: float = 900.0
## Savuruşun rakibe yönelme payı: 1 = tam kilit (yapay zekâ, Kolay), daha azı = oyuncunun baktığı
## yöne doğru (Normal/Zor; Difficulty ayarlar).
@export_range(0.0, 1.0) var aim_assist: float = 1.0
## Hazırlık sırasında rakip kıpırdarsa savuruş yönü güncellensin mi.
@export var swing_retarget: bool = true

@export_group("Savunma (sağ tık)")
@export var guard_stiffness: float = 220.0
@export var guard_damping: float = 30.0
@export var guard_max_accel: float = 600.0
## Savunmada kılıcın dikeyden imleç tarafına eğimi (derece).
@export var guard_lean_deg: float = 20.0
## Vuruş bitince kılıç bu kadar adım vuruş yönünde kalır (takip, ~0.15 sn).
@export var follow_frames: int = 9
var _follow_angle: float = 0.0
## Dururken bu açı farkının (rad) altında yay kuvveti uygulanmaz (titreme kesilir).
@export var rest_deadzone: float = 0.035
## Kılıçlar birbirinin içinden geçmesin (değdiği yerde durur, seker).
@export var blade_block: bool = true
## Bıçaklar arası bu mesafede (px) temas sayılır (çizilen bıçak kalınlığı kadar).
@export var blade_touch: float = 6.0
## Temasta dönüş hızının ne kadarı geri seker (0 = olduğu yerde durur).
@export var blade_bounce: float = 0.3
## İç içe kalmış bıçağı dışarı döndürme hızı (rad/sn).
@export var blade_push_out: float = 4.0
## Yaslanan boştaki kılıç değmeden durur.
@export var blade_rest_stop: bool = true
## Bir çiftte yalnızca daha az etkin kılıç düzeltir.
@export var blade_one_side: bool = false
## Temastan sonra bu kadar adım kılıç yumuşak tutulur (titreme kesilir).
@export var calm_frames: int = 24
## Uç bu hızdan (px/sn) yavaş değerse sekmez, olduğu yerde durur.
@export var blade_bounce_speed: float = 350.0
## Beden hareketi: kabza elden bu kadar uzaksa hızla çekilmez, yerine konur.
@export var grip_snap_dist: float = 40.0
## Beden hareketiyle savunma: kılıç başın üstünde, yataydan bu kadar yukarı eğik.
@export var guard_high_deg: float = 14.0

@export_group("Fizik")
## Kılıca verilen torkun ne kadarının karakter gövdesine ters yönde uygulanacağı (1 = tam fiziksel).
@export_range(0.0, 1.0) var reaction_factor: float = 0.6
## Bu uç hızının altındaki temaslar "dokunma"dır: vuruş sayılmaz, geri savurmaz (px/s).
@export var min_hit_speed: float = 150.0
## Geri savurma gücü: darbe = kılıç kütlesi x göreli uç hızı x bu çarpan.
## (Gerçek 4 kg'lık kılıç 70 kg'lık gövdeyi pek itmez; oyun hissi için büyütülür.)
@export var knockback_multiplier: float = 4.0
## Vurulan gövdenin bir vuruşta kazanabileceği en fazla hız (px/s). Aşırı savrulmayı ve duvardan
## geçme/arenadan fırlama hatalarını önler. Güç biriktirilmiş vuruşta biraz daha fazla.
@export var max_knockback_speed: float = 520.0
@export var max_knockback_speed_charged: float = 720.0
## Darbenin ne kadarı gövdeyi döndürür (0 = hiç döndürmez, 1 = tamamı vurulan noktaya).
@export_range(0.0, 1.0) var knockback_spin: float = 0.3
## Geri savurmaya eklenen yukarı pay (0 = yalnızca vuruş yönünde).
@export_range(0.0, 1.0) var knockback_lift: float = 0.35
## Hedef sağ tıkla savunmadaysa geri savurma bu oranla çarpılır.
@export_range(0.0, 1.0) var guard_knockback_factor: float = 0.35
## Aynı hedefe art arda vuruş sayılmadan önce geçmesi gereken süre (sn).
@export var hit_cooldown: float = 0.25
## Tuş hafızası: savuruş sürerken basılan Space/sol tık bu kadar süre hatırlanır,
## savuruş biter bitmez sıradaki başlar (sn).
@export var swing_buffer_time: float = 0.2

var owner_body: RigidBody2D
var stance: Stance = Stance.IDLE
var hit_count: int = 0
var last_hit_speed: float = 0.0

var _snap_pending: bool = false
var _snap_transform: Transform2D
var _snap_velocity: Vector2 = Vector2.ZERO
var _last_hit_time: Dictionary = {}
var _clock: float = 0.0  # oyun zamanı (sn)
var _swing_time: float = -1.0   # < 0 ise savuruş yok; aşamanın içindeki süre
var _swing_striking: bool = false  # false = hazırlık, true = vuruş
var _charge_time: float = 0.0       # tuşun basılı tutulduğu süre
var _charge_ratio: float = 0.0      # 0 = normal savuruş, 1 = tam güç (vuruş başında kilitlenir)
var _charge_particles: CPUParticles2D
var _was_full: bool = false
var _charge_player: AudioStreamPlayer
var _full_flash: float = 0.0
var _swing_side: float = 1.0
var _swing_center: float = 0.0  # rakibe doğru açı (dünya)
# Boy hareketi (tribe_move.gd) savuruşu: yay ve süre geçici olarak değişir (< 0 = normal savuruş).
var _ov_before: float = -1.0
var _ov_after: float = -1.0
var _ov_strike: float = -1.0
var _ov_charge: float = 0.0
## Boy hareketi savuruşunda en uzun hazırlık (sn).
const SPECIAL_WINDUP := 0.12
## Aşama 9: kılıç izi (savuruşta bıçağın arkasında solan şerit).
@export var trail_enabled: bool = true
@export var trail_points: int = 9
@export var trail_min_speed: float = 420.0
var _trail: Array = []  # [[kök (dünya), uç (dünya)], ...] eskiden yeniye


func _ready() -> void:
	_rebuild_shape()
	contact_monitor = true
	max_contacts_reported = 4
	body_entered.connect(_on_body_entered)
	add_to_group("blades")
	_make_charge_particles()
	queue_redraw()


func _rebuild_shape() -> void:
	var shape := RectangleShape2D.new()
	shape.size = Vector2(length, hit_width)
	var cs: CollisionShape2D = $CollisionShape2D
	cs.shape = shape
	cs.position = Vector2(length * 0.5, 0.0)
	if _charge_particles:
		_charge_particles.position = Vector2(length * 0.6, 0.0)
		_charge_particles.emission_rect_extents = Vector2(length * 0.4, 4.0)
	queue_redraw()


## Menzil (pusat): bıçak boyunu değiştirir.
func set_length(new_length: float) -> void:
	length = new_length
	_rebuild_shape()


## Güç dolarken bıçaktan yükselen kıvılcımlar.
func _make_charge_particles() -> void:
	var p := CPUParticles2D.new()
	p.name = "ChargeParticles"
	p.emitting = false
	p.amount = 32
	p.lifetime = 0.45
	p.local_coords = false
	p.position = Vector2(length * 0.6, 0.0)
	p.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	p.emission_rect_extents = Vector2(length * 0.4, 4.0)
	p.direction = Vector2.UP
	p.spread = 60.0
	p.gravity = Vector2(0.0, -200.0)
	p.initial_velocity_min = 20.0
	p.initial_velocity_max = 90.0
	p.scale_amount_min = 1.5
	p.scale_amount_max = 3.5
	var ramp := Gradient.new()
	ramp.set_color(0, Color(1.0, 0.95, 0.7, 1.0))
	ramp.set_color(1, Color(charge_color.r, charge_color.g * 0.5, 0.0, 0.0))
	p.color_ramp = ramp
	add_child(p)
	_charge_particles = p


## Kabzadan bıçak ucuna doğru dünyadaki uç noktası.
func get_tip_position() -> Vector2:
	return global_transform * Vector2(length, 0.0)


func get_tip_speed() -> float:
	var r: Vector2 = get_tip_position() - global_position
	return (linear_velocity + Vector2(-r.y, r.x) * angular_velocity).length()


## Kılıcı verilen konuma ışınla (karakter sıfırlanırken; oynanışta kullanılmaz).
func request_snap(xf: Transform2D, velocity: Vector2 = Vector2.ZERO) -> void:
	_snap_transform = xf
	_snap_velocity = velocity
	_snap_pending = true


func _integrate_forces(state: PhysicsDirectBodyState2D) -> void:
	if _snap_pending:
		_snap_pending = false
		state.transform = _snap_transform
		state.linear_velocity = _snap_velocity
		state.angular_velocity = 0.0
		return
	# Beden hareketi: kabza, sahibinin elinin o anki yerine çekilir (eklem yerine; el yol izler).
	var hp: Variant = owner_body.get("hand_body") if owner_body else null
	if hp is Node2D and hp != null and is_instance_valid(hp):
		var want: Vector2 = (hp as Node2D).global_position
		if want.distance_to(state.transform.origin) > grip_snap_dist:
			# Çok uzaksa (doğuş, ışınlanma) hızla çekilmez: yerine konur, sahte hızlı vuruş sayılmaz.
			var xf: Transform2D = state.transform
			xf.origin = want
			state.transform = xf
			state.linear_velocity = owner_body.linear_velocity if owner_body is RigidBody2D else Vector2.ZERO
		else:
			state.linear_velocity = (want - state.transform.origin) / maxf(state.step, 0.001)
	if blade_block:
		_block_blades(state)


## Kılıçlar birbirinin içinden geçmez: bu adımdaki dönüş başka bir bıçağa değecekse
## kılıç değdiği yerde durur ve biraz geri seker; zaten iç içeyse dışarı döndürülür.
## Temas, eskiden fizik çarpışmasının yaptığı gibi çarpışma/blok olayını da bildirir.
var _blade_hold: int = 0
var _blade_dir: float = 0.0
var _blade_side: Dictionary = {}
var _free_rot: float = 0.0
var _calm: int = 0
var _apart_time: Dictionary = {}
var _no_phys: Dictionary = {}
## Başka bir bıçağa yaslanırken hedef açı: içine doğru değil, değdiği yerde dur.
var _hold_angle: float = 0.0


func _block_blades(state: PhysicsDirectBodyState2D) -> void:
	var step: float = maxf(state.step, 0.001)
	var rot: float = state.transform.get_rotation()
	var o: Vector2 = state.transform.origin
	var o2: Vector2 = o + state.linear_velocity * step
	var w: float = state.angular_velocity
	var touched: bool = false
	for n in get_tree().get_nodes_in_group("blades"):
		var other := n as RigidBody2D
		if other == null or other == self or not is_instance_valid(other):
			continue
		if other.get("owner_body") == owner_body:
			continue
		# Kılıç-kılıç teması yalnız burada çözülür: fizik motoru da çarpıştırırsa ikisi itişir (titreme)
		# ve boştaki kılıca sürtünme bile çarpışma sayılır.
		if not _no_phys.has(other.get_instance_id()):
			_no_phys[other.get_instance_id()] = true
			add_collision_exception_with(other)
		# Savrulan kılıç, ne savunan ne savuran bir bıçağa takılmaz: boştaki kılıç yana itilir
		# (o kılıç kendi adımında geri kaçar). Yalnızca savunma ya da karşı savuruş durdurur.
		if _yields_to(other):
			continue
		# Bir çift için düzeltmeyi yalnızca biri yapar (ikisi birden itişip titremesin):
		# daha az etkin olan (boşta < savunma < savuruş) düzeltir; eşitse kimliği küçük olan.
		var my_p: int = _blade_rank(self)
		var ot_p: int = _blade_rank(other)
		if blade_one_side and (my_p > ot_p or (my_p == ot_p and get_instance_id() > other.get_instance_id())):
			continue
		var ol: float = float(other.get("length")) if other.get("length") != null else length
		var b0: Vector2 = other.global_position
		var bdir: Vector2 = Vector2.from_angle(other.global_rotation)
		var b1: Vector2 = b0 + bdir * ol
		var now_d: float = _seg_dist(o, o + Vector2.from_angle(rot) * length, b0, b1)
		if now_d > blade_touch * 4.0:
			_apart_time[other.get_instance_id()] = _clock
		if now_d < blade_touch:
			# İç içe: kılıcı son serbest açısına doğru, tam değdiği açıya geri koy (konumsal düzeltme).
			var free_r: float = _free_rot
			if _seg_dist(o, o + Vector2.from_angle(free_r) * length, b0, b1) >= blade_touch:
				var lo: float = 0.0
				var hi: float = 1.0
				var dr: float = wrapf(rot - free_r, -PI, PI)
				for _i in 8:
					var mid: float = (lo + hi) * 0.5
					if _seg_dist(o, o + Vector2.from_angle(free_r + dr * mid) * length, b0, b1) >= blade_touch:
						lo = mid
					else:
						hi = mid
				rot = free_r + dr * lo
				var xf := Transform2D(rot, o)
				state.transform = xf
				if signf(state.angular_velocity) == signf(dr):
					# Yavaş dayanmada sekme yok (titrer); yalnızca durur.
					var fast: bool = absf(state.angular_velocity) * length > blade_bounce_speed
					state.angular_velocity = -state.angular_velocity * blade_bounce if fast else 0.0
				_blade_dir = signf(dr)
				_blade_hold = _ft(6)
				_hold_angle = rot
				touched = true
				continue
			# Kabza da karşı bıçağın içinde kaldıysa (savaşçılar iç içe): dışarı döndür.
			var side: float = float(_blade_side.get(other.get_instance_id(), 0.0))
			if side == 0.0:
				side = signf(bdir.cross(o + Vector2.from_angle(rot) * length - b0))
			var perp: Vector2 = Vector2(-sin(rot), cos(rot))
			var k: float = signf(bdir.cross(perp))
			if side != 0.0 and k != 0.0:
				var out_w: float = side * k * blade_push_out
				state.angular_velocity = out_w
				_blade_dir = -signf(out_w)
				_blade_hold = _ft(3)
				_hold_angle = rot + out_w * step * 3.0
			touched = true
			continue
		_blade_side[other.get_instance_id()] = signf(bdir.cross(o + Vector2.from_angle(rot) * length - b0))
		# Hâlâ yaslanıyorsa bekleme sürsün (süre dolup yay yeniden içeri çekmesin).
		if _blade_hold > 0 and now_d < blade_touch * 3.0:
			_blade_hold = maxi(_blade_hold, _ft(4))
			touched = true
			continue
		# Yavaşça dayanıyorsa (boşta iki kılıç yaslanmış): değmeden hemen önce yumuşakça dur,
		# yay kuvvetini o yöne kapat. Her adım çarpıp geri itilme (titreme) olmaz.
		if blade_rest_stop and now_d < blade_touch * 3.0 and absf(w) * length < blade_bounce_speed:
			var next_d: float = _seg_dist(o2, o2 + Vector2.from_angle(rot + w * step) * length, b0, b1)
			if next_d < now_d:
				state.angular_velocity = owner_body.angular_velocity if owner_body is RigidBody2D else 0.0
				_blade_dir = signf(w)
				_blade_hold = _ft(8)
				_hold_angle = rot
				w = state.angular_velocity
				touched = true
				continue
		# Bu adımın dönüşünü parça parça tara (hızlı savuruşta uç tek adımda karşıdan geçmesin).
		var hit_at: float = -1.0
		for i in range(1, 5):
			var f: float = float(i) / 4.0
			var r: float = rot + w * step * f
			var a0: Vector2 = o.lerp(o2, f)
			if _seg_dist(a0, a0 + Vector2.from_angle(r) * length, b0, b1) < blade_touch:
				hit_at = f
				break
		if hit_at < 0.0:
			continue
		var tip_speed: float = absf(w) * length + state.linear_velocity.length()
		state.angular_velocity = -w * blade_bounce if absf(w) * length > blade_bounce_speed else 0.0
		_blade_dir = signf(w)
		_blade_hold = _ft(6)
		_hold_angle = rot
		w = state.angular_velocity
		# Çarpışma olayını ana akışta bildir (kıvılcım, ses, blok, savuşturma).
		touched = true
		# Savuruşun önünden itilen boştaki kılıç çarpışma saymaz (vuruştan önce kıvılcım/ses/donma çıkmasın).
		if tip_speed > 60.0 and not (_blade_rank(self) == 0 and _blade_rank(other) == 2):
			call_deferred("_blade_contact", other, tip_speed)
	if not touched:
		_free_rot = rot
	else:
		_calm = _ft(calm_frames)


func _is_active_blade(sw: Object) -> bool:
	if sw == null:
		return false
	if sw.has_method("is_striking") and (sw.call("is_striking") or sw.call("is_special_swing")):
		return true
	var ob: Variant = sw.get("owner_body")
	return ob is Object and ob != null and _is_guarding(ob)


func _blade_rank(sw: Object) -> int:
	if sw.has_method("is_striking") and (sw.call("is_striking") or sw.call("is_special_swing")):
		return 2
	var ob: Variant = sw.get("owner_body")
	return 1 if (ob is Object and ob != null and _is_guarding(ob)) else 0


## Ben savuruyorum, karşıdaki ise boşta: ben durmam, o kenara itilir.
func _yields_to(other: Object) -> bool:
	return (is_striking() or is_special_swing()) and not _is_active_blade(other)


func _blade_contact(other: Node2D, speed: float) -> void:
	if not is_instance_valid(other):
		return
	if owner_body and owner_body.has_method("is_down") and owner_body.call("is_down"):
		return
	var id: int = other.get_instance_id()
	if _clock - float(_last_hit_time.get(id, -10.0)) < hit_cooldown or speed < min_hit_speed:
		return
	# Bıçaklar uzun süredir birbirine yaslanıyorsa yeni çarpışma sayılmaz (kıvılcım/ses tekrar tekrar çıkmasın).
	if _clock - float(_apart_time.get(id, _clock)) > 0.3:
		return
	_last_hit_time[id] = _clock
	hit_count += 1
	last_hit_speed = speed
	other.set("_calm", _ft(calm_frames))
	hit.emit(other, speed, _contact_point_on(other))


static func _seg_dist(a0: Vector2, a1: Vector2, b0: Vector2, b1: Vector2) -> float:
	if Geometry2D.segment_intersects_segment(a0, a1, b0, b1) != null:
		return 0.0
	var pts: PackedVector2Array = Geometry2D.get_closest_points_between_segments(a0, a1, b0, b1)
	return pts[0].distance_to(pts[1])


## Beden hareketi için savuruşun evresi: x = 0 boşta, 1 hazırlık, 2 vuruş, 3 toparlanma; y = evrenin ilerlemesi (0..1).
func get_swing_phase() -> Vector2:
	if is_swinging():
		if _swing_striking:
			return Vector2(2.0, clampf(_swing_time / maxf(_current_strike_time(), 0.001), 0.0, 1.0))
		return Vector2(1.0, clampf(_swing_time / maxf(swing_windup_max / swing_speed, 0.001), 0.0, 1.0))
	var since: int = Engine.get_physics_frames() - _strike_end_frame
	var rec: int = _ft(16)
	if since <= rec:
		return Vector2(3.0, float(since) / float(rec))
	return Vector2(0.0, 0.0)


## Savuruşun dönüş yönü (+1 sağa, -1 sola).
func get_swing_side() -> float:
	return _swing_side


## 60 adım/sn için yazılmış kare sayısını şu anki fizik adımına çevirir (süre aynı kalır).
static func _ft(n: int) -> int:
	return int(round(float(n) * float(Engine.physics_ticks_per_second) / 60.0))


func is_swinging() -> bool:
	return _swing_time >= 0.0


var _strike_end_frame: int = -1000
## Savuruş sürüyor ya da vuruş az önce bitti (kılıç hâlâ savruluyor): karşılama bunu da sayar.
func is_swinging_or_just_struck(frames: int = 12) -> bool:
	return is_swinging() or Engine.get_physics_frames() - _strike_end_frame <= _ft(frames)


## Vuruş evresinde mi (hazırlık ya da güç biriktirme değil) ya da vuruş az önce mi bitti.
func is_striking(frames: int = 8) -> bool:
	# attack_held: eski elle savuruş kipi (oyunda kullanılmıyor, kılıç testi için) de vuruş sayılır.
	if owner_body and owner_body.get("attack_held") == true:
		return true
	return (is_swinging() and _swing_striking) or Engine.get_physics_frames() - _strike_end_frame <= _ft(frames)


## Savuruşu iptal eder (blok kilidi, parry).
func cancel_swing() -> void:
	_swing_time = -1.0
	_swing_buffer = 0.0
	_swing_striking = false
	_charge_time = 0.0
	_charge_ratio = 0.0
	_clear_special()


## Şu anki vuruşun gücü (0 normal, 1 dolu). Yalnızca vuruş anında anlamlıdır.
func get_strike_charge() -> float:
	return _charge_ratio if (is_swinging() and _swing_striking) else 0.0


func _is_guarding(body: Object) -> bool:
	if body == null:
		return false
	if body.has_method("is_guarding"):
		return body.call("is_guarding")
	return body.get("guard_held") == true


func _physics_process(delta: float) -> void:
	_clock += delta
	if owner_body == null:
		return
	if owner_body.has_method("is_down") and owner_body.call("is_down"):
		# Sahibi yere yığıldı: kılıç gevşer, savuruş iptal.
		_swing_time = -1.0
		_swing_buffer = 0.0
		owner_body.set("swing_pressed", false)
		stance = Stance.IDLE
		return
	var aim: Vector2 = owner_body.get("aim_point")
	var attack: bool = owner_body.get("attack_held")
	var guard: bool = _is_guarding(owner_body)
	var to_aim: Vector2 = aim - global_position

	# Space: otomatik savuruş başlat. Savuruş sürüyorsa basış kısa süre hatırlanır.
	if owner_body.get("swing_pressed"):
		owner_body.set("swing_pressed", false)
		if not owner_body.has_method("can_attack") or owner_body.call("can_attack"):
			_swing_buffer = swing_buffer_time
	_swing_buffer = maxf(_swing_buffer - delta, 0.0) if _swing_buffer > 0.0 else 0.0
	if _swing_buffer > 0.0:
		if not is_swinging():
			_swing_buffer = 0.0
			_swing_time = 0.0
			_swing_striking = false
			_charge_time = 0.0
			_charge_ratio = 0.0
			_spam_heat += 1.0
			_clear_special()
			_aim_swing_at_enemy()
	_spam_heat = maxf(_spam_heat - delta * 1.3, 0.0)
	# Sahte hamle: hazırlıkta (vuruş başlamadan) savunmaya basınca savuruş bırakılır, kilitlenme yok.
	if is_swinging() and not _swing_striking and _ov_strike <= 0.0 and _swing_time > 0.05 \
			and owner_body.get("guard_held") == true:
		cancel_swing()
		_spam_heat = maxf(_spam_heat - 1.0, 0.0)
		feinted.emit()
	# Vuruş anında kılıç zaten rakibe değiyorsa (yeni temas olayı gelmez) yine de vuruş sayılır.
	if _swing_striking and is_swinging():
		for b in get_colliding_bodies():
			_on_body_entered(b)
	if is_swinging():
		_swing_time += delta
		if not _swing_striking:
			# Hazırlık: rakip kıpırdarsa yönü güncelle (Kolay ve yapay zekâ). Tuş basılıyken kılıç
			# yukarıda bekler ve güç birikir; bırakılınca (ve kılıç başlangıca varınca) vuruş başlar.
			if swing_retarget:
				_aim_swing_at_enemy()
			var held: bool = owner_body.get("swing_held") == true and _ov_strike <= 0.0
			if held:
				_charge_time += delta
			var start_err: float = absf(wrapf(_swing_start_angle() - rotation, -PI, PI))
			var gm: float = _gear_mult()
			var fd: float = _fatigue_delay()
			var can_strike: bool = (_swing_time >= swing_windup_min * gm / swing_speed + fd and start_err < deg_to_rad(swing_windup_tolerance_deg)) \
					or _swing_time >= swing_windup_max * gm / swing_speed + fd
			if _ov_strike > 0.0:
				can_strike = start_err < deg_to_rad(swing_windup_tolerance_deg) or _swing_time >= SPECIAL_WINDUP
			# Tuş basılı kaldıkça vuruş yok; yalnızca bırakınca vurur.
			if can_strike and not held:
				_swing_striking = true
				_swing_time = 0.0
				# Kısa basış (~0.15 sn) normal savuruştur; ondan sonrası güç biriktirir.
				_charge_ratio = clampf((_charge_time - 0.15) / charge_full_time, 0.0, 1.0)
				if _ov_strike > 0.0:
					_charge_ratio = _ov_charge
				_lunge()
				if _charge_ratio > 0.5:
					_sfx("swing_heavy", 0.0, randf_range(0.95, 1.05))
				else:
					_sfx("swing", -3.0 + 3.0 * _charge_ratio, randf_range(0.93, 1.08))
		elif _swing_time > _current_strike_time():
			_follow_angle = _swing_target_angle()
			_swing_time = -1.0
			_strike_end_frame = Engine.get_physics_frames()
			_clear_special()

	stance = Stance.GUARD if guard else (Stance.ATTACK if (attack or is_swinging()) else Stance.IDLE)
	var target: float = to_aim.angle() if to_aim.length() > 4.0 else rotation
	# Boştayken kılıç hep rakibe dönük durur (arkada kalmaz); rakip yoksa imlece.
	var enemy_now: Node2D = _find_enemy()
	if enemy_now and stance == Stance.IDLE:
		var side_i: float = 1.0 if enemy_now.global_position.x >= global_position.x else -1.0
		var to_e: float = (enemy_now.global_position - global_position).angle()
		# Gard: rakibe dönük, ucu yukarıda (rakip çok yukarıdaysa ona bakar).
		var up: float = (0.0 if side_i > 0.0 else PI) - side_i * deg_to_rad(idle_guard_up_deg)
		target = up if absf(wrapf(to_e - up, -PI, PI)) < deg_to_rad(idle_guard_up_deg + 25.0) else to_e
	if is_swinging() and not guard:
		target = _swing_target_angle()
	elif not guard and Engine.get_physics_frames() - _strike_end_frame <= _ft(follow_frames):
		# Vuruş sonrası kılıç hemen geri dönmez: kısa bir an vuruş yönünde kalır (ağırlık).
		target = _follow_angle
	var k: float = idle_stiffness
	var d: float = idle_damping
	var max_a: float = idle_max_accel
	match stance:
		Stance.ATTACK:
			if is_swinging():
				var mult: float = lerpf(1.0, charged_strength_mult, _charge_ratio) if _swing_striking else 1.0
				k = swing_stiffness * mult * swing_speed * swing_speed
				d = swing_damping
				max_a = swing_max_accel * mult * swing_speed
			else:
				k = attack_stiffness
				d = attack_damping
				max_a = attack_max_accel
		Stance.GUARD:
			var guard_dir: Vector2 = (enemy_now.global_position - global_position) if enemy_now else to_aim
			var side: float = 1.0 if guard_dir.x >= 0.0 else -1.0
			if owner_body.get("hand_body") != null:
				# Beden hareketi: kılıç başın üstünde yatay tutulur (tepeden gelen vuruşa karşı; gard duruşundan ayrı görünür).
				target = (0.0 if side > 0.0 else PI) - side * deg_to_rad(guard_high_deg)
			else:
				target = -PI * 0.5 + side * deg_to_rad(guard_lean_deg)
			k = guard_stiffness
			d = guard_damping
			max_a = guard_max_accel

	# Yaslanmışken hedef, karşı bıçağın içi değil, değdiği açıdır (iki yay birbirini itip titretmez).
	# Hedef bıçaktan uzaklaşıyorsa (ör. savuruş başladı) serbest bırakılır.
	if _blade_hold > 0 and not (is_swinging() and _swing_striking):
		var away: float = wrapf(target - _hold_angle, -PI, PI)
		if signf(away) == _blade_dir or _blade_dir == 0.0:
			target = _hold_angle
	var err: float = wrapf(target - rotation, -PI, PI)
	# Sönüm, karakterin dönüşüne göre ölçülür: karakter takla atarken kılıç onunla birlikte döner.
	var rel_w: float = angular_velocity - owner_body.angular_velocity
	# Bıçak bıçağa dayanmışken (ya da az önce çarpıştıysa) yay yumuşar, sönüm artar: gidip gelmez.
	if _calm > 0 and not (is_swinging() and _swing_striking):
		_calm -= 1
		k *= 0.45
		d *= 2.2
	# Ölü bölge: hedefe çok yakın ve neredeyse durmuşsa yalnızca sönüm (dururken mikro titreme olmasın).
	var spring: float = 0.0 if (absf(err) < rest_deadzone and absf(rel_w) < 0.6 and not is_swinging()) else k * err
	var accel: float = clampf(spring - d * rel_w, -max_a, max_a)
	var inertia_c: float = mass * length * length / 12.0
	var torque: float = accel * inertia_c
	# Başka bir bıçağa dayanmışsa o yöne itmeyi bırak (içinden geçmesin, değdiği yerde dursun).
	if _blade_hold > 0:
		_blade_hold -= 1
		if signf(torque) == _blade_dir:
			torque = 0.0
	apply_torque(torque)
	# Boştayken kılıcın kendi ağırlığı ucu yere doğru eğmesin (ucu zemine giriyordu): yerçekiminin
	# kabza etrafındaki torku karşılanır. Yalnızca boşta; savuruş ve savunma aynı kalır.
	# (Kabza ele hız ile çekiliyorsa yerçekimi ağırlık merkezinde döndürmez: karşılık gerekmez.)
	var hand_driven: bool = owner_body != null and owner_body.get("hand_body") != null
	if stance == Stance.IDLE and idle_hold_up and not hand_driven:
		var g: float = float(ProjectSettings.get_setting("physics/2d/default_gravity", 980.0)) * gravity_scale
		apply_torque(-mass * g * length * 0.5 * cos(rotation))
	# Otomatik savuruşta gövdeye tepki uygulanmaz: savuruş karakteri döndürüp yayı bozmasın.
	if not is_swinging():
		owner_body.apply_torque(-torque * reaction_factor)


## En yakın diğer savaşçı (yoksa null).
func _find_enemy() -> Node2D:
	var best: Node2D = null
	var best_d: float = swing_target_range
	for n in get_tree().get_nodes_in_group("fighters"):
		var f := n as Node2D
		if f == null or f == owner_body:
			continue
		var dist: float = f.global_position.distance_to(owner_body.global_position)
		if dist < best_d:
			best_d = dist
			best = f
	return best


## Savuruşun merkez açısını (rakibe doğru) ve dönüş yönünü belirler.
func _aim_swing_at_enemy() -> void:
	var enemy: Node2D = _find_enemy()
	if enemy:
		var to_enemy: Vector2 = enemy.global_position - global_position
		_swing_side = 1.0 if to_enemy.x >= 0.0 else -1.0
		if aim_assist >= 0.999:
			_swing_center = to_enemy.angle()
		else:
			# Yarı kilit: savuruş, savaşçının baktığı yatay yön ile rakip yönü arasında bir yere iner.
			# Rakip tam karşıdaysa yine isabet eder; üstte, altta ya da arkadaysa oyuncu konum almalı.
			var facing: Variant = owner_body.get("facing")
			var face: float = float(facing) if facing != null else _swing_side
			if aim_assist >= 0.5:
				face = _swing_side  # Normal: rakibe doğru döner ama yüksekliğe tam kilitlenmez
			_swing_side = face
			var base: float = 0.0 if face > 0.0 else PI
			_swing_center = lerp_angle(base, to_enemy.angle(), aim_assist)
	else:
		var facing: Variant = owner_body.get("facing")
		_swing_side = float(facing) if facing != null else 1.0
		_swing_center = 0.0 if _swing_side > 0.0 else PI


## Otomatik savuruşun o anki hedef açısı (dünya): rakip yönünün gerisinden (tepeden)
## başlar, rakip yönünden geçer, biraz ötesinde biter. Sağdaki rakip için saat yönünde,
## soldaki için ters yönde döner; böylece kılıç hep tepeden gelir.
func _swing_target_angle() -> float:
	var start: float = _swing_start_angle()
	var after: float = _ov_after if _ov_after >= 0.0 else swing_arc_after_deg
	var end: float = _swing_center + _swing_side * deg_to_rad(after)
	# Vuruş yere gömülmesin: bitiş, yatayın en çok swing_floor_limit_deg altına iner.
	var below: float = wrapf(end if _swing_side > 0.0 else PI - end, -PI, PI)
	var lim: float = deg_to_rad(swing_floor_limit_deg)
	if below > lim:
		end -= _swing_side * (below - lim)
	if not _swing_striking:
		return start
	var t: float = clampf(_swing_time / _current_strike_time(), 0.0, 1.0)
	# Ağır kılıç: başta yavaş, ortada hızlı, sonda hafif yavaşlayarak iner.
	t = t * t * (2.2 - 1.2 * t)
	return lerpf(start, end, t)


## Biriken güce göre vuruş süresi (Uygur kabzası zincirde kısaltır).
func _current_strike_time() -> float:
	if _ov_strike > 0.0:
		return _ov_strike
	return lerpf(swing_strike_time, charged_strike_time, _charge_ratio) * _gear_mult() / swing_speed


## Hızlı art arda savuruşta hazırlık uzar (üçüncü hızlı savuruştan sonra belirgin; Zor'da en çok ~0.4 sn).
func _fatigue_delay() -> float:
	if spam_fatigue <= 0.0:
		return 0.0
	return spam_fatigue * clampf(_spam_heat - spam_fatigue_start, 0.0, 3.0) * 0.08 / swing_speed


func _gear_mult() -> float:
	if owner_body and owner_body.has_meta("gear"):
		return float(owner_body.get_meta("gear").call("swing_time_mult"))
	return 1.0


## Hazırlıkta biriken güç (0..1), çizim ve arayüz için.
func get_charge() -> float:
	if is_swinging() and not _swing_striking:
		return clampf((_charge_time - 0.15) / charge_full_time, 0.0, 1.0)
	return 0.0


func _swing_start_angle() -> float:
	var before: float = _ov_before if _ov_before >= 0.0 else swing_arc_before_deg
	return _swing_center - _swing_side * deg_to_rad(before)


## Boy hareketi için hazırlıksız özel savuruş: hemen vuruş aşamasında başlar, rakibe tam kilitlidir.
## before/after: yayın rakip yönünden önceki/sonraki açısı (derece). Küçük yay = dürtüş.
func special_swing(before_deg: float, after_deg: float, strike_time: float, charge: float = 0.0) -> void:
	_swing_buffer = 0.0
	_ov_before = before_deg
	_ov_after = after_deg
	_ov_strike = strike_time
	var enemy: Node2D = _find_enemy()
	if enemy:
		var to_enemy: Vector2 = enemy.global_position - global_position
		_swing_side = 1.0 if to_enemy.x >= 0.0 else -1.0
		_swing_center = to_enemy.angle()
	else:
		var facing: Variant = owner_body.get("facing")
		_swing_side = float(facing) if facing != null else 1.0
		_swing_center = 0.0 if _swing_side > 0.0 else PI
	_charge_time = 0.0
	_charge_ratio = 0.0
	_ov_charge = charge
	_swing_striking = false
	_swing_time = 0.0


func is_special_swing() -> bool:
	return is_swinging() and _ov_strike > 0.0


func _clear_special() -> void:
	_ov_before = -1.0
	_ov_after = -1.0
	_ov_strike = -1.0


## Vuruş başında rakip yakınsa ona doğru küçük bir adım: vuruş daha sık isabet etsin.
func _lunge() -> void:
	if swing_lunge_range <= 0.0:
		return
	var enemy: Node2D = _find_enemy()
	if enemy == null:
		return
	var dx: float = enemy.global_position.x - owner_body.global_position.x
	if absf(dx) > swing_lunge_range or absf(dx) < swing_lunge_min:
		return  # Uzaksa atılma yok; çok yakınsa da yok (iç içe girince kılıç rakibin içinde kalıp vuramıyordu).
	var vx: float = owner_body.linear_velocity.x
	var want: float = signf(dx) * swing_lunge_speed
	# Zaten o yöne o hızla gidiyorsa ekleme yapma.
	var add: float = want - vx if signf(want) * (want - vx) > 0.0 else 0.0
	owner_body.apply_central_impulse(Vector2(add * owner_body.mass, 0.0))


func _on_body_entered(body: Node) -> void:
	if body == owner_body or not (body is Node2D):
		return
	# Kol ya da bacak parçası: vuruş parçanın sahibine sayılır.
	var limb: RigidBody2D = null
	if body.has_meta("fighter"):
		limb = body as RigidBody2D
		body = body.get_meta("fighter")
		if body == owner_body or body == null:
			return
	if owner_body and owner_body.has_method("is_down") and owner_body.call("is_down"):
		return  # Yığılmış savaşçının kılıcı vurmaz.
	var now: float = _clock
	var id: int = body.get_instance_id()
	if now - float(_last_hit_time.get(id, -10.0)) < hit_cooldown:
		return  # Aynı temasın tekrar sayılmasını önle (GDD §4.3).
	var rel_vel: Vector2 = get_tip_speed_vector()
	if body is RigidBody2D:
		rel_vel -= (body as RigidBody2D).linear_velocity
	var speed: float = rel_vel.length()
	if speed < min_hit_speed:
		return  # Hafif dokunma: vuruş değil.
	_last_hit_time[id] = now
	var point: Vector2 = _contact_point_on(limb if limb else body as Node2D)
	# Savrulmayan kılıç (boşta ya da savunmada tutulan, hazırlıkta bekleyen) vuruş sayılmaz:
	# üstüne koşan rakibi yalnızca hafifçe iter, dengesini bozmaz, puan/sersemletme yok.
	if body.has_method("is_down") and not is_striking() and not is_special_swing() and _is_guarding(owner_body):
		if body is RigidBody2D:
			var away: Vector2 = Vector2(signf((body as Node2D).global_position.x - global_position.x), -0.1).normalized()
			(body as RigidBody2D).call_deferred("apply_central_impulse", away * minf(speed, 260.0) * 0.35 * (body as RigidBody2D).mass)
		return
	if body is RigidBody2D and body.get("power_shield") != "dome":
		var target := body as RigidBody2D
		var dir: Vector2 = (rel_vel.normalized() + Vector2.UP * knockback_lift).normalized()
		var impulse: Vector2 = dir * speed * mass * knockback_multiplier
		# Kavim farkları: saldıranın itme gücü, hedefin savrulma direnci / savunma sağlamlığı.
		# Boy/teçhizat farkları birlikte en fazla ±%40 etkiler (üst üste binip uçurmasın).
		var stat_k: float = _num(owner_body, "knockback_dealt") \
			* _num(target, "guard_push_taken" if _is_guarding(target) else "knockback_taken")
		impulse *= clampf(stat_k, 0.7, 1.4)
		if _is_guarding(target):
			impulse *= guard_knockback_factor
		# Hız sınırı: gövdenin kazanacağı hız max_knockback_speed'i geçmez.
		var cap: float = max_knockback_speed_charged if _charge_ratio > 0.5 else max_knockback_speed
		impulse = impulse.limit_length(cap * target.mass)
		if limb:
			# Kol/bacağa gelen darbe: parça biraz savrulur (eklemler kopmasın), gerisi gövdeye.
			var limb_part: Vector2 = impulse.limit_length(limb.mass * 600.0)
			limb.call_deferred("apply_impulse", limb_part, point - limb.global_position)
			impulse *= 0.8
		# Darbenin çoğu gövdeyi iter, küçük bir kısmı vurulan noktadan döndürür.
		target.call_deferred("apply_central_impulse", impulse * (1.0 - knockback_spin))
		target.call_deferred("apply_impulse", impulse * knockback_spin, point - target.global_position)
	hit_count += 1
	last_hit_speed = speed
	hit.emit(body as Node2D, speed, point)


func _num(obj: Object, prop: String, fallback: float = 1.0) -> float:
	if obj == null:
		return fallback
	var v: Variant = obj.get(prop)
	return float(v) if v != null else fallback


## Bıçağın hedefe en yakın noktası (vuruş noktası yaklaşık olarak).
func _contact_point_on(target: Node2D) -> Vector2:
	var a: Vector2 = global_transform * Vector2(21.0, 0.0)
	var b: Vector2 = get_tip_position()
	return Geometry2D.get_closest_point_to_segment(target.global_position, a, b)


func _sfx(sound: String, volume_db: float = 0.0, pitch: float = 1.0) -> AudioStreamPlayer:
	var sfx: Node = get_node_or_null("/root/Sfx")
	if sfx:
		return sfx.call("play", sound, volume_db, pitch)
	return null


## Hazırlıkta mı (savuruş başladı ama vuruş henüz gelmedi)? Rakibin uyarı göstergesi için.
func is_winding_up() -> bool:
	return is_swinging() and not _swing_striking


func get_tip_speed_vector() -> Vector2:
	var r: Vector2 = get_tip_position() - global_position
	return linear_velocity + Vector2(-r.y, r.x) * angular_velocity


func _update_trail() -> void:
	if not trail_enabled:
		_trail.clear()
		return
	var fast: bool = get_tip_speed() >= trail_min_speed and (is_swinging() or stance == Stance.ATTACK)
	if fast:
		_trail.append([to_global(Vector2(length * 0.45, 0.0)), get_tip_position()])
		while _trail.size() > trail_points:
			_trail.pop_front()
	elif not _trail.is_empty():
		_trail.pop_front()  # hız düşünce iz yavaşça kısalır


func _draw_trail() -> void:
	var n: int = _trail.size()
	if n < 2:
		return
	var col: Color = Color(1.0, 0.95, 0.85)
	# Boyun rengi ize karışır; boy hareketinde hareketin rengi.
	var acc: Variant = owner_body.get("accent_color") if owner_body else null
	if acc is Color:
		col = col.lerp((acc as Color).lightened(0.35), 0.45)
	if _ov_strike > 0.0 and owner_body and owner_body.has_meta("tribe_move"):
		var tm: Object = owner_body.get_meta("tribe_move")
		col = Color(TribeMoveColors.get(str(tm.get("kind")), col))
	elif _charge_ratio > 0.5:
		col = Color(1.0, 0.65, 0.25)
	for i in range(n - 1):
		var a0: Vector2 = to_local(_trail[i][0])
		var t0: Vector2 = to_local(_trail[i][1])
		var a1: Vector2 = to_local(_trail[i + 1][0])
		var t1: Vector2 = to_local(_trail[i + 1][1])
		var k: float = float(i + 1) / float(n)
		# İki üçgen olarak çiz: hızlı dönüşte dörtgen kendini kesebilir, üçgenleme gerekmez.
		var c := Color(col.r, col.g, col.b, 0.38 * k * k)
		var cs := PackedColorArray([c, c, c])
		draw_primitive(PackedVector2Array([a0, t0, t1]), cs, PackedVector2Array())
		draw_primitive(PackedVector2Array([a0, t1, a1]), cs, PackedVector2Array())
		draw_line(t0, t1, Color(1, 1, 1, 0.6 * k), 2.0)


func _draw() -> void:
	_draw_trail()
	if weapon_style == 1:
		_draw_axe()
		return
	var w: float = blade_width
	var painted: bool = SwordPaint.tex(hilt_style) != null
	# Kabza ve balçak (pusata göre). Boyalı kılıç resmi varsa kabzayı da o çizer.
	match -1 if painted else hilt_style:
		-1:
			pass
		1:  # Hafif kabza: ince, sarı-yeşil iplik sargılı, küçük balçak.
			draw_rect(Rect2(Vector2(0.0, -w * 0.3), Vector2(16.0, w * 0.6)), Color(0.35, 0.55, 0.45))
			for i in 4:
				draw_line(Vector2(2.0 + i * 4.0, -w * 0.3), Vector2(4.0 + i * 4.0, w * 0.3), Color(0.95, 0.8, 0.3), 1.5)
			draw_rect(Rect2(Vector2(16.0, -w * 1.1), Vector2(4.0, w * 2.2)), Color(0.95, 0.8, 0.3))
		2:  # Ağır kabza: kalın, iri topuz, geniş balçak.
			draw_circle(Vector2(-3.0, 0.0), w * 0.9, Color(0.55, 0.55, 0.6))
			draw_rect(Rect2(Vector2(0.0, -w * 0.55), Vector2(16.0, w * 1.1)), Color(0.3, 0.2, 0.12))
			draw_rect(Rect2(Vector2(15.0, -w * 2.0), Vector2(7.0, w * 4.0)), Color(0.6, 0.6, 0.66))
		_:
			draw_rect(Rect2(Vector2(0.0, -w * 0.4), Vector2(16.0, w * 0.8)), Color(0.36, 0.22, 0.12))
			for i in 4:
				draw_line(Vector2(2.0 + i * 4.0, -w * 0.4), Vector2(4.0 + i * 4.0, w * 0.4), Color(0.2, 0.12, 0.06), 1.2)
			draw_circle(Vector2(-1.5, 0.0), w * 0.55, Color(0.82, 0.64, 0.28))
			draw_rect(Rect2(Vector2(16.0, -w * 1.3), Vector2(5.0, w * 2.6)), Color(0.52, 0.38, 0.14))
			draw_rect(Rect2(Vector2(16.5, -w * 1.3), Vector2(2.0, w * 2.6)), Color(0.9, 0.74, 0.36))
	# Bıçak
	var blade_color: Color = Color(0.85, 0.88, 0.92)
	if stance == Stance.ATTACK:
		blade_color = Color(1.0, 0.95, 0.8)
		var c: float = get_charge()
		if c > 0.0:
			# Güç birikiyor: bıçak turuncuya döner.
			blade_color = blade_color.lerp(Color(1.0, 0.55, 0.15), c)
	elif stance == Stance.GUARD:
		blade_color = Color(0.7, 0.8, 1.0)
	# Güç birikirken bıçağın çevresinde parlama (tam güçte nabız gibi atar).
	var charge: float = get_charge()
	if charge > 0.0:
		var pulse: float = 0.5 + 0.5 * sin(Time.get_ticks_msec() / 1000.0 * (6.0 + 10.0 * charge))
		var glow_a: float = 0.15 + 0.35 * charge * (0.6 + 0.4 * pulse)
		var g: Color = Color(charge_color.r, charge_color.g, charge_color.b, glow_a)
		for i in 3:
			var grow: float = (3.0 + 4.0 * charge) * float(i + 1)
			draw_rect(Rect2(Vector2(18.0, -w * 0.5 - grow), Vector2(length - 14.0, w + grow * 2.0)),
				Color(g.r, g.g, g.b, g.a / float(i + 1)))
	if _full_flash > 0.0:
		var k: float = _full_flash / 0.25
		draw_arc(Vector2(length, 0.0), 10.0 + 30.0 * (1.0 - k), 0.0, TAU, 24,
			Color(1.0, 0.9, 0.6, k), 3.0)
	if painted:
		var tint := Color(minf(blade_color.r / 0.86, 1.0), minf(blade_color.g / 0.88, 1.0), minf(blade_color.b / 0.92, 1.0))
		SwordPaint.draw(self, hilt_style, Vector2(18.5, 0.0), Vector2.RIGHT, length - 18.5, 1.45, tint)
	else:
		_draw_steel_blade(w, blade_color)
	_draw_tamga_marks(w)


## Çelik ağız (2.1): iki yüzü farklı ışık alır, ortada oluk, keskin kenarda parıltı, yumuşak koyu kontur.
## Duruş rengi (saldırı/savunma/güç) çeliğe karışır.
func _draw_steel_blade(w: float, tint: Color) -> void:
	var b0 := Vector2(21.0, 0.0)
	var sh := Vector2(length - 10.0, 0.0)
	var tip := Vector2(length, 0.0)
	var hw: float = w * 0.5
	var k := Color(tint.r / 0.88, tint.g / 0.88, tint.b / 0.88)  # varsayılan bıçak rengi = saf çelik
	var lit_a := Color(0.95, 0.97, 1.0) * k
	var lit_b := Color(0.66, 0.7, 0.76) * k
	var dark_a := Color(0.52, 0.55, 0.6) * k
	var dark_b := Color(0.3, 0.32, 0.36) * k
	lit_a.a = 1.0
	lit_b.a = 1.0
	dark_a.a = 1.0
	dark_b.a = 1.0
	draw_polygon(PackedVector2Array([b0 + Vector2(0, -hw), sh + Vector2(0, -hw), tip, b0]),
		PackedColorArray([lit_b, lit_a, lit_a, lit_b]))
	draw_polygon(PackedVector2Array([b0, tip, sh + Vector2(0, hw), b0 + Vector2(0, hw)]),
		PackedColorArray([dark_b, dark_a, dark_a, dark_b]))
	draw_line(b0 + Vector2(3, 0), sh - Vector2(6, 0), Color(0.18, 0.2, 0.24, 0.8), 1.0, true)
	draw_line(b0 + Vector2(3, -hw + 0.6), sh + Vector2(0, -hw + 0.6), Color(1, 1, 1, 0.55), 0.8, true)
	draw_polyline(PackedVector2Array([b0 + Vector2(0, -hw), sh + Vector2(0, -hw), tip, sh + Vector2(0, hw),
		b0 + Vector2(0, hw), b0 + Vector2(0, -hw)]), Color(0.06, 0.06, 0.08, 0.85), 1.2, true)


## Kazanılan her tamga için bıçağın ortasında küçük, hafifçe nabız gibi parlayan altın baklava.
func _draw_tamga_marks(w: float) -> void:
	var n: int = tamga_marks.size()
	if n <= 0:
		return
	var x0: float = 30.0
	var x1: float = length - 22.0
	var step: float = (x1 - x0) / float(maxi(n - 1, 1)) if n > 1 else 0.0
	var pulse: float = 0.6 + 0.4 * sin(Time.get_ticks_msec() / 1000.0 * 2.4)
	var r: float = clampf(w * 0.32, 1.8, 3.2)
	for i in n:
		var c := Vector2(x0 + step * i if n > 1 else (x0 + x1) * 0.5, 0.0)
		draw_circle(c, r * 2.2, Color(1.0, 0.8, 0.35, 0.18 * pulse))
		draw_colored_polygon(PackedVector2Array([c + Vector2(0, -r), c + Vector2(r, 0), c + Vector2(0, r), c + Vector2(-r, 0)]),
			Color(1.0, 0.84, 0.4).lerp(Color(1.0, 0.95, 0.75), 0.4 * pulse))


## Kara Tolun'un çift taraflı baltası: uzun sap, ucunda iki yanlı hilal ağız.
func _draw_axe() -> void:
	var ink := Color(0.04, 0.03, 0.03)
	var haft_end: float = length - 6.0
	draw_rect(Rect2(Vector2(-6.0, -4.5), Vector2(haft_end + 6.0, 9.0)), ink)
	draw_rect(Rect2(Vector2(-5.0, -3.2), Vector2(haft_end + 4.0, 6.4)), Color(0.24, 0.15, 0.09))
	for i in 5:
		draw_line(Vector2(2.0 + i * 5.0, -3.2), Vector2(5.0 + i * 5.0, 3.2), Color(0.55, 0.12, 0.08), 1.6)
	var edge: Color = Color(0.62, 0.62, 0.66)
	var charge: float = get_charge()
	if stance == Stance.ATTACK:
		edge = Color(0.8, 0.78, 0.74).lerp(Color(1.0, 0.5, 0.15), charge)
	elif stance == Stance.GUARD:
		edge = Color(0.6, 0.68, 0.85)
	if charge > 0.0:
		draw_circle(Vector2(length - 22.0, 0.0), 26.0 + 10.0 * charge, Color(charge_color.r, charge_color.g, charge_color.b, 0.15 + 0.3 * charge))
	var c := Vector2(length - 22.0, 0.0)
	for side in [-1.0, 1.0]:
		var pts := PackedVector2Array([
			c + Vector2(-9.0, side * 4.0), c + Vector2(-16.0, side * 16.0), c + Vector2(-13.0, side * 27.0),
			c + Vector2(0.0, side * 31.0), c + Vector2(13.0, side * 27.0), c + Vector2(16.0, side * 16.0),
			c + Vector2(9.0, side * 4.0)])
		var o := pts.duplicate()
		o.append(pts[0])
		draw_colored_polygon(pts, edge)
		draw_polyline(o, ink, 2.0)
		draw_line(c + Vector2(-12.0, side * 26.0), c + Vector2(12.0, side * 26.0), edge.lightened(0.35), 1.5)
	draw_circle(c, 6.0, ink)
	draw_circle(c, 4.5, Color(0.55, 0.12, 0.08))
	draw_colored_polygon(PackedVector2Array([Vector2(haft_end, -3.5), Vector2(length + 6.0, 0.0), Vector2(haft_end, 3.5)]), edge)


func _process(delta: float) -> void:
	var c: float = get_charge()
	if _charge_particles:
		_charge_particles.emitting = c > 0.0
		# Güç arttıkça kıvılcımlar hızlanır ve büyür.
		_charge_particles.speed_scale = 0.6 + 1.4 * c
		_charge_particles.scale_amount_max = 2.0 + 3.0 * c
	# Güç dolma sesi: başlayınca çal, bırakınca kes.
	if c > 0.0 and _charge_player == null:
		_charge_player = _sfx("charge", -6.0)
	elif c <= 0.0 and _charge_player != null:
		_charge_player.stop()
		_charge_player = null
	# Tam güce ulaşıldığı an kısa bir parlama ve "çın" sesi.
	if c >= 1.0 and not _was_full:
		_full_flash = 0.25
		_sfx("charge_full", -3.0)
	_was_full = c >= 1.0
	_full_flash = maxf(_full_flash - delta, 0.0)
	_update_trail()
	queue_redraw()
