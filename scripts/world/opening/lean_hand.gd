extends "res://scripts/world/arm_reach.gd"
## Bağdaş kurmuş kişi: gövdesi bir yana eğilir, sol eli yere, sağ eli dizine dayanır (noktalar dünyada).

var tilt: float = 0.0                       # sola eğilme (derece)
var bend: float = 0.0                       # öne eğilme (derece)
var left: Vector3
var right: Vector3
var amount: float = 1.0


func _process_modification_with_delta(_delta: float) -> void:
	var sk: Skeleton3D = get_skeleton()
	if sk == null:
		return
	var turn := Basis(Vector3.BACK, -deg_to_rad(tilt) * amount / 3.0) * Basis(Vector3.RIGHT, deg_to_rad(bend) * amount / 3.0)
	for b: String in ["spine04", "spine03", "spine02"]:
		var i: int = sk.find_bone(b)
		var p: Transform3D = sk.get_bone_global_pose(i)
		sk.set_bone_global_pose(i, Transform3D(turn * p.basis, p.origin))
	var inv: Transform3D = sk.global_transform.affine_inverse()
	_put(sk, "L", inv * left, Vector3(0.7, 0.1, -0.7), Vector3(-0.5, 0.0, 0.85))
	_put(sk, "R", inv * right, Vector3(-0.8, 0.0, -0.5), Vector3(0.5, 0.2, 0.85))


func _put(sk: Skeleton3D, s: String, goal: Vector3, elbow: Vector3, up: Vector3) -> void:
	var w: int = sk.find_bone("wrist_" + s)
	var now: Vector3 = sk.get_bone_global_pose(w).origin
	_reach(sk, s, now.lerp(goal, amount), elbow, up)
	var rest: Vector3 = _dir(sk, "wrist_" + s, "finger3-1_" + s)          # el düz yatar: parmaklar ileri, avuç yere
	var out: Vector3 = Vector3(0.75 if s == "L" else 0.25, -0.12, 0.65)
	var flat: Basis = _turn(rest, Vector3.BACK, out, up)
	var p: Transform3D = sk.get_bone_global_pose(w)
	sk.set_bone_global_pose(w, Transform3D(p.basis.orthonormalized().slerp(flat.orthonormalized(), amount), p.origin))
