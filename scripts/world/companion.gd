extends Node3D
## Serhan at üstünde: yol boyunca Kayra'nın yanında gider, kayalardan dolanır, fırtınada bir atlıyı üstüne çeker.
## Sözleri ekrandaki kutuda yazar ve sırayla çıkar; metinler serhan_lines.gd'de.

const Horse := preload("res://scripts/world/horse_body.gd")
const Folk := preload("res://scripts/world/folk_body.gd")
const Villager := preload("res://scripts/world/villager.gd")
const Balloon := preload("res://scripts/world/balloon.gd")
const Raider := preload("res://scripts/world/raider.gd")
const RoadMap := preload("res://scripts/world/road_map.gd")
const Bell := preload("res://scripts/world/saddle_bell.gd")
const Lines := preload("res://scripts/world/serhan_lines.gd")

const COAT := Color(0.34, 0.29, 0.27)
const WAIT_AT := 54.0              # yolun başında beklediği yer
const BESIDE := 2.35               # Kayra ile arasındaki yan mesafe
const AHEAD := 1.5                 # yüzü görünsün diye biraz önde gider
const DUEL := 1.5                  # bir atlıyla vuruşma süresi (sn)

var map: RoadMap
var body: Horse
var s: float = WAIT_AT
var lat: float = 3.0
var speed: float = 0.0
var riding: bool = false
var side: float = 1.0
var duel: Raider                   # üstüne çektiği atlı
var _left: float = 0.0
var _queue: Array = []             # [söz, kimin]
var _show: float = 0.0
var _gap: float = 0.0
var _mine: Balloon
var _his: Balloon
var _on: Balloon
var guests: Dictionary = {}         # yolda sonradan konuşan kişiler: ad -> balon
var _turn: float = 0.0


func build(road: RoadMap, kayra: Node3D) -> void:
	map = road
	body = Horse.new()
	add_child(body)
	body.build("kervanbasi", COAT)
	body.hoof_db = -14.0
	Bell.new().hang(body)
	_mine = Balloon.make(Lines.NAME, "kervanbasi")
	_mine.position.y = 2.95
	add_child(_mine)
	_his = Balloon.make("Kayra", "kayra")
	_his.position.y = 2.85
	kayra.add_child(_his)
	place()
	rotation.y = -0.35                 # yola yan durur, gelene bakar


## Sözleri sıraya koyar. now: öncekileri keser.
func say(lines: Variant, now: bool = false) -> void:
	if now:
		_queue.clear()
		_show = 0.0
		_gap = 0.0
	if lines is String:
		_queue.append([Lines.NAME, lines])
	else:
		_queue.append_array(lines)


func busy() -> bool:
	return _show > 0.0 or not _queue.is_empty()


func _bubbles(delta: float, quiet: bool) -> void:
	if not quiet:
		_show = maxf(0.0, _show - delta)
		if _show <= 0.0:
			_gap -= delta
			if _gap <= 0.0 and not _queue.is_empty():
				var l: Array = _queue.pop_front()
				_on = _mine if l[0] == Lines.NAME else guests.get(l[0], _his)
				_on.words = tr(l[1])
				_show = 1.5 + _on.words.length() * 0.062
				_gap = 0.3
	if busy():
		Villager.hush = maxf(Villager.hush, 0.5)          # yoldakiler sözünü kesmesin
	for b: Balloon in [_mine, _his] + guests.values():
		var a: float = move_toward(b.modulate.a, 1.0 if b == _on and _show > 0.0 and not quiet else 0.0, delta * 5.0)
		b.modulate.a = a
		b.outline_modulate.a = a
		b.visible = a > 0.01


## Bir atlının önünü keser: yanına sokulur, vuruşur, onu geride bırakır.
func take(r: Raider) -> void:
	duel = r
	_left = DUEL


## p: Kayra'nın yoldaki yeri [s, yan, hız]. blocks: [s, yan, yarıçap, yol] engelleri. Vuruşma bu karede bittiyse o atlıyı döndürür.
func live(delta: float, p: Vector3, branch: int, blocks: Array, keep: float, quiet: bool) -> Raider:
	_bubbles(delta, quiet)
	body.rider.look.target = map.point(p.x, p.y, branch) + Vector3(0, 2.3, 0) if (_on == _mine and _show > 0.0) or quiet or p.z < 1.0 else Vector3.INF
	if not riding:
		return null
	if keep != 0.0:
		side = keep
	elif p.y > 1.9:
		side = -1.0
	elif p.y < -1.9:
		side = 1.0
	var goal: float = p.y + side * BESIDE
	var off: float = AHEAD
	var ended: Raider = null
	if duel:
		_left -= delta
		goal = duel.lat + signf(p.y - duel.lat) * 1.25
		off = duel.s - p.x
		body.rider.lean = lerpf(body.rider.lean, signf(goal - duel.lat) * -0.4, 1.0 - exp(-8.0 * delta))
		if _left <= 0.0:
			ended = duel
			duel = null
	else:
		body.rider.lean = lerpf(body.rider.lean, 0.0, 1.0 - exp(-6.0 * delta))
		for k: Array in blocks:
			if (k[3] == 0 or k[3] == branch) and k[0] > s - 1.0 and k[0] < s + 12.0 and absf(k[1] - goal) < k[2] + 0.9:
				var out: float = k[1] + side * (k[2] + 1.0)             # önce dış yanından, sığmazsa iç yanından
				var inner: float = k[1] - side * (k[2] + 1.0)
				goal = out if absf(out) < 5.0 or absf(inner - p.y) < 1.5 else inner
				break
	if absf(lat - p.y) < 1.5 and absf(goal - lat) > 0.4 and not duel:
		off = maxf(off, 4.5)                                         # Kayra'nın önünden geçerken yer açar
	var want: float = clampf(p.z + (p.x + off - s) * 1.3, 0.0, 13.0)
	speed = move_toward(speed, want, 7.5 * delta)
	s += speed * delta
	var step: float = move_toward(lat, clampf(goal, -5.4, 5.4), minf(3.2, speed * 0.6 + 0.2) * delta)
	if absf(step - p.y) < 1.5 and absf(s - p.x) < 2.6 and absf(step - p.y) < absf(lat - p.y):
		step = lat                                                   # yanından geçmeden üstüne kırma
	_turn = lerpf(_turn, clampf((step - lat) / maxf(delta, 0.001) / maxf(speed, 3.0), -0.5, 0.5), 1.0 - exp(-6.0 * delta))
	lat = step
	place(branch)
	return ended


func place(branch: int = 0) -> void:
	position = map.point(s, lat, branch)
	body.speed = speed
	if not riding:
		return
	var up: float = map.point(s + 1.1, lat, branch).y - map.point(s - 1.1, lat, branch).y
	rotation = Vector3(-atan2(up, 2.2) * 0.8, PI - atan(RoadMap.slope_x(s, branch)) - _turn, 0.0)


## Yeniden denemede Kayra'nın yanına döner.
func reset(ps: float, plat: float) -> void:
	duel = null
	side = 1.0
	s = ps + AHEAD
	lat = plat + BESIDE
	speed = 0.0
	place()
