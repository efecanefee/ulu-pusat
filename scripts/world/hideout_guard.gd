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
const SEEK := 0.55                 # bu kadar şüphelenen devriye sesin geldiği yere birkaç adım gider
const SEEK_FAR := 3.5              # yolundan en çok bu kadar ayrılır (m)
const HURRY := 2.3                 # alarmda Kayra'ya koşma hızı
const PEER := 7.0                 # yerde yatan arkadaşını gördüğü uzaklık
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
var _after: String = ""            # baktıktan sonra söyleyeceği söz (boşsa kendi kendine bir neden bulur)
var _known: Array = []             # yattığını gördüğü arkadaşları
var _watch: Vector3 = Vector3.INF  # yolunun sonunda durup baktığı yer (sönen ateş)
var _watch_left: float = 0.0       # orada daha ne kadar durur
var _watch_stop: int = 0           # yolunun hangi ucunda durur
var _post: Vector3 = Vector3.INF   # şüpheyle yolundan ayrıldığı yer; önce buraya döner
var _mark: Label3D
var _bubble: Balloon
var _show: float = 0.0
var _hold: float = 0.0             # alarmda yürümeden önce bekleme (işaret eden önce gösterir)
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


## Devriye seslenir, kendi yolunun verilen ucuna yürür ve bir süre oradan `spot`a bakar. Yolundan çıkmaz, oraya gitmez.
func watch(spot: Vector3, stop: int, time: float) -> void:
	if out or held or not def.has("path"):
		return
	_watch = spot
	_watch_stop = stop
	_watch_left = time
	_next = stop
	_wait = 0.9                        # önce durup o yana bakar
	say(Lines.FIRE_OUT)


## Olduğu yerde durup bakar, söylenir, işine döner (sönen ikinci ateş, yerde yatan arkadaş).
func glance(spot: Vector3, first: String, after: String, time: float = 3.0) -> bool:
	if out or held or _look > 0.0 or doubt > 0.1 or watching() or _post != Vector3.INF:
		return false
	_spot = spot
	_look = time
	_after = after
	say(first)
	return true


## Yerde yatan bir arkadaşını görürse sızmış sanır: bir kez durup söylenir.
func see_fallen(g: Node3D) -> void:
	if g == self or not g.out or g in _known or out or held:
		return
	var to: Vector3 = (g.global_position - global_position) * Vector3(1, 0, 1)
	if to.length() > PEER or facing().dot(to.normalized()) < cos(CONE):
		return
	var ray := PhysicsRayQueryParameters3D.create(global_position + Vector3(0, 1.4, 0), g.global_position + Vector3(0, 0.4, 0), 1)
	if not get_world_3d().direct_space_state.intersect_ray(ray) and glance(g.global_position, Lines.ASLEEP, Lines.ASLEEP_AFTER):
		_known.append(g)


## Yolunun ucunda durmuş, başka yere bakıyor mu?
func distracted() -> bool:
	return watching() and position.distance_to(_stop_at(_watch_stop)) < 0.3


func watching() -> bool:
	return _watch != Vector3.INF and not out and not held


func _stop_at(i: int) -> Vector3:
	var p: Vector3 = Villager.at(def["path"][i][0], def["path"][i][1])
	return Vector3(p.x, position.y, p.z)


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


func _speech(delta: float) -> void:
	_show = maxf(0.0, _show - delta)
	var a: float = move_toward(_bubble.modulate.a, 1.0 if _show > 0.0 else 0.0, delta * 4.0)
	_bubble.modulate.a = a
	_bubble.outline_modulate.a = a
	_bubble.visible = a > 0.01


## Konuşma, menü ya da ara sahne: olduğu yerde durur, susar. live() yeniden çağrılınca kaldığı yerden sürer.
func halt() -> void:
	body.speed = 0.0
	_bubble.visible = false
	_mark.visible = false


## Alarm: uyanık olan herkes Kayra'ya döner, dolaşanlar yanına koşar. others: birbirlerinin içine girmesinler.
func react(delta: float, who: Vector3, others: Array) -> void:
	_speech(delta)
	body.speed = 0.0
	_cone.visible = false
	if out or held:
		_mark.visible = false
		return
	body.idle = "dur"
	body.look.target = who + Vector3(0, 1.4, 0)
	var d: Vector3 = (who - position) * Vector3(1, 0, 1)
	_yaw = atan2(d.x, d.z)
	rotation.y = lerp_angle(rotation.y, _yaw, 1.0 - exp(-7.0 * delta))
	_hold = maxf(0.0, _hold - delta)
	if _hold > 0.0 or d.length() < 2.3 or others.any(func(g: Node3D) -> bool: return g != self and not g.out and g.position.distance_to(position + d.normalized() * 0.6) < 1.1):
		return
	_step(d, HURRY, delta)


## Bir adım yürür; önünde taş, sandık ya da çadır varsa yürümez (false).
func _step(d: Vector3, pace: float, delta: float) -> bool:
	var from: Vector3 = global_position + Vector3(0, 0.6, 0)
	if get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(from, from + d.normalized() * 0.8, 1)):
		return false
	body.speed = pace
	position += d.normalized() * minf(pace * delta, d.length())
	_yaw = atan2(d.x, d.z)
	return true


func live(delta: float, who: CharacterBody3D, lit: float) -> void:
	_speech(delta)
	_cone.visible = not out and not held
	if out or held:
		_mark.visible = false
		return
	var rate: float = notice(who, lit)
	var before: float = doubt
	doubt = clampf(doubt + (rate if rate > 0.0 else -COOL) * delta, 0.0, 1.0)
	if rate > 0.0 and doubt >= DOUBT:
		_spot = who.global_position
		if _look <= 0.0 or _after != "":
			say(Lines.NOTICE)
		_after = ""
		_look = 2.6
	elif _look > 0.0:
		_look -= delta
		if _look <= 0.0:
			say(_after if _after != "" else Lines.CALM.pick_random())
			_after = ""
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
			if def.has("path") and doubt >= SEEK:                  # devriye gelip bakar
				if _post == Vector3.INF:
					_post = position
				d.y = 0.0
				var next: Vector3 = position + d.normalized() * 0.2
				if d.length() > 1.6 and next.distance_to(_post) < SEEK_FAR:
					_step(d, 1.15, delta)
		return
	if _post != Vector3.INF:                                       # bir şey bulamadı: ayrıldığı yere döner
		var home: Vector3 = (_post - position) * Vector3(1, 0, 1)
		if home.length() < 0.1 or not _step(home, 1.15, delta):
			_post = Vector3.INF
		return
	if def.has("doze"):                                            # başı önüne düşer
		body.look.target = global_position + global_basis.z * 0.9
	if def.has("path"):
		var path: Array = def["path"]
		var d: Vector3 = Villager.at(path[_next][0], path[_next][1]) - position
		d.y = 0.0
		if _wait > 0.0:
			_wait -= delta
			if watching():
				_face(_watch)
			return
		if d.length() < 0.2:
			if watching():                                         # yolunun ucunda durur, sönen ateşe bakar, gitmez
				_watch_left -= delta
				_face(_watch)
				if _watch_left <= 0.0:
					_watch = Vector3.INF
					say(Lines.FIRE_CALM)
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


func look_to(spot: Vector3) -> void:
	_face(spot)
	rotation.y = _yaw


func _face(spot: Vector3) -> void:
	_yaw = atan2(spot.x - position.x, spot.z - position.z)
	body.look.target = spot + Vector3(0, 0.8, 0)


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
	_hold = 1.1
	if def.get("idle", "dur") != "otur":
		body.gesture("sn/goster")
