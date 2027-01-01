extends SkeletonModifier3D
## Gerçek insan kayıtlarından yürüme, koşma, kalkma, durma, dönme. Hazır bir döngü oynatmaz: kişinin nereye,
## ne hızla gideceğine bakar, binlerce kayıt karesi içinden duruşu ve gidişi en çok uyan yere geçer (hareket eşleme).
## Geçişte eski duruşla yenisinin farkı yumuşakça söner; basan ayak yere kilitlenir.
## Kullanımı (folk_body.gd): her karede `step()`; kişinin kendisi oyunun verdiği yerde kalır, modeli ona ayak uydurur.

const Db := preload("res://scripts/world/motion_db.gd")
const FILE := "res://assets/world/insan/hareket/yuruyus.res"
const FPS := 30.0
const AHEAD := [0.3333, 0.6667, 1.0]
const SEARCH := 0.10                  # bu kadar saniyede bir yeniden bakar
const STRIDE := 2                     # aramada kayıtların her ikinci karesine bakar
const STAY := 0.35                    # oynayan kaydı bırakmak için yenisi bu kadar daha iyi olmalı
const MELT := 0.11                    # geçiş farkının yarıya inme süresi
const TURN := 0.16                    # yönün istenen yöne yarılanma süresi
const SOLE_TOE := 0.12                # bilekten ayak ucuna
const CROUCH_DROP := 0.17

static var _db: Db

var body: Node3D
var model: Node3D
var going := Vector3.ZERO             # istenen hız (dünya, m/sn)
var facing: float = 0.0               # istenen yön (dünya)
var crouch: bool = false
var frame: float = 0.0
var _clip: int = 0
var _vel := Vector3.ZERO
var _acc := Vector3.ZERO
var _yaw: float = 0.0
var _yaw_v: float = 0.0
var _pos := Vector3.ZERO              # modelin yeri ve yönü
var _dir: float = 0.0
var _next: float = 0.0
var _action: bool = false
var _was_going := Vector3.ZERO
var _was_facing: float = 0.0
var _low: float = 0.0
var _low_v: float = 0.0
var _off: Array = []                  # kemik başına [fark, farkın hızı]
var _hip_off := [Vector3.ZERO, Vector3.ZERO]
var _out: Array[Quaternion] = []
var _out_v: Array[Vector3] = []
var _hip_out := Vector3.ZERO
var _hip_out_v := Vector3.ZERO
var sole: Dictionary = {"L": Vector3.ZERO, "R": Vector3.ZERO}      # ayak uçlarının yeri (dünya)
var took: int = 0                     # son aramanın süresi (mikrosaniye), ölçüm için
var _b: PackedInt32Array
var _rest: PackedInt32Array
var _id: Dictionary = {}
var _lock: Dictionary = {"L": null, "R": null}
var _slip: Dictionary = {"L": Vector3.ZERO, "R": Vector3.ZERO}


static func db() -> Db:
	if _db == null:
		_db = load(FILE)
	return _db


func start(at: Transform3D) -> void:
	var d: Db = db()
	_pos = at.origin
	_yaw = at.basis.get_euler().y
	_dir = _yaw
	facing = _yaw
	for c in d.clip_names.size():
		if d.clip_kind[c] == Db.IDLE:
			_clip = c
			break
	frame = d.clip_start[_clip] + 4
	_off.clear()
	_out.clear()
	_out_v.clear()
	for i in d.bones.size():
		_off.append([Vector3.ZERO, Vector3.ZERO])
		_out.append(_rot(frame, i))
		_out_v.append(Vector3.ZERO)
	_hip_out = _vec(d.hip, frame)


# ---------------------------------------------------------------- kayıttan okuma

func _rot(f: float, bone: int) -> Quaternion:
	var d: Db = _db
	var i: int = int(f)
	var k: int = (i * d.bones.size() + bone) * 4
	var q := Quaternion(d.rot[k], d.rot[k + 1], d.rot[k + 2], d.rot[k + 3])
	if f - i < 0.01 or i + 1 >= d.clip_start[_clip] + d.clip_size[_clip]:
		return q.normalized()
	k += d.bones.size() * 4
	return q.normalized().slerp(Quaternion(d.rot[k], d.rot[k + 1], d.rot[k + 2], d.rot[k + 3]).normalized(), f - i)


