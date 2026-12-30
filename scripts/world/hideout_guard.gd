extends Node3D
## Kamp nöbetçisi: dolaşır ya da durur, görür, duyar, şüphelenir. Arkadan bayıltılabilir.
## def: at [x, y] ya da path [[x, y, bekleme], ...], yaw (derece, liste ise arada bir döner), idle.

signal alarm(guard: Node3D)

const Kit := preload("res://scripts/world/world_kit.gd")
const Folk := preload("res://scripts/world/folk_body.gd")
const Sneak := preload("res://scripts/world/sneak_moves.gd")
const Villager := preload("res://scripts/world/villager.gd")
const Canyon := preload("res://scripts/world/night_canyon.gd")
const Balloon := preload("res://scripts/world/balloon.gd")
const Lines := preload("res://scripts/world/hideout_lines.gd")

const FAR := 11.0                  # ışıktaki, ayaktaki birini gördüğü uzaklık
const DARK := 0.62                 # karanlıkta görüş payı
const LOW := 0.62                  # çömelmişken görüş payı
const CONE := 0.92                 # görüş açısının yarısı (radyan)
const DOZE := 0.55                 # uyuklayanın görüş payı
const TOUCH := 1.3                 # bu kadar yakında, önündeyse her hâlde görür
const RUN_NOISE := 8.0
const WALK_NOISE := 3.0
const DOUBT := 0.35                # bu kadar şüphelenince durup bakar
const COOL := 0.22                 # şüphenin sönme hızı (1/sn)

var def: Dictionary
var body: Folk
var doubt: float = 0.0             # 0..1, 1 = alarm
var out: bool = false              # bayıldı
var held: bool = false             # o an bayıltılıyor
var _yaw: float = 0.0
var _next: int = 0
var _wait: float = 0.0
var _turn: float = 0.0
var _side: int = 0
var _look: float = 0.0             # durup baktığı süre
var _spot: Vector3
var _lure: Array = []              # bakmaya gittiği yer: [[x, y, bekleme], ...], bitince yoluna döner
var _mark: Label3D
var _bubble: Balloon
var _show: float = 0.0
var _cone: MeshInstance3D
var _cone_mat: StandardMaterial3D


func build(d: Dictionary) -> void:
	def = d
	body = Folk.new()
	add_child(body)
	body.build(d.get("model", "atli"), d.get("idle", "dur"))
	Sneak.teach(body.skeleton(), body.player)
	position = Villager.at(d["path"][0][0], d["path"][0][1]) if d.has("path") else Villager.at(d["at"][0], d["at"][1])
	_yaw = deg_to_rad(float(d["yaw"][0])) if d.has("yaw") else 0.0
	rotation.y = _yaw
	_mark = Canyon.sign_label(96)
	_mark.position.y = 2.15 if d.get("idle", "dur") != "otur" else 1.35
	_mark.modulate.a = 0.0
	add_child(_mark)
	_bubble = Balloon.make(Lines.GUARD)
	_bubble.position.y = _mark.position.y
	add_child(_bubble)
	_build_cone()


## Baktığı yeri gösteren soluk ışık dilimi: oyuncu nereden geçeceğini görür.
func _build_cone() -> void:
	var im := ImmediateMesh.new()
	im.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
	var r: float = FAR * DARK
	const RINGS := 6
	const PARTS := 24
	var put: Callable = func(ring: int, part: int) -> void:
		var side: float = lerpf(-1.0, 1.0, float(part) / PARTS)
		var far: float = float(ring) / RINGS
		im.surface_set_color(Color(1, 1, 1, 0.26 * (1.0 - far) * (1.0 - absf(side * side * side))))      # uca ve yanlara doğru söner
		im.surface_add_vertex(Vector3(sin(side * CONE), 0, cos(side * CONE)) * r * far)
	for i in RINGS:
		for k in PARTS:
			for t: Array in [[i, k], [i + 1, k], [i + 1, k + 1], [i, k], [i + 1, k + 1], [i, k + 1]]:
				put.call(t[0], t[1])
	im.surface_end()
	_cone_mat = StandardMaterial3D.new()
	_cone_mat.albedo_color = Color(0.95, 0.85, 0.55, 0.55)
	_cone_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_cone_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_cone_mat.vertex_color_use_as_albedo = true
	_cone_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	_cone = MeshInstance3D.new()
	_cone.mesh = im
	_cone.material_override = _cone_mat
	_cone.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_cone.position.y = 0.10
	add_child(_cone)


