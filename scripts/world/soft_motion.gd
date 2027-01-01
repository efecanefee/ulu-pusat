extends "res://scripts/world/arm_reach.gd"
## İnsanın hazır hareketlerini canlandıran ortak katman (folk_body.gd her insana ekler):
##  - gövde, kol ve bilek yay gibi biraz geriden gelir, duruşlar arasında sert geçiş olmaz;
##  - ayakta ağırlık bir bacaktan öbürüne geçer, basan ayak yerinde kalır, dönünce adım atılır;
##  - hızlanınca ve dönünce gövde yatar;
##  - konuşurken her seferinde başka el hareketi yapılır, söz vurgusunda el ve baş birlikte iner.
## Kemiklerin duruş eksenleri dünya eksenleridir: x sol, y yukarı, z ileri.

const InView := preload("res://scripts/world/in_view.gd")
const FAR := 24.0                     # bundan uzakta yalnızca hazır hareket oynar
const STANDING := ["dur", "konus", "dinle", "nobet", "tasi_dur", "selam", "el_salla"]
const WALKING := ["yuru", "kos", "tasi"]
## Yay hızı (Hz) ve sönümü: uca doğru yavaşlar, böylece el dirsekten, dirsek omuzdan sonra gelir.
const SPRINGS := {"spine04": [5.5, 0.9], "spine02": [4.6, 0.8], "neck01": [4.6, 0.85], "head": [4.0, 0.8],
	"clavicle_L": [4.6, 0.8], "clavicle_R": [4.6, 0.8], "upperarm01_L": [3.7, 0.72], "upperarm01_R": [3.7, 0.72],
	"lowerarm01_L": [3.0, 0.66], "lowerarm01_R": [3.0, 0.66], "wrist_L": [2.5, 0.6], "wrist_R": [2.5, 0.6]}
## El hareketleri: [öne, içe, yana, dirsek, avuç (- yukarı bakar), bilek]; sonraki sayı 2 ise iki elle, son sayı omuz kalkışı.
const GESTURES := {
	"ac": [[22.0, -6.0, 11.0, 56.0, -46.0, 10.0], 1, 0.0],
	"anlat": [[26.0, 8.0, 8.0, 60.0, -14.0, 4.0], 1, 0.0],
	"gogus": [[26.0, 26.0, 16.0, 78.0, 14.0, -8.0], 1, 0.0],
	"uzak": [[48.0, -14.0, 12.0, 24.0, -16.0, 8.0], 1, 0.0],
	"omuz": [[8.0, -14.0, 12.0, 60.0, -56.0, 12.0], 2, 5.0],
	"iki": [[22.0, 8.0, 11.0, 58.0, -20.0, 5.0], 2, 0.0],
	"kucuk": [[8.0, 4.0, 9.0, 42.0, -24.0, 8.0], 1, 0.0],
}

var body: Node3D
static var on: bool = true             # kapatılınca yalnızca hazır hareketler oynar
var _b: Dictionary = {}               # kemik adı -> sıra
var _q: Dictionary = {}               # yayların şimdiki dönüşü
var _w: Dictionary = {}               # yayların açısal hızı
var _t: float = randf() * 100.0
var _own: float = randf_range(0.85, 1.15)          # herkesin temposu biraz ayrıdır
var _awake: bool = false
var _loose: bool = false
var _last: Transform3D
var _pace: float = 0.0
var _push: float = 0.0
var _bank: float = 0.0
# ayaklar
var _plant: float = 0.0
var _feet: Dictionary = {"L": Transform3D(), "R": Transform3D()}         # yerdeki ayak (dünya)
var _from: Dictionary = {}
var _aim: Dictionary = {}                          # adımın basacağı yer; adımın yarısından sonra değişmez
var _swing: Dictionary = {"L": -1.0, "R": -1.0}
var _side: float = 1.0 if randf() < 0.5 else -1.0  # ağırlığın olduğu bacak (1 = sol)
var _hip: float = 0.0
var _until: float = randf_range(3.0, 9.0)
# konuşma
var _arms: Dictionary = {"L": [0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0], "R": [0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0]}      # son sayı: hareketin payı
var _armv: Dictionary = {"L": [0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0], "R": [0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0]}
var _goal: Dictionary = {"L": [], "R": []}
var _hold: float = 0.0
var _rest: float = 0.0
var _beat: float = 9.0
var _shrug: float = 0.0
var _was: String = ""


