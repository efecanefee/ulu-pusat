extends SceneTree
## Uygur köyü otomatik testi: yürüme, çarpışma, konuşma, ipucu sayacı, kapı ve ayarların geri dönmesi.
## Çalıştırma:  godot --headless --path . -s res://tests/auto/village_test.gd     Son satır: [KOYTEST] done errors=N

var errors: int = 0
var v: Node


func _initialize() -> void:
	_run.call_deferred()


func _check(ok: bool, what: String) -> void:
	print("[KOYTEST] ", "tamam  " if ok else "HATA   ", what)
	if not ok:
		errors += 1


func _steps(n: int) -> void:
	for i in n:
		await physics_frame


## Oyuncuyu bir yerden verilen yöne yürütür, son konumunu döndürür. x sağ, y kuzey.
func _walk(from: Vector2, dir: Vector2, seconds: float) -> Vector2:
	var p: Node3D = v.player
	p.position = Vector3(from.x, 0.3, -from.y)
	p.velocity = Vector3.ZERO
	p.yaw = 0.0
	await _steps(15)
	p.test_input = dir
	await _steps(int(seconds * Engine.physics_ticks_per_second))
	p.test_input = Vector2.ZERO
	await _steps(20)
	return Vector2(p.position.x, -p.position.z)


## Arkadaşlar yerinde mi, uzun sözleri var mı? Baskın kazanılmadıysa Emir kapıda olmamalı.
func _friends() -> void:
	var names: Array = v.folk.map(func(f: Dictionary) -> String: return f["def"]["name"])
	_check(names.has("Sadık") and names.has("Yağız") and names.has("Aziz"), "Sadık, Yağız ve Aziz konuşulabiliyor")
	_check(names.has("Emir") == (v.Journey.raid_won() and not v.Journey.raid_back), "Emir yalnızca baskından sonra kapıda")
	var c: Node = v.company
	var home: Vector3 = c.aziz["root"].position
	v.player.position = Vector3(6.0, 0.1, 2.0)
	c._rest = 0.05
	var far: float = 0.0
	for i in int(1500 * Engine.physics_ticks_per_second / 60.0):
		await _steps(1)
		far = maxf(far, home.distance_to(c.aziz["root"].position))
	_check(far > 8.0, "Aziz nöbet turuna çıkıyor (%.0f m)" % far)
	v.player.position = c.aziz["root"].position + Vector3(1.2, 0.1, 0)
	await _steps(240)
	_check(c._heard.has("tur0") and c.aziz["body"].speed == 0.0, "Kayra yaklaşınca durup söz söylüyor")
	for f: Dictionary in v.folk:
		if f.has("talks") and f["def"]["id"] in ["sadik", "yagiz", "aziz", "emir"]:
			_check(f["talks"][0].size() >= 2, "%s: uzun söz var" % f["def"]["name"])


## Yürüyenlerin yolu duvardan, tezgâhtan ve köprü korkuluğundan geçmemeli; yanlarına gidilince söz söylemeliler.
func _crowd() -> void:
	var space: PhysicsDirectSpaceState3D = v.get_world_3d().direct_space_state
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = SphereShape3D.new()
	q.shape.radius = 0.26
	q.collision_mask = 1
	var bad: int = 0
	for m in v.life.people:
		var path: Array = m.def.get("path", [])
		for i in path.size():
			var a := Vector3(path[i][0], 0.95, -path[i][1])
			var b := Vector3(path[(i + 1) % path.size()][0], 0.95, -path[(i + 1) % path.size()][1])
			for k in 40:
				q.transform.origin = a.lerp(b, k / 40.0)
				bad += int(not space.intersect_shape(q, 1).is_empty())
	_check(bad == 0, "halkın yolları açık (%d engel)" % bad)
	v.player.position = Vector3(-2.2, 0.1, 7.6)
	var heard: bool = false                       # yürüyenler o an uzakta olabilir: geçmelerini bekle
	for i in int(600 * Engine.physics_ticks_per_second / 60.0):
		await _steps(1)
		heard = heard or v.life.people.any(func(m: Node) -> bool: return m.bubble.modulate.a > 0.5)
		if heard and i >= 150:
			break
	_check(heard, "yanından geçince köylü söz söylüyor")
	v.player.position = Vector3(0.7, 0.1, -7.4)
	await _steps(150)
	_check(v.life.doves.up and v.life.doves.birds[0]["node"].position.y > 1.5, "güvercinler havalanıyor")


