extends "res://scripts/world/hun_camp.gd"
## Hun ordugâhında serbest yürüyüş: halkla konuşma, ipuçları, kır aygır görevi (stallion_errand.gd) ve konağın kapısı.
## Yerleşim hun_camp.gd'dedir. Burada hiçbir yer elle yazılmaz: kişiler oradaki adlarından, ağıl, kapı ve kıyı sabitlerden bulunur.
## Sözler data/story/hun_koyu.json'da; dosya yoksa halk susar.

signal arena_entered

const TalkBox := preload("res://scripts/world/talk_box.gd")
const MoveQuest := preload("res://scripts/progression/move_quest.gd")
const Errand := preload("res://scripts/world/stallion_errand.gd")
const FootGround := preload("res://scripts/world/foot_ground.gd")
const MENU := "res://scenes/main/main_menu.tscn"
const START := Vector3(0.8, 0, 32.0)              # güneydeki giriş
const SERHAN := Vector3(-2.6, 0, 23.4)
const GATE_Z := -20.5                            # konak avlusunun kapısı
const SHORE := 0.10                              # oyuncu sudan bu kadar yukarıda durur
const EDGE := 72.0

var player: Walker
var talk: TalkBox
var errand: Errand
var npcs: Array = []                             # {id, name, body, turn, lines, clue, later, said}
var clues: Dictionary = {}
var words: Dictionary = {}
var _near: Dictionary = {}
var _speaking: Dictionary = {}
var _turn_to: String = ""
var _side: float = 0.0
var _unseen: Array = []
var _at_gate: bool = false
var _leaving: bool = false
var _shake: float = 0.0


func build() -> void:
	words = MoveQuest.hun_words()
	super.build()
	FootGround.surface = func(x: float, z: float) -> Array: return [_height(x, z), _slope(x, z)]
	crowd.append([person("kervanbasi", _on(SERHAN.x, SERHAN.z), 40.0), "serhan"])
	for c: Array in crowd:
		_post(c[0].position, 0.32)
		if c[1] != "":
			var w: Dictionary = words.get("halk", {}).get(c[1], {})
			npcs.append({"id": c[1], "name": w.get("ad", ""), "body": c[0], "turn": c[0].rotation.y, "lines": w.get("sozler", []), "clue": w.get("ipucu", ""), "later": w.get("sonra", []), "said": false})
	for h: Node in herd.get_children():
		if h is Horse and h.position.y < 50.0:
			solid_box(Vector3(0.7, 2.0, 2.3), h.position + Vector3.UP, h.rotation.y)
	_bounds()
	player = Walker.new()
	player.position = _on(START.x, START.z, 0.15)
	add_child(player)
	player.face(Vector3(0, 0, -1))
	player.camera.environment = env
	player.camera.attributes = CameraAttributesPractical.new()
	talk = TalkBox.new()
	add_child(talk)
	talk.finished.connect(_talk_done)
	errand = Errand.new()
	add_child(errand)
	errand.build(self)
	if not errand.restore():
		talk.toast(note("giris"))
	_count()
	var st: Node = get_node_or_null("/root/Settings")
	quality(int(st.graphics) if st else Quality.DEFAULT)
	if DisplayServer.get_name() != "headless":
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	if get_node_or_null("/root/Sfx"):
		get_node("/root/Sfx").call("play_music", "hikaye")


func note(key: String) -> String:
	return str(words.get("yazi", {}).get(key, ""))


func _slope(x: float, z: float) -> Vector3:
	return Vector3(_height(x - 0.4, z) - _height(x + 0.4, z), 0.8, _height(x, z - 0.4) - _height(x, z + 0.4)).normalized()


func _count() -> void:
	talk.clues(clues.size(), npcs.filter(func(n: Dictionary) -> bool: return n["clue"] != "").size())


func npc(id: String) -> Dictionary:
	for n: Dictionary in npcs:
		if n["id"] == id:
			return n
	return {}


# --- sınırlar ---

func _post(at: Vector3, r: float) -> void:
	_round_wall(at, r - 0.1)


## Irmağın batı kıyısında, suyun bittiği yer.
func shore(z: float, up: float = SHORE) -> float:
	var x: float = stream(z)
	while _height(x, z) < WATER + up and x > stream(z) - 30.0:
		x -= 0.25
	return x


