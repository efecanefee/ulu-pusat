extends Node3D
## Hun ordugâhının görevi: kır aygır ve Yer Sarsan.
##   0 At terbiyecisi çiti aşan aygırı anlatır.
##   1 Aygır ırmak kıyısında otlar. Otlarken yürüyerek yaklaşılır, başını kaldırınca durulur. Koşana, kıpırdayana ürker, kıyının öbür ucuna kaçar.
##   2 Boynuna dokununca Kayra'nın izinden gelir; ağılın kapısına götürülür. Orada ayağını yere vurur: Yer Sarsan'ın aslı.
##   3 Terbiyeci hareketi anlatır, 2D talimi önerir (move_trial.gd).
##   4 Hareket öğrenildi: deriye çizdiği sayfa okunur.
## Yerler ordugâhın sabitlerinden hesaplanır (kıyı eğrisi, ağıl); yerleşim değişince kendiliğinden uyar.

const MoveQuest := preload("res://scripts/progression/move_quest.gd")
const Journey := preload("res://scripts/world/journey.gd")
const NotebookPage := preload("res://scripts/ui/notebook_page.gd")
const Horse := preload("res://scripts/world/horse_body.gd")
const FootGround := preload("res://scripts/world/foot_ground.gd")
const Graze := preload("res://scripts/world/graze.gd")

const KIND := "yer_sarsan"
const MASTER := "terbiyeci"
const SPOTS := [17.0, -36.0, 33.0]       # aygırın kaçıp durduğu yerler (kuzey güney çizgisinde)
const COAT := 5                          # kır
const SEES := 9.0                        # başı kalkıkken bu kadar yakında kıpırdayanı görür
const HEARS := 15.0                      # koşanı bu uzaklıktan duyar
const TOUCH := 2.1

var camp: Node3D                         # hun_visit.gd
var stage: int = 0
var page: Control
var horse: Horse
var fear: float = 0.0
var alert: bool = false                  # başı kalkık
var spot: int = 0
var mode: String = "ot"                  # ot, kac, el, gel, vur, agil
var _neck: Graze
var _feet: SkeletonModifier3D             # nalları yere basan ek (foot_ground.gd); şaha kalkarken kapanır
var _t: float = 0.0
var _trail: Array[Vector3] = []          # Kayra'nın ayak izi: aygır çadırların içinden geçmesin
var _path: Array[Vector3] = []
var _asked: bool = false
var _asking: bool = false
var _hit: bool = false
var _dust: GPUParticles3D


func build(to: Node3D) -> void:
	camp = to
	camp.talk.chosen.connect(_chosen)
	horse = camp.herd.one(_spot(0), 1.2, COAT, 0.0, 1.06)
	_neck = Graze.new()
	_neck.still = true
	_neck.down = 1.0
	horse.find_children("*", "Skeleton3D", true, false)[0].add_child(_neck)
	for m: Node in horse.find_children("*", "SkeletonModifier3D", true, false):
		if m is FootGround:
			_feet = m
	_t = 5.0
	if MoveQuest.is_learned(KIND):
		stage = 4
		_settle()


func owns(n: Dictionary) -> bool:
	return n["id"] == MASTER


func things() -> Array:
	return [horse]


func _spot(i: int) -> Vector3:
	var z: float = SPOTS[i]
	return camp._on(camp.shore(z) - 3.2, z)


## Ağılın kapısının önü.
func gate() -> Vector3:
	return camp._on(camp.PEN.x - camp.PEN_R - 1.4, camp.PEN.z + 6.4)


func _settle() -> void:
	mode = "agil"
	horse.position = camp._on(camp.PEN.x - 5.0, camp.PEN.z + 1.5)
	horse.rotation.y = 0.7
	horse.speed = 0.0


# --- konuşma ---

func lines(_n: Dictionary) -> Array:
	var w: Dictionary = camp.words.get("gorev", {})
	match stage:
		0: return w["basla"]
		1, 2: return w["bekle"]
		3: return w["teklif"] if _asked else w["getirdi"]
	return w["ogrendi"] if MoveQuest.just_learned == KIND else w["oku"]


func spoke() -> void:
	match stage:
		0:
			stage = 1
			camp.talk.toast(camp.note("gorev"))
		3:
			_asked = true
			_asking = true
			camp.player.locked = true
			var w: Dictionary = camp.words["gorev"]
			camp.talk.ask(camp.npc(MASTER)["name"], w["soru"], w["secenek"])
		4:
			MoveQuest.just_learned = ""
			page = NotebookPage.make(MoveQuest.page(KIND), true)
			camp.talk.add_child(page)
			camp.player.locked = true
			camp.talk.hint(camp.note("kapat"))


func close_page() -> void:
	page.queue_free()
	page = null
	camp.player.locked = false
	camp.talk.hint("")


