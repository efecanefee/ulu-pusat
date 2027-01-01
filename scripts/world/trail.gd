extends "res://scripts/world/night_canyon.gd"
## İz sürme: baskından önce Sadık'la kısa gece yürüyüşü. Üç durakta iz okunur, doğru sayısı Journey.raid_tracks ile baskına taşınır:
## 3 = yandan giriş ve nöbetçi işareti, 2 = yalnız işaret, 0-1 = baskının bugünkü hâli. Yanlış okumak hiçbir şeyi zorlaştırmaz.

const FootGround := preload("res://scripts/world/foot_ground.gd")
const TrailGround := preload("res://scripts/world/trail_ground.gd")
const Patch := preload("res://scripts/world/track_patch.gd")

const Torch := preload("res://scripts/world/torch.gd")
const TorchArm := preload("res://scripts/world/torch_arm.gd")

const START := -37.5
const STOPS := [-27.0, -12.0]                # at sayısı, taze iz
const ARMS := 6.5                            # kollardaki izlerin yeri (y)
const DECIDE := 14.5                         # bunu geçen kolunu seçmiş sayılır
const REACH := 3.5
const SIZES := [4.6, 4.6, 3.8, 3.8]        # iz parçalarının eni
const LANES := [-1.22, -0.62, 0.0, 0.62, 1.22]

const PLACES := [
	["yol/kaya_2", -3.6, -33.0, 40, 0.9, "mesh"], ["yol/kaya_1", 4.6, -21.0, 110, 0.9, "mesh"], ["yol/kaya_3", -2.6, -18.0, 200, 0.8, "mesh"], ["yol/kaya_1", 4.4, -6.0, 20, 0.8, "mesh"],
	["yol/kaya_3", 0.0, 9.6, 80, 1.3, "mesh"], ["yol/ot", 2.6, -33.5, 0, 1.0, ""], ["yol/ot", -3.0, -23.0, 70, 1.1, ""], ["yol/ot", 3.6, -16.6, 10, 1.0, ""], ["yol/ot", -2.4, -5.4, 200, 1.0, ""],
	["yol/ot", 0.6, 6.4, 130, 0.9, ""], ["yol/odun", -4.0, -9.0, 30, 0.8, ""],
]

var scout: Folk
var aziz: Folk                               # meşaleyi taşır, izleri aydınlatır
var torch: Torch
var arm := TorchArm.new()                    # meşaleyi yukarıda tutan kol
var right: Array = [false, false, false]
var seen: Array = [false, false]             # cevaplanan duraklar
var fresh: int = 1                           # taze iz: -1 solda, 1 sağda
var cart: int = 1                            # tekerin gittiği kol
var open: bool = false                       # oyuncu serbest
var looking: int = -1                        # -1 değil: 0, 1 durak; 2 sol kol, 3 sağ kol
var _wrong_arm: bool = false
var _asking: String = ""                     # başla | durak | menu
var _use: int = -1
var _cam: Camera3D
var _marks: Array = []
var _told_fork: bool = false
var _sweeping: Tween


func _ready() -> void:
	FootGround.surface = FootGround.from_height(func(x: float, z: float) -> float: return ground.shape(x, -z).x)
	tree_exiting.connect(func() -> void: FootGround.surface = Callable())
	ground = TrailGround.new()
	randomize()
	fresh = 1 if randf() < 0.5 else -1
	cart = 1 if randf() < 0.5 else -1
	Journey.raid_tracks = 0
	_sky_and_light()
	moon.rotation_degrees = Vector3(-38, 118, 0)          # yandan: çukurların kenarı gölgelenir
	for i in 4:
		var s: Vector3 = spot(i)
		(ground as TrailGround).pits.append([s.x, s.y, s.z, SIZES[i], 3.8])
	_ground(0.22)
	_place(PLACES)
	_tracks()
	_prints()
	_stage(ground.middle(START), START, Vector3(0, 0, -1))
	talk.chosen.connect(_chosen)
	_keys.text = tr(Lines.LOOK)
	scout = _person("gozcu", _at(ground.middle(START + 2.4) + 0.9, START + 2.4), Vector3(0, 0, 1), "dur")
	Sneak.teach(scout.skeleton(), scout.player)
	_people[Lines.SCOUT] = scout
	aziz = _person("nobetci", _at(ground.middle(START + 2.4) - 0.7, START + 2.7), Vector3(0, 0, 1), "dur")
	aziz.skeleton().add_child(arm)
	Sneak.teach(aziz.skeleton(), aziz.player)
	torch = Torch.new()
	aziz.add_child(torch)
	torch.build(1.0)
	_people[Lines.WATCHMAN] = aziz
	_cam = Camera3D.new()
	_cam.fov = 50.0
	_cam.near = 0.05
	add_child(_cam)
	hud.fade(0.0, 1.6)
	await get_tree().create_timer(1.4).timeout
	_talk(Lines.TRAIL, scout, func() -> void: _ask("basla", Lines.TRAIL_ASK, [Lines.TRAIL_GO, Lines.TRAIL_SKIP]))