func _run() -> void:
	change_scene_to_file("res://scenes/world/uygur_village.tscn")
	await process_frame
	await process_frame
	v = current_scene
	await _steps(30)
	var p: Node3D = v.player
	_check(p.is_on_floor() and absf(p.position.y) < 0.3, "oyuncu yere basıyor (y=%.2f)" % p.position.y)
	var a: Vector2 = await _walk(Vector2(-1.6, -17.2), Vector2(0, 1), 2.0)
	_check(a.y > -17.2 + 3.5, "ileri yürüyor (%.1f m)" % (a.y + 17.2))
	a = await _walk(Vector2(-1.6, -4.0), Vector2(1, 0), 3.0)
	_check(a.x > 3.4, "köprüden karşıya geçiyor (x=%.1f)" % a.x)
	a = await _walk(Vector2(-1.8, 2.0), Vector2(1, 0), 2.5)
	_check(a.x < 0.6 and p.position.y > -0.15, "kanala düşmüyor (x=%.1f y=%.2f)" % [a.x, p.position.y])
	a = await _walk(Vector2(0.6, -18.0), Vector2(0, -1), 2.5)
	_check(a.y > -21.0, "güney kapısından dışarı çıkamıyor (y=%.1f)" % a.y)
	a = await _walk(Vector2(-9.5, 6.8), Vector2(-1, 0), 3.0)
	_check(a.x > -12.5, "batı evlerinin arasından çıkamıyor (x=%.1f)" % a.x)
	a = await _walk(Vector2(10.5, -4.8), Vector2(1, 0), 3.0)
	_check(a.x < 13.6, "doğu evlerinin arasından çıkamıyor (x=%.1f)" % a.x)
	a = await _walk(Vector2(0.6, 9.0), Vector2(0, 1), 2.2)
	_check(a.y > 11.5 and a.y < 15.6, "kuzey kapısına ulaşıyor (y=%.1f)" % a.y)
	await process_frame
	_check(v._at_gate, "kapıda arena sorusu çıkıyor")
	for f: Dictionary in v.folk:
		p.position = f["root"].position + Vector3(0, 0.1, 1.1)
		p.velocity = Vector3.ZERO
		await process_frame
		await process_frame
		v.use()
		_check(v.talk.active and p.locked and v._speaking == f, str(f["def"]["name"]) + " konuşuyor")
		var guard: int = 0
		while v.talk.active and guard < 40:
			v.use()
			guard += 1
		_check(not p.locked and guard == f["def"]["lines"].size() * 2, "konuşma bitiyor (%d basış)" % guard)
	p.position = v.company.keeper["root"].position + Vector3(0, 0.1, 1.1)
	v.company.come_to_gate()
	await process_frame
	await process_frame
	v.use()
	_check(v.talk.active and v.talk.speaker() == "Serhan", "Serhan kapıya gelince Efehan'la konuşuyor")
	while v.talk.active:
		v.use()
	_check(v.clues.size() == v.clue_total() and v.clue_total() == 3, "ipuçları: %d / %d" % [v.clues.size(), v.clue_total()])
	_check(v.life.people.size() >= 18, "köyde %d kişi daha var" % v.life.people.size())
	await _friends()
	await _crowd()
	for q in 3:
		v.apply_quality(q)
	p.position = Vector3(0.6, 0.1, -12.5)
	await process_frame
	await process_frame
	v.use()
	_check(v.talk.active and v.talk.speaker() == "Efehan", "kapıda önce Efehan soruyor")
	v.use()
	v.use()
	v.talk.pick(2)
	_check(v.Journey.gate_answer == 2 and v.talk.active and v.talk.speaker() == "Efehan", "verilen cevap hatırlanıyor, Efehan karşılık veriyor")
	v.use()
	v.use()
	_check(v.talk.active and v.talk.speaker() == "Serhan", "kapıda Serhan vedalaşıyor")
	for i in 12:
		if current_scene == v:
			v.use()
			await process_frame
	for i in 5:
		await process_frame
	_check(current_scene != null and current_scene.scene_file_path.ends_with("main_menu.tscn"), "kapıdan çıkınca menüye dönüyor")
	_check(root.msaa_3d == Viewport.MSAA_DISABLED and is_equal_approx(root.scaling_3d_scale, 1.0), "2D pencere ayarları geri geldi")
	print("[KOYTEST] done errors=", errors)
	quit(1 if errors > 0 else 0)