func _vec(a: PackedFloat32Array, f: float) -> Vector3:
	var i: int = int(f)
	var v := Vector3(a[i * 3], a[i * 3 + 1], a[i * 3 + 2])
	if i + 1 >= _db.clip_start[_clip] + _db.clip_size[_clip]:
		return v
	return v.lerp(Vector3(a[i * 3 + 3], a[i * 3 + 4], a[i * 3 + 5]), f - i)


static func _axis(q: Quaternion) -> Vector3:
	if q.w < 0.0:
		q = -q
	var v := Vector3(q.x, q.y, q.z)
	var l: float = v.length()
	return v * (2.0 * atan2(l, q.w) / l) if l > 1e-7 else Vector3.ZERO


static func _quat(v: Vector3) -> Quaternion:
	var l: float = v.length()
	return Quaternion(v / l, l) if l > 1e-7 else Quaternion.IDENTITY


## Farkı sıfıra götüren yay.
static func _melt(p: Array, half: float, dt: float) -> void:
	var y: float = 2.0 * 0.6931 / half
	var j: Vector3 = p[1] + p[0] * y
	var e: float = exp(-y * dt)
	p[0] = e * (p[0] + j * dt)
	p[1] = e * (p[1] - j * y * dt)


# ---------------------------------------------------------------- her kare

## Kişi `want` hızıyla `yaw` yönüne gitmek istiyor. Yeni yerini döndürür (kişi oraya konur).
func step(dt: float) -> void:
	if dt <= 0.0 or _off.is_empty():
		return
	var d: Db = _db
	# kişinin kendisi: hız ve yön yumuşakça istenene gider
	var half: float = 0.20 if going.length() > 0.1 else 0.17
	var p: Array = _ahead(dt, half)
	body.global_position += p[0]
	_vel = p[1]
	_acc = p[2]
	var yy: float = 2.0 * 0.6931 / TURN
	var e0: float = wrapf(_yaw - facing, -PI, PI)
	var j: float = _yaw_v + e0 * yy
	var ee: float = exp(-yy * dt)
	_yaw = facing + ee * (e0 + j * dt)
	_yaw_v = ee * (_yaw_v - j * yy * dt)
	body.global_rotation.y = _yaw
	_low_v = _low_v * exp(-9.0 * dt) + ((1.0 if crouch else 0.0) - _low) * 40.0 * dt
	_low += _low_v * dt
	# kayıtta ilerle
	frame += dt * FPS
	var last: int = d.clip_start[_clip] + d.clip_size[_clip] - 1
	_next -= dt
	var quiet: bool = going.length() < 0.05 and _vel.length() < 0.15 and absf(wrapf(facing - _dir, -PI, PI)) < 0.3
	if _action:
		if frame >= last - 8:
			_action = false
			_search(true)
	elif frame >= last - 1:
		_search(true)
	elif (going - _was_going).length() > 0.3 or absf(wrapf(facing - _was_facing, -PI, PI)) > 0.5:
		_search(false)
	elif _next <= 0.0 and not (quiet and d.clip_kind[_clip] & Db.IDLE):
		_search(false)
	# model kaydın kendi adımıyla gider, kişiden uzaklaşırsa yavaşça ona yanaşır
	var g: Vector3 = _vec(d.going, frame)
	_dir += g.z * dt
	_pos += Basis(Vector3.UP, _dir) * Vector3(g.x, 0, g.y) * dt
	var pace: float = Vector2(g.x, g.y).length()
	var gap: Vector3 = (body.global_position - _pos) * Vector3(1, 0, 1)
	if _action:
		body.global_position = Vector3(_pos.x, body.global_position.y, _pos.z)
	else:
		_pos += (gap * (1.0 - exp(-dt * 3.5))).limit_length(0.22 * pace * dt + 0.004 * dt)
		gap = (body.global_position - _pos) * Vector3(1, 0, 1)
		if gap.length() > 0.45:
			_pos += gap.normalized() * (gap.length() - 0.45)
	_pos.y = body.global_position.y
	var turn: float = wrapf(_yaw - _dir, -PI, PI)
	_dir += clampf(turn * (1.0 - exp(-dt * 4.0)), -dt, dt) * clampf(0.25 * absf(g.z) + 0.5 * pace, 0.02, 1.2)
	model.global_transform = Transform3D(Basis(Vector3.UP, _dir), _pos)
	# duruş
	for i in _out.size():
		_melt(_off[i], MELT, dt)
		var q: Quaternion = (_quat(_off[i][0]) * _rot(frame, i)).normalized()
		_out_v[i] = _axis(q * _out[i].inverse()) / dt
		_out[i] = q
	_melt(_hip_off, MELT, dt)
	var h: Vector3 = _vec(d.hip, frame) + _hip_off[0]
	_hip_out_v = (h - _hip_out) / dt
	_hip_out = h


