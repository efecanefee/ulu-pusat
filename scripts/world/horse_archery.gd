extends "res://scripts/world/steppe_props.gd"
## At üstünde ok atma (küçük deneme): basılı tutunca Kayra yayı gerer ve kamera omzuna yaklaşır, bırakınca ok gider.
## Terk edilmiş obanın hedeflerinde (old_camp.gd) ve fırtınada atlılardan kaçarken açıktır.

const Folk := preload("res://scripts/world/folk_body.gd")
const OldCamp := preload("res://scripts/world/old_camp.gd")

const DRAW := 0.65                 # yayın tam gerilme süresi (sn)
const FLIGHT := 46.0               # okun hızı (m/sn)
const FALL := 3.5
const ASSIST := 0.055              # nişan bu kadar yakınsa (radyan) ok hedefe gider

const FOE_DRAW := 0.9              # kaçarken yayın gerilme süresi: sallanan atta biraz uzun
const FOE_RANGE := 15.0            # kamera bu uzaklıktaki atlıya kendi döner
const AIM_RANGE := 20.0            # oyuncunun kendi nişanına yardım bu uzaklığa kadar
const FOE_ASSIST := 0.13           # koşan atlıya nişan yardımı (radyan)

var on: bool = false
var aim: float = 0.0               # 0 = yay inik, 1 = omuz kamerası
var pull: float = 0.0              # kirişin gerginliği
var hits: int = 0
var shots: int = 0
var test_hold: bool = false        # sınama için
var struck: Callable               # hedef vurulunca
var foes: Callable                 # koşan hedefler: [[atlı, göğsünün yeri, hızı], ...]
var foe_struck: Callable           # atlı vurulunca: (atlı)
var by_hand: bool = false          # nişanı oyuncu alıyor
var chase: bool = false            # fırtınada kaçarken mi
var foe_hits: int = 0
var carry: Vector3 = Vector3.ZERO  # Kayra'nın atının hızı: ok onu da taşır
var _rider: Folk
var _camp: OldCamp
var _pose := ArcherPose.new()
var _bow: Node3D
var _fingers := Node3D.new()
var _ready_arrow := Node3D.new()
var _flying: Array = []            # [ok, hız, kalan süre]
var _hit: Dictionary = {}
var _ring: Reticle
var _wait: float = 0.0


func build(rider: Folk, camp: OldCamp) -> void:
	_rider = rider
	_camp = camp
	var sk: Skeleton3D = rider.skeleton()
	sk.add_child(_pose)
	_bow = _make_bow()
	rider.hold(_bow, "wrist_L", _pose.grip(sk))
	rider.hold(_fingers, "wrist_R", Transform3D(Basis(), _pose.fingers(sk)))
	_arrow(_ready_arrow, Vector3.ZERO, Vector3.LEFT)
	_bow.add_child(_ready_arrow)
	_bow.visible = false
	var layer := CanvasLayer.new()
	layer.layer = 3
	add_child(layer)
	_ring = Reticle.new()
	_ring.set_anchors_preset(Control.PRESET_FULL_RECT)
	_ring.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(_ring)


func _holding() -> bool:
	return test_hold or Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT) or Input.is_physical_key_pressed(KEY_SPACE) or Input.get_joy_axis(0, JOY_AXIS_TRIGGER_RIGHT) > 0.4


## open: şimdi ok atılabilir mi. Bırakılan ok kameranın ortasına gider.
func live(delta: float, open: bool, camera: Camera3D) -> void:
	on = open
	_wait = maxf(0.0, _wait - delta)
	var hold: bool = on and _holding() and _wait <= 0.0
	if hold:
		pull = minf(1.0, pull + delta / (FOE_DRAW if chase else DRAW))
	elif pull > 0.0:
		if on and pull > 0.55 and aim > 0.6:
			_loose(camera)
		pull = 0.0
	aim = move_toward(aim, 1.0 if hold or (on and _wait > 0.0) else 0.0, delta * 3.6)
	_pose.lift = smoothstep(0.0, 1.0, aim)
	_pose.pull = smoothstep(0.0, 1.0, pull)
	_pose.dir = -camera.global_basis.z
	_bow.visible = aim > 0.03
	if _rider.face:                                        # sol el yayı kavrar, sağ parmaklar kirişi tutar
		_rider.face.grip("L", "yay" if aim > 0.1 else "rahat")
		_rider.face.grip("R", "ince" if aim > 0.1 else "rahat")
	_ready_arrow.visible = hold
	var p: Vector3 = _bow.global_transform.affine_inverse() * _fingers.global_position
	var mid := Vector3(minf(p.x, -BRACE), p.y, p.z) if hold and absf(p.y) < 0.3 and absf(p.z) < 0.2 else Vector3(-BRACE, 0, 0)
	_pull(mid)
	_ready_arrow.position = Vector3(mid.x + 0.60, 0.0, 0.018)
	_ring.visible = aim > 0.05
	_ring.modulate.a = aim
	_ring.pull = pull
	_ring.queue_redraw()
	_fly(delta)


