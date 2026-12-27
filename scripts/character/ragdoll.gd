extends Node2D
## Ragdoll (aktif): karakterin fiziksel kol ve bacakları.
## Gövde (RigidBody2D, 40x80) ve tüm kontroller aynı kalır. Bu düğüm gövdeye PinJoint2D
## eklemleriyle bağlı 8 parça oluşturur: iki kol (üst kol + ön kol) ve iki bacak (uyluk + baldır).
## Her parçanın "kası" onu karakterin istediği duruşa (yürüyüş adımı, havada toplanma,
## kılıcı tutan kol) doğru çeker. Vurulunca kaslar kısa süre gevşer: kol ve bacak savrulur.
## Yere yığılınca tamamen gevşer. Parçalar zemine değmez; yalnızca kılıçlar onlara çarpar.

const LimbSegment := preload("res://scripts/character/limb_segment.gd")
const FighterArt := preload("res://scripts/ui/fighter_art.gd")
const FighterSprites := preload("res://scripts/character/fighter_sprites.gd")

## Vurulunca kas gücünün düştüğü değer ve tekrar toparlanma süresi (sn).
@export var limp_muscle: float = 0.12
@export var limp_recover_time: float = 0.3
## Yere yığılınca kas gücü.
@export var down_muscle: float = 0.03
## Parçaların yerçekimi çarpanı. 0: kol/bacak gövdeyi aşağı çekmez (zıplama hissi değişmesin).
@export var limb_gravity: float = 0.0
## Her parçanın kütlesi (kg). Gövde 70 kg; çok hafif tutulur ki zıplamayı ve taklayı bozmasın.
@export var limb_mass: float = 0.15

var fighter: RigidBody2D
var segments: Array = []   # tüm parçalar (çarpışma istisnaları için)
var _limbs: Dictionary = {}  # ad -> {upper, lower, root, l1, l2, side, kind}
var _limp: float = 0.0       # 0 = tam kas, 1 = en gevşek
var _head: Dictionary = {}


func _ready() -> void:
	fighter = get_parent() as RigidBody2D
	_build.call_deferred()


func _build() -> void:
	var cloth: Color = Color(fighter.get("body_color")).darkened(0.25)
	var skin: Color = FighterArt.DEFAULT_SKIN
	var boot := Color(0.17, 0.13, 0.11)
	# Zırh kol ve bacaklarda da görünsün: hafif deri = kahverengi üst kol/uyluk, ağır pullu = metal.
	var arm_up: Color = cloth
	var arm_low: Color = cloth
	var leg_up: Color = cloth
	match int(fighter.get("armor_style")):
		1:
			arm_up = Color(0.55, 0.38, 0.22)
			leg_up = Color(0.5, 0.35, 0.2)
		2:
			arm_up = Color(0.66, 0.65, 0.63)
			arm_low = Color(0.56, 0.55, 0.54)
			leg_up = Color(0.6, 0.59, 0.57)
	_make_limb("arm_l", Vector2(-FighterArt.SHOULDER_X, FighterArt.SHOULDER_Y), -1.0, "arm", FighterArt.ARM_LEN, 6.0, 5.0, 0.8, 0.6, arm_up, skin, 3.5, arm_low)
	_make_limb("arm_r", Vector2(FighterArt.SHOULDER_X, FighterArt.SHOULDER_Y), 1.0, "arm", FighterArt.ARM_LEN, 6.0, 5.0, 0.8, 0.6, arm_up, skin, 3.5, arm_low)
	_make_limb("leg_l", Vector2(-4, FighterArt.HIP_Y), -1.0, "leg", FighterArt.LEG_LEN, 7.0, 6.0, 1.2, 1.0, leg_up, boot, 4.5, cloth)
	_make_limb("leg_r", Vector2(4, FighterArt.HIP_Y), 1.0, "leg", FighterArt.LEG_LEN, 7.0, 6.0, 1.2, 1.0, leg_up, boot, 4.5, cloth)
	apply_sprites(String(fighter.call("get_sprite_id")))
	var sword: Variant = fighter.get("sword")
	for s in segments:
		var seg: RigidBody2D = s
		fighter.add_collision_exception_with(seg)
		seg.add_collision_exception_with(fighter)
		if sword is PhysicsBody2D:
			(sword as PhysicsBody2D).add_collision_exception_with(seg)
			seg.add_collision_exception_with(sword)
		for o in segments:
			if o != s:
				seg.add_collision_exception_with(o)


