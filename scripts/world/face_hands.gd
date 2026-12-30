extends SkeletonModifier3D
## Yakın sahnelerde insanın yüzü ve parmakları: kendiliğinden göz kırpar; gülümser, kaşını çatar, hüzünlenir; eli açılır, kavrar, ince iş tutar.
## Yalnızca modelinde parmak kemiği ve yüz şekilleri olan insanlarda çalışır (fits).

const SMILE := "gulus"
const FROWN := "cat"
const SAD := "uzul"
const BLINK := "kirp"
const EASE := 5.0                # ifadenin yerleşme hızı

## Parmakların duruş üzerine bükülmesi (derece): dört parmağın üç boğumu, sonra başparmağın üç boğumu.
const GRIPS := {
	"rahat": [0.0, 0.0, 0.0, 0.0, 0.0, 0.0],
	"acik": [-22.0, -20.0, -12.0, -12.0, -6.0, -4.0],
	"kavra": [42.0, 56.0, 34.0, 16.0, 18.0, 26.0],
	"yumruk": [58.0, 74.0, 46.0, 24.0, 24.0, 34.0],
	"ince": [30.0, 34.0, 16.0, 22.0, 14.0, 12.0],
}

var _meshes: Array[MeshInstance3D] = []
var _mood: Dictionary = {SMILE: 0.0, FROWN: 0.0, SAD: 0.0}
var _want: Dictionary = {SMILE: 0.0, FROWN: 0.0, SAD: 0.0}
var _shut: float = 0.0            # gözlerin kapalı tutulması 0..1
var _shut_now: float = 0.0
var _next: float = 1.5
var _blink: float = -1.0
var _bones: Dictionary = {"L": [], "R": []}      # [kemik, eksen, parmak, boğum]
var _grip: Dictionary = {"L": [], "R": []}
var _grip_want: Dictionary = {"L": "rahat", "R": "rahat"}


static func fits(sk: Skeleton3D) -> bool:
	return sk.find_bone("finger2-1_L") >= 0


func build(model: Node3D, sk: Skeleton3D) -> void:
	for mi: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
		if mi.find_blend_shape_by_name(BLINK) >= 0:
			_meshes.append(mi)
	for s: String in ["L", "R"]:
		_grip[s] = [0.0, 0.0, 0.0, 0.0, 0.0, 0.0]
		var wrist: Vector3 = _at(sk, "wrist_" + s)
		var index: Vector3 = _at(sk, "finger2-1_" + s)
		var little: Vector3 = _at(sk, "finger5-1_" + s)
		var palm: Vector3 = (index - wrist).cross(little - wrist).normalized() * (1.0 if s == "R" else -1.0)
		for f in range(1, 6):
			var a: Vector3 = _at(sk, "finger%d-1_%s" % [f, s])
			var b: Vector3 = _at(sk, "finger%d-3_%s" % [f, s])
			var axis: Vector3 = (b - a).cross(palm).normalized()
			if f == 1:                                    # başparmak avucun içine, işaret parmağına doğru kapanır
				axis = (b - a).cross(palm * 0.55 + (index - a).normalized()).normalized()
			for j in range(1, 4):
				_bones[s].append([sk.find_bone("finger%d-%d_%s" % [f, j, s]), axis, f, j])


func _at(sk: Skeleton3D, bone: String) -> Vector3:
	return sk.get_bone_global_rest(sk.find_bone(bone)).origin


## Yüz ifadesi: mood(FaceHands.SMILE, 0.6). Öbür ifadeler söner. "" = sakin yüz.
func mood(kind: String = "", amount: float = 1.0) -> void:
	for k: String in _want:
		_want[k] = amount if k == kind else 0.0


func shut(amount: float) -> void:
	_shut = amount


## Elin tutuşu: GRIPS içinden bir ad.
func grip(side: String, kind: String) -> void:
	_grip_want[side] = kind


func snap() -> void:
	for s: String in _grip:
		for i in 6:
			_grip[s][i] = GRIPS[_grip_want[s]][i]
	for k: String in _mood:
		_mood[k] = _want[k]
	_shut_now = _shut


func _process(delta: float) -> void:
	var k: float = 1.0 - exp(-EASE * delta)
	for m: String in _mood:
		_mood[m] = lerpf(_mood[m], _want[m], k)
	_shut_now = lerpf(_shut_now, _shut, k)
	for s: String in _grip:
		for i in 6:
			_grip[s][i] = lerpf(_grip[s][i], GRIPS[_grip_want[s]][i], k * 1.2 if k < 0.8 else 1.0)
	_next -= delta
	if _next <= 0.0:
		_blink = 0.0
		_next = randf_range(2.2, 5.5) if randf() > 0.15 else 0.35
	var lid: float = 0.0
	if _blink >= 0.0:                                     # hızlı kapanır, biraz yavaş açılır
		_blink += delta
		lid = _blink / 0.07 if _blink < 0.07 else 1.0 - (_blink - 0.10) / 0.13
		if _blink > 0.23:
			_blink = -1.0
	lid = maxf(clampf(lid, 0.0, 1.0), _shut_now)
	for mi in _meshes:
		_shape(mi, BLINK, lid * (1.0 - 0.14 * _mood[SMILE]))
		for m: String in _mood:
			_shape(mi, m, _mood[m])


func _shape(mi: MeshInstance3D, key: String, v: float) -> void:
	var i: int = mi.find_blend_shape_by_name(key)
	if i >= 0 and absf(mi.get_blend_shape_value(i) - v) > 0.001:
		mi.set_blend_shape_value(i, v)


func _process_modification_with_delta(_delta: float) -> void:
	var sk: Skeleton3D = get_skeleton()
	for s: String in _bones:
		var g: Array = _grip[s]
		for b: Array in _bones[s]:
			var deg: float = g[(3 if b[2] == 1 else 0) + b[3] - 1]
			if b[2] > 1:
				deg *= 0.88 + 0.06 * (b[2] - 2)            # serçe parmak biraz daha çok kapanır
			sk.set_bone_pose_rotation(b[0], Quaternion(b[1], deg_to_rad(deg)))