func _chosen(i: int) -> void:
	if not _asking:
		return
	_asking = false
	camp.player.locked = false
	if DisplayServer.get_name() != "headless":
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	if i == 0:
		MoveQuest.trial = KIND
		MoveQuest.back = Journey.HUN
		save()
		camp._leaving = true
		get_tree().change_scene_to_file(MoveQuest.TRIAL_SCENE)


# --- aygır ---

func _away() -> float:
	return camp._flat(camp.player.global_position, horse.position)


func busy() -> bool:
	return page != null or mode == "el" or mode == "vur"


func hint() -> String:
	if stage == 1 and mode == "ot" and _away() < HEARS:
		return camp.note("bakiyor") if alert else camp.note("yakin") if _away() < TOUCH else camp.note("otluyor")
	if stage == 2 and mode == "gel" and _away() > 9.0:
		return camp.note("uzak")
	return ""


func use() -> bool:
	if stage != 1 or mode != "ot" or _away() > TOUCH:
		return false
	if alert:                                       # başı kalkıkken el uzatılmaz
		_flee()
		return true
	mode = "el"
	_t = 2.6
	camp.player.locked = true
	camp.player.face(horse.position - camp.player.global_position)
	camp.player.body.gesture("uzan")
	camp.talk.hint("")
	camp.talk.toast(str(camp.words["gorev"]["dokun"]))
	return true


func _flee() -> void:
	mode = "kac"
	fear = 0.0
	alert = false
	var from: float = horse.position.z
	spot = (spot + 1) % SPOTS.size()
	_path.clear()
	var steps: int = maxi(2, int(absf(SPOTS[spot] - from) / 3.0))
	for i in range(1, steps):                       # kıyı boyunca koşar
		var z: float = lerpf(from, SPOTS[spot], float(i) / steps)
		_path.append(camp._on(camp.shore(z) - 2.4, z))
	_path.append(_spot(spot))
	camp.talk.toast(camp.note("kacti"))


func live(dt: float) -> void:
	_t -= dt
	match mode:
		"ot": _graze(dt)
		"kac":
			if _walk(_path, 8.6, dt):
				mode = "ot"
				_t = 5.0
		"el":
			_neck.down = lerpf(_neck.down, 0.30, 1.0 - exp(-3.0 * dt))
			if _t < 0.0:
				mode = "gel"
				stage = 2
				camp.player.locked = false
				_trail = [camp.player.global_position]
				camp.talk.toast(camp.note("geliyor"))
		"gel": _follow(dt)
		"vur": _stamp(dt)
		"agil":
			if not _path.is_empty():                # terbiyeci konuşurken kendi kendine ağıla girer
				_walk(_path, 1.3, dt)
				return
			horse.speed = 0.0
			_neck.down = lerpf(_neck.down, 1.0 if fmod(_t, 19.0) < -6.0 else 0.0, 1.0 - exp(-1.3 * dt))


func _graze(dt: float) -> void:
	horse.speed = 0.0
	if _t < 0.0:
		alert = not alert
		_t = randf_range(2.0, 2.9) if alert else randf_range(3.6, 5.6)
	_neck.down = lerpf(_neck.down, 0.0 if alert else 1.0, 1.0 - exp(-(7.0 if alert else 2.2) * dt))
	if stage != 1:
		return
	var d: float = _away()
	var v: float = camp.player.body.speed
	if v > 2.6 and d < HEARS:
		fear += dt * 1.3
	elif alert and d < SEES and v > 0.45 and _t < 1.9:      # tepki payı: başı kalkar kalkmaz saymaz
		fear += dt * 1.5
	else:
		fear -= dt * 0.4
	fear = clampf(fear, 0.0, 1.0)
	if d < 5.0 and alert:                                   # yakındakine döner
		_turn(camp.player.global_position - horse.position, 0.5, dt)
	if fear >= 1.0:
		_flee()


func _turn(dir: Vector3, k: float, dt: float) -> void:
	horse.rotation.y = lerp_angle(horse.rotation.y, atan2(dir.x, dir.z), 1.0 - exp(-k * dt))


## Yol boyunca yürür; bittiyse true.
func _walk(path: Array[Vector3], fast: float, dt: float) -> bool:
	while not path.is_empty() and camp._flat(path[0], horse.position) < 0.7:
		path.pop_front()
	_neck.down = lerpf(_neck.down, 0.0, 1.0 - exp(-5.0 * dt))
	if path.is_empty():
		horse.speed = 0.0
		return true
	var d: Vector3 = (path[0] - horse.position) * Vector3(1, 0, 1)
	horse.speed = move_toward(horse.speed, fast, dt * 7.0)
	_turn(d, 6.0, dt)
	var p: Vector3 = horse.position + d.normalized() * horse.speed * dt
	horse.position = camp._on(p.x, p.z)
	return false


