extends "res://scripts/world/night_canyon.gd"
## Sığınak baskını: kanyondaki Kara Tamgalı kampı, gece. Gölgede eğilerek ilerle, nöbetçileri arkadan bayılt, esiri çıkar, reisle 2D düelloya gir.
## Yakalanmak baskını bitirmez: reis hazırlıklı gelir, düelloya önde başlar (hideout_duel.gd).
## Yerleşim aşağıdaki tablolarda: x sağa, y kuzeye (kampın içine) metre.

signal duel_ready(caught: bool)

const Horse := preload("res://scripts/world/horse_body.gd")
const Villager := preload("res://scripts/world/villager.gd")
const Guard := preload("res://scripts/world/hideout_guard.gd")

const START := [-0.6, -37.0]
const SIDE := [-17.5, -13.0]       # yandaki geçit (hideout_ground.gd açar)
const CAGE := [-8.6, 9.0]
const TENT := [1.5, 16.5]
const FIRES := [[1.2, 0.0, 2.6, 13.0], [-2.6, 13.2, 1.8, 10.0]]          # x, y, güç, menzil
const MARK_TIME := 10.0            # izleri doğru okuyana nöbetçilerin yeri bu kadar saniye gösterilir
const GLOW := 6.5                  # ateşin bu kadar yakını aydınlık sayılır

## model, x, y, açı, ölçek, çarpışma
const PLACES := [
	["yol/kaya_2", -3.6, -30.0, 40, 1.1, "mesh"], ["yol/kaya_1", 3.4, -25.0, 110, 1.0, "mesh"], ["yol/kaya_3", -6.4, -18.4, 200, 1.1, "mesh"], ["yol/kaya_2", 1.4, -15.4, 300, 0.95, "mesh"],
	["yol/kagni", 6.6, -12.0, 25, 1.0, "mesh"], ["yol/sandik", -2.2, -10.6, 15, 1.0, "mesh"], ["yol/sandik", -3.1, -10.2, 70, 0.8, "mesh"], ["yol/kaya_1", -9.6, -8.0, 20, 0.9, "mesh"],
	["yol/siginak", 9.4, -2.4, 270, 1.35, "mesh"], ["yol/siginak", -9.6, -1.0, 90, 1.35, "mesh"], ["yol/siginak", 8.8, 6.4, 250, 1.35, "mesh"], ["yol/siginak", 1.5, 17.4, 180, 2.1, "mesh"],
	["yol/sandik", -5.6, 5.4, 35, 1.0, "mesh"], ["yol/sandik", -5.0, 6.5, 80, 0.85, "mesh"], ["kup", -4.6, 5.0, 0, 0.9, "mesh"], ["yol/kaya_3", 4.6, 9.4, 80, 0.8, "mesh"], ["kup", 4.4, 14.4, 0, 1.0, "mesh"],
	["yol/odun", 3.4, 1.6, 30, 1.0, ""], ["hali_kirmizi", 1.5, 14.6, 0, 1.0, ""], ["yol/balbal", -3.4, -21.5, 170, 1.1, ""],
	["yol/ot", 2.2, -33.0, 0, 1.0, ""], ["yol/ot", -2.8, -26.2, 70, 1.2, ""], ["yol/ot", 6.8, -19.0, 10, 1.1, ""], ["yol/ot", -7.4, -13.0, 200, 1.0, ""], ["yol/ot", 10.4, 1.8, 130, 0.9, ""], ["yol/ot", -10.8, 4.0, 40, 1.2, ""],
]
## Soldaki oturup uyuklar, sağdaki ateşe bakar, ikisi dolaşır.
const GUARDS := [
	{"path": [[-4.2, -22.6, 2.2], [4.8, -20.2, 2.2]], "yaw": [90]},
	{"at": [2.9, -2.4], "yaw": [215], "idle": "otur"},
	{"at": [-6.8, 2.2], "yaw": [60], "idle": "otur", "doze": true},
	{"path": [[5.8, 11.4, 2.6], [-5.0, 8.0, 2.6]], "yaw": [270]},
]
const SCOUT_AT := [9.4, -21.5, 5.6]   # kayalıktaki gözcü: x, y, yükseklik (yer yoksa zemine oturur)

