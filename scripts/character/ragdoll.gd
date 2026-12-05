extends Node2D
## Ragdoll (aktif): karakterin fiziksel kol ve bacakları.
## Gövde (RigidBody2D, 40x80) ve tüm kontroller aynı kalır. Bu düğüm gövdeye PinJoint2D
## eklemleriyle bağlı 8 parça oluşturur: iki kol (üst kol + ön kol) ve iki bacak (uyluk + baldır).
## Her parçanın "kası" onu karakterin istediği duruşa (yürüyüş adımı, havada toplanma,
## kılıcı tutan kol) doğru çeker. Vurulunca kaslar kısa süre gevşer: kol ve bacak savrulur.
## Yere yığılınca tamamen gevşer. Parçalar zemine değmez; yalnızca kılıçlar onlara çarpar.

const LimbSegment := preload("res://scripts/character/limb_segment.gd")
const FighterArt := preload("res://scripts/ui/fighter_art.gd")

## Vurulunca kas gücünün düştüğü değer ve tekrar toparlanma süresi (sn).
@export var limp_muscle: float = 0.12
@export var limp_recover_time: float = 0.6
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
	_make_limb("arm_l", Vector2(-6, FighterArt.SHOULDER_Y), -1.0, "arm", FighterArt.ARM_LEN, 6.0, 5.0, 0.8, 0.6, cloth, skin, 3.5)
	_make_limb("arm_r", Vector2(6, FighterArt.SHOULDER_Y), 1.0, "arm", FighterArt.ARM_LEN, 6.0, 5.0, 0.8, 0.6, cloth, skin, 3.5)
	_make_limb("leg_l", Vector2(-4, FighterArt.HIP_Y), -1.0, "leg", FighterArt.LEG_LEN, 7.0, 6.0, 1.2, 1.0, cloth, boot, 4.5)
	_make_limb("leg_r", Vector2(4, FighterArt.HIP_Y), 1.0, "leg", FighterArt.LEG_LEN, 7.0, 6.0, 1.2, 1.0, cloth, boot, 4.5)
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
		w1: float, w2: float, m1: float, m2: float, cloth: Color, end_col: Color, end_r: float) -> void:
	root = FighterArt.vis(root)
	var xf: Transform2D = fighter.global_transform
	var down_angle: float = xf.get_rotation() + PI * 0.5
	var upper := _segment(limb_name + "_upper", seg_len, w1, m1, cloth, Color(0, 0, 0, 0), 0.0)
	upper.global_transform = Transform2D(down_angle, xf * root)
	var lower := _segment(limb_name + "_lower", seg_len, w2, m2, cloth, end_col, end_r)
	lower.global_transform = Transform2D(down_angle, upper.get_end_position())
	_pin(fighter, upper, xf * root)
	_pin(upper, lower, upper.get_end_position())
	_limbs[limb_name] = {"upper": upper, "lower": lower, "root": root, "side": side, "kind": kind,
		"len": seg_len}


## Baş: çizilmez (baş gövdeyle çizilir), yalnızca kılıcın başa isabet edebilmesi için.
## Çizim kutunun üstüne taştığı için başı ayrı, ağırlıksız bir parça olarak boyuna bağlarız.
func _make_head() -> void:
	var xf: Transform2D = fighter.global_transform
	var neck: Vector2 = FighterArt.vis(Vector2(0, -17 - FighterArt.BODY_LIFT))
	var head_len: float = (FighterArt.HEAD_R * 2.0 - 4.0) * FighterArt.VIS_SCALE * 0.5
	var head := _segment("head", head_len, FighterArt.HEAD_R * 2.0 * FighterArt.VIS_SCALE, limb_mass,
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


## Vuruş alındı: kaslar gevşer, kol ve bacaklar savrulur.
## Kırmızı vurulma kenarı (0..1) bütün parçalara.
func set_hurt(amount: float) -> void:
	for s in segments:
		s.set("hurt", amount)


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
		var z: int = 1 if front else -1
		upper.z_index = z
		lower.z_index = z
		var shade: float = 1.0 if front else 0.75
		upper.modulate = Color(shade, shade, shade)
		lower.modulate = Color(shade, shade, shade)
	if not _head.is_empty():
		var hs: RigidBody2D = _head["seg"]
		hs.set("target_angle", rot - PI * 0.5)
		hs.set("muscle", maxf(muscle, 0.5))