## Görünmez duvarlar: ırmağa girilmez, vadiden çıkılmaz, ağılın çitinden geçilmez, konağa kapıdan önce durulur.
func _bounds() -> void:
	var line: Array = []
	var z: float = -EDGE
	while z <= EDGE:
		line.append(Vector3(minf(shore(z), EDGE + 8.0), 0, z))
		z += 4.0
	line.append_array([Vector3(-EDGE, 0, EDGE), Vector3(-EDGE, 0, -EDGE), line[0]])
	for i in line.size() - 1:
		_wall(line[i], line[i + 1], 12.0)
	_wall(Vector3(-3.4, 0, GATE_Z - 0.9), Vector3(3.4, 0, GATE_Z - 0.9), 6.0)
	var n: int = 30
	for i in n:                                   # ağıl: batıdaki ağzı açık
		var a: float = -PI * 0.5 + 0.16 + (TAU - 0.32) * i / n
		var b: float = -PI * 0.5 + 0.16 + (TAU - 0.32) * (i + 1) / n
		_wall(PEN + Vector3(sin(a), 0, cos(a)) * PEN_R, PEN + Vector3(sin(b), 0, cos(b)) * PEN_R, 3.0)


func _wall(a: Vector3, b: Vector3, high: float) -> void:
	var mid: Vector3 = (a + b) * 0.5
	solid_box(Vector3(a.distance_to(b) + 0.2, high, 0.25), _on(mid.x, mid.z, high * 0.35), atan2(b.x - a.x, b.z - a.z) + PI * 0.5)


const BULK := {"silahlik": 0.8, "etlik": 0.8, "ocak": 0.7, "gergi": 0.7, "ot": 1.0, "eyer": 0.9, "sofra": 0.7}

## Silahlık, ocak, et sergisi gibi parçalar yerleşimle birlikte kendi engelini taşır.
func _place(name: String, at: Vector3, yaw: float, make: Callable, size: Vector3 = Vector3.ONE) -> Node3D:
	for k: String in BULK:
		if name.begins_with(k):
			_round_wall(at, BULK[k] * size.x)
	return super._place(name, at, yaw, make, size)


# --- her kare ---

func live(dt: float) -> void:
	super.live(dt)
	if player == null or errand == null:
		return
	if player.global_position.y < _height(player.global_position.x, player.global_position.z) - 1.0:      # zemine gömülmesin
		player.global_position = _on(player.global_position.x, player.global_position.z, 0.2)
	for n: Dictionary in npcs:
		var b: Folk = n["body"]
		var to: Vector3 = player.global_position - b.global_position
		var want: float = n["turn"]
		b.look.target = player.global_position + Vector3.UP * 1.55 if to.length() < 6.0 else Vector3.INF
		if (_speaking == n or to.length() < 2.6) and not b.idle.begins_with("otur"):
			want = atan2(to.x, to.z)
		b.rotation.y = lerp_angle(b.rotation.y, want, 1.0 - exp(-7.0 * dt))
	errand.live(dt)
	_frame_talk()
	_look_around()
	_shake = maxf(_shake - dt * 1.6, 0.0)
	for c: Camera3D in [player.camera, camera]:
		c.h_offset = 0.07 * _shake * _shake * sin(t * 71.0)
		c.v_offset = 0.10 * _shake * _shake * sin(t * 57.0 + 1.0)


func quake(power: float = 1.0) -> void:
	_shake = power


## Kamera sözü söyleyene geçer; önünden geçenler konuşma bitene kadar görünmez.
func _frame_talk() -> void:
	if _speaking.is_empty() or not talk.active:
		return
	var who: String = talk.speaker()
	var mine: bool = who == "Kayra"
	var you: Folk = _speaking["body"]
	var head: Vector3 = (player.body if mine else you).head_point()
	var others: Array = crowd.map(func(c: Array) -> Node3D: return c[0]).filter(func(n: Node3D) -> bool: return n != you)
	if who != _turn_to:
		if _turn_to == "" or not mine:
			_side = player.close_view(you.head_point(), player.body.head_point(), _side, others.map(func(n: Node3D) -> Vector3: return n.global_position), you.skeleton().has_meta("dolu_R"))
		if mine:
			player.close_view(head, you.head_point(), -_side)
		_turn_to = who
		for p: Array in [[player.body, mine], [you, not mine]]:
			p[0].talking = p[1]
			p[0].listening = not p[1]
		light.aim(head, player.talk_eye())
	for n: Node3D in others + errand.things():
		if n.visible and player.blocks(n.global_position, head, player.talk_eye()):
			n.visible = false
			_unseen.append(n)


