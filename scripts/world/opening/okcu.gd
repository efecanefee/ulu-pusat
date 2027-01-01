extends "res://scripts/world/opening/lean_hand.gd"
## Yerde duran okçu: gövde hedefe yan döner, yay sol avuca oturur, sağ parmaklar kirişi çene köşesine çeker.
## Yay bileğe bağlı değildir: önce yay ve kiriş yerini bulur, eller onlara sarılır; bilek kırılmaz.

const HOLD := 0.565                          # sol omuzdan kabzaya uzaklık
const REST := 0.155                          # gerilmemiş kirişin kabzaya uzaklığı

var aim: Vector3 = Vector3.FORWARD           # dünyada okun yönü
var pull: float = 0.0                        # 0 kiriş yerinde, 1 çenede
var gone: float = 0.0                        # bırakıştan sonra sağ elin arkaya açılması 0..1
var placed: Callable                         # (yayın dünyadaki yeri, kirişin kabzaya uzaklığı)


## Okçunun durması gereken yön (rotation.y).
static func stance(dir: Vector3) -> float:
	return atan2(dir.x, dir.z) - 1.18


func _process_modification_with_delta(delta: float) -> void:
	var sk: Skeleton3D = get_skeleton()
	if sk == null:
		return
	_time += delta
	var back: Basis = sk.global_basis.inverse()
	var d: Vector3 = (back * aim).normalized()
	var yaw: float = atan2(d.x, d.z)
	var lean: float = asin(clampf(d.y, -0.9, 0.9))
	for n: String in ["spine04", "spine03", "spine02"]:
		_spin(sk, n, Basis(d.cross(Vector3.UP).normalized(), lean * 0.25) * Basis(Vector3.UP, (yaw - 1.30) / 3.0 + 0.006 * sin(_time * 1.5)))
	_spin(sk, "head", Basis(Vector3.UP, clampf(yaw - (yaw - 1.30) - 0.10, -1.25, 1.25)))
	var right_of: Vector3 = d.cross(Vector3.UP).normalized()
	var up: Vector3 = (right_of.cross(d) + right_of * 0.13).normalized()      # yay hafif sağa yatık
	up = (up - d * up.dot(d)).normalized()
	var chin: Vector3 = sk.get_bone_global_pose(sk.find_bone("head")).origin + d * 0.045 + right_of * 0.050 - Vector3.UP * 0.085
	var should: Vector3 = sk.get_bone_global_pose(sk.find_bone("upperarm01_L")).origin
	var w: Vector3 = should - chin                                        # kabza: çeneden hedefe giden çizgide, kol boyunda
	var run: float = w.dot(d)
	var grip_at: Vector3 = chin + d * (run + sqrt(maxf(0.01, HOLD * HOLD - (w - d * run).length_squared())))
	var full: float = grip_at.distance_to(chin)
	var drawn: float = lerpf(REST, full, pull)
	deep = 0.022
	_clasp(sk, "L", sk.find_bone("wrist_L"), Vector3.ZERO, grip_at, (Vector3.DOWN * 0.8 - right_of * 0.6).normalized(), up, 1.0)
	deep = 0.012
	seat = 1.22
	var hand_at: Vector3 = grip_at - d * (drawn if gone <= 0.0 else full) - d * 0.13 * gone + right_of * 0.05 * gone
	_clasp(sk, "R", sk.find_bone("wrist_R"), Vector3.ZERO, hand_at, (-d + Vector3.UP * 0.25 + right_of * 0.35).normalized(), up, 1.0)
	seat = 0.82
	if placed.is_valid():
		placed.call(sk.global_transform * Transform3D(Basis(d, up, d.cross(up)), grip_at), drawn)


func _spin(sk: Skeleton3D, bone: String, by: Basis) -> void:
	var b: int = sk.find_bone(bone)
	var g: Transform3D = sk.get_bone_global_pose(b)
	g.basis = by * g.basis
	sk.set_bone_global_pose(b, g)