## Yerini duvarların ardından da görünen bir ışıkla belli eder; süre bitince söner.
func show_mark(time: float) -> void:
	var s := Sprite3D.new()
	s.texture = Kit.soft_dot()
	s.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	s.no_depth_test = true
	s.fixed_size = true
	s.pixel_size = 0.0009
	s.modulate = Color(1.0, 0.55, 0.2, 0.95)
	s.position.y = 1.2
	add_child(s)
	var tw := s.create_tween()
	tw.tween_interval(maxf(0.1, time - 1.0))
	tw.tween_property(s, "modulate:a", 0.0, 1.0)
	tw.tween_callback(s.queue_free)


func facing() -> Vector3:
	return global_basis.z


## Kayra arkasında ve bayıltacak kadar yakın mı?
func open_to(who: Vector3) -> bool:
	if out or held:
		return false
	var to: Vector3 = who - global_position
	to.y = 0.0
	return to.length() < 1.55 and facing().dot(to.normalized()) < -0.25


func say(text: String) -> void:
	_bubble.words = tr(text)
	_show = 1.2 + _bubble.words.length() * 0.05


func speaking() -> bool:
	return _show > 0.0


## Dolaşan nöbetçi yolunu bırakıp verilen duraklardan geçer; beklediği durakta konuşur.
func lure(points: Array) -> void:
	if not out and not held and def.has("path"):
		_lure = points.duplicate()
		_wait = 0.0


## Bakmaya gittiği yerde duruyor mu?
func lured() -> bool:
	return not _lure.is_empty() and _lure[0].size() > 2 and _wait > 0.0


## Şüphe bu adımda ne kadar artar (1/sn). lit: 0 karanlık .. 1 ateşin dibi.
func notice(who: CharacterBody3D, lit: float) -> float:
	var eye: Vector3 = global_position + Vector3(0, 1.55 if def.get("idle", "dur") != "otur" else 0.95, 0)
	var chest: Vector3 = who.global_position + Vector3(0, 0.75 if who.low else 1.3, 0)
	var to: Vector3 = chest - eye
	var flat := Vector3(to.x, 0, to.z)
	var dist: float = flat.length()
	var pace: float = who.body.speed
	var heard: float = 0.0
	if pace > 2.6 and dist < RUN_NOISE:
		heard = 0.9
	elif pace > 0.5 and not who.low and dist < WALK_NOISE:
		heard = 0.6
	var reach: float = FAR * lerpf(DARK, 1.0, lit) * (LOW if who.low else 1.0) * (DOZE if def.has("doze") and doubt < DOUBT else 1.0)
	if dist > maxf(reach, TOUCH) or facing().dot(flat / maxf(dist, 0.01)) < cos(CONE):
		return heard
	var ray := PhysicsRayQueryParameters3D.create(eye, chest, 1)
	if get_world_3d().direct_space_state.intersect_ray(ray):
		return heard
	return maxf(heard, lerpf(2.4, 0.55, clampf(dist / reach, 0.0, 1.0)))