func _make_limb(limb_name: String, root: Vector2, side: float, kind: String, seg_len: float,
		w1: float, w2: float, m1: float, m2: float, cloth: Color, end_col: Color, end_r: float,
		lower_col: Color = Color(0, 0, 0, 0)) -> void:
	root = _sc(FighterArt.vis(root))
	var k: float = _scale()
	seg_len *= k
	w1 *= k
	w2 *= k
	end_r *= k
	var xf: Transform2D = fighter.global_transform
	var down_angle: float = xf.get_rotation() + PI * 0.5
	var upper := _segment(limb_name + "_upper", seg_len, w1, m1, cloth, Color(0, 0, 0, 0), 0.0)
	upper.global_transform = Transform2D(down_angle, xf * root)
	var lower := _segment(limb_name + "_lower", seg_len, w2, m2, lower_col if lower_col.a > 0.0 else cloth, end_col, end_r)
	lower.global_transform = Transform2D(down_angle, upper.get_end_position())
	_pin(fighter, upper, xf * root)
	_pin(upper, lower, upper.get_end_position())
	_limbs[limb_name] = {"upper": upper, "lower": lower, "root": root, "side": side, "kind": kind,
		"len": seg_len}


## Baş: çizilmez (baş gövdeyle çizilir), yalnızca kılıcın başa isabet edebilmesi için.
## Çizim kutunun üstüne taştığı için başı ayrı, ağırlıksız bir parça olarak boyuna bağlarız.
func _make_head() -> void:
	var xf: Transform2D = fighter.global_transform
	var neck: Vector2 = _sc(FighterArt.vis(Vector2(0, -17 - FighterArt.BODY_LIFT)))
	var head_len: float = (FighterArt.HEAD_R * 2.0 - 4.0) * FighterArt.VIS_SCALE * 0.5 * _scale()
	var head := _segment("head", head_len, FighterArt.HEAD_R * 2.0 * FighterArt.VIS_SCALE * _scale(), limb_mass,
		Color(0, 0, 0, 0), Color(0, 0, 0, 0), 0.0)
	head.set("draw_enabled", false)
	head.global_transform = Transform2D(xf.get_rotation() - PI * 0.5, xf * neck)
	_pin(fighter, head, xf * neck)
	_head = {"seg": head, "neck": neck, "len": head_len}


func _segment(seg_name: String, seg_len: float, w: float, m: float, col: Color, end_col: Color, end_r: float) -> RigidBody2D:
	var seg := LimbSegment.new()
	seg.name = seg_name
	seg.fighter = fighter
	seg.length = seg_len
	seg.width = w
	seg.mass = m
	seg.color = col
	seg.end_color = end_col
	seg.end_radius = end_r
	seg.top_level = true
	# Hafif ve az yerçekimli: gövdenin zıplamasını, trambolin hissini bozmasın.
	seg.gravity_scale = limb_gravity
	add_child(seg)
	segments.append(seg)
	return seg


func _pin(a: PhysicsBody2D, b: PhysicsBody2D, at: Vector2) -> void:
	var j := PinJoint2D.new()
	j.disable_collision = true
	add_child(j)
	j.global_position = at
	j.node_a = j.get_path_to(a)
	j.node_b = j.get_path_to(b)


## Savaşçının görünüş ölçeği (body_scale; Kara Tolun daha iri).
func _scale() -> float:
	var v: Variant = fighter.get("body_scale")
	return float(v) if v != null else 1.0


## Noktayı ayak hizası sabit kalacak biçimde ölçekler.
func _sc(p: Vector2) -> Vector2:
	var k: float = _scale()
	return Vector2(p.x * k, FighterArt.FOOT_Y + (p.y - FighterArt.FOOT_Y) * k)


## Boyalı parça resimlerini kol ve bacaklara verir (id boşsa ya da resim yoksa kodla çizilir).
func apply_sprites(id: String) -> void:
	var sp: Dictionary = FighterSprites.get_set(id)
	for k in _limbs:
		var L: Dictionary = _limbs[k]
		var arm: bool = L["kind"] == "arm"
		var upper: Node = L["upper"]
		var lower: Node = L["lower"]
		upper.set("sprite", sp.get("upper_arm" if arm else "thigh"))
		lower.set("sprite", sp.get("forearm" if arm else "shin"))
		lower.set("sprite_lower", true)
		upper.set("gear_part", "upper_arm" if arm else "thigh")
		lower.set("gear_part", "forearm" if arm else "shin")


## Vuruş alındı: kaslar gevşer, kol ve bacaklar savrulur.
func go_limp() -> void:
	_limp = 1.0


