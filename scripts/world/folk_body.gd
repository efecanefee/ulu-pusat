extends Node3D
## 3D insan: assets/world/insan/<ad>.glb gövdesini ve hareketlerini yönetir.
## Dışarıdan yalnızca `speed` (m/sn), `talking` ve `listening` verilir; duruş, yürüme ve koşma buna göre seçilir.
## Hareketler: dur, yuru, kos, konus, dinle, uzan, otur, otur_konus, otur_is, tasi, tasi_dur, supur,
## selam, el_salla, bin, bin_dortnal (demircide ayrıca is).

const Kit := preload("res://scripts/world/world_kit.gd")

const Props := preload("res://scripts/world/steppe_props.gd")

const HeadLook := preload("res://scripts/world/head_look.gd")

const FaceHands := preload("res://scripts/world/face_hands.gd")

const HairSway := preload("res://scripts/world/hair_sway.gd")
const SoftMotion := preload("res://scripts/world/soft_motion.gd")

const FootGround := preload("res://scripts/world/foot_ground.gd")
const LivingMotion := preload("res://scripts/world/living_motion.gd")

const TalkLight := preload("res://scripts/world/talk_light.gd")

const WALK_SPEED := 1.26        # "yuru" hareketinin ayak kaymadan gittiği hız
const RUN_SPEED := 3.5          # "kos" hareketinin hızı
const BLEND := 0.22

var speed: float = 0.0
var talking: bool = false
var listening: bool = false
var idle: String = "dur"
var walk: String = "yuru"        # yük taşıyanlarda "tasi"
var look: HeadLook               # başın döndüğü yer (look_at_point)
var face: FaceHands               # yüz ifadesi ve parmaklar; modeli desteklemiyorsa null
var soft: SoftMotion              # yumuşak hareket, ayak basma, konuşma jestleri
var real: LivingMotion           # gerçek insan kayıtlarıyla yürüme, koşma, dönme
var _gesture: float = 0.0
var lean: float = 0.0:            # yana eğilme (radyan), atlının uzanması için
	set(v):
		lean = v
		if look:
			look.lean = v
var _model: Node3D
var player: AnimationPlayer


func build(model: String, idle_anim: String = "dur", swap: Dictionary = {}) -> void:
	idle = idle_anim
	var n: Node3D = Kit.make("insan/" + model, "", swap)
	add_child(n)
	_model = n
	for mi: MeshInstance3D in n.find_children("*", "MeshInstance3D", true, false):
		mi.layers |= TalkLight.LAYER          # konuşma ışığı yalnızca insanlara değer
	player = Kit.animations(n)
	soft = SoftMotion.new()            # sıra önemli: önce gövde, sonra bakış, sonra parmaklar ve tutulan eşya
	soft.body = self
	if LivingMotion.fits(skeleton()):
		real = LivingMotion.new()
		real.body = self
		real.model = _model
		real._home = _model.transform
		LivingMotion.db()
		skeleton().add_child(real)
	skeleton().add_child(soft)
	var feet := FootGround.new()
	feet.player = player
	skeleton().add_child(feet)
	look = HeadLook.new()
	skeleton().add_child(look)
	if FaceHands.fits(skeleton()):
		face = FaceHands.new()
		face.body = self
		skeleton().add_child(face)
		face.build(n, skeleton())
	if HairSway.fits(skeleton()):
		var hair := HairSway.new()
		skeleton().add_child(hair)
		hair.braids(skeleton())
	if skeleton().find_bone("pel_0_0") >= 0:
		var cape := HairSway.new()
		skeleton().add_child(cape)
		cape.cape(skeleton())
	if model == "kayra":
		Props.arm.call_deferred(self)          # kılıçsız sahneler (unarm) aynı karede haber verir
	play(idle)
	player.seek(randf() * player.current_animation_length, true)


## Kişi bundan sonra `real.going` ve `real.facing` ile yönetilir (film ve deneme için); kendi yerini hareket belirler.
func live() -> void:
	real.auto = false
	real.start(global_transform)


func head_point() -> Vector3:
	var sk: Skeleton3D = skeleton()
	return sk.to_global(sk.get_bone_global_pose(sk.find_bone("head")).origin) + Vector3(0, 0.08, 0)


func skeleton() -> Skeleton3D:
	return _model.find_children("*", "Skeleton3D", true, false)[0]


## Kısa hareket (selam, el_salla): bir kez oynar, sonra eski duruşuna döner.
func gesture(anim: String) -> void:
	if _gesture > 0.0 or speed > 0.15:
		return
	_gesture = player.get_animation(anim).length
	player.play(anim, BLEND)
	player.seek(0.0)
	player.speed_scale = 1.0


func play(anim: String, rate: float = 1.0) -> void:
	if player.current_animation != anim:
		player.play(anim, BLEND)
	player.speed_scale = rate


func _process(delta: float) -> void:
	if player == null:
		return
	_choose(delta)
	if real:
		real.step(delta)


func _choose(delta: float) -> void:
	if _gesture > 0.0:
		_gesture -= delta
		if speed < 0.15:
			return
		_gesture = 0.0
	if speed > 2.6:
		play("kos", speed / RUN_SPEED)
	elif speed > 0.15:
		play(walk, clampf(speed / WALK_SPEED, 0.5, 2.0))
	elif idle == "uzan":
		play(idle)                         # elinde fener var: konuşurken de bırakmaz
	elif talking:
		play("otur_konus" if idle.begins_with("otur") else "konus")
	elif listening and not idle.begins_with("otur"):
		play("dinle")
	else:
		play(idle)


## Eşyayı ele verir: kemik "wrist_R" ya da "wrist_L", at = bileğe göre yer ve yön.
func hold(item: Node3D, bone: String, at: Transform3D) -> void:
	if bone.begins_with("wrist"):
		skeleton().set_meta("dolu_" + bone.right(1), true)      # dolu el kavrar, konuşurken sallanmaz
	var a := BoneAttachment3D.new()
	a.bone_name = bone
	skeleton().add_child(a)
	a.add_child(item)
	item.transform = at