func wake() -> void:
	_awake = false


func _process_modification_with_delta(delta: float) -> void:
	var sk: Skeleton3D = get_skeleton()
	if sk == null or body == null or not on:
		return
	if not InView.sees(sk, minf(FAR, InView.reach)):
		_awake = false
		return
	if _b.is_empty():
		for i in sk.get_bone_count():
			_b[sk.get_bone_name(i)] = i
	var now: Transform3D = sk.global_transform
	if not _awake or now.origin.distance_to(_last.origin) > 0.8:         # yeni göründü ya da başka yere kondu
		_start(sk, now)
	var dt: float = clampf(delta, 0.0, 0.05)
	_t += dt * _own
	var clip: String = body.player.current_animation
	if body.real and body.real.weight > 0.02:            # yürüyüş ve duruş gerçek kayıttan geliyor: yalnızca konuşan eller eklenir
		_speech(sk, dt, clip == "konus", false)
		_plant = 0.0
		_last = now
		_loose = true
		return
	if _loose:
		_loose = false
		_start(sk, now)
	var stand: bool = clip in STANDING
	var walk: bool = clip in WALKING
	var sit: bool = clip.begins_with("otur")
	var loose: float = 1.0 if stand or sit else 0.6 if walk else 0.0
	if loose > 0.0:
		_live(sk, loose, walk)
	if clip == "konus" or clip == "otur_konus":
		_rest_arms(sk, clip)
	_speech(sk, dt, clip == "konus" or clip == "otur_konus", sit)
	_sway(sk, dt, now, walk)
	if stand and _plant > 0.0:
		_shift(sk, dt)
	_springs(sk, dt, 1.0 if stand or sit or clip == "yuru" else 1.7 if walk else 3.0)
	_ground(sk, dt, now, stand)
	_last = now


func _start(sk: Skeleton3D, now: Transform3D) -> void:
	_awake = true
	_last = now
	_pace = body.speed
	_push = 0.0
	_bank = 0.0
	_plant = 0.0
	_was = ""
	_q.clear()
	_w.clear()
	for b: String in SPRINGS:
		_q[b] = sk.get_bone_pose_rotation(_b[b])
		_w[b] = Vector3.ZERO
	for s: String in ["L", "R"]:
		_feet[s] = now * sk.get_bone_global_pose(_b["foot_" + s])
		_swing[s] = -1.0


# ---------------------------------------------------------------- küçük yardımcılar

static func _deg(axis: Vector3, d: float) -> Quaternion:
	return Quaternion(axis, deg_to_rad(d))


## Düzensiz, yavaş salınım (-1..1); k her kemik için ayrı sayı.
func _drift(k: float, rate: float = 1.0) -> float:
	var t: float = _t * rate
	return 0.5 * sin(t * 0.73 + k * 1.7) + 0.32 * sin(t * 1.31 + k * 4.1) + 0.18 * sin(t * 2.17 + k * 2.3)


## Kemiğin hareketteki dönüşüne ekler (üst kemiğin eksenlerinde).
func _add(sk: Skeleton3D, b: String, q: Quaternion) -> void:
	sk.set_bone_pose_rotation(_b[b], q * sk.get_bone_pose_rotation(_b[b]))


## Bileği kolun kendi çevresinde döndürür; yarısını ön kol taşır.
func _twist(sk: Skeleton3D, s: String, d: float) -> void:
	var q := Quaternion(_bone_dir(sk, "lowerarm01_" + s, "wrist_" + s).normalized(), deg_to_rad(d * (0.5 if s == "L" else -0.5)))
	for b: String in ["lowerarm01_" + s, "wrist_" + s]:
		sk.set_bone_pose_rotation(_b[b], sk.get_bone_pose_rotation(_b[b]) * q)


