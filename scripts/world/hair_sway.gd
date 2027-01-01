extends SkeletonModifier3D
## Sarkan parçaların fiziği (konum tabanlı): örgüler, omuza dökülen saç, at kuyruğu. Zincirin noktaları ağırlık ve ataletle sallanır,
## boyları değişmez, gövdenin içine girmez. Uzaktakilerde çalışmaz.

const InView := preload("res://scripts/world/in_view.gd")
const FAR := 16.0
const STEP := 1.0 / 60.0

static var on: bool = true

var pull: float = 90.0             # duruş biçimine dönme isteği
var drag: float = 5.0
var weight: float = 5.0            # yer çekiminin payı (m/sn²)
var wind: float = 0.5
var hang: Array = []               # parça başına: gövde eğilince ne kadarı dik sarkmaya devam eder
var _chains: Array = []            # her biri kemik sıraları
var _now: Array = []
var _old: Array = []
var _side: Array = []              # gövdenin önünde (1), arkasında (-1); 0 = sınır yok
var _awake: bool = false
var _t: float = randf() * 50.0
var _left: float = 0.0


## Modelde "sark_" kemikleri var mı?
static func fits(sk: Skeleton3D) -> bool:
	return sk.find_bone("sark_0_0") >= 0


func braids(sk: Skeleton3D) -> void:
	for c in 6:
		var names: Array = range(4).map(func(i: int) -> String: return "sark_%d_%d" % [c, i])
		if sk.find_bone(names[0]) >= 0:
			var z: float = sk.get_bone_global_rest(sk.find_bone(names[2])).origin.z - sk.get_bone_global_rest(sk.find_bone("spine01")).origin.z
			chain(sk, names, 1.0 if z > 0.0 else -1.0)


## Pelerin: üç şerit yan yana, yalnızca geriye savrulur.
func cape(sk: Skeleton3D) -> void:
	pull = 26.0
	drag = 2.6
	weight = 3.0
	wind = 1.6
	hang = [0.0, 0.45, 0.9, 1.0]
	for c in 3:
		chain(sk, range(4).map(func(i: int) -> String: return "pel_%d_%d" % [c, i]), -1.0)


func chain(sk: Skeleton3D, names: Array, side: float = 0.0) -> void:
	_chains.append(names.map(func(n: String) -> int: return sk.find_bone(n)))
	_now.append([])
	_old.append([])
	_side.append(side)


func _process_modification_with_delta(delta: float) -> void:
	var sk: Skeleton3D = get_skeleton()
	if sk == null or not on:
		return
	if not InView.sees(sk, FAR):
		_awake = false
		return
	var world: Transform3D = sk.global_transform
	_t += delta
	_left = minf(_left + delta, 0.05)
	var steps: int = int(_left / STEP + 0.01)
	_left = maxf(0.0, _left - steps * STEP)
	var poses_at := Vector3.ZERO
	for c in _chains.size():
		var ids: Array = _chains[c]
		var goal: Array = []
		var poses: Array = []                             # üst kemik dönünce alttakiler de döner: ilk hâlleri saklanır
		for b: int in ids:
			poses.append(sk.get_bone_global_pose(b))
			goal.append(world * poses[-1].origin)
		goal.append(goal[-1] + (goal[-1] - goal[-2]) * 0.8)              # son kemiğin ucu
		if not hang.is_empty():
			var up: Vector3 = (world.basis * sk.get_bone_global_pose(sk.get_bone_parent(ids[0])).basis).y.normalized()
			if up.y < 0.995 and up.y > 0.0:
				var fix := Quaternion(up, Vector3.UP)
				var at: Vector3 = goal[0]
				for i in ids.size():
					var part: Vector3 = Quaternion.IDENTITY.slerp(fix, hang[i]) * (goal[i + 1] - (goal[i] if i == 0 else poses_at))
					poses_at = goal[i + 1]
					at += part
					goal[i + 1] = at
		if not _awake or goal[0].distance_to(_now[c][0]) > 0.7:
			_now[c] = goal.duplicate()
			_old[c] = goal.duplicate()
		var p: Array = _now[c]
		var o: Array = _old[c]
		var chest: Transform3D = world * sk.get_bone_global_pose(sk.get_bone_parent(ids[0]))
		var out: Vector3 = chest.basis.z.normalized() * _side[c]
		var blow := Vector3(sin(_t * 1.3) + 0.5 * sin(_t * 3.1), 0.0, cos(_t * 0.9) + 0.4 * sin(_t * 2.3)) * wind
		for n in steps:
			p[0] = goal[0]
			for i in range(1, p.size()):
				var v: Vector3 = (p[i] - o[i]) * maxf(0.0, 1.0 - drag * STEP)
				o[i] = p[i]
				var k: float = float(i) / (p.size() - 1)
				p[i] += v + ((goal[i] - p[i]) * pull * (1.15 - 0.75 * k) + Vector3.DOWN * weight * k + blow * k) * STEP * STEP
			for i in range(1, p.size()):                                  # boy sabit, gövdeye girmez
				var long: float = goal[i].distance_to(goal[i - 1])
				if _side[c] != 0.0:
					var deep: float = (p[i] - goal[i]).dot(out)
					if deep < 0.0:
						p[i] -= out * deep
				p[i] = goal[i] + (p[i] - goal[i]).limit_length(long * i * 0.42)
				p[i] = p[i - 1] + (p[i] - p[i - 1]).normalized() * long
		if steps == 0:
			p[0] = goal[0]
		var back: Transform3D = world.affine_inverse()
		for i in ids.size():
			var pose: Transform3D = poses[i]
			var was: Vector3 = (poses[i + 1].origin if i + 1 < poses.size() else 2.0 * pose.origin - poses[i - 1].origin) - pose.origin
			var now: Vector3 = back * p[i + 1] - back * p[i]
			if was.length() > 0.001 and now.length() > 0.001:
				pose.basis = Basis(Quaternion(was.normalized(), now.normalized())) * pose.basis
				pose.origin = back * p[i]
				sk.set_bone_global_pose(ids[i], pose)
	_awake = true
