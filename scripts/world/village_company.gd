extends Node3D
## Köydeki yol arkadaşları: Serhan güney kapısından Kayra'yla girer, köprü başında bekler, sonra arena kapısına gelir. Efehan kapıyı tutar.
## Sadık güney kapısında, Yağız meydanda, Aziz yola bakan gece nöbetindedir; baskında kurtarıldıysa Emir de tuğuyla arena kapısında durur.
## İkisi de köyün konuşma listesine (uygur_village.folk) eklenir; sözleri serhan_lines.gd'de.

const Folk := preload("res://scripts/world/folk_body.gd")
const Villager := preload("res://scripts/world/villager.gd")
const Balloon := preload("res://scripts/world/balloon.gd")
const Spear := preload("res://scripts/world/spear.gd")
const Torch := preload("res://scripts/world/torch.gd")
const TorchArm := preload("res://scripts/world/torch_arm.gd")
const Tug := preload("res://scripts/world/tug.gd")
const Journey := preload("res://scripts/world/journey.gd")
const Choices := preload("res://scripts/progression/tribe_choices.gd")
const Lines := preload("res://scripts/world/serhan_lines.gd")

const WAY := [[-0.5, -17.4], [-1.0, -12.0], [-0.95, -2.7]]                      # güney kapısı -> köprü başı
const TO_GATE := [[-0.9, 2.0], [-0.8, 8.4], [-0.55, 10.5]]                      # köprü başı -> arena kapısı
const PACE := 1.45
const ROUND := [[1.55, -20.3], [0.7, -16.0], [-0.5, -9.0], [-2.3, -3.6], [-0.9, -2.2], [-0.4, -9.5], [0.9, -16.0]]      # Aziz'in nöbet turu; ilk nokta kapıdaki yeri
const ROUND_REST := 9.0           # kapıda bu kadar bekler (sn)

var village: Node3D
var serhan: Dictionary
var keeper: Dictionary
var scout: Dictionary                                                            # Sadık
var banner: Dictionary                                                           # Emir (kurtarıldıysa)
var aziz: Dictionary
var yagiz: Dictionary
var staged: bool = false                                                         # herkes sofrada: kendi işine bakmasın
var _arm_up := TorchArm.new()
var _step: int = 0                                                               # nöbet turunda sıradaki nokta
var _rest: float = 14.0
var _rounds: int = 0
var _held: Array = []                                                            # [mızrak ya da tuğ, kişi]
var _short: Dictionary = {}                                                      # kimlik -> uzun sözü bitince söyledikleri
var _path: Array = []
var _bubbles: Dictionary = {}                                                    # gövde -> yazı
var _queue: Array = []                                                           # [gövde, söz]
var _show: float = 0.0
var _gap: float = 0.0
var _on: Balloon
var _heard: Dictionary = {}
var _count: int = 0
var _yaw: float = PI


func build(to: Node3D) -> void:
	village = to
	serhan = _person("serhan", Lines.NAME, "kervanbasi", WAY[0], 180.0, "dur", Lines.TALKS)
	keeper = _person("efehan", Lines.KEEPER, "bekci", [2.35, 10.6], 335.0, "nobet", [Lines.KEEPER_TALK])
	_path = WAY.slice(1)
	_arm(keeper)
	scout = _guard("sadik", Lines.SCOUT, "gozcu", [-2.75, -19.0], 60.0, Lines.SCOUT_TALK, Lines.SCOUT_SHORT)
	yagiz = _guard("yagiz", Lines.RIGHT_HAND, "muhafiz", [-4.3, -2.6], 70.0, Lines.RIGHT_TALK, Lines.RIGHT_SHORT)
	aziz = _person("aziz", Lines.WATCHMAN, "nobetci", ROUND[0], 8.0, "dur", [Lines.WATCH_TALK])
	_short["aziz"] = Lines.WATCH_SHORT
	aziz["body"].skeleton().add_child(_arm_up)
	var light := Torch.new()
	aziz["root"].add_child(light)
	light.build()
	_held.append([light, aziz])
	if Journey.raid_won() and not Journey.raid_back:
		banner = _person("emir", Lines.BANNER, "dost", [-1.3, 10.7], 20.0, "nobet", [Lines.BANNER_TALK])
		_short["emir"] = Lines.BANNER_SHORT
		village._post(banner["root"].position, 0.32, 1.8)
		carry_banner(banner["root"], banner["body"])