## Karakter ışınlanırken parçalar da aynı adımda yerine ışınlanır.
func snap(xf: Transform2D, linear: Vector2 = Vector2.ZERO) -> void:
	var down_angle: float = xf.get_rotation() + PI * 0.5
	for k in _limbs:
		var L: Dictionary = _limbs[k]
		var root_w: Vector2 = xf * Vector2(L["root"])
		var upper: RigidBody2D = L["upper"]
		var lower: RigidBody2D = L["lower"]
		upper.call("request_snap", Transform2D(down_angle, root_w), linear)
		var knee_w: Vector2 = root_w + Vector2.from_angle(down_angle) * float(L["len"])
		lower.call("request_snap", Transform2D(down_angle, knee_w), linear)
	if not _head.is_empty():
		_head["seg"].call("request_snap", Transform2D(xf.get_rotation() - PI * 0.5, xf * Vector2(_head["neck"])), linear)


func _physics_process(delta: float) -> void:
	if fighter == null or _limbs.is_empty():
		return
	_limp = maxf(_limp - delta / maxf(limp_recover_time, 0.01), 0.0)
	var muscle: float = lerpf(1.0, limp_muscle, _limp)
	if fighter.call("is_down"):
		muscle = down_muscle

	var face: float = fighter.get("_look_face")
	var rot: float = fighter.global_rotation
	var targets := {
		"leg_front": fighter.get("_foot_front"), "leg_back": fighter.get("_foot_back"),
		"arm_front": fighter.get("_hand_main"), "arm_back": fighter.get("_hand_free"),
	}
	for k in _limbs:
		var L: Dictionary = _limbs[k]
		var front: bool = signf(float(L["side"])) == signf(face)
		var key: String = String(L["kind"]) + ("_front" if front else "_back")
		var target: Vector2 = targets[key]
		if key != "arm_front":
			target = FighterArt.vis(target)
		target = _sc(target)
		var root: Vector2 = L["root"]
		var bend: Vector2
		if L["kind"] == "leg":
			bend = Vector2(face, 0.0)
		else:
			bend = Vector2(face * (0.2 if front else -0.3), 1.0)
		var seg_len: float = L["len"]
		var j: Array[Vector2] = FighterArt.ik(root, target, seg_len, seg_len, bend)
		var upper: RigidBody2D = L["upper"]
		var lower: RigidBody2D = L["lower"]
		upper.set("target_angle", rot + (j[0] - root).angle())
		lower.set("target_angle", rot + (j[1] - j[0]).angle())
		upper.set("muscle", muscle)
		lower.set("muscle", muscle)
		# Öndeki kol/bacak gövdenin önünde, arkadaki arkasında ve daha koyu çizilir.
		# Parçalar top_level: z sırası savaşçıdan miras kalmaz, savaşçının z'sine göre mutlak verilir.
		var z: int = fighter.z_index + (1 if front else -1)
		# Bacaklar gövdenin arkasında (öndeki az arkada): bel, kemer ve etek uyluğun üstünde görünsün.
		if String(L["kind"]) == "leg":
			z = fighter.z_index - (1 if front else 2)
		upper.z_as_relative = false
		lower.z_as_relative = false
		upper.z_index = z
		lower.z_index = z
		# Kılıç kolu yalnızca çizimde kabzaya kadar uzanır: omuzdan kabzaya, gerekirse biraz uzatılmış
		# bir IK zinciri çizilir (fizik parçaları ve isabet alanları olduğu gibi kalır). Bacağın da önünde.
		if key == "arm_front" and not fighter.call("is_down"):
			upper.z_index = z + 1
			lower.z_index = z + 1
			var to_grip: Vector2 = target - root
			var hand: Vector2 = target - to_grip.normalized() * seg_len * 0.16
			var need: float = (hand - root).length() / (2.0 * seg_len)
			var s_len: float = seg_len * clampf(need * 1.04, 1.0, 1.8)
			var jv: Array[Vector2] = FighterArt.ik(root, hand, s_len, s_len, bend)
			# Noktalar savaşçının yerel uzayında; parça çizerken kendi uzayına çevirir (titremesin).
			upper.set("draw_from", root)
			upper.set("draw_tip", jv[0])
			lower.set("draw_from", jv[0])
			lower.set("draw_tip", jv[1])
		else:
			upper.set("draw_tip", Vector2.ZERO)
			lower.set("draw_tip", Vector2.ZERO)
		var shade: float = 1.0 if front else 0.75
		upper.modulate = Color(shade, shade, shade)
		lower.modulate = Color(shade, shade, shade)
	if not _head.is_empty():
		var hs: RigidBody2D = _head["seg"]
		hs.set("target_angle", rot - PI * 0.5)
		hs.set("muscle", maxf(muscle, 0.5))
