extends SceneTree
## Kervan yolu sınaması (penceresiz): iki kararla ve iki yoldan baştan sona gider, fırtınada kovalamacayı dener.
## Çalıştırma:  godot --headless --path . --fixed-fps 60 -s res://tests/auto/road_test.gd     Son satır: [YOLTEST] done errors=N

const Choices := preload("res://scripts/progression/tribe_choices.gd")
const Journey := preload("res://scripts/world/journey.gd")
var errors: int = 0
var r: Node


func _initialize() -> void:
	_run.call_deferred()


func _check(ok: bool, what: String) -> void:
	print("[YOLTEST] ", "tamam  " if ok else "HATA   ", what)
	if not ok:
		errors += 1


func _open() -> void:
	change_scene_to_file(Journey.ROAD)
	await process_frame
	await process_frame
	r = current_scene


## Yolu süren basit oyuncu: kayalardan ve vuruşlardan kaçar. side: ayrımda tutulacak yan. lazy: kaçmaz, yavaş gider.
func _ride(choice: int, side: float, lazy: bool, limit: float) -> Dictionary:
	var out := {"time": 0.0, "asked": false, "branch": 0, "worst": 3, "fell": false, "trips": 0, "raft": false, "held": 0}
	var was_chased: bool = false
	while out["time"] < limit and current_scene == r:
		await physics_frame
		if current_scene != r:
			break
		out["time"] += 1.0 / float(Engine.physics_ticks_per_second)
		if r.talk.active:
			if r.talk.asking():
				out["asked"] = true
				r.talk.pick(choice)
			else:
				r.talk.advance()
			continue
		if r.branch != 0:
			out["branch"] = r.branch
		if was_chased and not r.chased and not r.done:
			out["fell"] = true
			if lazy:
				return out
		was_chased = r.chased
		if r.brush.burning():
			out["fire"] = true
			out["past"] = r.raiders.filter(func(x: Node) -> bool: return x.visible and x.gone <= 0.0 and x.s > r.LIGHT_AT - 2.0).size()
		if r.aziz.back(r.s):
			out["light"] = true
		out["storm"] = out.get("storm", 0.0) + (1.0 / float(Engine.physics_ticks_per_second) if r.chased and r.s < r.FLEE else 0.0)
		if r.raft and r.raft.beside(r.s):
			out["raft"] = true
		out["held"] = maxi(out["held"], r.raiders.filter(func(x: Node) -> bool: return x.rest > 6.0).size())
		if r.chased:
			out["worst"] = mini(out["worst"], r.lives)
		if r._shake > 0.49 and not r.chased:
			out["trips"] += 1
		var goal: float = 0.0
		if r.s > 330.0 and r.s < 402.0:
			goal = side * 2.0
		for k in r.rocks:
			if (k[3] == 0 or k[3] == r.branch) and k[0] > r.s and k[0] < r.s + 13.0 and absf(k[1] - goal) < k[2] + 1.0:
				goal = k[1] + (k[2] + 1.15) * (-1.0 if k[1] > 0.0 else 1.0)
				break
		for a in r.raiders:
			if a.warn >= 0.0:
				goal = r.lat + (3.0 if a.lat < r.lat else -3.0)
				if absf(goal) > 3.7:
					goal = r.lat - signf(goal) * 3.0
		if r.shot != null and r.shot.left < 0.65 and absf(r.lat - r.shot.lat) < 1.4:
			goal = r.shot.lat + (2.6 if r.shot.lat < 0.0 else -2.6)
		var x: float = clampf((goal - r.lat) * 2.0, -1.0, 1.0)
		var y: float = 1.0 if r.breath > 0.4 or (r.chased and not r.tired) else 0.01
		if lazy and r.chased:
			x = 0.01
			y = -0.6
		r.test_input = Vector2(x, y)
	return out


## Ateş başı: bütün soruları sorar, hatırayı görür, kalkar.
func _camp() -> void:
	var c: Node = current_scene
	var shown: bool = false
	var count: int = 0
	var t: float = 0.0
	while current_scene == c and t < 120.0:
		await physics_frame
		if current_scene != c:
			break
		t += 1.0 / float(Engine.physics_ticks_per_second)
		shown = shown or c.talk.speaker() == "Ses"
		count = c.asked.size()
		if c.talk.asking():
			c.talk.pick(0)
		elif c.talk.active:
			c.use()
	_check(shown and count == 5, "ateş başında sorular ve Pusat'ın hatırası")
	await process_frame
	await process_frame