var guards: Array = []
var captive: Folk
var chief: Folk
var serhan: Folk
var scout: Folk
var gate: Node3D
var stage: int = 0                     # 0 başlangıç konuşması, 1 esire git, 2 reise git, 3 düello
var caught: bool = false
var choked: int = 0
var freed: bool = false
var _busy: bool = false                # bayıltma ya da kafes açma sürüyor
var _near: Guard
var _use: String = ""
var _whisper: Label3D
var _whisper_left: float = 0.0
var _told: Dictionary = {}
var _chat: float = 6.0


func _ready() -> void:
	_sky_and_light()
	_ground()
	_props()
	for f: Array in FIRES:
		var c := Campfire.new()
		c.position = _at(f[0], f[1])
		add_child(c)
		c.build(f[2], f[3], -8.0)
		fires.append(c)
		_solid(0.45, c.position)
	for d: Dictionary in GUARDS:
		var g := Guard.new()
		add_child(g)
		g.build(d)
		g.position.y = ground.shape(g.position.x, -g.position.z).x
		g.alarm.connect(_alarm)
		guards.append(g)
	_cage()
	var from: Array = START
	var dir := Vector3(0, 0, -1)
	if Journey.raid_tracks >= 3:                 # izleri doğru okudu: yandaki geçitten girer, ilk devriye arkada kalır
		from = SIDE
		dir = Vector3(1, 0, 0)
	_stage(from[0], from[1], dir)
	talk.chosen.connect(_menu_pick)
	_keys.text = tr(Lines.KEYS)
	_company(player.position, dir)
	hud.fade(0.0, 1.6)
	await get_tree().create_timer(1.4).timeout
	_talk(Lines.ARRIVE, serhan, _start)


func _props() -> void:
	_place(PLACES)
	for d: Array in [[10.4, 12.6, 200, Color(0.55, 0.42, 0.36)], [11.2, 10.4, 230, Color(0.75, 0.72, 0.70)],
			[12.4, 14.6, 215, Color(0.42, 0.34, 0.30)], [9.4, 15.2, 170, Color(0.62, 0.50, 0.40)], [12.4, 8.2, 250, Color(0.50, 0.46, 0.44)]]:
		var h := Horse.new()
		add_child(h)
		h.build("", d[3])
		h.position = _at(d[0], d[1])
		h.rotation.y = deg_to_rad(d[2])
		_solid(0.9, h.position)


## Kalın dallardan kafes; ön yüzü açılan kapı. İçinde esir oturur.
func _cage() -> void:
	var c := Node3D.new()
	c.position = _at(CAGE[0], CAGE[1])
	c.rotation.y = PI * 0.5                      # kapısı doğuya, kampın ortasına bakar
	add_child(c)
	gate = Node3D.new()
	gate.position = Vector3(-0.9, 0, 0.9)
	c.add_child(gate)
	const H := 1.9
	for i in 7:
		var t: float = -0.9 + i * 0.3
		_pole(c, Vector3(t, 0, -0.9), Vector3(t, H, -0.9))
		_pole(c, Vector3(-0.9, 0, t), Vector3(-0.9, H, t))
		_pole(c, Vector3(0.9, 0, t), Vector3(0.9, H, t))
		_pole(c, Vector3(-0.95, H, t), Vector3(0.95, H, t))
		_pole(gate, Vector3(i * 0.3, 0.06, 0), Vector3(i * 0.3, H - 0.05, 0))
	for y: float in [0.35, 1.45]:
		_pole(c, Vector3(-1, y, -0.93), Vector3(1, y, -0.93))
		_pole(c, Vector3(-0.93, y, -1), Vector3(-0.93, y, 1))
		_pole(c, Vector3(0.93, y, -1), Vector3(0.93, y, 1))
		_pole(gate, Vector3(0, y, 0.03), Vector3(1.8, y, 0.03))
	var b := StaticBody3D.new()
	b.collision_layer = 1
	for d: Array in [[Vector3(0, 1, -0.9), Vector3(1.9, 2, 0.1)], [Vector3(-0.9, 1, 0), Vector3(0.1, 2, 1.9)], [Vector3(0.9, 1, 0), Vector3(0.1, 2, 1.9)], [Vector3(0, 1, 0.9), Vector3(1.9, 2, 0.1)]]:
		var cs := CollisionShape3D.new()
		var bx := BoxShape3D.new()
		bx.size = d[1]
		cs.shape = bx
		cs.position = d[0]
		b.add_child(cs)
	c.add_child(b)
	captive = Folk.new()                         # tuğcunun kendi modeli gelene kadar geçici gövde
	add_child(captive)
	captive.build("genc", "otur")
	captive.position = c.position
	captive.rotation.y = c.rotation.y
	_people[Lines.BEARER] = captive


