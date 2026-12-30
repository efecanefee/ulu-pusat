extends Node3D
## Köydeki üç dost anı: baskından sonra arena kapısının önündeki sofra (yedi tas), Yağız'ın kapıya kadar eşlik etmesi
## ve Efehan'ın arenaya girmeden önceki tek sorusu. Metinler serhan_lines.gd'de.

const Kit := preload("res://scripts/world/world_kit.gd")
const Folk := preload("res://scripts/world/folk_body.gd")
const Villager := preload("res://scripts/world/villager.gd")
const Journey := preload("res://scripts/world/journey.gd")
const Hud := preload("res://scripts/world/ride_hud.gd")
const TalkLight := preload("res://scripts/world/talk_light.gd")
const Lines := preload("res://scripts/world/serhan_lines.gd")

const TABLE := Vector2(0.8, 7.9)            # sofranın ortası (x, kuzey)
const ROUND := 1.32
## Sofradaki yerler: ad -> açı (derece; 0 kapıya bakan yan). Efehan önce ayaktadır, sonra Sadık'ın yerine oturur.
const SEATS := {"Kayra": 180.0, "Serhan": 128.0, "Yağız": 76.0, "Emir": 284.0, "Aziz": 334.0, "Sadık": 230.0}
const STAND := {"Efehan": [26.0, 1.95], "Sadık": [204.0, 2.35]}       # ayakta durulan yerler: [açı, uzaklık]

var village: Node3D
var hud: Hud
var camera: Camera3D
var table: Node3D
var _light := TalkLight.new()
var _who: Dictionary = {}                   # ad -> [kök, gövde]
var _saved: Array = []                      # sofradan önceki yerleri
var _mode: String = ""                      # "" | sofra | soru | cevap
var _line: int = -1
var _last: String = ""                      # bir önceki konuşan: söz ona söylenir
var _walk: String = ""                      # "" | yuruyor | bitti
var _step: int = 0
var _said: float = 0.0                      # sıradaki sözüne kalan süre


func build(to: Node3D) -> void:
	village = to
	add_child(_light)
	hud = Hud.new()
	add_child(hud)
	hud.only_curtain()
	hud.fade(0.0, 0.0)
	village.talk.chosen.connect(_chosen)
	if Journey.raid_won() and not Journey.feast_done():
		_set_table()


func busy() -> bool:
	return _mode != ""


# --- Sofra ---

func _set_table() -> void:
	table = Node3D.new()
	table.position = Villager.at(TABLE.x, TABLE.y)
	add_child(table)
	var rug: Node3D = Kit.make("hali_kirmizi")
	rug.scale = Vector3(1.15, 1.0, 1.15)
	rug.position.y = 0.012
	table.add_child(rug)
	var pot: Node3D = Kit.make("kup")
	pot.scale = Vector3.ONE * 0.24
	pot.position = Vector3(0.0, 0.02, 0.0)
	table.add_child(pot)
	for i in 7:
		var b: MeshInstance3D = _bowl()
		b.position = _around(i * TAU / 7.0 + 0.2, 0.62) + Vector3.UP * 0.02
		table.add_child(b)
	var l := OmniLight3D.new()
	l.position = Vector3(0, 1.25, 0)
	l.light_color = Color(1.0, 0.62, 0.32)
	l.light_energy = 1.1
	l.omni_range = 4.5
	table.add_child(l)
	village.life.doves.visible = false


static func _around(a: float, r: float) -> Vector3:
	return Vector3(sin(a), 0.0, -cos(a)) * r


## Pişmiş toprak tas: içi çukur döner yüzey.
func _bowl() -> MeshInstance3D:
	const OUT := [[0.030, 0.0], [0.034, 0.010], [0.062, 0.030], [0.080, 0.062], [0.076, 0.063], [0.058, 0.036], [0.0, 0.026]]
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in OUT.size():
		for k in 25:
			var a: float = k * TAU / 24.0
			st.set_uv(Vector2(k / 24.0, i / 6.0))
			st.add_vertex(Vector3(sin(a) * OUT[i][0], OUT[i][1], cos(a) * OUT[i][0]))
	for i in OUT.size() - 1:
		for k in 24:
			var q: int = i * 25 + k
			for j: int in [q, q + 25, q + 1, q + 1, q + 25, q + 26]:
				st.add_index(j)
	st.generate_normals()
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	var m: StandardMaterial3D = Kit.material("comlek").duplicate()
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	mi.material_override = m
	return mi