## Terk edilmiş oba: her hedefe nişan alıp ok atar; ilk yazıtta yavaşlayıp okur.
func _bow() -> void:
	await _open()
	r.met = true
	r.mate.riding = true
	r.s = 92.0
	r.mate.reset(r.s, 0.0)
	for i in int(1500 * Engine.physics_ticks_per_second / 60.0):
		r.test_input = Vector2(0.01, 0.01 if r.s < 104.0 else -1.0)
		await physics_frame
		if r._said.has("yazit0"):
			break
	_check(r._said.has("yazit0"), "yavaşlayınca yazıt okunuyor")
	r.s = 238.0
	r.lat = 0.0
	r.mate.reset(r.s, 0.0)
	var n: int = 0
	while r.s < 312.0 and n < 1800:
		n += 1
		r.test_input = Vector2(0.01, -0.5)
		var left: Array = r.oba.marks.filter(func(m: Node3D) -> bool: return not r.bow._hit.has(m) and -m.global_position.z > r.s + 1.5)
		r.bow.test_hold = r.bow.pull < 1.0 or r.bow.aim < 1.0
		if not left.is_empty():
			var to: Vector3 = r.oba.heart(left[0]) - r.camera.global_position
			r._look.x = clampf(-atan2(to.x, -to.z) + atan(r.RoadMap.slope_x(r.s + 4.0, 0)), -1.4, 1.4)
			r._look.y = -(atan2(to.y, Vector2(to.x, to.z).length()) + 0.03) / 0.6
		await physics_frame
		await process_frame
	r.bow.test_hold = false
	_check(r.bow.hits >= 3, "at üstünde ok: %d atış, %d hedef" % [r.bow.shots, r.bow.hits])


## Fırtınada kaçarken ok atar; yana basmaz, taşlardan atı kendi dolanır. help: Peçenekler de gelmeli.
func _shoot(help: bool) -> void:
	await _open()
	r.met = true
	r.mate.riding = true
	r.s = r.STORM - 5.0
	r.mate.reset(r.s, 0.0)
	var out: int = 0
	var trips: int = 0
	var shaken: bool = false
	var came: bool = false
	var calm: float = 0.0                 # hiç saldırı olmadan geçen süre
	var longest: float = 0.0
	var attacks: int = 0
	while r.s < r.FLEE - 5.0:
		r.lives = 3
		r.test_input = Vector2(0.0, 1.0)
		r.bow.test_hold = r.bow.on and r.bow.pull < 1.0
		out = maxi(out, r.raiders.filter(func(x: Node) -> bool: return x.gone > 0.0).size())
		await physics_frame
		await process_frame
		came = came or r.raft != null and r.raft.beside(r.s)
		var danger: bool = r.shot != null or r.raiders.any(func(x: Node) -> bool: return x.my_turn or x.warn >= 0.0)
		if danger and calm > 0.0 and r.s > r.SECOND:
			attacks += 1
		calm = 0.0 if danger or r.s < r.SECOND or r.raft != null and r.raft.helping() else calm + 1.0 / float(Engine.physics_ticks_per_second)
		longest = maxf(longest, calm)
		if r.speed < 2.0 and r.chased and not shaken:
			trips += 1
		shaken = r.speed < 2.0
	r.bow.test_hold = false
	_check(r.bow.foe_hits >= 4 and out >= 1, "kaçarken ok: %d atış, %d isabet, en çok %d atlı düştü, taşa takılma %d" % [r.bow.shots, r.bow.foe_hits, out, trips])
	_check(longest < 9.0 and (help or attacks >= 3), "iyi atıcıya ikinci yarıda da saldırı geliyor (%d saldırı, en uzun ara %.1f sn)" % [attacks, longest])
	if help:
		_check(came, "iyi ok atılınca da Sadık'la Peçenekler geliyor")
	_check(trips <= 2, "yay gerilirken at taşlardan dolanıyor")
	_check(r.raiders.all(func(x: Node) -> bool: return x.gone <= 0.0 or x.gone <= 7.0), "düşenin yerine yenisi yetişiyor")