func _pole(to: Node3D, a: Vector3, b: Vector3) -> void:
	var mi := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 0.028
	cm.bottom_radius = 0.034
	cm.height = a.distance_to(b)
	cm.radial_segments = 8
	cm.rings = 1
	mi.mesh = cm
	mi.material_override = Kit.material("ahsap")
	var y: Vector3 = (b - a).normalized()
	var x: Vector3 = (Vector3.RIGHT if absf(y.x) < 0.9 else Vector3.BACK).cross(y).normalized()
	mi.transform = Transform3D(Basis(x, y, x.cross(y)), (a + b) * 0.5)
	to.add_child(mi)


func _company(by: Vector3, dir: Vector3) -> void:
	var side: Vector3 = dir.cross(Vector3.UP)
	var a: Vector3 = by - dir * 1.6 + side * 1.6
	var b: Vector3 = by - dir * 2.5 + side * 2.7 if Journey.raid_tracks < 3 else by - dir * 2.9 + side * 0.5
	serhan = _person("kervanbasi", _at(a.x, -a.z), dir, "dur")
	Sneak.teach(serhan.skeleton(), serhan.player)
	scout = _person("gozcu", _at(b.x, -b.z), dir - side, "dur")
	chief = _person("atli", _at(TENT[0], TENT[1]), Vector3(0, 0, 1), "dur", {"kumas_kara": "keten_kizil"})
	chief.scale = Vector3.ONE * 1.07
	chief.visible = false
	_people[Lines.SERHAN] = serhan
	_people[Lines.SCOUT] = scout
	_people[Lines.CHIEF] = chief
	_whisper = Villager.balloon()
	_whisper.modulate = Color(0.75, 0.90, 1.0, 0.0)
	add_child(_whisper)


# ---------------------------------------------------------------- akış

func _start() -> void:
	_end_talk()
	stage = 1
	player.low = true
	if Journey.raid_tracks >= 2:
		for g: Guard in guards:
			g.show_mark(MARK_TIME)
	_objective(Lines.AIM_CAPTIVE)
	_keys.visible = true
	_shade.visible = true
	scout.position = _at(SCOUT_AT[0], SCOUT_AT[1])            # ikisi kayalığa çıkar
	scout.idle = "sn/comel"
	Sneak.teach(scout.skeleton(), scout.player)
	serhan.position = _at(SCOUT_AT[0] + 1.2, SCOUT_AT[1] - 1.6)
	serhan.idle = "sn/comel"


## 0 karanlık .. 1 ateşin dibi.
func light_at(p: Vector3) -> float:
	var best: float = 0.0
	for c: Campfire in fires:
		best = maxf(best, 1.0 - smoothstep(GLOW * 0.45, GLOW, Vector2(p.x - c.position.x, p.z - c.position.z).length()))
	return best


func _physics_process(delta: float) -> void:
	var watch: bool = stage in [1, 2] and not caught and not talk.active and not _leaving
	if not watch:
		return
	var lit: float = light_at(player.global_position)
	for g: Guard in guards:
		g.live(delta, player, lit)
		if caught:
			return


func _process(delta: float) -> void:
	if talk.active and not _menu:
		_talk_faces()
		return
	_whisper_left = maxf(0.0, _whisper_left - delta)
	_whisper.modulate.a = move_toward(_whisper.modulate.a, 1.0 if _whisper_left > 0.0 else 0.0, delta * 4.0)
	_whisper.outline_modulate.a = _whisper.modulate.a
	_whisper.position = player.position + Vector3(0, 1.75 if player.low else 2.15, 0)
	if stage not in [1, 2] or caught:
		return
	var lit: float = light_at(player.global_position)
	_shade.text = tr("Işıktasın") if lit > 0.35 else tr("Gölgedesin")
	_shade.add_theme_color_override("font_color", Color(1.0, 0.72, 0.35) if lit > 0.35 else Color(0.62, 0.78, 1.0))
	_advise()
	_gossip(delta)
	_look_around()