func _guard(id: String, called: String, model: String, spot: Array, yaw: float, talk: Array, short: Array) -> Dictionary:
	var f: Dictionary = _person(id, called, model, spot, yaw, "nobet", [talk])
	_short[id] = short
	_arm(f, id != "yagiz")
	return f


## fixed: yerinden hiç ayrılmayanın içinden geçilmez.
func _arm(f: Dictionary, fixed: bool = true) -> void:
	var sp := Spear.new()
	f["root"].add_child(sp)
	sp.build()
	_held.append([sp, f])
	if fixed:
		village._post(f["root"].position, 0.32, 1.8)


## tufts: eksi ise yenilen boylar kadar tutam.
func carry_banner(root: Node3D, body: Folk, tufts: int = -1) -> void:
	var pole := Tug.new()
	root.add_child(pole)
	pole.raise(_tufts() if tufts < 0 else tufts)
	_held.append([pole, {"root": root, "body": body}])


## Tuğdaki tutamlar: yenilen her boy bir tutam at kılı bağlar.
static func _tufts() -> int:
	var n: int = 0
	for t: String in ["pecenek", "uygur", "kipcak", "hun", "karluk", "gokturk", "selcuklu"]:
		if Choices.get_choice(t) != "":
			n += 1
	return n


func _person(id: String, called: String, model: String, spot: Array, yaw: float, idle: String, talks: Array) -> Dictionary:
	var root := Node3D.new()
	root.position = Villager.at(spot[0], spot[1])
	root.rotation.y = deg_to_rad(yaw)
	village.add_child(root)
	var b := Folk.new()
	root.add_child(b)
	b.build(model, idle)
	var f := {"def": {"id": id, "name": called, "lines": talks[0], "face": model}, "root": root, "body": b, "home": root.position, "goal": root.position, "wait": 1.0, "turn": root.rotation.y,
		"talks": talks.duplicate(), "said": 0}
	village.folk.append(f)
	return f


## Sıradaki konuşmayı hazırlar. false: uzun sözü kalmadı, kısa sözünü baş üstünde söyledi.
func pick_lines(f: Dictionary) -> bool:
	if not f.has("talks"):
		return true
	if f == keeper and f["said"] == 1 and _at_post() and f["talks"].size() == 1:
		f["talks"].append(Lines.KEEPER_AND_SERHAN)
	if f["said"] < f["talks"].size():
		f["def"]["lines"] = f["talks"][f["said"]]
		return true
	if _show <= 0.0:
		if f == serhan:
			say(serhan["root"], Lines.SHORT[_count % Lines.SHORT.size()])
			_count += 1
		elif f == keeper:
			say(keeper["root"], _hint())
		else:
			var l: Array = _short[f["def"]["id"]]
			say(f["root"], l[f["said"] % l.size()])
			f["said"] += 1
	return false


func spoke(d: Dictionary) -> void:
	for f: Dictionary in village.folk:
		if f.has("said") and f["def"] == d:
			f["said"] += 1


## Kapının ağzında, söyleyecek yeni sözü yoksa kapının önünü kapatmaz.
func settled(f: Dictionary) -> bool:
	return f.has("talks") and f["said"] > 0 and not (f == keeper and f["said"] == 1 and _at_post())


func _hint() -> String:
	var have: int = village.clues.size()
	return Lines.KEEPER_NONE if have == 0 else Lines.KEEPER_ALL if have >= village.clue_total() else Lines.KEEPER_SOME


func _at_post() -> bool:
	return serhan["root"].position.distance_to(Villager.at(TO_GATE[-1][0], TO_GATE[-1][1])) < 0.5


