extends SkeletonModifier3D
## Başı ve boynu bir noktaya çevirir (hareketlerin üstüne eklenir). Hedef Vector3.INF ise baş hareketine bırakılır.
## lean: gövde belden yana eğilir; atlının bacakları ve kalçası eyerde kalır.

const MAX_YAW := 1.15
const MAX_PITCH := 0.6

var target: Vector3 = Vector3.INF
var lean: float = 0.0
var _yaw: float = 0.0
var _pitch: float = 0.0
var _vyaw: float = 0.0
var _vpitch: float = 0.0
var _head: int = -1
var _neck: int = -1
var _chest: int = -1          # göğüs de başla birlikte biraz döner


func _process_modification_with_delta(delta: float) -> void:
	var sk: Skeleton3D = get_skeleton()
	if sk == null:
		return
	if _head < 0:
		_head = sk.find_bone("head")
		_neck = sk.find_bone("neck01")
		_chest = sk.find_bone("spine02")
	if absf(lean) > 0.004:
		for n: String in ["spine04", "spine03", "spine02"]:
			var bone: int = sk.find_bone(n)
			var g: Transform3D = sk.get_bone_global_pose(bone)
			g.basis = Basis(Vector3.BACK, -lean * 0.45) * g.basis
			sk.set_bone_global_pose(bone, g)
	var yaw: float = 0.0
	var pitch: float = 0.0
	if target != Vector3.INF:
		var d: Vector3 = sk.global_transform.affine_inverse() * target - sk.get_bone_global_pose(_head).origin
		var now: Vector3 = sk.get_bone_global_pose(_head).basis.z          # hareketin kendi bakışı: üstüne eklenecek fark bulunur
		yaw = wrapf(atan2(d.x, d.z) - atan2(now.x, now.z), -PI, PI)
		pitch = asin(clampf(now.y, -1.0, 1.0)) - atan2(d.y, Vector2(d.x, d.z).length())
		if absf(yaw) > 1.9:                  # tam arkada: dönmeye çalışmasın
			yaw = 0.0
			pitch = 0.0
	var h: float = minf(delta, 0.04)                 # baş yumuşak başlar, yumuşak durur
	_vyaw += ((clampf(yaw, -MAX_YAW, MAX_YAW) - _yaw) * 64.0 - 14.5 * _vyaw) * h
	_vpitch += ((clampf(pitch, -MAX_PITCH, MAX_PITCH) - _pitch) * 64.0 - 14.5 * _vpitch) * h
	_yaw += _vyaw * h
	_pitch += _vpitch * h
	if absf(_yaw) + absf(_pitch) < 0.004:
		return
	for b: Array in [[_chest, 0.16], [_neck, 0.32], [_head, 0.52]]:
		var turn := Quaternion(Vector3.UP, _yaw * b[1]) * Quaternion(Vector3.RIGHT, _pitch * b[1])
		var g: Transform3D = sk.get_bone_global_pose(b[0])
		g.basis = Basis(turn) * g.basis
		sk.set_bone_global_pose(b[0], g)
