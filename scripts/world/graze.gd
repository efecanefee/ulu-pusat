extends SkeletonModifier3D
## Atın boynu: 0 dik durur, 1 başını yere indirip otlar ya da su içer. Ağır ağır gider gelir.

const PARTS := [["spine_006", 0.30], ["neck_001", 0.46], ["neck_002", 0.40], ["neck_003", 0.34], ["neck_004", 0.16], ["head", -0.42]]

var low: float = 1.0                  # başın ineceği en alt yer (1 = yer, 0.9 = su)
var down: float = 0.0
var still: bool = false               # true: `down` dışarıdan verilir
var _t: float = randf() * 40.0
var _ids: Array = []


func _process_modification_with_delta(delta: float) -> void:
	var sk: Skeleton3D = get_skeleton()
	if _ids.is_empty():
		_ids = PARTS.map(func(p: Array) -> int: return sk.find_bone(p[0]))
	_t += delta
	if not still:
		var want: float = low if fmod(_t, 23.0) < 16.0 else 0.0      # çoğu zaman otlar, arada başını kaldırıp bakar
		down = lerpf(down, want, 1.0 - exp(-1.3 * delta))
	var nib: float = 0.03 * sin(_t * 2.1) + 0.02 * sin(_t * 5.3)
	for i in _ids.size():
		var q: Quaternion = sk.get_bone_pose_rotation(_ids[i])
		var par: Basis = sk.get_bone_global_pose(sk.get_bone_parent(_ids[i])).basis.orthonormalized()
		var axis: Vector3 = (par.inverse() * Vector3.RIGHT).normalized()
		sk.set_bone_pose_rotation(_ids[i], Quaternion(axis, (PARTS[i][1] * 1.25 + (nib if i == 5 else 0.0)) * down) * q)
