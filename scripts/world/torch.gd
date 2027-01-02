extends Node3D
## Elde tutulan meşale: ahşap sap, bez başlık, küçük alev ve sıcak ışık. Hep dik durur; follow ile ele, plant ile yere konur.

const Kit := preload("res://scripts/world/world_kit.gd")
const GRIP := 0.24                 # sapın dibinden elin tuttuğu yere

var light: OmniLight3D
var power: float = 1.5
var _t: float = randf() * 30.0


func build(strength: float = 1.5, reach: float = 6.0) -> void:
	power = strength
	_rod(0.016, 0.021, 0.62, 0.31, "ahsap")
	_rod(0.034, 0.040, 0.12, 0.64, "deri_koyu")
	var sh := ShaderMaterial.new()
	sh.shader = preload("res://assets/world/shaders/alev.gdshader")
	sh.set_shader_parameter("kareler", load(Kit.TEX % "alev_kare"))      # bu olmadan alev düz beyaz kare görünür
	for i in 2:
		var mi := MeshInstance3D.new()
		var q := QuadMesh.new()
		q.size = Vector2(0.30, 0.50) * [1.0, 0.7][i]
		mi.mesh = q
		mi.position = Vector3(0.0, 0.90 - i * 0.07, 0.02 * i)
		mi.material_override = sh
		mi.set_instance_shader_parameter("sira", 1.3 + i * 2.9)
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(mi)
	light = OmniLight3D.new()
	light.position.y = 0.86
	light.light_color = Color(1.0, 0.60, 0.28)
	light.light_energy = power
	light.omni_range = reach
	light.omni_attenuation = 1.1
	light.shadow_enabled = true
	light.shadow_bias = 0.04
	add_child(light)


func _rod(low: float, top: float, tall: float, mid: float, mat: String) -> void:
	var c := CylinderMesh.new()
	c.bottom_radius = low
	c.top_radius = top
	c.height = tall
	c.radial_segments = 12
	c.rings = 1
	var mi := MeshInstance3D.new()
	mi.mesh = c
	mi.material_override = Kit.material(mat)
	mi.position.y = mid
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF       # kendi ışığını kesmesin
	add_child(mi)


## Meşaleyi sağ elin olduğu yere, dik koyar. me: taşıyanın kökü (meşale onun çocuğu olmalı). Her karede çağrılabilir;
## asıl yerleştirme iskelet güncellenince yapılır, çünkü torch_arm.gd kolu ancak o sırada kaldırır.
func follow(sk: Skeleton3D, me: Node3D) -> void:
	if not sk.skeleton_updated.is_connected(_place):
		sk.set_meta("dolu_R", true)
		sk.skeleton_updated.connect(_place.bind(sk, me))


func _place(sk: Skeleton3D, me: Node3D) -> void:
	if get_parent() != me or not is_inside_tree() or not sk.is_inside_tree():
		return
	var t: Transform3D = me.global_transform.affine_inverse() * sk.global_transform * sk.get_bone_global_pose(sk.find_bone("wrist_R"))
	var rest: Vector3 = sk.get_bone_global_rest(sk.find_bone("wrist_R")).origin - sk.get_bone_global_rest(sk.find_bone("lowerarm01_R")).origin
	position = t * (rest.normalized() * 0.075) - basis * Vector3(0, GRIP, 0)


## Taşıyandan ayırıp yere diker; yanmayı sürdürür.
func plant(to: Node3D, at: Vector3) -> void:
	reparent(to, false)                # artık elde değil: _place dokunmaz
	global_position = at - Vector3(0, 0.12, 0)
	rotation = Vector3(0.10, 0, 0.06)


func _process(delta: float) -> void:
	_t += delta
	light.light_energy = power * (1.0 + 0.10 * sin(_t * 9.7) + 0.07 * sin(_t * 16.3 + 1.0) + 0.05 * sin(_t * 29.0))
