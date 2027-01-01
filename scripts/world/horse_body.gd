extends Node3D
## At modeli: hıza göre duruş, yürüyüş, tırıs, eşkin ya da dörtnal oynatır; istenirse sırtına binici koyar.
## Model: BlendSwap 28627 (fdoss001), taban ağ: BlendSwap 17172 (Tarnyloo, CC BY 4.0). Eyer ve koşum bu oyun için yapıldı.

const Kit := preload("res://scripts/world/world_kit.gd")
const HairSway := preload("res://scripts/world/hair_sway.gd")
const FootGround := preload("res://scripts/world/foot_ground.gd")
const Folk := preload("res://scripts/world/folk_body.gd")

## [en düşük hız, hareket, hareketin doğal hızı]
const GAITS := [[0.0, "dur", 1.0], [0.2, "yuru", 1.25], [2.2, "tiris", 3.0], [4.6, "eskin", 5.6], [7.6, "dortnal", 9.0]]
const SEAT := Vector3(0.0, 0.66, 0.13)      # eyerde binicinin durduğu yer (ayak hizası sıfır)

var speed: float = 0.0
var rider: Folk
var player: AnimationPlayer
var _coat: MeshInstance3D          # yelesi savrulan ağ
var _air: float = 0.0
var _gait: int = -1
var _beat: float = 0.0
var hoof_db: float = -100.0       # nal sesi; duyulsun istenen at için yükseltilir


## coat: tüy rengi çarpanı (beyaz = doru).
func build(rider_model: String = "", coat: Color = Color.WHITE, swap: Dictionary = {}) -> void:
	var n: Node3D = Kit.make("at/at")
	add_child(n)
	player = Kit.animations(n)
	if coat != Color.WHITE:
		var dark: StandardMaterial3D = Kit.material("at_doru").duplicate()
		dark.albedo_color = coat
		for mi: MeshInstance3D in n.find_children("*", "MeshInstance3D", true, false):
			for i in mi.mesh.get_surface_count():
				if mi.get_surface_override_material(i) == Kit.material("at_doru"):
					mi.set_surface_override_material(i, dark)
	_coat = n.find_children("*", "MeshInstance3D", true, false)[0]
	var bones: Skeleton3D = n.find_children("*", "Skeleton3D", true, false)[0]
	var legs := FootGround.new()                    # nallar engebeye basar
	legs.horse = true
	bones.add_child(legs)
	var tail := HairSway.new()                      # kuyruk rüzgârda ve dörtnalda savrulur
	bones.add_child(tail)
	tail.pull = 45.0
	tail.drag = 2.2
	tail.chain(bones, ["tail_001", "tail_002", "tail_003", "tail_004", "tail_005"])
	if rider_model != "":
		var skel: Skeleton3D = n.find_children("*", "Skeleton3D", true, false)[0]
		var at := BoneAttachment3D.new()
		at.bone_name = "spine_004"
		skel.add_child(at)
		rider = Folk.new()
		at.add_child(rider)
		rider.build(rider_model, "bin", swap)
		rider.transform = skel.get_bone_global_rest(skel.find_bone("spine_004")).affine_inverse() * Transform3D(Basis(), SEAT)
	_pick(0)


func _pick(g: int) -> void:
	if g == _gait:
		return
	_gait = g
	player.play(GAITS[g][1], 0.3)


func _process(delta: float) -> void:
	if player == null:
		return
	var g: int = 0
	for i in GAITS.size():
		if speed >= GAITS[i][0] - (minf(0.25, GAITS[i][0] * 0.4) if i <= _gait else 0.0):      # sınırda titremesin
			g = i
	_pick(g)
	_air = lerpf(_air, speed, 1.0 - exp(-3.0 * delta))              # yele koşunun rüzgârında geriye yatar, her sıçrayışta kalkar
	var hop: float = sin(player.current_animation_position / player.current_animation_length * TAU) * minf(_air * 0.0045, 0.04)
	_coat.set_instance_shader_parameter("savrul", global_basis.z.normalized() * -minf(_air * 0.008, 0.075) + Vector3.UP * (hop + minf(_air * 0.004, 0.035)))
	player.speed_scale = clampf(speed / GAITS[g][2], 0.75, 1.5) if g > 0 else 1.0
	if g > 0 and hoof_db > -60.0:
		_beat += delta * player.speed_scale / player.current_animation_length * (3.0 if g >= 3 else 4.0 if g == 1 else 2.0)
		if _beat >= 1.0:
			_beat = fmod(_beat, 1.0)
			var sfx: Node = get_node_or_null("/root/Sfx")
			if sfx:
				sfx.play("nal", hoof_db + (4.0 if g >= 3 else 0.0), randf_range(0.9, 1.12), 0.05)
	if rider:
		rider.idle = "bin_dortnal" if g >= 3 else "bin"