## Sofra kurulu ve Kayra başında mı?
func near_table() -> bool:
	if table == null or Journey.raid_back or _mode != "":
		return false
	return Vector2(village.player.position.x - table.position.x, village.player.position.z - table.position.z).length() < 2.5


func sit() -> bool:
	if not near_table():
		return false
	_mode = "sofra"
	village.player.locked = true
	village.talk.hint("")
	hud.fade(1.0, 0.6).tween_callback(_begin_feast)
	return true


func _begin_feast() -> void:
	var c: Node = village.company
	for f: Dictionary in [c.serhan, c.keeper, c.scout, c.yagiz, c.aziz, c.banner]:
		if not f.is_empty():
			_who[f["def"]["name"]] = [f["root"], f["body"]]
	if c.banner.is_empty() and village.raid.bearer:
		_who[Lines.BANNER] = [village.raid.bearer, village.raid.bearer]
	_who["Kayra"] = [village.player, village.player.body]
	for n: String in _who:
		var root: Node3D = _who[n][0]
		_saved.append([root, _who[n][1], root.global_transform, _who[n][1].idle])
		if SEATS.has(n):
			_put(n, deg_to_rad(SEATS[n]), ROUND, true)
	_put(Lines.KEEPER, deg_to_rad(STAND["Efehan"][0]), STAND["Efehan"][1], false)
	c.stage(false)
	camera = Camera3D.new()
	add_child(camera)
	camera.current = true
	_line = -1
	village.talk.start(Lines.FEAST + ([Lines.FEAST_TRADER] if Journey.by_road and not Journey.helped else []))
	_shot()
	hud.fade(0.0, 0.9)


func _put(n: String, a: float, r: float, seated: bool) -> void:
	if not _who.has(n):
		return
	var root: Node3D = _who[n][0]
	root.global_position = table.position + _around(a, r)
	var to: Vector3 = table.position - root.global_position
	if n == "Kayra":
		root.face(to)
	else:
		root.rotation.y = atan2(to.x, to.z)
	_who[n][1].idle = "otur" if seated else "dur"
	_who[n][1].speed = 0.0


## Her sözde kamera konuşana geçer; anlatılan yerlerde sofranın tamamı görünür.
func _shot() -> void:
	var i: int = village.talk.index()
	if i == _line:
		return
	_line = i
	if i == Lines.FEAST_SWAP:                              # Sadık kalkar, Efehan onun yerine oturur
		_put(Lines.KEEPER, deg_to_rad(SEATS["Sadık"]), ROUND, true)
		_put(Lines.SCOUT, deg_to_rad(STAND["Sadık"][0]), STAND["Sadık"][1], false)
	var who: String = village.talk.speaker()
	var to_whom: String = _last if _last != "" and _last != who else (Lines.BANNER if who != Lines.BANNER else Lines.RIGHT_HAND)
	for n: String in _who:
		_who[n][1].talking = n == who
		var eyes: String = to_whom if n == who else who
		_who[n][1].look.target = _who[eyes][1].head_point() if _who.has(eyes) and eyes != n else Vector3.INF
	if _who.has(who):
		_last = who
	var mid: Vector3 = table.position + Vector3.UP * 0.75
	if not _who.has(who):
		var side: float = -1.0 if i > Lines.FEAST_SWAP else 1.0
		camera.look_at_from_position(table.position + Vector3(2.5 * side, 1.95, 3.7), mid)
		camera.fov = 48.0
		_light.off()
		return
	var head: Vector3 = _who[who][1].head_point()
	var to: Vector3 = (mid - head) * Vector3(1, 0, 1)
	to = to.normalized().rotated(Vector3.UP, 0.32)
	camera.look_at_from_position(head + to * 1.75 + Vector3(0, 0.10, 0), head + Vector3(0, -0.17, 0))
	camera.fov = 40.0
	_light.aim(_light.to_local(head), _light.to_local(camera.position))
	_light.snap()