func _bone_dir(sk: Skeleton3D, a: String, b: String) -> Vector3:
	return sk.get_bone_global_rest(_b[b]).origin - sk.get_bone_global_rest(_b[a]).origin


# ---------------------------------------------------------------- katmanlar

## Kimse taş gibi durmaz: gövde, baş ve kollar azıcık kımıldar.
func _live(sk: Skeleton3D, k: float, walk: bool) -> void:
	_add(sk, "spine02", _deg(Vector3.RIGHT, 0.9 * k * _drift(1.0)) * _deg(Vector3.UP, 1.6 * k * _drift(2.0)))
	_add(sk, "neck01", _deg(Vector3.BACK, 1.2 * k * _drift(3.0)))
	_add(sk, "head", _deg(Vector3.UP, 2.6 * k * _drift(4.0, 1.3)) * _deg(Vector3.RIGHT, 1.6 * k * _drift(5.0, 1.2)))
	var i: float = 6.0
	for s: String in ["L", "R"]:
		_add(sk, "upperarm01_" + s, _deg(Vector3.RIGHT, 2.2 * k * _drift(i)) * _deg(Vector3.BACK, 1.0 * k * _drift(i + 1.0)))
		_add(sk, "lowerarm01_" + s, _deg(Vector3.RIGHT, 2.4 * k * _drift(i + 2.0)))
		if not walk:
			if not _busy(sk, s):                             # boş el yanda dururken başparmak öne bakar
				_twist(sk, s, -30.0 * k)
			_add(sk, "wrist_" + s, _deg(Vector3.BACK, 4.0 * k * _drift(i + 3.0)) * _deg(Vector3.RIGHT, 3.0 * k * _drift(i + 4.0)))
		i += 5.0


## Konuşma hareketindeki tekrar eden kol sallamanın yerine duruşun kendi kolları gelir; el hareketleri _speech'te eklenir.
func _rest_arms(sk: Skeleton3D, clip: String) -> void:
	var from: String = body.idle if body.player.has_animation(body.idle) and body.idle != clip else "dur"
	if clip == "otur_konus" and not from.begins_with("otur"):
		from = "otur"
	var a: Animation = body.player.get_animation(from)
	var at: float = fmod(_t, a.length)
	for s: String in ["L", "R"]:
		for b: String in ["clavicle_", "upperarm01_", "lowerarm01_", "wrist_"]:
			var tr: int = _track(sk, a, b + s)
			sk.set_bone_pose_rotation(_b[b + s], a.rotation_track_interpolate(tr, at) if tr >= 0 else Quaternion.IDENTITY)


var _tracks: Dictionary = {}
func _track(_sk: Skeleton3D, a: Animation, bone: String) -> int:
	var key: String = str(a.get_instance_id()) + bone
	if not _tracks.has(key):
		_tracks[key] = -1
		for i in a.get_track_count():
			if a.track_get_type(i) == Animation.TYPE_ROTATION_3D and str(a.track_get_path(i)).get_slice(":", 1) == bone:
				_tracks[key] = i
				break
	return _tracks[key]


func _busy(sk: Skeleton3D, s: String) -> bool:
	return sk.has_meta("dolu_" + s)


