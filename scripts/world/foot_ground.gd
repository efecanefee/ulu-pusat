extends SkeletonModifier3D
## Ayakların ve nalların eğimli, engebeli zemine basması: her ayak kendi altındaki zemine iner ya da çıkar,
## taban eğime yatar, diz ona göre bükülür, aşağıda kalan ayağa yetişmek için gövde biraz alçalır.
## Sahne zemini `surface` ile bildirir; bildirmezse (düz köy) hiçbir şey yapmaz.

const InView := preload("res://scripts/world/in_view.gd")
const FAR := 16.0
const HIP := Vector3(0, 1.1, 0)        # atın bacaklarının üstü: gövde burada yatar
const MOST := 0.38                     # bir ayağın en çok inip çıkacağı yol
## Bacaklar: [üst kemik, diz, uç]
const HUMAN := [["upperleg01_L", "lowerleg01_L", "foot_L"], ["upperleg01_R", "lowerleg01_R", "foot_R"]]
const HORSE := [["upper_arm_L", "forefoot_L", "f_hoof_L"], ["upper_arm_R", "forefoot_R", "f_hoof_R"],
	["thigh_L", "hind_foot_L", "r_hoof_L"], ["thigh_R", "hind_foot_R", "r_hoof_R"]]

static var on: bool = true
static var surface: Callable           # (x, z) -> [yükseklik, yüzey yönü]

var player: AnimationPlayer             # binerken ve otururken karışmaz
var horse: bool = false
var _legs: Array = []
var _root: int = 0
var _drop: float = 0.0
var _tilt: Array = []
var _pitch: float = 0.0                 # atın gövdesi yokuşa uyar
var _awake: bool = false


## Yalnızca yükseklik veren zeminler için.
static func from_height(f: Callable) -> Callable:
	return func(x: float, z: float) -> Array:
		var h: float = f.call(x, z)
		return [h, Vector3(h - f.call(x + 0.15, z), 0.15, h - f.call(x, z + 0.15)).normalized()]


func _process_modification_with_delta(delta: float) -> void:
	var sk: Skeleton3D = get_skeleton()
	if sk == null or not on or not surface.is_valid() or not InView.sees(sk, minf(FAR, InView.reach)):
		_awake = false
		return
	if not horse and player and (player.current_animation.begins_with("bin") or player.current_animation.begins_with("otur")):
		return
	if _legs.is_empty():
		_root = sk.find_bone("spine_001" if horse else "root")
		for l: Array in (HORSE if horse else HUMAN):
			_legs.append(l.map(func(n: String) -> int: return sk.find_bone(n)))
			_tilt.append(Vector3.UP)
	var w: Transform3D = sk.global_transform
	var up: Vector3 = w.basis.y.normalized()
	var back: Basis = w.basis.orthonormalized().inverse()
	var ends: Array = []
	var move: Array = []
	var low: float = 0.0
	for l: Array in _legs:
		var e: Transform3D = sk.get_bone_global_pose(l[2])
		ends.append(e)
		var at: Vector3 = w * e.origin
		var g: Array = surface.call(at.x, at.z)
		# ayağın gövdenin durduğu düzleme göre yüksekliği, zemine göre de aynı kalır
		var plane: float = w.origin.y - ((at.x - w.origin.x) * up.x + (at.z - w.origin.z) * up.z) / maxf(up.y, 0.3)
		var d: float = clampf(g[0] - plane, -MOST, MOST)
		move.append(d)
		low = minf(low, d)
		var i: int = move.size() - 1
		var near: float = 1.0 - smoothstep(0.10, 0.35, at.y - plane - (0.0 if horse else 0.09))      # havadaki ayak eğime yatmaz
		_tilt[i] = _tilt[i].lerp(up.slerp(g[1], near), 1.0 if not _awake else 1.0 - exp(-14.0 * delta)).normalized()
	if horse:                                          # önce gövde yokuşa yatar, kalan farkı bacaklar kapatır
		var front: float = (move[0] + move[1]) * 0.5
		var hind: float = (move[2] + move[3]) * 0.5
		var long: float = maxf(0.8, ((ends[0].origin + ends[1].origin) - (ends[2].origin + ends[3].origin)).z * 0.5)
		_pitch = lerpf(_pitch, atan2(front - hind, maxf(long, 1.3)) * 0.9, 1.0 if not _awake else 1.0 - exp(-7.0 * delta))
		low = 0.0
		for i in 4:
			low = minf(low, move[i] - tan(_pitch) * (ends[i].origin.z))
	_drop = lerpf(_drop, low * (0.85 if horse else 0.95), 1.0 if not _awake else 1.0 - exp(-10.0 * delta))
	_awake = true
	if absf(_drop) > 0.002 or absf(_pitch) > 0.002:
		var r: Transform3D = sk.get_bone_global_pose(_root)
		if horse:
			r = Transform3D(Basis(), HIP) * Transform3D(Basis(Vector3.RIGHT, -_pitch), Vector3.ZERO) * Transform3D(Basis(), -HIP) * r      # bacaklar dik kalır
		r.origin += back * Vector3(0, _drop, 0)
		sk.set_bone_global_pose(_root, r)
	for i in _legs.size():
		var e: Transform3D = ends[i]
		e.origin += back * Vector3(0, move[i], 0)
		var a: Vector3 = back * up
		var b: Vector3 = back * _tilt[i]
		if a.dot(b) < 0.99995:
			var q := Quaternion(a, b)
			e.basis = Basis(q.slerp(Quaternion.IDENTITY, 0.35 if horse else 0.1)) * e.basis
		bend(sk, _legs[i][0], _legs[i][1], _legs[i][2], e)


## İki parçalı bacak: uç verilen yere gider, diz hareketteki yönüne bükülür.
static func bend(sk: Skeleton3D, u: int, l: int, f: int, foot: Transform3D) -> void:
	var up: Transform3D = sk.get_bone_global_pose(u)
	var lo: Transform3D = sk.get_bone_global_pose(l)
	var end: Vector3 = sk.get_bone_global_pose(f).origin
	var a: float = (lo.origin - up.origin).length()
	var b: float = (end - lo.origin).length()
	var d: Vector3 = foot.origin - up.origin
	var c: float = clampf(d.length(), 0.15, (a + b) * 0.998)
	d = d.normalized()
	var pole: Vector3 = (lo.origin - up.origin) + (lo.origin - end) + foot.basis.z.normalized() * 0.02
	pole = (pole - d * pole.dot(d)).normalized()
	var k: float = (a * a + c * c - b * b) / (2.0 * c)
	var knee: Vector3 = up.origin + d * k + pole * sqrt(maxf(0.0, a * a - k * k))
	var tip: Vector3 = up.origin + d * c
	var r1 := Quaternion((lo.origin - up.origin).normalized(), (knee - up.origin).normalized())
	var shin: Vector3 = r1 * (end - lo.origin)
	var r2 := Quaternion(shin.normalized(), (tip - knee).normalized())
	sk.set_bone_global_pose(u, Transform3D(Basis(r1) * up.basis, up.origin))
	sk.set_bone_global_pose(l, Transform3D(Basis(r2 * r1) * lo.basis, knee))
	sk.set_bone_global_pose(f, Transform3D(foot.basis, tip))
