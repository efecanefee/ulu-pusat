extends SkeletonModifier3D
## Yakın sahnelerde insanın yüzü ve parmakları: kendiliğinden göz kırpar; gülümser, kaşını çatar, hüzünlenir; eli açılır, kavrar, ince iş tutar.
## Yalnızca modelinde parmak kemiği ve yüz şekilleri olan insanlarda çalışır (fits).

const SMILE := "gulus"
const FROWN := "cat"
const SAD := "uzul"
const BLINK := "kirp"
const EASE := 5.0                # ifadenin yerleşme hızı

## Elin duruşları: dört parmağın üç boğumunun bükümü (derece, 0 = düz), işaretten serçeye artış, başparmağın iki boğumunun
## yönü (işaret parmağı yanına, parmak ucuna, avuçtan dışarıya). "tut" modelin kendi tutuşudur; bir şey taşıyan el öyle kalır.
const GRIPS := {
	"rahat": [22.0, 27.0, 16.0, 0.22, Vector3(0.46, 0.78, -0.42), Vector3(0.26, 0.90, -0.35)],
	"acik": [6.0, 13.0, 8.0, 0.35, Vector3(0.60, 0.75, -0.28), Vector3(0.44, 0.88, -0.18)],
	"tut": [],
	"kavra": [80.0, 84.0, 50.0, 0.04, Vector3(0.38, 0.45, -0.81), Vector3(-0.30, 0.50, -0.81)],
	"yay": [62.0, 74.0, 46.0, 0.05, Vector3(0.42, 0.50, -0.76), Vector3(-0.10, 0.62, -0.78)],          # kalın kabza
	"kabza": [64.0, 72.0, 48.0, 0.03, Vector3(0.40, 0.55, -0.73), Vector3(-0.20, 0.95, -0.22)],         # başparmak kabzanın üstünden dolanır
	"yumruk": [92.0, 100.0, 62.0, 0.02, Vector3(0.45, 0.52, -0.73), Vector3(-0.35, 0.42, -0.84)],
	"kanca": [34.0, 92.0, 52.0, 0.06, Vector3(0.40, 0.66, -0.62), Vector3(0.10, 0.92, -0.38)],         # parmak uçları kirişi kancalar
	"ince": [66.0, 60.0, 30.0, 0.05, Vector3(0.55, 0.45, -0.70), Vector3(0.25, 0.72, -0.65)],
}
const HOLDING := ["bin", "bin_dortnal", "tasi", "tasi_dur", "supur", "otur_is", "uzan"]     # eli dolu hazır hareketler
const InView := preload("res://scripts/world/in_view.gd")
const FAR := 26.0                # bundan uzakta parmaklar oynatılmaz

var body: Node3D
var _meshes: Array[MeshInstance3D] = []
var _mood: Dictionary = {SMILE: 0.0, FROWN: 0.0, SAD: 0.0}
var _want: Dictionary = {SMILE: 0.0, FROWN: 0.0, SAD: 0.0}
var _shut: float = 0.0            # gözlerin kapalı tutulması 0..1
var _shut_now: float = 0.0
var _next: float = 1.5
var _blink: float = -1.0
var _bones: Dictionary = {"L": [], "R": []}      # dört parmak: [üç kemik, büküm ekseni, duruştaki bükümler, sıra]
var _thumb: Dictionary = {}                       # [üç kemik, iki boğumun duruş yönü, elin eksenleri]
var _grip: Dictionary = {"L": [], "R": []}
var _grip_want: Dictionary = {"L": "rahat", "R": "rahat"}


static func fits(sk: Skeleton3D) -> bool:
	return sk.find_bone("finger2-1_L") >= 0


func build(model: Node3D, sk: Skeleton3D) -> void:
	for mi: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
		if mi.find_blend_shape_by_name(BLINK) >= 0:
			_meshes.append(mi)
	for s: String in ["L", "R"]:
		_grip[s] = _goal(sk, s) + [0.0 if _holds(sk, s) else 1.0]
		var wrist: Vector3 = _at(sk, "wrist_" + s)
		var y: Vector3 = (_at(sk, "finger3-1_" + s) - wrist).normalized()
		var x: Vector3 = _at(sk, "finger2-1_" + s) - _at(sk, "finger5-1_" + s)
		x = (x - y * x.dot(y)).normalized()
		var hand := Basis(x, y, x.cross(y) * (1.0 if s == "L" else -1.0))
		for f in range(1, 6):
			var at: Array = range(1, 4).map(func(j: int) -> Vector3: return _at(sk, "finger%d-%d_%s" % [f, j, s]))
			var ids: Array = range(1, 4).map(func(j: int) -> int: return sk.find_bone("finger%d-%d_%s" % [f, j, s]))
			var a: Vector3 = (at[1] - at[0]).normalized()
			var b: Vector3 = (at[2] - at[1]).normalized()
			if f == 1:
				_thumb[s] = [ids, a, b, hand]
				continue
			var axis: Vector3 = a.cross(b).normalized()
			var mid: float = a.signed_angle_to(b, axis)
			_bones[s].append([ids, axis, [(at[0] - wrist).signed_angle_to(a, axis), mid, mid * 0.6], f])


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


func _holds(sk: Skeleton3D, s: String) -> bool:
	return _grip_want[s] == "tut" or _grip_want[s] == "rahat" and (sk.has_meta("dolu_" + s) or body != null and body.player != null and body.player.current_animation in HOLDING)


func _goal(sk: Skeleton3D, s: String) -> Array:
	return GRIPS["rahat" if _holds(sk, s) else _grip_want[s]].duplicate()


func snap() -> void:
	var sk: Skeleton3D = get_skeleton()
	for s: String in _grip:
		_grip[s] = _goal(sk, s) + [0.0 if _holds(sk, s) else 1.0]
	for k: String in _mood:
		_mood[k] = _want[k]
	_shut_now = _shut


func _process(delta: float) -> void:
	var k: float = 1.0 - exp(-EASE * delta)
	for m: String in _mood:
		_mood[m] = lerpf(_mood[m], _want[m], k)
	_shut_now = lerpf(_shut_now, _shut, k)
	var sk: Skeleton3D = get_skeleton()
	for s: String in _grip:
		var to: Array = _goal(sk, s) + [0.0 if _holds(sk, s) else 1.0]
		for i in 7:
			_grip[s][i] = lerp(_grip[s][i], to[i], k * 1.2 if k < 0.8 else 1.0)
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
	if not InView.sees(sk, FAR):
		return
	for s: String in _bones:
		var g: Array = _grip[s]
		var w: float = g[6]
		if w < 0.004:
			continue
		for b: Array in _bones[s]:
			var more: float = 1.0 + g[3] * (b[3] - 3.3)       # serçe parmak işaretten çok kapanır
			for j in 3:
				sk.set_bone_pose_rotation(b[0][j], Quaternion(b[1], (deg_to_rad(g[j] * more) - b[2][j]) * w))
		var t: Array = _thumb[s]
		var hand: Basis = t[3]
		var q1: Quaternion = Quaternion().slerp(Quaternion(t[1], (hand * (g[4] as Vector3)).normalized()), w)
		var q2: Quaternion = Quaternion().slerp(Quaternion((q1 * (t[2] as Vector3)).normalized(), (hand * (g[5] as Vector3)).normalized()), w)
		sk.set_bone_pose_rotation(t[0][0], q1)
		sk.set_bone_pose_rotation(t[0][1], q1.inverse() * q2 * q1)
