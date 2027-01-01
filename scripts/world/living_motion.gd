extends SkeletonModifier3D
## Gerçek insan kayıtlarından yürüme, koşma, kalkma, durma, dönme. Hazır bir döngü oynatmaz: kişinin nereye,
## ne hızla gideceğine bakar, binlerce kayıt karesi içinden duruşu ve gidişi en çok uyan yere geçer (hareket eşleme).
## Geçişte eski duruşla yenisinin farkı yumuşakça söner; basan ayak yere kilitlenir.
## Kullanımı (folk_body.gd): her karede `step()`; kişinin kendisi oyunun verdiği yerde kalır, modeli ona ayak uydurur.
## Oturma, ata binme, iş görme gibi hareketlerde çekilir (`weight` 0 olur), hazır hareket oynar.

const InView := preload("res://scripts/world/in_view.gd")
const Db := preload("res://scripts/world/motion_db.gd")
const FILE := "res://assets/world/insan/hareket/yuruyus.res"
const FPS := 30.0
const AHEAD := [0.3333, 0.6667, 1.0]
const SEARCH := 0.10                  # bu kadar saniyede bir yeniden bakar
const STRIDE := 2                     # aramada kayıtların her ikinci karesine bakar
const STAY := 0.35                    # oynayan kaydı bırakmak için yenisi bu kadar daha iyi olmalı
const MELT := 0.11                    # geçiş farkının yarıya inme süresi
const MELT_CALM := 0.32               # beklerken duruş değiştirme: ağır ağır
const TURN := 0.16                    # yönün istenen yöne yarılanma süresi
const SOLE_TOE := 0.12                # bilekten ayak ucuna
const CROUCH_DROP := 0.17

const CLIPS := ["dur", "konus", "dinle", "yuru", "kos", "sn/comel", "sn/comel_yuru"]      # bunların yerine kayıt oynar
const BLOCK := 16                     # arama önce 16 karelik kutulara bakar, uymayan kutu atlanır
const LAG := 0.14                     # model kişinin bu kadar yumuşakça ardından gelir (yarılanma, sn)
const TRAIL := 0.30                   # düz giderken modelin geride kalacağı en çok yol (m)
const FAR_OFF := 0.55
const PER_FRAME := 2                  # bir karede en çok bu kadar kişi arama yapar
const THIGH := 0.8385                 # kayıtların çevrildiği kişinin (Serhan) bacak boyu
const ANKLE := 0.0814

static var on: bool = true             # kapatılınca herkes eski hazır hareketlerle yürür
static var _db: Db
static var _low_box: PackedFloat32Array
static var _top_box: PackedFloat32Array
static var _box: PackedInt32Array      # kutu başına: ilk kare, son kare, tür
static var _tick: int = -1
static var _used: int = 0

var weight: float = 0.0               # kayıtların duruştaki payı
var auto: bool = true                 # kişiyi oyun yürütür, model izler; false: `going` ve `facing` ile yönetilir
var size: float = 1.0                 # bacak boyu, Serhan'a göre
var _ankle: float = ANKLE
var _home: Transform3D
var _big: float = 1.0
var _spot := Vector3.ZERO             # kişinin yumuşatılmış yeri
var _was_at := Vector3.ZERO
var _drift := Vector3.ZERO
var _live: bool = false
var _calm: bool = false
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
		for c in _db.clip_start.size():
			var k: int = _db.clip_start[c]
			var end: int = k + _db.clip_size[c] - 10
			while k < end:
				var stop: int = mini(k + BLOCK, end)
				_box.append_array([k, stop, _db.clip_kind[c]])
				for i in 12:
					var lo: float = INF
					var hi: float = -INF
					for f in range(k, stop, STRIDE):
						var v: float = _db.feature[f * 27 + i]
						lo = minf(lo, v)
						hi = maxf(hi, v)
					_low_box.append(lo)
					_top_box.append(hi)
				k = stop
	return _db


static func fits(sk: Skeleton3D) -> bool:
	return sk.find_bone("foot_L") >= 0 and sk.find_bone("clavicle_L") >= 0