## Elini kullanarak konuşur: hareket seç, tut, vurgula, bazen dinlendir. Dolu el (mızrak, meşale) kımıldamaz.
func _speech(sk: Skeleton3D, dt: float, talking: bool, sit: bool) -> void:
	_beat += dt
	if not talking:
		if body.face and _was != "":
			for s: String in ["L", "R"]:
				if not _busy(sk, s):
					body.face.grip(s, "rahat")
			_was = ""
		_goal["L"] = []
		_goal["R"] = []
		_hold = 0.0
		_rest = randf_range(0.0, 0.35)
	else:
		_hold -= dt
		if _hold <= 0.0 and not (_goal["L"].is_empty() and _goal["R"].is_empty()) and randf() < 0.45:
			_goal["L"] = []
			_goal["R"] = []
			_rest = randf_range(0.5, 1.5)
		elif _hold <= 0.0:
			_rest -= dt
			if _rest <= 0.0:
				_next(sk)
		elif _beat > 0.75 and randf() < dt * 0.9:
			_beat = 0.0
	var pulse: float = sin(PI * minf(_beat / 0.42, 1.0)) if _beat < 0.42 else 0.0
	for s: String in ["L", "R"]:
		var p: Array = _arms[s]
		var v: Array = _armv[s]
		var g: Array = _goal[s]
		if p[6] < 0.03 and not g.is_empty():
			for i in 6:
				p[i] = g[i]
				v[i] = 0.0
		var om: float = TAU * (1.05 if g.is_empty() else 1.45)
		for i in 7:
			var to: float = p[i] if g.is_empty() and i < 6 else (0.0 if g.is_empty() else (1.0 if i == 6 else g[i]))
			v[i] += ((to - p[i]) * om * om - 2.0 * om * v[i]) * dt
			p[i] += v[i] * dt
		var w: float = clampf(p[6], 0.0, 1.0)
		if w < 0.004:
			continue
		var k: float = 1.0 if s == "L" else -1.0
		var arm: Vector3 = _bone_dir(sk, "upperarm01_" + s, "wrist_" + s).normalized()
		var out: float = deg_to_rad(p[2] + (3.0 if sit else 0.0))
		var down := Quaternion(arm, Vector3(k * sin(out), -cos(out), 0.04).normalized())
		var up: Quaternion = _deg(Vector3.UP, -k * p[1]) * _deg(Vector3.RIGHT, -p[0] - (8.0 if sit else 0.0) + 3.0 * pulse) * down
		var low: Quaternion = Quaternion(arm.cross(Vector3.BACK).normalized(), deg_to_rad(p[3] - 9.0 * pulse)) * Quaternion(arm, deg_to_rad(p[4] * 0.6 * k))
		var hand: Quaternion = Quaternion(arm, deg_to_rad(p[4] * 0.4 * k)) * _deg(Vector3.BACK, k * (p[5] - 10.0 * pulse))
		for e: Array in [["upperarm01_", up], ["lowerarm01_", low], ["wrist_", hand]]:
			var i: int = _b[e[0] + s]
			sk.set_bone_pose_rotation(i, sk.get_bone_pose_rotation(i).slerp(e[1], w))
		_add(sk, "clavicle_" + s, _deg(Vector3.BACK, k * (_shrug + 1.5) * w))
	if talking:
		_add(sk, "head", _deg(Vector3.RIGHT, 3.4 * pulse))
		_add(sk, "spine02", _deg(Vector3.RIGHT, 1.3 * pulse + 1.2))


func _next(sk: Skeleton3D) -> void:
	var names: Array = GESTURES.keys()
	names.erase(_was)
	_was = names.pick_random()
	var g: Array = GESTURES[_was]
	var free: Array = ["L", "R"].filter(func(s: String) -> bool: return not _busy(sk, s))
	_hold = randf_range(1.1, 2.6)
	_rest = 0.0
	_beat = -0.25
	_shrug = g[2]
	if free.is_empty():
		return
	var first: String = free[0] if free.size() == 1 else ("R" if randf() < 0.66 else "L")
	for s: String in ["L", "R"]:
		if body.face and s in free:
			body.face.grip(s, "acik" if _was in ["ac", "omuz", "uzak"] and (s == first or g[1] == 2) else "rahat")
		if s == first or (g[1] == 2 and s in free):
			_goal[s] = g[0].map(func(x: float) -> float: return x * randf_range(0.86, 1.14))
		else:
			_goal[s] = []