## Nöbetçiler ara sıra kendi aralarında konuşur.
func _gossip(delta: float) -> void:
	_chat -= delta
	if _chat > 0.0:
		return
	_chat = randf_range(9.0, 14.0)
	var up: Array = guards.filter(func(g: Guard) -> bool: return not g.out and not g.held and g.doubt < 0.1 and g.position.distance_to(player.position) < 16.0)
	if not up.is_empty():
		up.pick_random().say(Lines.CHAT[randi() % Lines.CHAT.size()])


## Gözcü kayadan yol gösterir (her söz bir kez, ilk nöbetçide).
func _advise() -> void:
	var g: Guard = guards[0]
	if not g.out and not g.held and player.position.distance_to(g.position) < 9.0:
		var to: Vector3 = (player.position - g.position).normalized()
		if g.facing().dot(to) > 0.3:
			_whisper_once("bekle", Lines.WAIT)
		elif g.facing().dot(to) < -0.3 and player.position.distance_to(g.position) < 6.0:
			_whisper_once("simdi", Lines.NOW)
	if not guards[1].out and player.position.z < 11.0:
		_whisper_once("gec", Lines.PASS)


func _whisper_once(key: String, text: String) -> void:
	if _told.has(key) or _whisper_left > 0.0:
		return
	_told[key] = true
	_whisper.text = tr(Lines.SCOUT) + ": " + tr(text)
	_whisper_left = 2.6


func _look_around() -> void:
	if _busy or _leaving or _menu:
		return
	_near = null
	_use = ""
	for g: Guard in guards:
		if g.open_to(player.global_position):
			_near = g
			_use = "bayilt"
	if _use == "" and not freed and player.position.distance_to(captive.position) < 2.4:
		_use = "kafes"
	if _use == "" and freed and player.position.distance_to(_at(TENT[0], TENT[1] - 2.6)) < 2.6:
		_use = "reis"
	talk.hint({"": "", "bayilt": "E: Bayılt", "kafes": "E: Kafesi aç", "reis": "E: Çadıra seslen"}[_use])


func use() -> void:
	if _leaving or _busy:
		return
	if talk.active:
		talk.advance()
	elif _use == "bayilt" and _near.open_to(player.global_position):
		_choke(_near)
	elif _use == "kafes":
		_open_cage()
	elif _use == "reis":
		_meet_chief()


func _choke(g: Guard) -> void:
	_busy = true
	talk.hint("")
	player.locked = true
	player.velocity = Vector3.ZERO
	var dir: Vector3 = g.facing()
	g.faint()
	var sfx: Node = get_node_or_null("/root/Sfx")
	if sfx:
		sfx.play("block", -14.0, 0.7)
	create_tween().tween_property(player, "position", Vector3(g.position.x, player.position.y, g.position.z) - dir * 0.46, 0.18)
	player.face(dir)
	player.low = true
	player.body.set_process(false)
	player.body.player.speed_scale = 1.0
	player.body.player.play("sn/bayilt", 0.12)
	await get_tree().create_timer(1.75).timeout
	player.body.set_process(true)
	player.locked = caught
	choked += 1
	_busy = false


func _open_cage() -> void:
	_busy = true
	talk.hint("")
	player.locked = true
	player.face(captive.position - player.position)
	create_tween().tween_property(gate, "rotation:y", -1.9, 0.9).set_trans(Tween.TRANS_SINE)
	await get_tree().create_timer(1.0).timeout
	_busy = false
	if caught:
		return
	freed = true
	player.low = false
	captive.idle = "dur"
	captive.position = player.position + (captive.position - player.position).normalized() * 1.25
	captive.position.y = _at(captive.position.x, -captive.position.z).y
	captive.rotation.y = atan2(player.position.x - captive.position.x, player.position.z - captive.position.z)
	serhan.idle = "dur"
	serhan.position = _at(captive.position.x + 0.5, -captive.position.z - 1.3)
	serhan.rotation.y = atan2(player.position.x - serhan.position.x, player.position.z - serhan.position.z)
	_talk(Lines.FREED, captive, _hush)


