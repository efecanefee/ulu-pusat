extends Node3D
## 3D insan: assets/world/insan/<ad>.glb gövdesini ve hareketlerini yönetir.
## Dışarıdan yalnızca `speed` (m/sn), `talking` ve `listening` verilir; duruş, yürüme ve koşma buna göre seçilir.
## Hareketler: dur, yuru, kos, konus, dinle, uzan, otur, bin, bin_dortnal (demircide ayrıca is).

const Kit := preload("res://scripts/world/world_kit.gd")

const WALK_SPEED := 1.26        # "yuru" hareketinin ayak kaymadan gittiği hız
const RUN_SPEED := 3.5          # "kos" hareketinin hızı
const BLEND := 0.22

var speed: float = 0.0
var talking: bool = false
var listening: bool = false
var idle: String = "dur"
var lean: float = 0.0:            # yana eğilme (radyan), atlının uzanması için
	set(v):
		lean = v
		if _model:
			_model.rotation.z = -v
var _model: Node3D
var player: AnimationPlayer


func build(model: String, idle_anim: String = "dur") -> void:
	idle = idle_anim
	var n: Node3D = Kit.make("insan/" + model)
	add_child(n)
	_model = n
	player = Kit.animations(n)
	play(idle)
	player.seek(randf() * player.current_animation_length, true)


func play(anim: String, rate: float = 1.0) -> void:
	if player.current_animation != anim:
		player.play(anim, BLEND)
	player.speed_scale = rate


func _process(_delta: float) -> void:
	if player == null:
		return
	if speed > 2.6:
		play("kos", speed / RUN_SPEED)
	elif speed > 0.15:
		play("yuru", clampf(speed / WALK_SPEED, 0.5, 2.0))
	elif idle == "uzan":
		play(idle)                         # elinde fener var: konuşurken de bırakmaz
	elif talking:
		play("konus")
	elif listening:
		play("dinle")
	else:
		play(idle)


## Eşyayı ele verir: kemik "wrist_R" ya da "wrist_L", at = bileğe göre yer ve yön.
func hold(item: Node3D, bone: String, at: Transform3D) -> void:
	var a := BoneAttachment3D.new()
	a.bone_name = bone
	(_model.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D).add_child(a)
	a.add_child(item)
	item.transform = at