func live(delta: float, who: CharacterBody3D, lit: float) -> void:
	_show = maxf(0.0, _show - delta)
	var a: float = move_toward(_bubble.modulate.a, 1.0 if _show > 0.0 else 0.0, delta * 4.0)
	_bubble.modulate.a = a
	_bubble.outline_modulate.a = a
	_bubble.visible = a > 0.01
	_cone.visible = not out and not held
	if out or held:
		_mark.visible = false
		return
	var rate: float = notice(who, lit)
	var before: float = doubt
	doubt = clampf(doubt + (rate if rate > 0.0 else -COOL) * delta, 0.0, 1.0)
	if rate > 0.0 and doubt >= DOUBT:
		_spot = who.global_position
		if _look <= 0.0:
			say(Lines.NOTICE)
		_look = 2.6
	elif _look > 0.0:
		_look -= delta
		if _look <= 0.0:
			say(Lines.CALM)
	_mark.visible = doubt > 0.04 and _show <= 0.0                  # söz söylerken yazıyla üst üste binmesin
	_mark.text = "!" if doubt >= 1.0 else "?"
	_mark.modulate = Color(1.0, 0.95, 0.75).lerp(Color(1.0, 0.25, 0.1), doubt)
	_mark.modulate.a = clampf(doubt * 4.0, 0.0, 1.0)
	_mark.outline_modulate.a = _mark.modulate.a
	_mark.scale = Vector3.ONE * lerpf(0.8, 1.5, doubt)
	_cone_mat.albedo_color = Color(0.95, 0.85, 0.55, 0.55).lerp(Color(1.0, 0.2, 0.08, 1.0), doubt)
	if doubt >= 1.0 and before < 1.0:
		say(Lines.SEEN)
		alarm.emit(self)
	_move(delta)
	rotation.y = lerp_angle(rotation.y, _yaw, 1.0 - exp(-4.5 * delta))


func _move(delta: float) -> void:
	body.speed = 0.0
	body.look.target = Vector3.INF
	if _look > 0.0:                                                # şüphelendi: durur, sesin geldiği yere döner
		var d: Vector3 = _spot - global_position
		if def.get("idle", "dur") == "otur" and doubt < 0.7:       # oturan önce yalnızca başını çevirir
			body.look.target = _spot + Vector3(0, 1.2, 0)
		else:
			_yaw = atan2(d.x, d.z)
			body.look.target = _spot + Vector3(0, 1.2, 0)
		return
	if def.has("doze"):                                            # başı önüne düşer
		body.look.target = global_position + global_basis.z * 0.9
	if def.has("path"):
		var path: Array = def["path"]
		var goal: Array = path[_next] if _lure.is_empty() else _lure[0]
		var d: Vector3 = Villager.at(goal[0], goal[1]) - position
		d.y = 0.0
		if _wait > 0.0:
			_wait -= delta
			if _wait <= 0.0 and not _lure.is_empty():
				_lure.pop_front()
			return
		if d.length() < 0.2:
			if not _lure.is_empty():
				if goal.size() > 2:
					_wait = float(goal[2])
					say(Lines.FIRE_OUT)
				else:
					_lure.pop_front()
				return
			_wait = float(path[_next][2])
			_next = (_next + 1) % path.size()
			return
		body.speed = 1.15
		position += d.normalized() * minf(1.15 * delta, d.length())
		_yaw = atan2(d.x, d.z)
		return
	var yaws: Array = def["yaw"]
	_turn += delta
	if _turn > float(def.get("every", 4.0)):
		_turn = 0.0
		_side = (_side + 1) % yaws.size()
	_yaw = deg_to_rad(float(yaws[_side]))


## Bayılma: gövdesi son karede yerde kalır.
func faint() -> void:
	held = true
	doubt = 0.0
	_show = 0.0
	body.speed = 0.0
	body.look.target = Vector3.INF
	body.set_process(false)
	body.player.speed_scale = 1.0
	body.player.play("sn/bayil", 0.2)
	await get_tree().create_timer(1.7).timeout
	out = true


func point() -> void:
	body.speed = 0.0
	if def.get("idle", "dur") != "otur":
		body.gesture("sn/goster")