func _loose(camera: Camera3D) -> void:
	shots += 1
	_wait = 0.45
	var from: Vector3 = _bow.global_position
	var eye: Vector3 = camera.global_position
	var way: Vector3 = -camera.global_basis.z
	var to: Vector3 = eye + way * 40.0
	var best: float = ASSIST
	for m: Node3D in _camp.marks:
		var h: Vector3 = OldCamp.heart(m)
		var off: float = way.angle_to(h - eye)
		if off < best and not _hit.has(m) and eye.distance_to(h) < 48.0:
			best = off
			to = h + (eye + way * eye.distance_to(h) - h).limit_length(0.45)
	var run: Vector3 = Vector3.ZERO
	var live_foes: Array = foes.call() if foes.is_valid() else []
	if not live_foes.is_empty():
		best = FOE_ASSIST
		run = carry
	for e: Array in live_foes:
		var off: float = way.angle_to(e[1] - eye)
		if off < best and eye.distance_to(e[1]) < (AIM_RANGE if by_hand else FOE_RANGE):
			best = off
			to = e[1]
			run = e[2]
	var n := Node3D.new()
	add_child(n)
	_arrow(n, Vector3.ZERO, Vector3.BACK)
	n.global_position = from
	var t: float = from.distance_to(to) / FLIGHT
	var v: Vector3 = (to - from) / t + Vector3.UP * FALL * t * 0.5 + run
	n.look_at(from + v)
	_flying.append([n, v, 3.0])
	var sfx: Node = get_node_or_null("/root/Sfx")
	if sfx:
		sfx.play("ok", -2.0, randf_range(0.95, 1.1), 0.0)


func _fly(delta: float) -> void:
	var live_foes: Array = foes.call() if foes.is_valid() and not _flying.is_empty() else []
	for f: Array in _flying.duplicate():
		var n: Node3D = f[0]
		var a: Vector3 = n.global_position
		f[1] += Vector3.DOWN * FALL * delta
		var b: Vector3 = a + f[1] * delta
		f[2] -= delta
		var stuck: bool = false
		var took: Node3D = null
		for e: Array in live_foes:
			var near: Vector3 = Geometry3D.get_closest_point_to_segment(e[1], a, b)
			if near.distance_to(e[1]) < 0.85:
				took = e[0]
				b = e[1] + (near - e[1]).limit_length(0.18)
				break
		for m: Node3D in _camp.marks:
			var inv: Transform3D = m.global_transform.affine_inverse()
			var p: Vector3 = inv * a
			var q: Vector3 = inv * b
			if (p.z - 0.04) * (q.z - 0.04) > 0.0 or is_equal_approx(p.z, q.z):
				continue
			var c: Vector3 = p.lerp(q, (p.z - 0.04) / (p.z - q.z))
			if Vector2(c.x, c.y - 1.22).length() < 0.68:
				b = m.global_transform * c
				stuck = true
				if not _hit.has(m):
					_hit[m] = true
					hits += 1
					if struck.is_valid():
						struck.call()
		if took == null and not stuck and b.y <= _camp.map.ground(b.x, -b.z)[0]:
			stuck = true
		n.global_position = b
		if not b.is_equal_approx(a):
			n.look_at(b + (b - a))
		if took:                                  # ok atlının üstünde kalır, biraz sonra silinir
			_flying.erase(f)
			n.reparent(took)
			n.create_tween().tween_callback(n.queue_free).set_delay(5.0)
			foe_hits += 1
			if foe_struck.is_valid():
				foe_struck.call(took)
		elif stuck or f[2] <= 0.0:
			_flying.erase(f)
			if not stuck:
				n.queue_free()


