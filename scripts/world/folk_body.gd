extends Node3D
## Geçici 3D insan: gövde, baş, kollar ve bacaklar ayrı parçalardır, eklemlerinden döndürülür.
## İleride hazır iskeletli gövde ve hareketlerle değişecek; dışarıdan yalnızca `speed` verilir.

const Kit := preload("res://scripts/world/world_kit.gd")

var speed: float = 0.0          # m/sn; yürüyüş hızı buna göre
var talking: bool = false
var _phase: float = 0.0
var _t: float = 0.0
var _parts: Dictionary = {}


## hat: "tac" (Uygur tacı), "kulah" (kürk külah), "orgu" (açık baş, örgülü). cloth: kaftan kumaşı.
func build(hat: String, cloth: String, tint: Color = Color.WHITE, height: float = 1.0) -> void:
	scale = Vector3.ONE * height
	_t = randf() * 9.0
	var mat: StandardMaterial3D = (Kit.material(cloth) as StandardMaterial3D).duplicate()
	mat.albedo_color = tint
	_add("govde", "insan_govde", Vector3.ZERO, mat)
	_add("bas", "insan_bas_" + hat, Vector3(0, 1.55, 0), mat)
	for s: float in [-1.0, 1.0]:
		var k: String = "sol" if s < 0 else "sag"
		_add("kol_" + k, "insan_kol", Vector3(s * 0.225, 1.4, 0), mat)
		_add("bacak_" + k, "insan_bacak", Vector3(s * 0.1, 0.87, 0), mat)


func _add(key: String, model: String, pos: Vector3, cloth: Material) -> void:
	var n: Node3D = Kit.make(model)
	n.position = pos
	add_child(n)
	for mi: MeshInstance3D in n.find_children("*", "MeshInstance3D", true, false):
		for i in mi.mesh.get_surface_count():
			var src: Material = mi.mesh.surface_get_material(i)
			if src and src.resource_name.begins_with("kaftan"):
				mi.set_surface_override_material(i, cloth)
	_parts[key] = n


func _process(delta: float) -> void:
	if _parts.is_empty():
		return
	_t += delta
	_phase += delta * (3.2 + speed * 1.9) * (1.0 if speed > 0.1 else 0.0)
	var amp: float = clampf(speed / 5.0, 0.0, 1.0)
	var sw: float = sin(_phase) * lerpf(0.0, 0.75, minf(1.0, amp * 1.6))
	var k: float = 1.0 - exp(-12.0 * delta)
	_rot("bacak_sol", Vector3(sw, 0, 0), k)
	_rot("bacak_sag", Vector3(-sw, 0, 0), k)
	var talk: float = sin(_t * 3.1) * 0.25 if talking else 0.0
	_rot("kol_sol", Vector3(-sw * 0.8, 0, -0.12 - 0.02 * sin(_t * 1.6)), k)
	_rot("kol_sag", Vector3(sw * 0.8 + (0.7 + talk if talking else 0.0), 0, 0.12 + 0.02 * sin(_t * 1.6)), k)
	_rot("govde", Vector3(-0.10 * amp, sin(_phase) * 0.06 * amp, 0), k)
	_rot("bas", Vector3(talk * 0.25, sin(_t * 0.5) * 0.12 * (1.0 - amp), 0), k)
	position.y = absf(cos(_phase)) * 0.045 * amp


func _rot(key: String, target: Vector3, k: float) -> void:
	var n: Node3D = _parts[key]
	n.rotation = n.rotation.lerp(target, k)
