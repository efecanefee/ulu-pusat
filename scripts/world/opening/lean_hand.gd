extends "res://scripts/world/arm_reach.gd"
## Bağdaş kurmuş kişi: gövdesi bir yana eğilir, sol eli yere, sağ eli dizine dayanır (noktalar dünyada).

var tilt: float = 0.0                       # sola eğilme (derece)
var bend: float = 0.0                       # öne eğilme (derece)
var left: Vector3
var right: Vector3
var amount: float = 1.0
var left_k: float = 1.0                     # elin noktaya gitme payı (0 = hareketine bırak)
var right_k: float = 1.0
var flat: bool = true                       # avuç yerde/dizde; değilse el nesneyi tutar
var breath: float = 1.0
var palm: bool = false                       # true: nokta bileğin değil, kapanan avucun ortasıdır
var rod_left: Vector3 = Vector3.ZERO         # avuçtaki nesnenin dünyadaki yönü (başparmak bu yana bakar)
var rod_right: Vector3 = Vector3.ZERO
var _time: float = 0.0


func _process_modification_with_delta(delta: float) -> void:
	var sk: Skeleton3D = get_skeleton()
	if sk == null:
		return
	_time += delta                              # soluk alır, ağırlığını yavaşça kaydırır
	var side: float = tilt * amount + 0.9 * breath * sin(_time * 0.55)
	var front: float = bend * amount + 1.1 * breath * sin(_time * 1.45)
	var turn := Basis(Vector3.BACK, -deg_to_rad(side) / 3.0) * Basis(Vector3.RIGHT, deg_to_rad(front) / 3.0)
	for b: String in ["spine04", "spine03", "spine02"]:
		var i: int = sk.find_bone(b)
		var p: Transform3D = sk.get_bone_global_pose(i)
		sk.set_bone_global_pose(i, Transform3D(turn * p.basis, p.origin))
	var inv: Transform3D = sk.global_transform.affine_inverse()
	if left_k > 0.0:
		_put(sk, "L", inv * left, Vector3(0.7, 0.1, -0.7), Vector3(-0.5, 0.0, 0.85))
	if right_k > 0.0:
		_put(sk, "R", inv * right, Vector3(-0.8, 0.0, -0.5), Vector3(0.5, 0.2, 0.85))


func _put(sk: Skeleton3D, s: String, goal: Vector3, elbow: Vector3, up: Vector3) -> void:
	var amount: float = self.amount * (left_k if s == "L" else right_k)
	var w: int = sk.find_bone("wrist_" + s)
	var now: Vector3 = sk.get_bone_global_pose(w).origin
	var rod: Vector3 = rod_left if s == "L" else rod_right
	if rod != Vector3.ZERO:
		up = (sk.global_basis.inverse() * rod).normalized()
	var to: Vector3 = goal
	for i in 3 if palm else 0:                  # bileği, avuç noktaya gelecek kadar geri çek
		_reach(sk, s, to, elbow, up)
		to = goal - sk.get_bone_global_pose(w).basis * _palm(sk, s)
	_reach(sk, s, now.lerp(to, amount), elbow, up)
	if not flat:
		return
	var rest: Vector3 = _dir(sk, "wrist_" + s, "finger3-1_" + s)          # el düz yatar: parmaklar ileri, avuç yere
	var out: Vector3 = Vector3(0.75 if s == "L" else 0.25, -0.12, 0.65)
	var flat: Basis = _turn(rest, Vector3.BACK, out, up)
	var p: Transform3D = sk.get_bone_global_pose(w)
	sk.set_bone_global_pose(w, Transform3D(p.basis.orthonormalized().slerp(flat.orthonormalized(), amount), p.origin))


## Kapanan avucun ortası, bileğe göre.
func _palm(sk: Skeleton3D, s: String) -> Vector3:
	var at := func(b: String) -> Vector3: return sk.get_bone_global_rest(sk.find_bone(b + "_" + s)).origin
	if sk.find_bone("finger2-1_" + s) < 0:
		return _dir(sk, "lowerarm01_" + s, "wrist_" + s) * 0.08
	var w: Vector3 = at.call("wrist")
	var n: Vector3 = (at.call("finger2-1") - w).cross(at.call("finger5-1") - w).normalized() * (1.0 if s == "R" else -1.0)
	return (at.call("finger3-1") - w) * 0.95 + n * 0.028