func measure(sk: Skeleton3D) -> void:
	var at := func(n: String) -> Vector3: return sk.get_bone_global_rest(sk.find_bone(n)).origin
	var long: float = at.call("upperleg01_L").distance_to(at.call("lowerleg01_L")) + at.call("lowerleg01_L").distance_to(at.call("foot_L"))
	size = long / THIGH
	_ankle = at.call("foot_L").y


func start(at: Transform3D) -> void:
	var d: Db = db()
	_pos = at.origin
	_yaw = at.basis.get_euler().y
	_dir = _yaw
	facing = _yaw
	var calm: Array = range(d.clip_names.size()).filter(func(c: int) -> bool: return d.clip_kind[c] == Db.IDLE)
	_clip = calm.pick_random()                          # herkes başka yerden başlar, aynı anda aynı şeyi yapmaz
	frame = d.clip_start[_clip] + randi() % (d.clip_size[_clip] - 30)
	_off.clear()
	_out.clear()
	_out_v.clear()
	for i in d.bones.size():
		_off.append([Vector3.ZERO, Vector3.ZERO])
		_out.append(_rot(frame, i))
		_out_v.append(Vector3.ZERO)
	_hip_out = _vec(d.hip, frame)
	_hip_off = [Vector3.ZERO, Vector3.ZERO]
	_spot = _pos
	_was_at = _pos
	_vel = Vector3.ZERO
	_acc = Vector3.ZERO
	_drift = Vector3.ZERO
	going = Vector3.ZERO
	_yaw_v = 0.0
	_lock = {"L": null, "R": null}
	_slip = {"L": Vector3.ZERO, "R": Vector3.ZERO}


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
	if dt <= 0.0:
		return
	if auto:
		if not _follow(dt):
			return
	elif _off.is_empty():
		return
	else:
		weight = 1.0
	var d: Db = _db
	# kişinin kendisi: hız ve yön yumuşakça istenene gider
	if not auto:
		var p: Array = _ahead(dt, 0.20 if going.length() > 0.1 else 0.17)
		body.global_position += p[0]
		_vel = p[1]
		_acc = p[2]
		_spot = body.global_position
	var yy: float = 2.0 * 0.6931 / TURN
	var e0: float = wrapf(_yaw - facing, -PI, PI)
	var j: float = _yaw_v + e0 * yy
	var ee: float = exp(-yy * dt)
	_yaw = facing + ee * (e0 + j * dt)
	_yaw_v = ee * (_yaw_v - j * yy * dt)
	if not auto:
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
	elif frame >= last - 1 and quiet and d.clip_kind[_clip] == Db.IDLE:
		var calm: Array = range(d.clip_names.size()).filter(func(c: int) -> bool: return d.clip_kind[c] == Db.IDLE and c != _clip)
		_jump(d.clip_start[calm.pick_random()])
	elif frame >= last - 1:
		_search(true)
	elif (going - _was_going).length() > 0.3 or absf(wrapf(facing - _was_facing, -PI, PI)) > 0.5:
		_search(false)
	elif _next <= 0.0 and not (quiet and d.clip_kind[_clip] & Db.IDLE):
		_search(false)
	# model kaydın kendi adımıyla gider, kişiden uzaklaşırsa yavaşça ona yanaşır
	var g: Vector3 = _vec(d.going, frame)
	g.x *= size * _big
	g.y *= size * _big
	_dir += g.z * dt
	_pos += Basis(Vector3.UP, _dir) * Vector3(g.x, 0, g.y) * dt
	var pace: float = Vector2(g.x, g.y).length()
	var gap: Vector3 = (_spot - _pos) * Vector3(1, 0, 1)
	if _action and not auto:
		body.global_position = Vector3(_pos.x, body.global_position.y, _pos.z)
	else:
		_pos += (gap * (1.0 - exp(-dt * 3.5))).limit_length(0.22 * pace * dt + 0.03 * dt)
		gap = (_spot - _pos) * Vector3(1, 0, 1)
		if gap.length() > FAR_OFF:
			_pos += gap.normalized() * (gap.length() - FAR_OFF)
	_pos.y = body.global_position.y
	var turn: float = wrapf(_yaw - _dir, -PI, PI)
	_dir += clampf(turn * (1.0 - exp(-dt * 4.0)), -dt, dt) * clampf(0.25 * absf(g.z) + 0.5 * pace, 0.08, 1.2)
	var own: Transform3D = Transform3D(Basis(Vector3.UP, _dir).scaled(Vector3.ONE * _big), _pos)
	if weight < 1.0:
		var base: Transform3D = body.global_transform * _home
		own = Transform3D(Basis(Vector3.UP, lerp_angle(base.basis.get_euler().y, _dir, weight)).scaled(Vector3.ONE * _big), base.origin.lerp(_pos, weight))
	model.global_transform = own
	# duruş
	var soft: float = MELT_CALM if _calm else MELT
	for i in _out.size():
		_melt(_off[i], soft, dt)
		var q: Quaternion = (_quat(_off[i][0]) * _rot(frame, i)).normalized()
		_out_v[i] = _axis(q * _out[i].inverse()) / dt
		_out[i] = q
	_melt(_hip_off, soft, dt)
	var h: Vector3 = _vec(d.hip, frame) + _hip_off[0]
	_hip_out_v = (h - _hip_out) / dt
	_hip_out = h


