extends RefCounted
## Sığınak baskınının hareketleri: çömelme, çömelerek yürüme, arkadan bayıltma, bayılma, "orada!" diye gösterme.
## Kodla yazılır ve kişinin kendi iskelet ölçüsüne göre kurulur (ayaklar kaymaz, yere gömülmez).
## Kemiklerin duruş eksenleri dünya eksenleridir: x sol, y yukarı, z ileri (kaynak/insan/anim.py ile aynı).

## Oynatırken adların başına "sn/" gelir: sn/comel, sn/comel_yuru, sn/bayilt, sn/bayil, sn/goster, sn/kum.

const FPS := 24
const STEP := 0.34                 # çömelerek adımın yarısı (m)
const STEP_TIME := 0.90            # folk_body.WALK_SPEED ile aynı hıza denk gelir
const LOW := 0.70                  # çömelince kalça yüksekliği (ayaktakinin oranı)

var _sk: Skeleton3D
var _j: Dictionary = {}            # kemik -> duruş yeri
var _hip: float


static func teach(sk: Skeleton3D, p: AnimationPlayer) -> void:
	if p.has_animation_library("sn"):
		return
	var lib := AnimationLibrary.new()              # modelin kendi kitaplığı ortaktır: oraya eklenirse başkası döngüye alır
	p.add_animation_library("sn", lib)
	var m := new()
	m._sk = sk
	for i in sk.get_bone_count():
		m._j[sk.get_bone_name(i)] = sk.get_bone_global_rest(i).origin
	m._hip = m._j["root"].y
	var node: Node = p.get_node(p.root_node)
	var path: String = str(node.get_path_to(sk))
	for a: Array in [["comel", 4.0, m._crouch, true], ["comel_yuru", STEP_TIME, m._creep, true], ["bayilt", 1.7, m._choke, false],
			["bayil", 1.9, m._faint, false], ["goster", 1.5, m._point, false], ["kum", 1.5, m._sand, false]]:
		lib.add_animation(a[0], m._record(path, a[1], a[2], a[3]))


func _record(path: String, dur: float, pose: Callable, loop: bool) -> Animation:
	var an := Animation.new()
	an.length = dur
	an.loop_mode = Animation.LOOP_LINEAR if loop else Animation.LOOP_NONE
	var n: int = int(ceilf(dur * FPS))
	var tracks: Dictionary = {}
	for b: String in _j:
		tracks[b] = an.add_track(Animation.TYPE_ROTATION_3D)
		an.track_set_path(tracks[b], NodePath(path + ":" + b))
	var root: int = an.add_track(Animation.TYPE_POSITION_3D)
	an.track_set_path(root, NodePath(path + ":root"))
	for i in n + 1:
		var x: float = float(i) / n
		var p: Dictionary = pose.call(0.0 if loop and i == n else x)
		for b: String in _j:
			an.rotation_track_insert_key(tracks[b], x * dur, p.get(b, Quaternion.IDENTITY))
		an.position_track_insert_key(root, x * dur, p["at"])
	return an


# ---------------------------------------------------------------- yardımcılar

static func _q(axis: Vector3, deg: float) -> Quaternion:
	return Quaternion(axis, deg_to_rad(deg))


static func _wave(x: float, k: float = 1.0, p: float = 0.0) -> float:
	return sin(TAU * (x * k + p))


## a..b arasında 0'dan 1'e yumuşak geçiş.
static func _in(x: float, a: float, b: float) -> float:
	return smoothstep(a, b, x)


func _arm(s: String) -> Vector3:
	return (_j["wrist_" + s] - _j["upperarm01_" + s]).normalized()


## Kolu aşağı sarkıtır: out yana, fwd öne derece.
func _down(s: String, out: float = 9.0, fwd: float = 2.0) -> Quaternion:
	var side: float = 1.0 if s == "L" else -1.0
	return Quaternion(_arm(s), Vector3(side * sin(deg_to_rad(out)), -cos(deg_to_rad(out)), sin(deg_to_rad(fwd))).normalized())


func _flex(s: String, deg: float, inw: float = 0.0) -> Quaternion:
	var side: float = 1.0 if s == "L" else -1.0
	return Quaternion(_arm(s).cross(Vector3.BACK).normalized(), deg_to_rad(deg)) * Quaternion(_arm(s), deg_to_rad(inw * side))


static func _pitch(v: Vector3) -> float:
	return atan2(-v.z, -v.y)