## Durağın ortası (x, y) ve yönü. 0, 1 durak; 2 sol kol, 3 sağ kol.
func spot(i: int) -> Vector3:
	if i < 2:
		var y: float = STOPS[i]
		return Vector3(ground.middle(y), y, atan(ground.middle(y + 0.5) - ground.middle(y - 0.5)))
	var s: int = -1 if i == 2 else 1
	return Vector3(ground.arm(ARMS, s), ARMS, atan(ground.arm(ARMS + 0.5, s) - ground.arm(ARMS - 0.5, s)))


func _tracks() -> void:
	var mat: Material = (find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D).material_override
	for i in 4:
		var p := Patch.new()
		add_child(p)
		p.setup(SIZES[i], 3.8)
		match i:
			0:                                               # beş at: biri ağır, birinin nalı kırık (yalpalar), biri dar adımlı
				var order: Array = [{"start": 0.1}, {"deep": 1.5, "start": 0.35}, {"broken": true, "gap": 0.16, "start": 0.2}, {"step": 0.44, "gap": 0.07}, {"start": 0.5}]
				order.shuffle()
				for k in 5:
					p.add_horse(LANES[k], 10 + k, order[k])
			1:                                               # taze ve dolmuş iz yan yana
				for k in 2:
					p.add_horse(fresh * (0.70 + k * 0.62), 20 + k, {"start": 0.15 + k * 0.3})
					p.add_horse(-fresh * (0.70 + k * 0.62), 30 + k, {"full": true, "start": 0.3 - k * 0.2})
			_:
				var with_cart: bool = (cart < 0) == (i == 2)
				p.add_horse(-1.12, 40 + i, {"start": 0.2})
				p.add_horse(1.12, 50 + i, {"start": 0.4})
				if with_cart:
					p.add_cart(0.0)
					p.add_barefoot(0.0)
				else:
					p.add_horse(-0.3, 60 + i, {"start": 0.0})
		var s: Vector3 = spot(i)
		p.build(ground, s.x, s.y, s.z, mat)
		var l := SpotLight3D.new()                           # duvarın kestiği ay ışığını izin üstüne yandan indirir
		l.light_color = Color(0.66, 0.76, 1.0)
		l.light_energy = 5.0
		l.spot_range = 9.0
		l.spot_angle = 34.0
		l.spot_angle_attenuation = 0.7
		add_child(l)
		var mid: Vector3 = _at(s.x, s.y)
		var across := Vector3(cos(s.z), 0, sin(s.z))
		l.look_at_from_position(mid - across * 4.6 + Vector3(0, 2.3, 0), mid)


## Duraklar arasında süren nal izleri (yoldaki izlerin dokusu ve gölgelendiricisi). Kırık nallı at da aynı izi bırakır, ayrıntı duraklarda görülür.
func _prints() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var spots: Array = []
	for k in 5:
		var y: float = START + 6.0 + rng.randf() * 0.6
		var foot: int = 0
		while y < 21.0:
			var arm: int = 0 if y < TrailGround.FORK + 1.0 else (cart if k in [0, 4] else -cart)
			var mid: float = ground.middle(y) if arm == 0 else ground.arm(y, arm)
			var turn: float = -atan((ground.middle(y + 0.5) - ground.middle(y - 0.5)) if arm == 0 else (ground.arm(y + 0.5, arm) - ground.arm(y - 0.5, arm)))
			for back: float in [0.0, -0.22]:
				var x: float = mid + LANES[k] + (0.10 if foot % 2 else -0.10) + rng.randf_range(-0.03, 0.03)
				if ground.dug(x, y + back) == 0.0:
					spots.append([_at(x, y + back) + Vector3.UP * 0.03, turn + rng.randf_range(-0.12, 0.12)])
			y += 0.72
			foot += 1
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://assets/world/shaders/iz.gdshader")
	mat.set_shader_parameter("iz", load("res://assets/world/tex/nal_izi.webp"))
	var q := QuadMesh.new()
	q.size = Vector2.ONE * 0.33
	q.orientation = PlaneMesh.FACE_Y
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.mesh = q
	mm.instance_count = spots.size()
	for i in spots.size():
		mm.set_instance_transform(i, Transform3D(Basis(Vector3.UP, spots[i][1]), spots[i][0]))
		mm.set_instance_custom_data(i, Color(0.0, rng.randf_range(0.7, 1.0), 1.0, 0.0))
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)