## Oyunun yürüttüğü kişiyi izler. false: şimdilik kayıt oynamıyor.
func _follow(dt: float) -> bool:
	var clip: String = body.player.current_animation
	var mine: bool = on and clip in CLIPS
	if not mine and weight <= 0.0:
		return false
	var sk: Skeleton3D = get_skeleton()
	if not on or not InView.sees(body, InView.reach):
		rest()
		return false
	var at: Vector3 = body.global_position
	if not _live or at.distance_to(_was_at) > 0.9:
		if not mine:
			rest()
			return false
		if _b.is_empty():
			measure(sk)
		_big = body.global_transform.basis.get_scale().y
		start(body.global_transform)
		weight = 1.0 if not _live else weight
		_live = true
	# ne yöne, ne hızla gidiyor
	_drift = _drift.lerp((at - _was_at) * Vector3(1, 0, 1) / dt, 1.0 - exp(-dt * 14.0))
	_was_at = at
	var real: float = _drift.length()
	going = _drift / real * minf(body.speed, real * 1.6) if body.speed > 0.15 and real > 0.08 else Vector3.ZERO
	var yaw: float = body.global_rotation.y
	facing = yaw
	if going.length() > 0.3 and absf(wrapf(atan2(going.x, going.z) - yaw, -PI, PI)) < 1.8:
		facing = atan2(going.x, going.z)
	crouch = clip.begins_with("sn/")
	var y: float = 2.0 * 0.6931 / LAG
	var to: Vector3 = at + going * _lead()
	var x: Vector3 = (_spot - to) * Vector3(1, 0, 1)
	var j: Vector3 = _vel + x * y
	var e: float = exp(-y * dt)
	_spot = to + e * (x + j * dt)
	_vel = e * (_vel - j * y * dt)
	var stay: bool = mine or _vel.length() > 0.3
	weight = move_toward(weight, 1.0 if stay else 0.0, dt * 3.5)
	if weight <= 0.0:
		rest()
		return false
	return true


## Kayıt çekilir; model kişinin tam yerine döner.
func rest() -> void:
	if _live:
		model.transform = _home
	_live = false
	weight = 0.0


func _lead() -> float:
	return maxf(0.0, 2.0 * LAG / (2.0 * 0.6931) - TRAIL / maxf(going.length(), 0.1))