func _look_around() -> void:
	if talk.active or _leaving or errand.busy():
		return
	_near = {}
	_at_gate = false
	var best: float = INF
	var face := -Vector3(sin(player.yaw), 0.0, cos(player.yaw))
	for n: Dictionary in npcs:
		if n["lines"].is_empty() and not errand.owns(n):
			continue
		var to: Vector3 = (n["body"].global_position - player.global_position) * Vector3(1, 0, 1)
		var score: float = to.length() + (1.0 - to.normalized().dot(face)) * 1.1
		if to.length() < 2.1 and score < best:
			best = score
			_near = n
	if not _near.is_empty():
		talk.hint(note("konus") % _near["name"])
	elif errand.hint() != "":
		talk.hint(errand.hint())
	elif absf(player.global_position.x) < 2.8 and absf(player.global_position.z - GATE_Z) < 2.2:
		_at_gate = true
		talk.hint(note("kapi"))
	else:
		talk.hint("")


func use() -> void:
	if _leaving:
		return
	if errand.page:
		errand.close_page()
	elif talk.active:
		talk.advance()
	elif errand.busy():
		return
	elif not _near.is_empty():
		begin(_near)
	elif errand.use():
		return
	elif _at_gate:
		_leaving = true
		arena_entered.emit()
		leave()


func begin(n: Dictionary) -> void:
	_speaking = n
	player.locked = true
	player.face(n["body"].global_position - player.global_position)
	_turn_to = ""
	talk.start(errand.lines(n) if errand.owns(n) else n["later"] if n["said"] and not n["later"].is_empty() else n["lines"])
	_frame_talk()


func _talk_done() -> void:
	var n: Dictionary = _speaking
	if n.is_empty():
		return
	player.locked = false
	player.close_end()
	for b: Folk in [player.body, n["body"]]:
		b.talking = false
		b.listening = false
	for u: Node3D in _unseen:
		u.visible = true
	_unseen.clear()
	light.off()
	_speaking = {}
	n["said"] = true
	if n["clue"] != "" and not clues.has(n["id"]):
		clues[n["id"]] = true
		_count()
		talk.toast(n["clue"])
	if errand.owns(n):
		errand.spoke()


## Destana bağlanana kadar kapı ana menüye döner.
func leave() -> void:
	get_tree().change_scene_to_file(MENU)


## Yükleme ekranının perde kalkmadan baktığı yerler.
func warm_views() -> Array:
	var out: Array = []
	for v: Array in [[START, POT], [POT + Vector3(0, 0, 12), HALL], [PEN + Vector3(-18, 0, 4), PEN], [Vector3(shore(0) - 9.0, 0, 6), Vector3(stream(-20), 0, -20)]]:
		out.append([_on(v[0].x, v[0].z, 1.7), _on(v[1].x, v[1].z, 1.5)])
	for n: Dictionary in npcs:
		out.append([n["body"].global_position + n["body"].global_basis.z * 1.7 + Vector3.UP * 1.6, n["body"].global_position + Vector3.UP * 1.35])
	return out


func _unhandled_input(event: InputEvent) -> void:
	if event.is_echo() or not event.is_pressed():
		return
	if event is InputEventKey and event.physical_keycode == KEY_ESCAPE or event is InputEventJoypadButton and event.button_index == JOY_BUTTON_START:
		get_viewport().set_input_as_handled()
		if errand.page:                          # defter sayfası açıkken Esc yalnızca sayfayı kapatır
			errand.close_page()
		elif not _leaving and talk.leaving():
			_leaving = true
			leave()
	elif event is InputEventKey and event.physical_keycode in [KEY_E, KEY_ENTER] or event is InputEventJoypadButton and event.button_index == JOY_BUTTON_A:
		get_viewport().set_input_as_handled()
		use()
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if talk.active:
			talk.advance()
		elif DisplayServer.get_name() != "headless":
			Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _exit_tree() -> void:
	FootGround.surface = Callable()
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	Quality.restore(get_viewport())
	Kit.clear()