## Oyuncu arenaya girerken Serhan mutlaka kapıdadır.
func come_to_gate() -> void:
	_heard["yol"] = true
	_path = []
	serhan["root"].position = Villager.at(TO_GATE[-1][0], TO_GATE[-1][1])
	serhan["def"]["lines"] = Lines.PARTING


func say(who: Node3D, text: String) -> void:
	_queue.append([who, text])


## Sırayı beklemeden, sıradaki ilk söz olarak.
func say_next(who: Node3D, text: String) -> void:
	_queue.push_front([who, text])


## Kimse konuşmuyor (sıradakiler bekleyebilir).
func silent() -> bool:
	return _show <= 0.0


func _once(key: String, now: bool) -> bool:
	if not now or _heard.has(key):
		return false
	_heard[key] = true
	return true


## Yanından geçerken: köylü seslenir, Serhan karşılık verir.
func _greet(model: String, lines: Array) -> void:
	var best: Node3D = null
	for v: Node3D in village.life.people:
		if v.def["model"] == model and (best == null or v.position.distance_to(serhan["root"].position) < best.position.distance_to(serhan["root"].position)):
			best = v
	if best and _once(model, best.position.distance_to(serhan["root"].position) < 4.6):
		best.body.gesture("el_salla")
		say(best, lines[0])
		say(serhan["root"], lines[1])


## Aziz'in nöbet turu: kapıdan köprü başına yürür, döner. Kayra yaklaşınca durur ve bir şey söyler; ışığı hep elindedir.
func _night_round(delta: float) -> void:
	if Journey.raid_back:                          # baskından dönüldü: Emir'in yanında haberi bekler (raid_errand.gd)
		aziz["body"].speed = 0.0
		return
	var root: Node3D = aziz["root"]
	var b: Folk = aziz["body"]
	var to: Vector3 = village.player.global_position - root.global_position
	to.y = 0.0
	var near: float = to.length()
	var turn: float = deg_to_rad(8.0) if _step == 0 else root.rotation.y
	b.speed = 0.0
	b.look.target = village.player.global_position + Vector3(0, 1.55, 0) if near < 5.0 else Vector3.INF
	if village._speaking == aziz or near < 2.3:
		turn = atan2(to.x, to.z)
		if _step > 0 and _rounds < Lines.WATCH_ROUND.size() and not busy() and _once("tur%d" % _rounds, not village.talk.active):
			say(root, Lines.WATCH_ROUND[1] if _step == 4 and not _heard.has("kanal") and _once("kanal", true) else Lines.WATCH_ROUND[2 if _rounds > 0 and Journey.by_road else 0])
			_rounds += 1
	elif _rest > 0.0:
		_rest -= delta
		if _rest <= 0.0:
			_step = (_step + 1) % ROUND.size()
	elif not village.talk.active:
		var d: Vector3 = Villager.at(ROUND[_step][0], ROUND[_step][1]) - root.position
		d.y = 0.0
		if d.length() < 0.15:
			_rest = ROUND_REST if _step == 0 else 3.5 if _step == 4 else 0.01
		else:
			b.speed = 1.15
			root.position += d.normalized() * minf(b.speed * delta, d.length())
			turn = atan2(d.x, d.z)
	aziz["turn"] = turn
	root.rotation.y = lerp_angle(root.rotation.y, turn, 1.0 - exp(-5.0 * delta))


## Sofra sahnesi: ellerindekiler (mızrak, tuğ, meşale) bırakılır, sonra geri alınır.
func stage(on: bool) -> void:
	staged = not on
	for h: Array in _held:
		h[0].visible = on
	_arm_up.lift = 1.0 if on else 0.0
	_queue.clear()
	_show = 0.0


func busy() -> bool:
	return _show > 0.0 or not _queue.is_empty()