# ---------------------------------------------------------------- akış

func _ask(what: String, line: String, options: Array) -> void:
	_asking = what
	player.locked = true
	talk.ask(Lines.SCOUT, line, options)


func _chosen(i: int) -> void:
	var what: String = _asking
	_asking = ""
	if DisplayServer.get_name() != "headless":
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	match what:
		"basla":
			_end_talk()
			if i == 1:
				_leave(0)
			else:
				_free()
				_objective(Lines.AIM_TRAIL)
		"menu":
			_menu = false
			_free()
			if i == 1:
				_leave(0)
			elif i == 2:
				_leaving = true
				WorldLoader.open(get_tree(), Journey.VILLAGE, "Köye dönülüyor")
		"durak":
			if i == 3:
				_sweep(looking)
			else:
				_answer(looking, i)


func _free() -> void:
	open = true
	player.locked = false
	_keys.visible = false


## Kampa geçer; doğru sayısı baskının başlangıcını belirler.
func _leave(tracks: int) -> void:
	_leaving = true
	open = false
	player.locked = true
	Journey.raid_tracks = tracks
	WorldLoader.open(get_tree(), Journey.HIDEOUT, "Kampa varılıyor")


## Kayra izin başına çömelir, kamera izin üstüne iner.
func look(i: int) -> void:
	looking = i
	talk.hint("")
	player.locked = true
	player.velocity = Vector3.ZERO
	player.low = true
	var s: Vector3 = spot(i)
	var mid: Vector3 = _at(s.x, s.y)
	var fwd := Vector3(sin(s.z), 0, -cos(s.z))
	var side := Vector3(cos(s.z), 0, sin(s.z))
	player.position = _at(s.x - fwd.x * 2.0 + side.x * 1.5, s.y + fwd.z * 2.0 - side.z * 1.5) + Vector3.UP * 0.1
	player.face(mid - player.position)
	var shift: Vector3 = side * (1.0 if i < 2 else 0.0)            # solda soru kutusu durur: iz sağda kalsın
	var to := Transform3D(Basis.IDENTITY, mid - shift - fwd * 2.6 + Vector3(0, 3.0, 0)).looking_at(mid - shift - fwd * 0.05, Vector3.UP)
	_cam.global_transform = player.camera.global_transform
	_cam.current = true
	var tw := create_tween()
	tw.tween_property(_cam, "global_transform", to, 0.9).set_trans(Tween.TRANS_SINE)
	await tw.finished
	if looking != i:
		return
	_kneel(i, 1.0)
	if i < 2:
		var q: Array = Lines.HORSES if i == 0 else Lines.FRESH
		_ask("durak", q[0], q[1] + [Lines.CLOSER])
	else:
		talk.hint(Lines.STAND)


## Aziz izin öbür ucunda çömelir; k: -1 sol kenar .. 1 sağ kenar.
func _kneel(i: int, k: float) -> void:
	var s: Vector3 = spot(i)
	var fwd := Vector3(sin(s.z), 0, -cos(s.z))
	var side := Vector3(cos(s.z), 0, sin(s.z))
	aziz.speed = 0.0
	aziz.idle = "sn/comel"
	arm.lift = 0.0
	aziz.position = _at(s.x, s.y) + fwd * 1.75 + side * (k * 1.5)
	aziz.position.y = _at(aziz.position.x, -aziz.position.z).y
	aziz.rotation.y = atan2(-fwd.x, -fwd.z)


