extends Node3D
## Salın karşılığı: Kayra Peçeneklere salı verdiyse Sadık fırtınaya iki Peçenek atlısı getirir.
## Arkadan yetişirler, iki Kara Tamgalı'yı geride bırakırlar, Sadık sözünü söyler, sonra geri dönerler.

const Horse := preload("res://scripts/world/horse_body.gd")
const Raider := preload("res://scripts/world/raider.gd")
const RoadMap := preload("res://scripts/world/road_map.gd")
const Balloon := preload("res://scripts/world/balloon.gd")
const Lines := preload("res://scripts/world/serhan_lines.gd")

## [model, atın rengi, değişen kumaşlar]
const BAND := [["gozcu", Color(0.55, 0.47, 0.42), {}], ["kervanci", Color(0.30, 0.25, 0.24), {"keten_kahve": "kece"}], ["genc", Color(0.78, 0.72, 0.66), {"keten_krem": "kece"}]]
const FAST := 16.0
const BLOW := 1.1                  # atlının yanında vuruşma süresi
const HOLD := 11.0                 # yenilen atlının geride kaldığı süre

var map: RoadMap
var state: String = ""             # "" | geliyor | donuyor
var riders: Array = []             # [at, s, yan, hız, hedef atlı, kalan vuruşma]
var voice: Balloon
var _t: float = 0.0


func build(road: RoadMap) -> void:
	map = road
	for b: Array in BAND:
		var h := Horse.new()
		add_child(h)
		h.build(b[0], b[1], b[2])
		h.position = map.point(16.0 + riders.size(), (riders.size() - 1) * 2.0)
		riders.append([h, 0.0, 0.0, 0.0, null, BLOW])
	voice = Balloon.make(Lines.SCOUT, "gozcu")
	voice.position.y = 2.95
	riders[0][0].add_child(voice)


func away() -> void:
	state = ""
	visible = false
	process_mode = Node.PROCESS_MODE_DISABLED


func ready_to_come() -> bool:
	return state == ""


## Yanlardaki iki atlıyı üstlerine alırlar; Sadık Kayra'nın boş yanına gelir.
func come(s: float, foes: Array) -> void:
	state = "geliyor"
	_t = 0.0
	visible = true
	process_mode = Node.PROCESS_MODE_INHERIT
	for i in riders.size():
		var e: Array = riders[i]
		e[1] = s - 19.0 - i * 2.2
		e[2] = [0.0, -4.4, 4.4][i]
		e[3] = 12.0
		e[4] = foes[i - 1] if i > 0 else null
		e[5] = BLOW


func helping() -> bool:
	return state == "geliyor"


## p: Kayra'nın yeri [s, yan, hız]. free_side: Serhan'ın olmadığı yan. Bu karede yenilen atlıyı döndürür.
func live(delta: float, p: Vector3, free_side: float, blocks: Array) -> Raider:
	if state == "":
		return null
	_t += delta
	var beaten: Raider = null
	var gone: bool = true
	for i in riders.size():
		var e: Array = riders[i]
		var foe: Raider = e[4]
		if foe and foe.gone > 0.0:                 # Kayra okla düşürdü: dövüşecek kimse kalmadı
			foe = null
			e[4] = null
		var goal := Vector2(p.y + free_side * 2.6, p.x + 0.9)
		if foe:
			goal = Vector2(foe.lat + signf(foe.lat - p.y) * -1.3, foe.s)
			if absf(e[1] - foe.s) < 1.6:
				e[5] -= delta
				if e[5] <= 0.0:
					e[4] = null
					foe.stumble()
					foe.rest = HOLD
					beaten = foe
		elif i > 0:
			goal = Vector2(signf(e[2]) * 5.2, p.x + 0.4 - i)
		for k: Array in blocks:
			if k[3] == 0 and k[0] > e[1] - 1.0 and k[0] < e[1] + 11.0 and absf(k[1] - goal.x) < k[2] + 0.9:
				goal.x = k[1] + (k[2] + 1.05) * (1.0 if goal.x > k[1] else -1.0)
				break
		var want: float = clampf(p.z + (goal.y - e[1]) * 1.3, 0.0, FAST) if state == "geliyor" else 3.5
		e[3] = move_toward(e[3], want, (9.0 if state == "geliyor" else 5.0) * delta)
		e[1] += e[3] * delta
		var was: float = e[2]
		e[2] = move_toward(was, clampf(goal.x, -6.2, 6.2), minf(3.4, e[3] * 0.5) * delta)
		var h: Horse = e[0]
		h.position = map.point(e[1], e[2])
		var turn: float = clampf((e[2] - was) / maxf(delta, 0.001) / maxf(e[3], 3.0), -0.4, 0.4)
		h.rotation.y = PI - atan(RoadMap.slope_x(e[1])) - turn
		h.speed = e[3]
		h.rider.lean = lerpf(h.rider.lean, signf(foe.lat - e[2]) * 0.42 if foe and e[5] < BLOW else 0.0, 1.0 - exp(-8.0 * delta))
		gone = gone and e[1] < p.x - 32.0
	riders[0][0].rider.look.target = map.point(p.x, p.y) + Vector3.UP * 2.3 if state == "geliyor" else Vector3.INF
	if state == "donuyor" and gone:
		visible = false
		process_mode = Node.PROCESS_MODE_DISABLED
	return beaten


## Yanına gelindi mi: Sadık sözünü o zaman söyler.
func beside(s: float) -> bool:
	return state == "geliyor" and absf(riders[0][1] - s) < 2.5


func fighting() -> bool:
	return riders.any(func(e: Array) -> bool: return e[4] != null)


func turn_back() -> void:
	state = "donuyor"
	for e: Array in riders:
		e[4] = null