## Modelin t saniye sonra olması gereken yer (dünya).
func _later(t: float) -> Vector3:
	if not auto:
		return _spot + _ahead(t, 0.20 if going.length() > 0.1 else 0.17)[0]
	var y: float = 2.0 * 0.6931 / LAG
	var to: Vector3 = body.global_position + going * (_lead() - 2.0 / y)
	var u: Vector3 = (_spot - to) * Vector3(1, 0, 1)
	var v: Vector3 = _vel - going
	return to + going * t + (u + (v + u * y) * t) * exp(-y * t)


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
	_calm = d.clip_kind[_clip] == Db.IDLE and d.clip_kind[c] == Db.IDLE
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
	if Engine.get_process_frames() != _tick:
		_tick = Engine.get_process_frames()
		_used = 0
	if _used >= PER_FRAME and not must:                     # sıra gelecek karede
		_next = 0.0
		return
	_used += 1
	_next = SEARCH * randf_range(0.9, 1.1)
	var clock: int = Time.get_ticks_usec()
	_was_going = going
	_was_facing = facing
	var d: Db = _db
	var ft: PackedFloat32Array = d.feature
	var q: PackedFloat32Array = ft.slice(int(frame) * 27, int(frame) * 27 + 27)
	var back := Basis(Vector3.UP, -_dir)
	var yy: float = 2.0 * 0.6931 / TURN
	var e0: float = wrapf(_yaw - facing, -PI, PI)
	for i in 3:
		var t: float = AHEAD[i]
		var at: Vector3 = back * (_later(t) - _pos) / (size * _big)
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
	for b in _box.size() / 3:
		var kind: int = _box[b * 3 + 2]
		if not (kind & mask):
			continue
		var extra: float = -0.4 if still and kind == Db.IDLE else 0.0
		var m: int = b * 12
		var s: float = extra
		for i in 12:                                        # kutuya en yakın nokta bile uymuyorsa geç
			var v: float = q[i]
			var z: float = _low_box[m + i] - v
			if z > 0.0:
				s += z * z
			else:
				z = v - _top_box[m + i]
				if z > 0.0:
					s += z * z
			if s > low:
				break
		if s > low:
			continue
		for k in range(_box[b * 3], _box[b * 3 + 1], STRIDE):
			var n: int = k * 27
			s = extra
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
	if sk == null or _out.is_empty() or weight <= 0.0:
		return
	var w: float = smoothstep(0.0, 1.0, weight)
	if _b.is_empty():
		for n in _db.bones:
			_b.append(sk.find_bone(n))
		for n: String in ["spine01", "neck02", "shoulder01_L", "shoulder01_R"]:
			_rest.append(sk.find_bone(n))
		for i in sk.get_bone_count():
			_id[sk.get_bone_name(i)] = i
	var busy: Array = ["L", "R"].filter(func(x: String) -> bool: return sk.has_meta("dolu_" + x))      # dolu el hazır harekette kalır
	for i in _rest:
		if busy.is_empty() or not sk.get_bone_name(i).right(1) in busy:
			sk.set_bone_pose_rotation(i, sk.get_bone_pose_rotation(i).slerp(Quaternion.IDENTITY, w))
	for i in _b.size():
		if not busy.is_empty() and _db.bones[i].right(1) in busy and (i == 6 or i == 7 or i == 8 or i == 9 or i == 13 or i == 14 or i == 15 or i == 16):
			continue
		sk.set_bone_pose_rotation(_b[i], _out[i] if w >= 1.0 else sk.get_bone_pose_rotation(_b[i]).slerp(_out[i], w))
	var hip := Vector3(_hip_out.x * size, (_hip_out.y - ANKLE) * size + _ankle, _hip_out.z * size)
	sk.set_bone_pose_position(_b[0], sk.get_bone_pose_position(_b[0]).lerp(hip, w))
	if w < 1.0:
		return
	var feet: Dictionary = {}
	for s: String in ["L", "R"]:
		feet[s] = sk.get_bone_global_pose(_id["foot_" + s])
	if _low > 0.01:                                         # çömelme: kalça iner, gövde biraz öne eğilir
		var r: Transform3D = sk.get_bone_global_pose(_b[0])
		r.origin += Vector3(0, -CROUCH_DROP, -0.05) * _low * size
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