## Hızlanırken öne, yavaşlarken geriye; dönerken içe yatar.
func _sway(sk: Skeleton3D, dt: float, now: Transform3D, walk: bool) -> void:
	if dt <= 0.0:
		return
	var pace: float = lerpf(_pace, body.speed, 1.0 - exp(-7.0 * dt))
	_push = lerpf(_push, clampf((pace - _pace) / dt, -5.0, 5.0), 1.0 - exp(-6.0 * dt))
	_pace = pace
	var turn: float = wrapf(now.basis.get_euler().y - _last.basis.get_euler().y, -PI, PI) / dt
	_bank = lerpf(_bank, clampf(turn * body.speed, -4.0, 4.0) if walk else 0.0, 1.0 - exp(-5.0 * dt))
	if absf(_push) > 0.02 or absf(_bank) > 0.02:
		_add(sk, "spine04", _deg(Vector3.RIGHT, _push * 1.7) * _deg(Vector3.BACK, -_bank * 1.5))
		_add(sk, "head", _deg(Vector3.RIGHT, -_push * 1.1) * _deg(Vector3.BACK, _bank * 1.0))


## Ağırlık bir bacağa biner: kalça o yana kayar, omuzlar ters yana yatar.
func _shift(sk: Skeleton3D, dt: float) -> void:
	_until -= dt
	if _until <= 0.0:
		_until = randf_range(5.0, 13.0)
		_side = -_side
	_hip = lerpf(_hip, _side, 1.0 - exp(-1.9 * dt))
	var k: float = _hip * _plant
	_add(sk, "spine04", _deg(Vector3.BACK, -3.4 * k))
	_add(sk, "spine02", _deg(Vector3.BACK, 1.9 * k) * _deg(Vector3.UP, -1.6 * k))
	_add(sk, "neck01", _deg(Vector3.BACK, 0.8 * k))


func _springs(sk: Skeleton3D, dt: float, stiff: float) -> void:
	var parts: int = maxi(1, ceili(dt * stiff * 60.0))
	var h: float = dt / parts
	for b: String in SPRINGS:
		var to: Quaternion = sk.get_bone_pose_rotation(_b[b])
		var q: Quaternion = _q[b]
		var w: Vector3 = _w[b]
		var om: float = TAU * SPRINGS[b][0] * stiff
		for i in parts:
			var e: Quaternion = to * q.inverse()
			if e.w < 0.0:
				e = -e
			var v := Vector3(e.x, e.y, e.z)
			var l: float = v.length()
			var err: Vector3 = v * (2.0 * atan2(l, e.w) / l) if l > 1e-6 else Vector3.ZERO
			w += (err * om * om - w * 2.0 * SPRINGS[b][1] * om) * h
			var step: float = w.length() * h
			if step > 1e-7:
				q = (Quaternion(w.normalized(), step) * q).normalized()
		_q[b] = q
		_w[b] = w
		sk.set_bone_pose_rotation(_b[b], q)


# ---------------------------------------------------------------- ayaklar