## Tam arkaya nişan: oyuncu nişanı eline alınca kamera atlıya kendi dönmez, ok bakılan yere gider; gövde sol omuzdan döner.
func _behind() -> void:
	await _open()
	r.met = true
	r.mate.riding = true
	r.s = r.STORM - 5.0
	r.mate.reset(r.s, 0.0)
	var worst: float = 0.0
	var flew: float = PI
	var n: int = 0
	while r.s < r.STORM + 190.0 and n < 6:
		r.lives = 3
		r.test_input = Vector2(0.0, 1.0)
		r.bow.test_hold = r.bow.on and r.bow.pull < 1.0
		if r.bow.on:
			r._own = true
			r._look = Vector2(PI - 0.02 if n % 2 == 0 else -PI + 0.02, 0.0)
		var before: int = r.bow.shots
		await physics_frame
		await process_frame
		if r.bow.aim >= 1.0:
			worst = maxf(worst, r.horse.global_basis.z.angle_to(r.camera.global_basis.z))
		if r.bow.shots > before:
			n += 1
			var v: Vector3 = r.bow._flying[-1][1] - r.bow.carry
			flew = minf(flew, (v * Vector3(1, 0, 1)).angle_to(r.horse.global_basis.z))
	r.bow.test_hold = false
	_check(n >= 5 and worst < 0.45 and flew > 2.5, "at koşarken tam arkaya ok: %d atış, kamera sapması %.2f, okun yönü %.2f" % [n, worst, flew])


func _run() -> void:
	root.get_node("Settings").set("fullscreen", false)
	var old: String = Choices.get_choice("pecenek")
	Choices.set_choice("pecenek", "")
	var args: PackedStringArray = OS.get_cmdline_user_args()      # bölümler ayrı ayrı da koşar: yol | ok | sal | arka | son
	var all: bool = args.is_empty()
	var a: Dictionary
	if all or "yol" in args:
		await _open()
		_check(r.map.shape(r.map.middle(200.0), 200.0).y > 0.9 and r.rocks.size() > 25, "yol ve %d engel kuruldu" % r.rocks.size())
		var gap: float = 0.0
		for i in 950:                                      # yol yüzeyi sert basamak yapmasın
			for b in ([-1, 1] if i > 400 and i < 690 else [0]):
				gap = maxf(gap, absf(r.map.point(i + 1.0, 0.0, b).y - r.map.point(i, 0.0, b).y))
		_check(gap < 0.45, "yol düzgün (en dik adım %.2f m)" % gap)
		_check(r.raft == null, "sal verilmediyse Peçenekler gelmiyor")
		a = await _ride(0, -1.0, false, 330.0)
		_check(a["asked"] and Journey.helped, "kervancıya yardım seçeneği çalışıyor")
		_check(a["branch"] == -1, "soldan kanyona giriyor")
		await process_frame
		await process_frame
		_check(current_scene != null and current_scene.scene_file_path == Journey.CAMP, "kampa varıyor (%.0f sn, kalan can %d, düştü: %s, takılma %d)" % [a["time"], a["worst"], a["fell"], a["trips"]])
		_check(a.has("light") and a["storm"] > 32.0, "kovalamaca %.0f sn sürüyor, sonunda Aziz geçidi ateşe verip yetişiyor" % a["storm"])
		_check(a.get("fire", false) and a.get("past", 0) == 0, "ateş atlıların yolunu kesiyor, öte yana geçen yok")
		await _camp()
		_check(current_scene != null and current_scene.scene_file_path == Journey.VILLAGE, "ateş başından köye geçiliyor")
		if current_scene and "clues" in current_scene:
			_check(current_scene.clues.size() == 1 and current_scene.clue_total() == 4, "kervancının ipucu köye taşınıyor")
	if all or "ok" in args:
		await _bow()
		await _shoot(false)
	if all or "arka" in args:
		await _behind()
	if all or "sal" in args:
		Choices.set_choice("pecenek", "a")
		await _shoot(true)
		await _open()
		r.s = r.STORM - 20.0
		r.mate.reset(r.s, 0.0)
		r.mate.riding = true
		r.met = true
		a = await _ride(1, 1.0, false, 60.0)
		_check(a["raft"] and a["held"] == 2, "salı alan Peçenekler geliyor, iki atlıyı geride bırakıyor (%d)" % a["held"])
	if all or "son" in args:
		Choices.set_choice("pecenek", "")
		await _open()
		a = await _ride(1, 1.0, true, 330.0)
		_check(not Journey.helped and a["branch"] == 1, "yardımsız ve kervan yolundan gidiyor")
		_check(a["fell"] and r.s < r.STORM and r.lives == 3, "kaçmayan yakalanıyor ve fırtınanın başından deniyor (%.0f sn)" % a["time"])
	Choices.set_choice("pecenek", old)
	print("[YOLTEST] done errors=", errors)
	quit(errors)
