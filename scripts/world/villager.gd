extends Node3D
## Köyün kalabalığından biri: yürür, taşır, süpürür, oturur, oynar. Kayra yaklaşınca başını çevirir, selam verir ve bir söz söyler.
## def anahtarları: model, at [x, y], yaw, idle, walk, speed, path (döngü), hold (sepet/kup/supurge), swap, lines, greet.

const Folk := preload("res://scripts/world/folk_body.gd")
const Kit := preload("res://scripts/world/world_kit.gd")
const Spear := preload("res://scripts/world/spear.gd")

const SEE := 6.0                   # bu uzaklıkta başını çevirir
const TALK := 3.0                  # bu uzaklıkta söz söyler
const AGAIN := 16.0                # aynı kişi en erken bu kadar sonra yeniden konuşur (sn)

static var hush: float = 0.0       # aynı anda herkes konuşmasın: son sözden kalan süre

var def: Dictionary
var body: Folk
var bubble: Label3D
var said: int = 0
var broom: Node3D
var spear: Spear
var _next: int = 0
var _wait: float = 0.0
var _rest: float = 0.0
var _show: float = 0.0
var _yaw: float = 0.0


static func at(x: float, y: float) -> Vector3:
	return Vector3(x, 0.0, -y)


func build(d: Dictionary) -> void:
	def = d
	body = Folk.new()
	add_child(body)
	body.build(d["model"], d.get("idle", "dur"), d.get("swap", {}))
	body.walk = d.get("walk", "yuru")
	if d.has("path"):
		_next = 1
		position = at(d["path"][0][0], d["path"][0][1])
		var to: Vector3 = at(d["path"][1][0], d["path"][1][1]) - position
		_yaw = atan2(to.x, to.z)
	else:
		position = at(d["at"][0], d["at"][1])
		_yaw = deg_to_rad(float(d["yaw"]))
	rotation.y = _yaw
	said = randi() % 4
	_hold(d.get("hold", ""))
	bubble = balloon()
	bubble.position.y = 1.22 if str(def.get("idle", "")).begins_with("otur") else 1.62 if d["model"] in ["cocuk", "kiz"] else 2.05
	add_child(bubble)


## Baş üstünde duran söz yazısı.
static func balloon() -> Label3D:
	var l := Label3D.new()
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	l.fixed_size = true                             # uzaklık değişse de aynı büyüklükte okunur
	l.pixel_size = 0.00095
	l.font_size = 44
	l.outline_size = 14
	l.modulate = Color(1.0, 0.94, 0.78, 0.0)
	l.outline_modulate = Color(0.05, 0.03, 0.02, 0.0)
	l.no_depth_test = true
	l.render_priority = 5
	l.outline_render_priority = 4
	l.width = 560.0
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	return l


func _hold(what: String) -> void:
	if what == "sepet":
		body.hold(Kit.make("yol/sepet"), "spine02", Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * 1.05), Vector3(0, -0.13, 0.36)))
	elif what == "kup":
		body.hold(Kit.make("kup"), "spine02", Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * 0.42), Vector3(0, -0.16, 0.33)))
	elif what == "mizrak":
		spear = Spear.new()
		add_child(spear)
		spear.build()
	elif what == "supurge":
		broom = Kit.make("yol/supurge")
		add_child(broom)


## Süpürge iki elin arasından geçer, ucu hep yerde kalır ve elle birlikte sağa sola gider.
func _sweep() -> void:
	var sk: Skeleton3D = body.skeleton()
	var to_me: Transform3D = global_transform.affine_inverse() * sk.global_transform
	var r: Vector3 = to_me * sk.get_bone_global_pose(sk.find_bone("wrist_R")).origin
	var l: Vector3 = to_me * sk.get_bone_global_pose(sk.find_bone("wrist_L")).origin
	var grip: Vector3 = (r + l) * 0.5 + Vector3(0, -0.03, 0.07)
	var tip := Vector3(grip.x * 2.6, 0.0, grip.z + 0.42)
	var y: Vector3 = (grip - tip).normalized()
	var x: Vector3 = y.cross(Vector3.BACK).normalized()
	broom.transform = Transform3D(Basis(x, y, x.cross(y)), tip)


func say(text: String) -> void:
	bubble.text = tr(text)
	_show = 1.4 + bubble.text.length() * 0.075
	hush = _show + 0.4                              # önceki yazı silinmeden yenisi çıkmasın


## Kayra'nın yeri `who`; quiet: konuşma sürerken kimse söz söylemez.
func live(delta: float, who: Vector3, quiet: bool, hear: float = TALK) -> void:
	var to: Vector3 = who - global_position
	to.y = 0.0
	var dist: float = to.length()
	body.look.target = who + Vector3(0, 1.55, 0) if dist < maxf(SEE, hear) else Vector3.INF
	_rest = maxf(0.0, _rest - delta)
	if dist < hear and _rest <= 0.0 and hush <= 0.0 and not quiet and def.has("lines"):
		_rest = AGAIN
		var l: Array = def["lines"]
		say(l[said % l.size()])
		said += 1
		if def.has("greet"):
			body.gesture(def["greet"])
	_show = maxf(0.0, _show - delta)
	if broom:
		_sweep()
	if spear:
		spear.follow(body.skeleton(), self)
	var a: float = move_toward(bubble.modulate.a, 1.0 if _show > 0.0 and not quiet else 0.0, delta * 4.0)
	bubble.modulate.a = a
	bubble.outline_modulate.a = a
	bubble.visible = a > 0.01
	if def.has("path"):
		_walk(delta, to, dist)
	elif def.has("turns") and dist < hear:
		rotation.y = lerp_angle(rotation.y, atan2(to.x, to.z), 1.0 - exp(-4.0 * delta))
	else:
		rotation.y = lerp_angle(rotation.y, _yaw, 1.0 - exp(-4.0 * delta))


func _walk(delta: float, to: Vector3, dist: float) -> void:
	var path: Array = def["path"]
	var goal: Vector3 = at(path[_next][0], path[_next][1])
	var d: Vector3 = goal - position
	d.y = 0.0
	if d.length() < 0.3:
		if path[_next].size() > 2 and _wait <= 0.0:
			_wait = path[_next][2]                  # durakta oyalan
		_next = (_next + 1) % path.size()
		return
	var sp: float = def.get("speed", 1.2)
	if _wait > 0.0:
		_wait -= delta
		sp = 0.0
	var ahead: float = to.normalized().dot(d.normalized())
	if dist < 1.0 and ahead > 0.2 and sp < 2.0:
		sp = 0.0                                    # yolunu kesme: Kayra geçsin
		if not def.has("walk"):
			body.gesture(def.get("greet", "selam"))
	body.speed = move_toward(body.speed, sp, 4.0 * delta)
	position += d.normalized() * body.speed * delta
	position.y = _bridge(position.x, -position.z)
	if body.speed > 0.1:
		_yaw = atan2(d.x, d.z)
	rotation.y = lerp_angle(rotation.y, _yaw, 1.0 - exp(-6.0 * delta))


## Köprü tahtalarının yüksekliği (uygur_village._bridge_ramp ile aynı yay).
static func _bridge(x: float, y: float) -> float:
	var t: float = (x - 1.2 + 2.5) / 5.0
	if absf(y + 4.0) > 0.95 or t < -0.12 or t > 1.12:
		return 0.0
	if t < 0.0 or t > 1.0:
		return 0.245 * (1.0 - (maxf(-t, t - 1.0) / 0.12))
	return 0.34 * sin(PI * t) + 0.245