## "Ölmediler." sözünden sonra iki saniye susulur.
func _hush() -> void:
	await get_tree().create_timer(2.0).timeout
	if not _leaving:
		_talk(Lines.FREED_END, captive, _freed_end)


func _freed_end() -> void:
	player.locked = true
	var tw: Tween = hud.fade(1.0, 0.5)
	tw.tween_callback(func() -> void:                       # Serhan tuğcuyu kayalığa çıkarır
		captive.position = _at(SCOUT_AT[0] - 1.0, SCOUT_AT[1] - 1.8)
		captive.idle = "otur"
		serhan.position = _at(SCOUT_AT[0] + 1.2, SCOUT_AT[1] - 1.6)
		serhan.idle = "sn/comel"
		_end_talk()
		player.low = true
		stage = 2
		_objective(Lines.AIM_CHIEF)
		_shade.visible = true
		_keys.visible = true
		hud.fade(0.0, 0.6))


func _alarm(g: Guard) -> void:
	if caught or stage == 3:
		return
	caught = true
	talk.hint("")
	_whisper_left = 0.0
	talk.toast(tr(Lines.SCOUT) + ": " + tr(Lines.CAUGHT))
	g.point()
	player.locked = true
	player.low = false
	var sfx: Node = get_node_or_null("/root/Sfx")
	if sfx:
		sfx.play("knockdown", -4.0, 0.8)
	await get_tree().create_timer(2.6).timeout
	while _busy:
		await get_tree().process_frame
	_meet_chief()


## Reis çadırından çıkar; yakalanıldıysa Kayra'nın önünü keser.
func _meet_chief() -> void:
	stage = 3
	talk.hint("")
	player.locked = true
	player.low = false
	_aim.visible = false
	var tw: Tween = hud.fade(1.0, 0.45)
	await tw.finished
	if not caught:
		player.position = _at(TENT[0], TENT[1] - 4.6) + Vector3.UP * 0.05
	chief.visible = true
	var to: Vector3 = Vector3(0, 0, -1)
	if caught:                                              # açık bir yer bul: kampın içinden gelsin
		to = (_at(1.2, 3.0) - player.position).normalized()
	chief.position = _at(player.position.x + to.x * 1.9, -(player.position.z + to.z * 1.9))
	chief.rotation.y = atan2(-to.x, -to.z)
	hud.fade(0.0, 0.5)
	_talk(Lines.CHIEF_CAUGHT if caught else Lines.CHIEF_QUIET, chief, _duel)


func _duel() -> void:
	if _leaving:
		return
	_leaving = true
	duel_ready.emit(caught)
	Journey.raid_caught = caught
	hud.fade(1.0, 0.6).tween_callback(func() -> void: get_tree().change_scene_to_file(Journey.DUEL))


# ---------------------------------------------------------------- tuşlar

func _menu_pick(i: int) -> void:
	_menu = false
	player.locked = caught
	if DisplayServer.get_name() != "headless":
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	if i == 1:
		_leaving = true
		WorldLoader.open(get_tree(), Journey.VILLAGE, "Köye dönülüyor")


func _unhandled_input(event: InputEvent) -> void:
	if event.is_echo() or not event.is_pressed():
		return
	var key: int = (event as InputEventKey).physical_keycode if event is InputEventKey else 0
	var pad: int = (event as InputEventJoypadButton).button_index if event is InputEventJoypadButton else -1
	if key == KEY_ESCAPE or pad == JOY_BUTTON_START:
		get_viewport().set_input_as_handled()
		if stage in [1, 2] and not talk.active and not _busy and not caught:
			_menu = true
			player.locked = true
			talk.ask(Lines.SERHAN, "Vazgeçersek kafes kapalı kalır.", ["Devam et", "Köye dön"])
	elif key in [KEY_E, KEY_ENTER] or pad == JOY_BUTTON_A:
		get_viewport().set_input_as_handled()
		use()
	elif key in [KEY_C, KEY_CTRL] or pad == JOY_BUTTON_B:
		if stage in [1, 2] and not player.locked:
			player.low = not player.low
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if talk.active:
			talk.advance()
		elif DisplayServer.get_name() != "headless":
			Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