## t saniye sonra: [yer farkı, hız, ivme]
func _ahead(t: float, half: float) -> Array:
	var y: float = 2.0 * 0.6931 / half
	var j0: Vector3 = _vel - going
	var j1: Vector3 = _acc + j0 * y
	var e: float = exp(-y * t)
	return [e * (-j1 / (y * y) + (-j0 - j1 * t) / y) + j1 / (y * y) + j0 / y + going * t, e * (j0 + j1 * t) + going, e * (_acc - j1 * y * t)]


## Hazır bir hareketi baştan sona oynatır (zıplama).
func act(clip: String) -> void:
	_jump(_db.clip_start[_db.clip_names.find(clip)])
	_action = true


func _jump(to: int) -> void:
	var d: Db = _db
	var c: int = d.clip_of(to)
	_clip = c
	var v0: float = 1.0 / FPS
	for i in _out.size():
		var q: Quaternion = _rot(to, i)
		_off[i][0] = _axis(_out[i] * q.inverse())
		_off[i][1] = (_out_v[i] - _axis(_rot(to + 1, i) * q.inverse()) / v0).limit_length(12.0)
	var h: Vector3 = _vec(d.hip, to)
	_hip_off[0] = _hip_out - h
	_hip_off[1] = (_hip_out_v - (_vec(d.hip, to + 1) - h) / v0).limit_length(3.0)
	frame = to


func _search(must: bool) -> void:
	_next = SEARCH
	var clock: int = Time.get_ticks_usec()
	_was_going = going
	_was_facing = facing
	var d: Db = _db
	var ft: PackedFloat32Array = d.feature
	var q: PackedFloat32Array = ft.slice(int(frame) * 27, int(frame) * 27 + 27)
	var back := Basis(Vector3.UP, -_dir)
	var yy: float = 2.0 * 0.6931 / TURN
	var e0: float = wrapf(_yaw - facing, -PI, PI)
	var gap: Vector3 = (body.global_position - _pos) * Vector3(1, 0, 1)
	var half: float = 0.20 if going.length() > 0.1 else 0.17
	for i in 3:
		var t: float = AHEAD[i]
		var at: Vector3 = back * (_ahead(t, half)[0] + gap)
		var y: float = facing + exp(-yy * t) * (e0 + (_yaw_v + e0 * yy) * t) - _dir
		q[i * 2] = at.x
		q[i * 2 + 1] = at.z
		q[6 + i * 2] = sin(y)
		q[7 + i * 2] = cos(y)
	for i in 12:
		q[i] = (q[i] - d.offset[i]) * d.scale[i]
	var still: bool = going.length() < 0.05
	var mask: int = Db.CROUCH if crouch else (Db.WALK | Db.IDLE)
	var best: int = -1
	var low: float = INF
	if not must and (d.clip_kind[_clip] & mask):
		best = int(frame)
		low = _cost(ft, best * 27, q, INF) - STAY
	for c in d.clip_start.size():
		if not (d.clip_kind[c] & mask):
			continue
		var extra: float = -0.4 if still and d.clip_kind[c] == Db.IDLE else 0.0
		var k: int = d.clip_start[c]
		var end: int = k + d.clip_size[c] - 10
		while k < end:
			var n: int = k * 27
			# önce gidilecek yol: uymayan karelerin kalanına bakılmaz
			var s: float = extra
			for i in 12:
				var z: float = ft[n + i] - q[i]
				s += z * z
				if s > low:
					break
			if s < low:
				s += _pose_cost(ft, n, q, low - s)
				if s < low:
					low = s
					best = k
			k += STRIDE
	took = Time.get_ticks_usec() - clock
	if best >= 0 and (must or absi(best - int(frame)) > 6):
		_jump(best)