func live(delta: float) -> void:
	if staged:
		_talk(delta)
		return
	_night_round(delta)
	var near: bool = village.talk.active and aziz["root"].global_position.distance_to(village.player.global_position) < 4.0
	_arm_up.aside = move_toward(_arm_up.aside, 1.0 if near else 0.0, delta * 2.5)
	var root: Node3D = serhan["root"]
	var b: Folk = serhan["body"]
	var to: Vector3 = village.player.global_position - root.global_position
	to.y = 0.0
	var speaking: bool = village._speaking == serhan or village._speaking == keeper
	b.look.target = village.player.global_position + Vector3(0, 1.55, 0) if to.length() < 6.0 else Vector3.INF
	b.speed = 0.0
	if not Journey.raid_back and _once("yol", village.player.position.z < -4.5 and _path.is_empty()):       # Kayra kuzeye yöneldi
		_path = TO_GATE.duplicate()
	if not _path.is_empty() and not village.talk.active:
		var d: Vector3 = Villager.at(_path[0][0], _path[0][1]) - root.position
		d.y = 0.0
		if d.length() < 0.2:
			_path.pop_front()
		elif to.length() > 0.9 or to.normalized().dot(d.normalized()) < 0.2:       # Kayra önündeyse bekler
			b.speed = PACE if to.length() < 7.0 or not _heard.has("yol") else 2.3
			root.position += d.normalized() * minf(b.speed * delta, d.length())
			_yaw = atan2(d.x, d.z)
	elif to.length() < 3.2 or speaking:
		_yaw = atan2(to.x, to.z)
	root.rotation.y = lerp_angle(root.rotation.y, _yaw, 1.0 - exp(-6.0 * delta))
	for h: Array in _held:
		h[0].follow(h[1]["body"].skeleton(), h[1]["root"])
	if speaking:
		b.talking = village.talk.speaker() == Lines.NAME
		keeper["body"].talking = village.talk.speaker() == Lines.KEEPER
	if _once("kapi", village._t > 1.6):
		say(scout["root"], Lines.WELCOME)
		if Journey.by_road:
			say(scout["root"], Lines.SCOUT_SEES)
	if _heard.has("kapi") and not village.evening.escorting(yagiz):
		_greet("kiz", Lines.CHILD)
		_greet("nine", Lines.GRANNY)
	if Journey.by_road and not Journey.helped:
		_lantern()
	_talk(delta)


## Yolda kalan kervancının eşi: sözü bitince Serhan söz verir.
func _lantern() -> void:
	var wife: Node3D = village.life.people[-1]
	if _once("fener", wife.bubble.modulate.a > 0.9 and _queue.is_empty()):
		say(serhan["root"], Lines.LANTERN)


## Ekrandaki kutuda adı ve yüzü görünsün diye konuşanı tanır.
func _balloon(who: Node3D) -> Balloon:
	if who is Villager:
		var b: Balloon = Balloon.make(who.bubble.who)
		b.face = who.bubble.face
		return b
	for f: Dictionary in village.folk:
		if f["root"] == who:
			return Balloon.make(f["def"]["name"], f["def"].get("face", ""))
	return Balloon.make("")


func _talk(delta: float) -> void:
	var quiet: bool = village.talk.active or village._leaving
	if not quiet:
		_show = maxf(0.0, _show - delta)
		if _show <= 0.0:
			_gap -= delta
			if _gap <= 0.0 and not _queue.is_empty() and Villager.hush <= 0.05:
				var l: Array = _queue.pop_front()
				if not _bubbles.has(l[0]):
					_bubbles[l[0]] = _balloon(l[0])
					l[0].add_child(_bubbles[l[0]])
					_bubbles[l[0]].position.y = 2.1 if not l[0] is Villager else l[0].bubble.position.y
				_on = _bubbles[l[0]]
				_on.words = tr(l[1])
				_show = 1.5 + _on.words.length() * 0.062
				_gap = 0.25
				Villager.hush = _show + _gap
	for n: Node3D in _bubbles:
		var label: Balloon = _bubbles[n]
		var a: float = move_toward(label.modulate.a, 1.0 if label == _on and _show > 0.0 and not quiet else 0.0, delta * 4.0)
		label.modulate.a = a
		label.outline_modulate.a = a
		label.visible = a > 0.01
