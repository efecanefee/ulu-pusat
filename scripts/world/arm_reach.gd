extends SkeletonModifier3D
## Kolu verilen noktaya uzatan duruşların ortak tabanı (yay tutan eller).


## Yayın bileğe göre yeri: Y = başparmak yönü, X = parmakların ucuna doğru.
func grip(sk: Skeleton3D) -> Transform3D:
	var a: Vector3 = _dir(sk, "lowerarm01_L", "wrist_L")
	var y: Vector3 = (Vector3.BACK - a * a.z).normalized()
	return Transform3D(Basis(a, y, a.cross(y)), _palm(sk, "L", 0.74, 0.040))


func fingers(sk: Skeleton3D) -> Vector3:
	return _dir(sk, "lowerarm01_R", "wrist_R") * 0.105 + Vector3(0.015, -0.025, 0.01)


func _dir(sk: Skeleton3D, from: String, to: String) -> Vector3:
	return (sk.get_bone_global_rest(sk.find_bone(to)).origin - sk.get_bone_global_rest(sk.find_bone(from)).origin).normalized()


## Bileği verilen yere götürür (iki kemikli çözüm); up = başparmağın yönü.
func _reach(sk: Skeleton3D, s: String, goal: Vector3, elbow: Vector3, up: Vector3) -> void:
	var u: int = sk.find_bone("upperarm01_" + s)
	var l: int = sk.find_bone("lowerarm01_" + s)
	var w: int = sk.find_bone("wrist_" + s)
	var p0: Vector3 = sk.get_bone_global_pose(u).origin
	var ru: Vector3 = sk.get_bone_global_rest(l).origin - sk.get_bone_global_rest(u).origin
	var rl: Vector3 = sk.get_bone_global_rest(w).origin - sk.get_bone_global_rest(l).origin
	var d: Vector3 = goal - p0
	var a: float = ru.length()
	var b: float = rl.length()
	var c: float = clampf(d.length(), 0.05, a + b - 0.004)
	d = d.normalized()
	var k: float = (a * a + c * c - b * b) / (2.0 * c)
	var pole: Vector3 = (elbow - d * elbow.dot(d)).normalized()
	var mid: Vector3 = p0 + d * k + pole * sqrt(maxf(0.0, a * a - k * k))
	var end: Vector3 = p0 + d * c
	sk.set_bone_global_pose(u, Transform3D(_turn(ru, Vector3.BACK, mid - p0, up), p0))
	sk.set_bone_global_pose(l, Transform3D(_turn(rl, Vector3.BACK, end - mid, up), mid))
	sk.set_bone_global_pose(w, Transform3D(_turn(rl, Vector3.BACK, end - mid, up), end))


## Kapanan avucun ortası, bileğe göre.
func _palm(sk: Skeleton3D, s: String, along: float = 0.95, deep: float = 0.028) -> Vector3:
	var at := func(b: String) -> Vector3: return sk.get_bone_global_rest(sk.find_bone(b + "_" + s)).origin
	if sk.find_bone("finger2-1_" + s) < 0:
		return _dir(sk, "lowerarm01_" + s, "wrist_" + s) * 0.08
	var w: Vector3 = at.call("wrist")
	var n: Vector3 = (at.call("finger2-1") - w).cross(at.call("finger5-1") - w).normalized() * (1.0 if s == "R" else -1.0)
	return (at.call("finger3-1") - w) * along + n * deep


## a0'ı a1'e, y0'ı y1 yönüne çeviren dönüş.
func _turn(a0: Vector3, y0: Vector3, a1: Vector3, y1: Vector3) -> Basis:
	return _axes(a1, y1) * _axes(a0, y0).transposed()


func _axes(a: Vector3, y: Vector3) -> Basis:
	var x: Vector3 = a.normalized()
	var u: Vector3 = (y - x * y.dot(x)).normalized()
	return Basis(x, u, x.cross(u))