## Ayakta dururken ayaklar yere basılı kalır; gövde dönünce ya da ağırlık değişince sırayla adım atılır.
func _ground(sk: Skeleton3D, dt: float, now: Transform3D, stand: bool) -> void:
	_plant = move_toward(_plant, 1.0 if stand else 0.0, dt * (5.0 if stand else 6.0))
	var pose: Dictionary = {}
	for s: String in ["L", "R"]:
		pose[s] = sk.get_bone_global_pose(_b["foot_" + s])
	if not stand:
		if _plant <= 0.0:
			for s: String in ["L", "R"]:
				_feet[s] = now * pose[s]
				_swing[s] = -1.0
			return
	var want: Dictionary = {}
	var off: Dictionary = {}
	for s: String in ["L", "R"]:
		var k: float = 1.0 if s == "L" else -1.0
		var free: float = 0.5 - 0.5 * _side * k                       # 1 = boşta duran bacak
		var p: Transform3D = pose[s]
		p.basis = Basis(Vector3.UP, k * deg_to_rad(9.0 * free)) * p.basis
		p.origin += Vector3(k * (0.022 * free - 0.022), 0.0, 0.075 * free - 0.02)
		want[s] = now * p
		var d: Vector3 = want[s].origin - _feet[s].origin
		off[s] = Vector2(d.x, d.z).length() / 0.075 + absf(_yaw(want[s].basis, _feet[s].basis)) / 0.30
	if stand and _swing["L"] < 0.0 and _swing["R"] < 0.0:
		var s: String = "L" if off["L"] > off["R"] else "R"
		if off[s] > 1.0:
			_swing[s] = 0.0
			_from[s] = _feet[s]
			_aim[s] = want[s]
	var lift: Dictionary = {"L": 0.0, "R": 0.0}
	for s: String in ["L", "R"]:
		if _swing[s] >= 0.0:
			_swing[s] += dt / (0.40 if off[s] < 2.5 else 0.27)
			var u: float = clampf(_swing[s], 0.0, 1.0)
			var e: float = u * u * (3.0 - 2.0 * u)
			if u < 0.55:
				_aim[s] = want[s]
			_feet[s] = Transform3D(Basis(_from[s].basis.get_rotation_quaternion().slerp(_aim[s].basis.get_rotation_quaternion(), e)), _from[s].origin.lerp(_aim[s].origin, e))
			lift[s] = sin(PI * u)
			if u >= 1.0:
				_swing[s] = -1.0
	# kalça: ağırlığın olduğu yana kayar, ayakların baktığı yöne biraz döner
	var back: Transform3D = now.affine_inverse()
	var turn: float = clampf(0.5 * (_yaw(_feet["L"].basis, want["L"].basis) + _yaw(_feet["R"].basis, want["R"].basis)), -0.9, 0.9) * 0.5 * _plant
	var root: Transform3D = sk.get_bone_global_pose(_b["root"])
	root.origin += Vector3(0.030 * _hip, -0.010 - 0.004 * absf(_hip), 0.0) * _plant
	root.basis = Basis(Vector3.UP, turn) * Basis(Vector3.BACK, deg_to_rad(2.6) * _hip * _plant) * root.basis
	sk.set_bone_global_pose(_b["root"], root)
	if absf(turn) > 0.002:
		_add(sk, "spine02", Quaternion(Vector3.UP, -turn))
	for s: String in ["L", "R"]:
		var foot: Transform3D = back * _feet[s]
		foot.origin.y = pose[s].origin.y + 0.045 * lift[s]
		foot.basis = Basis(Quaternion(Vector3.RIGHT, 0.24 * lift[s])) * foot.basis.orthonormalized()
		_leg(sk, s, pose[s].interpolate_with(foot, _plant))


## b'den a'ya yatay dönüş.
func _yaw(a: Basis, b: Basis) -> float:
	return wrapf(atan2(a.z.x, a.z.z) - atan2(b.z.x, b.z.z), -PI, PI)


## Ayak bileğini verilen yere getiren kalça ve diz.
func _leg(sk: Skeleton3D, s: String, foot: Transform3D) -> void:
	var u: int = _b["upperleg01_" + s]
	var l: int = _b["lowerleg01_" + s]
	var hip: Vector3 = sk.get_bone_global_pose(u).origin
	var thigh: Vector3 = _bone_dir(sk, "upperleg01_" + s, "lowerleg01_" + s)
	var shin: Vector3 = _bone_dir(sk, "lowerleg01_" + s, "foot_" + s)
	var a: float = thigh.length()
	var b: float = shin.length()
	var d: Vector3 = foot.origin - hip
	var c: float = clampf(d.length(), 0.1, a + b - 0.002)
	d = d.normalized()
	var front: Vector3 = (foot.basis.z * Vector3(1, 0, 1)).normalized() + Vector3.BACK * 0.6
	var k: float = (a * a + c * c - b * b) / (2.0 * c)
	var pole: Vector3 = (front - d * front.dot(d)).normalized()
	var knee: Vector3 = hip + d * k + pole * sqrt(maxf(0.0, a * a - k * k))
	var end: Vector3 = hip + d * c
	sk.set_bone_global_pose(u, Transform3D(_turn(thigh, Vector3.BACK, knee - hip, pole), hip))
	sk.set_bone_global_pose(l, Transform3D(_turn(shin, Vector3.BACK, end - knee, pole), knee))
	sk.set_bone_global_pose(_b["foot_" + s], Transform3D(foot.basis, end))