## Bacağı, ayak bileği verilen yere (öne z, yerden lift) değecek biçimde büker. Ayak tabanı tilt kadar eğilir (0 = düz).
func _leg(p: Dictionary, s: String, z: float, lift: float, tilt: float = 0.0, out: float = 5.0) -> void:
	var root: Quaternion = p.get("root", Quaternion.IDENTITY)
	var hip: Vector3 = p["at"] + root * (_j["upperleg01_" + s] - _j["root"])
	var thigh: Vector3 = _j["lowerleg01_" + s] - _j["upperleg01_" + s]
	var shin: Vector3 = _j["foot_" + s] - _j["lowerleg01_" + s]
	var to := Vector3(0, _j["foot_" + s].y + lift - hip.y, z + _j["foot_" + s].z - hip.z)
	var a: float = Vector2(thigh.y, thigh.z).length()
	var b: float = Vector2(shin.y, shin.z).length()
	var d: float = clampf(to.length(), absf(a - b) + 0.02, a + b - 0.004)
	var line: float = _pitch(to)
	var up: float = line - acos(clampf((a * a + d * d - b * b) / (2.0 * a * d), -1.0, 1.0)) - _pitch(thigh)
	var low: float = line + acos(clampf((b * b + d * d - a * a) / (2.0 * b * d), -1.0, 1.0)) - _pitch(shin)
	var side: float = 1.0 if s == "L" else -1.0
	var open := _q(Vector3.UP, side * out)                         # dizler hafif dışa
	var u: Quaternion = root.inverse() * open * Quaternion(Vector3.RIGHT, up)
	p["upperleg01_" + s] = u
	p["lowerleg01_" + s] = Quaternion(Vector3.RIGHT, low - up)
	p["foot_" + s] = Quaternion(Vector3.RIGHT, -low) * _q(Vector3.RIGHT, tilt)


func _arms(p: Dictionary, s: String, fwd: float, out: float, bend: float, inw: float) -> void:
	p["upperarm01_" + s] = _q(Vector3.RIGHT, -fwd) * _down(s, out)
	p["lowerarm01_" + s] = _flex(s, bend, inw)


func _lean(p: Dictionary, deg: float, look: float) -> void:
	p["root"] = _q(Vector3.RIGHT, deg * 0.35)
	p["spine04"] = _q(Vector3.RIGHT, deg * 0.25)
	p["spine02"] = _q(Vector3.RIGHT, deg * 0.40)
	p["neck01"] = _q(Vector3.RIGHT, -deg * 0.35 + look)
	p["head"] = _q(Vector3.RIGHT, -deg * 0.40)


# ---------------------------------------------------------------- hareketler

func _crouch(x: float) -> Dictionary:
	var p: Dictionary = {"at": Vector3(0, _hip * LOW + 0.006 * _wave(x, 2), -0.10)}
	_lean(p, 38.0 + 1.2 * _wave(x, 2), 3.0)
	p["head"] = p["head"] * _q(Vector3.UP, 7.0 * _wave(x))
	_leg(p, "L", 0.17, 0.0)
	_leg(p, "R", -0.21, 0.045, 24.0)
	_arms(p, "L", 34.0, 12.0, 52.0, 18.0)
	_arms(p, "R", 20.0, 14.0, 62.0, 24.0)
	return p


func _creep(x: float) -> Dictionary:
	var p: Dictionary = {"at": Vector3(0, _hip * LOW + 0.012 * _wave(x, 2, 0.1), -0.06)}
	_lean(p, 40.0, 3.0)
	p["root"] = _q(Vector3.UP, 5.0 * cos(TAU * x)) * p["root"]
	p["spine02"] = p["spine02"] * _q(Vector3.UP, -8.0 * cos(TAU * x))
	for s: String in ["L", "R"]:
		var u: float = fposmod(x + (0.0 if s == "L" else 0.5), 1.0)
		if u < 0.6:                                                # basan ayak: yerde düz geri gider
			_leg(p, s, lerpf(STEP, -STEP, u / 0.6), 0.05 * _in(u, 0.45, 0.6), 22.0 * _in(u, 0.42, 0.6))
		else:
			var k: float = (u - 0.6) / 0.4
			_leg(p, s, lerpf(-STEP, STEP, smoothstep(0.0, 1.0, k)), 0.05 * (1.0 - k) + 0.10 * sin(PI * k), lerpf(22.0, -10.0, k) * (1.0 - _in(k, 0.8, 1.0)))
		var c: float = cos(TAU * u)
		_arms(p, s, 26.0 - 13.0 * c, 13.0, 56.0 - 6.0 * c, 20.0)
	return p


## Arkadan sarılır, kısa bir an sıkar, sonra adamı yavaşça yere bırakır.
func _choke(x: float) -> Dictionary:
	var up: float = _in(x, 0.0, 0.16)
	var hold: float = up * (1.0 - _in(x, 0.62, 0.92))
	var sink: float = _in(x, 0.42, 0.78)
	var p: Dictionary = {"at": Vector3(0, _hip * lerpf(LOW, 0.95, up * (1.0 - sink)), lerpf(-0.10, -0.02, up))}
	_lean(p, lerpf(38.0, 10.0, up) + 30.0 * sink * up - 6.0 * _in(x, 0.16, 0.3) * (1.0 - sink), 3.0)
	_leg(p, "L", 0.17, 0.0)
	_leg(p, "R", -0.21, 0.045, 24.0)
	var shake: float = 1.5 * _wave(x, 9) * hold * (1.0 - sink)
	_arms(p, "R", lerpf(20.0, 84.0 - 26.0 * sink, hold) + shake, lerpf(14.0, 6.0, hold), lerpf(62.0, 78.0, hold), lerpf(24.0, 74.0, hold))
	_arms(p, "L", lerpf(34.0, 74.0 - 24.0 * sink, hold) + shake, lerpf(12.0, 8.0, hold), lerpf(52.0, 70.0, hold), lerpf(18.0, 58.0, hold))
	return p