func _follow(dt: float) -> void:
	var at: Vector3 = camp.player.global_position
	if camp._flat(at, _trail[-1]) > 0.5:
		_trail.append(at)
	var d: float = _away()
	if d < 2.4:
		horse.speed = move_toward(horse.speed, 0.0, dt * 9.0)
		_neck.down = lerpf(_neck.down, 0.18, 1.0 - exp(-2.0 * dt))
		if _trail.size() > 4:                       # Kayra ona doğru döndüyse eski iz silinir
			_trail = _trail.slice(-4)
	else:
		_walk(_trail, clampf((d - 1.8) * 1.5, 0.9, 5.4), dt)
		if _trail.is_empty():
			_trail = [at]
	if camp._flat(at, gate()) < 4.2 and camp._flat(horse.position, gate()) < 7.0:
		_stage_stamp()


## Vuruş yandan görülür: kamera ağılın önüne geçer, aygır batıya döner, Kayra karşısında durur.
func _stage_stamp() -> void:
	mode = "vur"
	_t = 3.4
	_hit = false
	camp.talk.hint("")
	camp.player.locked = true
	horse.position = gate()
	horse.rotation.y = -PI * 0.5
	var at: Vector3 = gate() + Vector3(-3.0, 0, -1.7)
	camp.player.position = camp._on(at.x, at.z, 0.05)
	camp.player.face(horse.position - at)
	var eye: Vector3 = gate() + Vector3(-5.6, 0, 2.1)
	camp.shot(camp._on(eye.x, eye.z, 0.95), gate() + Vector3(-0.9, 1.6, -0.5), 54.0)


## Ağılın önünde şaha kalkar gibi yükselip iki ön ayağını yere vurur; çevredekiler sıçrar.
func _stamp(dt: float) -> void:
	horse.speed = 0.0
	camp.player.face(horse.position - camp.player.global_position, 1.0 - exp(-6.0 * dt))
	_neck.down = lerpf(_neck.down, 0.0, 1.0 - exp(-5.0 * dt))
	var k: float = 3.4 - _t
	var up: float = smoothstep(0.6, 1.25, k) * (1.0 - smoothstep(1.5, 1.66, k))
	_feet.active = up < 0.01
	_neck.rear = up
	horse.rotation.x = -0.60 * up                    # arka ayaklar yerde kalır: ön taraf kalkar
	var back: Vector3 = Basis(Vector3.UP, horse.rotation.y) * Vector3(0, 0, -0.62)
	var ground: Vector3 = camp._on(horse.position.x, horse.position.z)
	horse.position.y = ground.y + 0.62 * sin(0.60 * up)
	if k > 1.66 and not _hit:
		_hit = true
		camp.quake(1.0)
		_ring(ground - back * 1.7)
		for b: Node in camp._flock:
			b.live(0.3, b.position + Vector3(0.3, 0, 0.3), true)
		for c: Array in camp.crowd:
			if camp._flat(c[0].position, ground) < 14.0:
				c[0].look.target = horse.position + Vector3.UP * 1.5
		var sfx: Node = get_node_or_null("/root/Sfx")
		if sfx:
			sfx.play("body_fall", 2.0, 0.55)
			sfx.play("nal", 0.0, 0.7)
	if _t < 0.0:
		horse.rotation.x = 0.0
		_feet.active = true
		horse.position = ground
		camp.camera.h_offset = 0.0
		camp.camera.v_offset = 0.0
		camp.player.show_camera()
		stage = 3
		_path = [camp._on(camp.PEN.x - camp.PEN_R - 0.9, camp.PEN.z + 1.8), camp._on(camp.PEN.x - camp.PEN_R + 1.0, camp.PEN.z), camp._on(camp.PEN.x - 5.0, camp.PEN.z + 1.5)]
		mode = "agil"
		camp.begin(camp.npc(MASTER))


## Yere vuruşun tozu.
func _ring(at: Vector3) -> void:
	_dust = camp.smoke(at + Vector3.UP * 0.1, 1.5, Color(0.56, 0.47, 0.36, 0.5), 0.9, 26)
	_dust.one_shot = true
	_dust.explosiveness = 0.95
	_dust.preprocess = 0.0
	_dust.lifetime = 1.8
	_dust.restart()
	_dust.finished.connect(_dust.queue_free)


# --- 2D'ye gidiş dönüş ---

func save() -> void:
	Journey.hun = {"stage": stage, "asked": _asked, "clues": camp.clues.duplicate(), "at": camp.player.position, "yaw": camp.player.yaw,
		"said": camp.npcs.filter(func(n: Dictionary) -> bool: return n["said"]).map(func(n: Dictionary) -> String: return n["id"])}


func restore() -> bool:
	var s: Dictionary = Journey.hun
	if s.is_empty():
		return false
	Journey.hun = {}
	stage = 4 if MoveQuest.is_learned(KIND) else int(s["stage"])
	_asked = s["asked"]
	camp.clues = s["clues"]
	camp.player.position = s["at"]
	camp.player.yaw = s["yaw"]
	for n: Dictionary in camp.npcs:
		n["said"] = s["said"].has(n["id"])
	_settle()
	if MoveQuest.just_learned == KIND:
		camp.talk.toast(camp.note("don"))
	return true