## "Aziz, ışığı indir": meşale izlerin üstünden alçaktan geçer, gölgeler tek tek uzar. Sonra soru yeniden sorulur.
func _sweep(i: int) -> void:
	player.locked = true
	var tw := create_tween()
	_sweeping = tw
	tw.tween_method(func(k: float) -> void: _kneel(i, k), 1.0, -1.0, 2.6).set_trans(Tween.TRANS_SINE)
	tw.tween_method(func(k: float) -> void: _kneel(i, k), -1.0, 1.0, 2.6).set_trans(Tween.TRANS_SINE)
	var q: Array = Lines.HORSES if i == 0 else Lines.FRESH
	_then = func() -> void: _ask("durak", q[0], q[1])
	talk.start([[Lines.WATCHMAN, Lines.CLOSER_HINT[i]]])


func stand() -> void:
	looking = -1
	if _sweeping:                                            # Aziz ışığı gezdirirken kalkıldıysa geri çekilmesin
		_sweeping.kill()
		_sweeping = null
	aziz.idle = "dur"
	arm.lift = 1.0
	talk.hint("")
	player.low = false
	player.camera.current = true
	for m: Node in _marks:
		m.queue_free()
	_marks.clear()
	_end_talk()
	_free()


func _answer(i: int, pick: int) -> void:
	seen[i] = true
	right[i] = pick == (1 if i == 0 else 0 if fresh < 0 else 1)
	_show_truth(i)
	var q: Array = Lines.HORSES if i == 0 else Lines.FRESH
	_then = stand
	player.locked = true
	talk.start([[Lines.SCOUT, q[2] if right[i] else q[3]]] + (Lines.BROTHER if i == 1 else []))


## Sadık doğrusunu yerde gösterir: atlar sayılır ya da taze iz ışıklanır.
func _show_truth(i: int) -> void:
	var s: Vector3 = spot(i)
	var fwd := Vector3(sin(s.z), 0, -cos(s.z))
	var side := Vector3(cos(s.z), 0, sin(s.z))
	if i == 0:
		for k in 5:
			var l: Label3D = sign_label(64)
			l.text = str(k + 1)
			l.position = _at(s.x, s.y) + side * float(LANES[k]) + fwd * 1.15 + Vector3.UP * 0.15
			add_child(l)
			_marks.append(l)
	else:
		var o := OmniLight3D.new()
		o.light_color = Color(1.0, 0.68, 0.34)
		o.light_energy = 1.6
		o.omni_range = 1.7
		o.position = _at(s.x, s.y) + side * (fresh * 1.0) + Vector3.UP * 0.7
		add_child(o)
		_marks.append(o)


func _process(delta: float) -> void:
	_fade_whisper(delta)
	if torch.get_parent() == aziz:
		torch.follow(aziz.skeleton(), aziz)
	if _leaving:
		return
	if talk.active:
		scout.speed = 0.0                                     # konuşurken yerinde yürümesinler
		aziz.speed = 0.0
		if looking < 0 and not _menu:
			_talk_faces()
		return
	if open and looking < 0:                                  # ize bakılırken ikisi de yerinde kalır
		_walk_scout(delta)
		_walk_aziz(delta)
	else:
		scout.speed = 0.0
		aziz.speed = 0.0
	if not open or looking >= 0:
		return
	_use = -1
	for i in 4:
		var s: Vector3 = spot(i)
		if (i >= 2 or not seen[i]) and Vector2(player.position.x - s.x, -player.position.z - s.y).length() < REACH:
			_use = i
	talk.hint(Lines.LOOK if _use >= 0 else "")
	var y: float = -player.position.z
	if not _told_fork and y > TrailGround.FORK - 1.5:
		_told_fork = true
		_tell(Lines.SCOUT, Lines.FORK, 4.0)
	if y > DECIDE:
		_decide(1 if player.position.x > ground.middle(y) else -1)