## Omuz kamerası: yaw yatay yön, pitch dikey yön.
func view(yaw: float, pitch: float) -> Transform3D:
	var f := Vector3(-sin(yaw) * cos(pitch), sin(pitch), -cos(yaw) * cos(pitch))
	var right: Vector3 = f.cross(Vector3.UP).normalized()
	var head: Vector3 = _rider.head_point()
	var back: float = smoothstep(0.3, -0.6, f.dot(_rider.global_basis.orthonormalized().z))      # arkaya bakarken atın başı kadraja girmesin
	return Transform3D(Basis.looking_at(f), head - f * lerpf(1.75, 1.55, back) + right * lerpf(0.62, 0.70, back) + Vector3.UP * lerpf(0.16, 0.34, back))


## Atlının okçu duruşu: gövde yana döner, sol kol yayı uzatır, sağ el kirişi yanağa çeker.
class ArcherPose extends "res://scripts/world/arm_reach.gd":
	var lift: float = 0.0
	var pull: float = 0.0
	var dir: Vector3 = Vector3.FORWARD

	var _yaw: float = 0.0                # bakılan yön, kesintisiz: sol omzun üstünden arkaya kadar

	func _process_modification_with_delta(delta: float) -> void:
		var sk: Skeleton3D = get_skeleton()
		if sk == null or lift < 0.01:
			return
		var d: Vector3 = (sk.global_basis.inverse() * dir).normalized()
		var to: float = atan2(d.x, d.z)
		if to < (-2.15 if _yaw > 1.5 else -2.55):                    # tam arkaya hep sol omuzdan dönülür: yay sol elde
			to += TAU
		_yaw = to if lift < 0.1 else move_toward(_yaw, to, 13.0 * delta)
		d = Vector3(sin(_yaw), 0, cos(_yaw)) * sqrt(maxf(0.0, 1.0 - d.y * d.y)) + Vector3.UP * d.y
		var twist: float = clampf(_yaw - 0.85, -1.7, 2.15) * lift
		for n: Array in [["spine04", 0.34], ["spine03", 0.34], ["spine02", 0.32]]:
			_spin(sk, n[0], twist * n[1])
		_spin(sk, "head", clampf(_yaw - twist, -1.2, 1.2) * lift * 0.9)
		var right: Vector3 = d.cross(Vector3.UP).normalized()
		var up: Vector3 = right.cross(d)
		var cheek: Vector3 = sk.get_bone_global_pose(sk.find_bone("head")).origin + right * 0.055 + up * 0.0 + d * 0.05
		var hold: Vector3 = cheek + d * 0.60
		var string: Vector3 = hold - d * lerpf(0.19, 0.56, pull)
		_reach(sk, "L", _now(sk, "wrist_L").lerp(hold - d * 0.088, lift), -up - right * 0.35, up)
		_reach(sk, "R", _now(sk, "wrist_R").lerp(string - d * 0.105, lift), right * 0.9 - d * 0.7 + up * 0.1, up)

	func _now(sk: Skeleton3D, bone: String) -> Vector3:
		return sk.get_bone_global_pose(sk.find_bone(bone)).origin

	func _spin(sk: Skeleton3D, bone: String, by: float) -> void:
		var b: int = sk.find_bone(bone)
		var g: Transform3D = sk.get_bone_global_pose(b)
		g.basis = Basis(Vector3.UP, by) * g.basis
		sk.set_bone_global_pose(b, g)


## Nişan halkası: yay gerildikçe daralır, tam gerilince altın olur.
class Reticle extends Control:
	var pull: float = 0.0

	func _draw() -> void:
		var c: Vector2 = size * 0.5
		var col: Color = Color(1.0, 0.82, 0.35) if pull >= 1.0 else Color(1.0, 0.96, 0.88, 0.85)
		for w: Array in [[6.0, Color(0, 0, 0, 0.45)], [3.0, col]]:
			draw_arc(c, lerpf(46.0, 15.0, pull), 0.0, TAU, 40, w[1], w[0], true)
			draw_circle(c, w[0] * 0.8, w[1])