func _cost(ft: PackedFloat32Array, n: int, q: PackedFloat32Array, top: float) -> float:
	var s: float = 0.0
	for i in 12:
		var z: float = ft[n + i] - q[i]
		s += z * z
	return s + _pose_cost(ft, n, q, top)


func _pose_cost(ft: PackedFloat32Array, n: int, q: PackedFloat32Array, top: float) -> float:
	var s: float = 0.0
	for i in range(12, 27):
		var z: float = ft[n + i] - q[i]
		s += z * z
		if s > top:
			break
	return s


# ---------------------------------------------------------------- iskelete yazma

func _process_modification_with_delta(delta: float) -> void:
	var sk: Skeleton3D = get_skeleton()
	if sk == null or _out.is_empty():
		return
	if _b.is_empty():
		for n in _db.bones:
			_b.append(sk.find_bone(n))
		for n: String in ["spine01", "neck02", "shoulder01_L", "shoulder01_R"]:
			_rest.append(sk.find_bone(n))
		for i in sk.get_bone_count():
			_id[sk.get_bone_name(i)] = i
	for i in _rest:
		sk.set_bone_pose_rotation(i, Quaternion.IDENTITY)
	for i in _b.size():
		sk.set_bone_pose_rotation(_b[i], _out[i])
	sk.set_bone_pose_position(_b[0], _hip_out)
	var feet: Dictionary = {}
	for s: String in ["L", "R"]:
		feet[s] = sk.get_bone_global_pose(_id["foot_" + s])
	if _low > 0.01:                                         # çömelme: kalça iner, gövde biraz öne eğilir
		var r: Transform3D = sk.get_bone_global_pose(_b[0])
		r.origin += Vector3(0, -CROUCH_DROP, -0.05) * _low
		r.basis = Basis(Vector3.RIGHT, 0.20 * _low) * r.basis
		sk.set_bone_global_pose(_b[0], r)
	var flag: int = _db.flags[int(frame)]
	for s: String in ["L", "R"]:
		_foot(sk, s, feet[s], flag & (1 if s == "L" else 2) != 0, delta)


## Basan ayağın ucu yerde kilitli kalır; kalkınca kilit farkı söner.
func _foot(sk: Skeleton3D, s: String, pose: Transform3D, down: bool, dt: float) -> void:
	var w: Transform3D = sk.global_transform
	var toe: Vector3 = w * (pose * Vector3(0, 0, SOLE_TOE))
	if down and _lock[s] == null:
		_lock[s] = toe + _slip[s]
	elif not down:
		_lock[s] = null
	if _lock[s] != null:
		var d: Vector3 = (_lock[s] - toe) * Vector3(1, 0, 1)
		if d.length() > 0.20:                               # çok uzadıysa bırak
			_lock[s] = null
		else:
			_slip[s] = d
	if _lock[s] == null:
		_slip[s] *= exp(-dt * 9.0)
	var foot: Transform3D = pose
	foot.origin += w.basis.inverse() * _slip[s]
	_leg(sk, s, foot)
	sole[s] = w * (sk.get_bone_global_pose(_id["foot_" + s]) * Vector3(0, 0, SOLE_TOE))


func _leg(sk: Skeleton3D, s: String, foot: Transform3D) -> void:
	var u: int = _id["upperleg01_" + s]
	var l: int = _id["lowerleg01_" + s]
	var f: int = _id["foot_" + s]
	var up: Transform3D = sk.get_bone_global_pose(u)
	var lo: Transform3D = sk.get_bone_global_pose(l)
	var end: Vector3 = sk.get_bone_global_pose(f).origin
	var a: float = (lo.origin - up.origin).length()
	var b: float = (end - lo.origin).length()
	var d: Vector3 = foot.origin - up.origin
	var c: float = clampf(d.length(), 0.15, (a + b) * 0.998)
	d = d.normalized()
	var pole: Vector3 = (lo.origin - up.origin) + (lo.origin - end) + foot.basis.z * 0.05       # diz kayıttaki yöne bükülür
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