## Önce ellerini boynuna götürür, sonra dizleri çözülür ve yan yatar. Son kare: uyur gibi yerde.
func _faint(x: float) -> Dictionary:
	var grab: float = _in(x, 0.04, 0.16) * (1.0 - _in(x, 0.38, 0.55))
	var fold: float = _in(x, 0.36, 0.72)
	var tip: float = _in(x, 0.60, 0.96)
	var down: float = lerpf(_hip * lerpf(0.985, 0.42, fold), 0.17, tip)
	var p: Dictionary = {"at": Vector3(-0.16 * tip, down, 0.05 * grab - 0.10 * fold)}
	_lean(p, -7.0 * grab + 24.0 * fold * (1.0 - tip) + 14.0 * tip, 0.0)
	if tip < 0.02:
		_leg(p, "L", 0.05, 0.0)
		_leg(p, "R", -0.07, 0.03 * fold, 20.0 * fold)
	else:                                                          # yere değen dizler, sonra yana devrilen beden
		var q: Dictionary = p.duplicate()
		_leg(q, "L", 0.05, 0.0)
		_leg(q, "R", -0.07, 0.03, 20.0)
		for s: String in ["L", "R"]:
			var bend: float = 46.0 if s == "L" else 22.0
			p["upperleg01_" + s] = q["upperleg01_" + s].slerp(_q(Vector3.RIGHT, -bend), tip)
			p["lowerleg01_" + s] = q["lowerleg01_" + s].slerp(_q(Vector3.RIGHT, bend * 1.5), tip)
			p["foot_" + s] = q["foot_" + s].slerp(_q(Vector3.RIGHT, 25.0), tip)
	p["root"] = _q(Vector3.BACK, 84.0 * tip) * p["root"]
	p["head"] = p["head"] * _q(Vector3.RIGHT, 26.0 * fold * (1.0 - tip)) * _q(Vector3.BACK, 16.0 * tip)
	_arms(p, "R", lerpf(4.0, 62.0, grab) + 34.0 * tip, 9.0, lerpf(16.0, 118.0, grab) + 30.0 * tip, 40.0 * grab)
	_arms(p, "L", lerpf(4.0, 58.0, grab) + 58.0 * tip, 9.0, lerpf(16.0, 114.0, grab) + 18.0 * tip, 40.0 * grab)
	return p


## Çömelmişken iki avuç kum alıp öne savurur.
func _sand(x: float) -> Dictionary:
	var p: Dictionary = _crouch(0.0)
	var dip: float = _in(x, 0.0, 0.28) * (1.0 - _in(x, 0.40, 0.56))
	var toss: float = _in(x, 0.42, 0.58) * (1.0 - _in(x, 0.78, 1.0))
	p["at"] = Vector3(0, _hip * (LOW - 0.10 * dip + 0.10 * toss), -0.10 + 0.05 * toss)
	_lean(p, 38.0 + 26.0 * dip - 22.0 * toss, 3.0)
	_leg(p, "L", 0.17, 0.0)
	_leg(p, "R", -0.21, 0.045, 24.0)
	for s: String in ["L", "R"]:
		_arms(p, s, 30.0 + 12.0 * dip + 52.0 * toss, 12.0, 54.0 - 30.0 * dip - 22.0 * toss, 26.0)
	return p


## Kayra'yı gösterip seslenir.
func _point(x: float) -> Dictionary:
	var k: float = _in(x, 0.0, 0.16) * (1.0 - _in(x, 0.86, 1.0))
	var p: Dictionary = {"at": Vector3(0, _hip * lerpf(0.99, 0.95, k), 0.03 * k)}
	_lean(p, 13.0 * k, 0.0)
	p["spine02"] = p["spine02"] * _q(Vector3.UP, 14.0 * k)
	p["head"] = p["head"] * _q(Vector3.UP, -12.0 * k)
	p["jaw"] = _q(Vector3.RIGHT, 9.0 * k * absf(_wave(x, 3)))
	_leg(p, "L", 0.16 * k, 0.0)
	_leg(p, "R", -0.12 * k, 0.0)
	_arms(p, "R", lerpf(2.0, 88.0, k), 9.0, lerpf(16.0, 8.0, k), 0.0)
	_arms(p, "L", lerpf(2.0, 16.0, k), lerpf(9.0, 20.0, k), lerpf(16.0, 60.0, k), 10.0)
	return p