func _decide(side: int) -> void:
	if side != cart:
		if not _wrong_arm:
			_wrong_arm = true
			_tell(Lines.SCOUT, Lines.FORK_WRONG, 4.0)
		return
	right[2] = not _wrong_arm
	open = false
	player.locked = true
	talk.hint("")
	await hud.fade(1.0, 0.35).finished
	if _leaving:
		return
	var y: float = -player.position.z
	scout.speed = 0.0
	scout.position = _at(ground.arm(y + 1.8, side), y + 1.8)
	var d: Vector3 = player.position - scout.position
	scout.rotation.y = atan2(d.x, d.z)
	aziz.speed = 0.0
	aziz.position = _at(ground.arm(y + 1.5, side) - 1.2, y + 1.5)
	aziz.rotation.y = atan2(player.position.x - aziz.position.x, player.position.z - aziz.position.z)
	torch.plant(self, _at(aziz.position.x - 0.55, -aziz.position.z - 0.1))
	arm.lift = 0.0
	hud.fade(0.0, 0.35)
	var n: int = right.count(true)
	var lines: Array = [[Lines.SCOUT, Lines.FORK_RIGHT]]
	if n == 3:
		lines.append([Lines.SCOUT, Lines.SIDE_WAY])
	lines.append_array(Lines.PLANT)
	lines.append([Lines.SCOUT, Lines.AHEAD])
	_talk(lines, scout, _leave.bind(n))


## Sadık sıradaki izin yanına yürür ve orada bekler.
func _walk_scout(delta: float) -> void:
	var y: float = -player.position.z
	var i: int = 0 if not seen[0] and y < STOPS[0] + 4.0 else 1 if not seen[1] and y < STOPS[1] + 4.0 else 2
	var goal: Vector3 = _at(ground.middle(TrailGround.FORK), TrailGround.FORK + 1.0)
	if i < 2:
		var s: Vector3 = spot(i)
		goal = _at(s.x + 2.6, s.y + 1.2)
	var d: Vector3 = goal - scout.position
	d.y = 0.0
	if d.length() < 0.25:
		scout.speed = 0.0
		var p: Vector3 = player.position - scout.position
		scout.rotation.y = lerp_angle(scout.rotation.y, atan2(p.x, p.z), 1.0 - exp(-3.0 * delta))
		return
	# izlere basmaz: önce yolun sağ kenarına açılır
	var at_y: float = -scout.position.z
	var lane: float = ground.middle(at_y + 1.0) + 2.6
	var dir := d.normalized() if d.length() < 3.0 else Vector3(lane - scout.position.x, 0, -1.0).normalized()
	scout.speed = 2.3
	scout.position += dir * minf(2.3 * delta, d.length())
	scout.position.y = _at(scout.position.x, -scout.position.z).y
	scout.rotation.y = lerp_angle(scout.rotation.y, atan2(dir.x, dir.z), 1.0 - exp(-6.0 * delta))


## Aziz meşaleyle Kayra'nın bir iki adım önünde, solunda yürür: yolu aydınlatır, hep görünür. O durunca durur.
func _walk_aziz(delta: float) -> void:
	var y: float = -player.position.z
	var goal: Vector3 = _at(clampf(player.position.x - 1.7, ground.middle(y) - 3.2, ground.middle(y) + 3.0), minf(y + 1.5, TrailGround.FORK - 0.5))
	var d: Vector3 = goal - aziz.position
	d.y = 0.0
	if d.length() < (0.35 if aziz.speed > 0.0 else 1.2):
		aziz.speed = 0.0
		return
	aziz.speed = clampf(d.length() * 1.6, 1.0, 4.4)
	aziz.position += d.normalized() * minf(aziz.speed * delta, d.length())
	aziz.position.y = _at(aziz.position.x, -aziz.position.z).y
	aziz.rotation.y = lerp_angle(aziz.rotation.y, atan2(d.x, d.z), 1.0 - exp(-6.0 * delta))


# ---------------------------------------------------------------- tuşlar

func use() -> void:
	if _leaving:
		return
	if talk.active:
		talk.advance()
	elif looking >= 2:
		stand()
	elif open and looking < 0 and _use >= 0:
		look(_use)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_echo() or not event.is_pressed():
		return
	var key: int = (event as InputEventKey).physical_keycode if event is InputEventKey else 0
	var pad: int = (event as InputEventJoypadButton).button_index if event is InputEventJoypadButton else -1
	if key == KEY_ESCAPE or pad == JOY_BUTTON_START:
		get_viewport().set_input_as_handled()
		if open and looking < 0 and not talk.active and not _leaving:
			_menu = true
			talk.hint("")
			_ask("menu", Lines.TRAIL_MENU, ["Devam et", Lines.TRAIL_SKIP, "Köye dön"])
	elif key in [KEY_E, KEY_ENTER] or pad == JOY_BUTTON_A:
		get_viewport().set_input_as_handled()
		use()
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if talk.active:
			talk.advance()
		elif DisplayServer.get_name() != "headless":
			Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