func _end_feast() -> void:
	Journey.end_feast()
	hud.fade(1.0, 0.7).tween_callback(func() -> void:
		for e: Array in _saved:
			e[0].global_transform = e[2]
			e[1].idle = e[3]
			e[1].talking = false
			e[1].look.target = Vector3.INF
		_saved.clear()
		_who.clear()
		_light.off()
		camera.queue_free()
		table.queue_free()
		table = null
		village.life.doves.visible = true
		village.company.stage(true)
		village.player.show_camera()
		village.player.locked = false
		_mode = ""
		hud.fade(0.0, 0.8))


# --- Kapı sorusu ---

## Arenaya girilirken: Efehan daha sormadıysa sorar. false: soracak bir şey yok, vedalaşmaya geçilir.
func at_gate() -> bool:
	if Journey.gate_answer >= 0:
		return false
	_mode = "soru"
	var k: Dictionary = village.company.keeper
	village.player.locked = true
	village.player.close_view(k["body"].head_point(), village.player.body.head_point(), 0.0, [], true)
	village.player.face(k["root"].global_position - village.player.global_position)
	village.talk_light.aim(k["body"].head_point(), village.player.talk_eye())
	village.talk.ask(Lines.KEEPER, Lines.GATE_ASK, Lines.GATE_OPTIONS)
	return true


func _chosen(i: int) -> void:
	if _mode != "soru":
		return
	Journey.gate_answer = i
	_mode = "cevap"
	if DisplayServer.get_name() != "headless":
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	var k: Dictionary = village.company.keeper
	k["def"]["lines"] = [[Lines.KEEPER, Lines.GATE_ANSWERS[i]]]
	village._begin(k)


## Konuşma bitti. true: bu dosyanın konuşmasıydı.
func spoke() -> bool:
	match _mode:
		"sofra":
			village.player.locked = true
			_end_feast()
			return true
		"cevap":
			_mode = ""
			village.part()
			return true
	return false


# --- Yağız'ın eşliği ---

## Yağız'la konuştuktan sonra kapıya doğru yürüyen Kayra'nın yanına takılır, yol boyu konuşur, kapıda durur.
func escorting(f: Dictionary) -> bool:
	return _walk == "yuruyor" and f == village.company.yagiz


func _escort(delta: float) -> void:
	var y: Dictionary = village.company.yagiz
	var p: Vector3 = village.player.position
	var north: float = -p.z
	if _walk == "" and y["said"] > 0 and north > 0.2 and north < 6.0 and absf(p.x) < 3.4 and not village.talk.active and _mode == "" and not near_table():
		_walk = "yuruyor"
		_step = 0
		_said = 0.0
	if _walk != "yuruyor":
		return
	var root: Node3D = y["root"]
	var b: Folk = y["body"]
	b.speed = 0.0
	if village.talk.active or _mode != "":
		return
	var goal := Vector3(clampf(p.x - 1.15, -2.6, 2.6), 0.0, maxf(p.z + 0.15, -9.6))
	var d: Vector3 = (goal - root.position) * Vector3(1, 0, 1)
	var want: float = atan2(p.x - root.position.x, p.z - root.position.z)
	if d.length() > 0.35:
		b.speed = clampf(d.length() * 1.6, 0.7, 3.4)
		root.position += d.normalized() * minf(b.speed * delta, d.length())
		want = atan2(d.x, d.z)
	root.rotation.y = lerp_angle(root.rotation.y, want, 1.0 - exp(-6.0 * delta))
	y["turn"] = root.rotation.y
	b.look.target = p + Vector3(0, 1.55, 0)
	Villager.hush = maxf(Villager.hush, 0.04)              # Yağız konuşurken köylüler araya girmesin
	_said -= delta
	if _said <= 0.0 and _step < Lines.ESCORT.size() and village.company.silent():
		village.company.say_next(root, Lines.ESCORT[_step])
		_said = 2.4 + tr(Lines.ESCORT[_step]).length() * 0.062
		_step += 1
	elif _said <= 0.0 and _step >= Lines.ESCORT.size() and north > 8.5 and d.length() < 0.5:
		_walk = "bitti"
	elif north < -3.0:                                     # Kayra geri döndü: yerine gider
		_walk = "bitti"


func _process(delta: float) -> void:
	if _mode == "sofra" and camera and village.talk.active:
		_shot()
	_escort(delta)

