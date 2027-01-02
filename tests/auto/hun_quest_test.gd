extends SceneTree
## Hun ordugâhı sınaması: yürüyüş, engeller, konuşmalar, kır aygır, Yer Sarsan talimi, dönüş ve deri sayfa.
## Çalıştırma:  godot --headless --path . --fixed-fps 60 -s res://tests/auto/hun_quest_test.gd [-- halk | -- gorev]     Son satır: [HUNTEST] done errors=N
## Kayıt dosyasını (progress.cfg) sınamadan sonra eski hâline getirir.

const MoveQuest := preload("res://scripts/progression/move_quest.gd")
const CAMP := "res://scenes/world/hun_visit.tscn"

var errors: int = 0
var v: Node
var ended: bool = false


func _initialize() -> void:
	_run.call_deferred()


func _check(ok: bool, what: String) -> void:
	print("[HUNTEST] ", "tamam  " if ok else "HATA   ", what)
	errors += int(not ok)


func _steps(n: int) -> void:
	for i in n * Engine.physics_ticks_per_second / 60:
		await physics_frame


func _scene(path: String) -> Node:
	for i in 6000:
		if current_scene and current_scene.scene_file_path == path:
			break
		await process_frame
	await _steps(5)
	return current_scene


func _run() -> void:
	if MoveQuest.hun_words().is_empty():
		print("[HUNTEST] söz dosyası yok, atlandı. done errors=0")
		quit()
		return
	var path: String = MoveQuest.PROGRESS_PATH
	var had: bool = FileAccess.file_exists(path)
	var old: PackedByteArray = FileAccess.get_file_as_bytes(path) if had else PackedByteArray()
	var cfg := ConfigFile.new()
	cfg.load(path)
	if cfg.has_section("moves"):
		cfg.erase_section("moves")
	cfg.save(path)
	await _all()
	_check(ended, "sınama sonuna kadar gitti")
	if had:
		FileAccess.open(path, FileAccess.WRITE).store_buffer(old)
	else:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	print("[HUNTEST] done errors=", errors)
	quit(mini(errors, 1))


## Oyuncuyu hedefe yürütür; en çok `sec` saniye. Kalan uzaklığı verir.
func _go(to: Vector3, sec: float, fast: bool = false, stop: float = 0.4) -> float:
	var p: Node3D = v.player
	p.test_run = fast
	for i in int(sec * Engine.physics_ticks_per_second):
		var d: Vector3 = (to - p.position) * Vector3(1, 0, 1)
		if d.length() < stop or p.locked:
			break
		p.yaw = atan2(-d.x, -d.z)
		p.test_input = Vector2(0, 1)
		await physics_frame
	p.test_input = Vector2.ZERO
	p.test_run = false
	return ((to - p.position) * Vector3(1, 0, 1)).length()


func _put(at: Vector3) -> void:
	v.player.position = v._on(at.x, at.z, 0.2)
	v.player.velocity = Vector3.ZERO
	await _steps(6)


func _read() -> void:
	for i in 80:
		if not v.talk.active or v.talk.asking():
			break
		v.use()


func _all() -> void:
	change_scene_to_file(CAMP)
	v = await _scene(CAMP)
	await _steps(60)
	var part: PackedStringArray = OS.get_cmdline_user_args()
	if not "gorev" in part:
		await _folk()
	if not "halk" in part:
		await _quest()
	ended = true


func _folk() -> void:
	var p: Node3D = v.player
	_check(p.is_on_floor(), "oyuncu yere basıyor")
	await _go(Vector3(6.3, 0, 20.0), 6.0, true)
	var far: float = await _go(Vector3(1.5, 0, 8.0), 6.0, true)
	_check(far < 1.0, "girişten meydana koşuluyor (kalan %.1f m)" % far)
	await _put(Vector3(v.shore(4.0) - 4.0, 0, 4.0))
	await _go(Vector3(v.stream(4.0), 0, 4.0), 5.0)
	_check(v._height(p.position.x, p.position.z) > v.WATER, "ırmağa girilmiyor")
	await _put(Vector3(20.0, 0, -28.0))
	await _put(Vector3(0, 0, -17.0))
	await _go(Vector3(0, 0, -30.0), 5.0)
	_check(p.position.z > -22.5, "avluya izinsiz girilmiyor (z=%.1f)" % p.position.z)
	_check(v._at_gate, "konağın kapısında soru çıkıyor")
	for id in ["nine", "demirci", "tuccar", "cocuk", "konakci", "serhan"]:
		var n: Dictionary = v.npc(id)
		_check(not n.is_empty(), id + " ordugâhta")
		var ok: bool = false
		for k in 12:                                   # bir yönden yürüyerek ulaşılabiliyor mu
			var a: float = n["body"].rotation.y + k * TAU / 12.0 * (1 if k % 2 else -1)
			await _put(n["body"].position + Vector3(sin(a), 0, cos(a)) * 3.4)
			await _go(n["body"].position, 2.2, false, 1.3)
			await process_frame
			await process_frame
			if v._near.get("id", "") == id:
				ok = true
				break
		v.use()
		_check(ok and v.talk.active, id + " ile yürüyüp konuşuluyor")
		_read()
		_check(not v.talk.active and not p.locked, id + " konuşması bitiyor")
	_check(v.clues.size() == 3, "ipuçları 3/3 (%d)" % v.clues.size())


func _quest() -> void:
	var e: Node = v.errand
	var p: Node3D = v.player
	var master: Node3D = v.npc("terbiyeci")["body"]
	await _put(master.position + master.global_basis.z * 1.4)
	await process_frame
	v.use()
	_check(v.talk.active, "terbiyeci konuşuyor")
	_read()
	_check(e.stage == 1, "görev başlıyor")
	await _put(e.horse.position + Vector3(-13.0, 0, 0))
	await _go(e.horse.position, 3.0, true, 3.0)
	_check(e.mode == "kac" and e.spot == 1, "koşana ürküp kaçıyor")
	for i in 40:
		await _steps(30)
		if e.mode == "ot":
			break
	_check(e.mode == "ot", "kıyının öbür ucunda duruyor")
	await _put(e.horse.position + Vector3(-9.0, 0, 1.0))
	for i in Engine.physics_ticks_per_second * 60:      # otlarken yürü, bakınca dur
		var d: Vector3 = (e.horse.position - p.position) * Vector3(1, 0, 1)
		p.yaw = atan2(-d.x, -d.z)
		p.test_input = Vector2(0, 1) if not e.alert and d.length() > 1.7 else Vector2.ZERO
		await physics_frame
		if d.length() < 2.0 and not e.alert and v.talk._hint.text == v.note("yakin"):
			v.use()
		if e.mode == "el" or e.mode == "kac":
			break
	p.test_input = Vector2.ZERO
	_check(e.mode == "el", "sabırla yaklaşınca dokunuluyor")
	await _steps(200)
	_check(e.stage == 2 and not p.locked, "aygır peşine düşüyor")
	for stop: Vector3 in [Vector3(p.position.x - 7.0, 0, p.position.z), Vector3(20.0, 0, -24.0), Vector3(17.2, 0, -15.5), Vector3(16.9, 0, -9.5), e.gate()]:
		await _go(stop, 40.0, false, 1.0)
	await _steps(30)
	_check(e.mode in ["vur", "agil"], "ağılın önünde ayağını vuruyor (%s, %.1f m, at %.1f m)" % [e.mode, v._flat(p.position, e.gate()), v._flat(e.horse.position, e.gate())])
	for i in 20:
		await _steps(30)
		if v.talk.active:
			break
	_check(e.stage == 3 and v.talk.active, "terbiyeci kendiliğinden anlatıyor")
	_read()
	_check(v.talk.asking(), "talim soruluyor")
	v.talk.pick(1)
	_check(not p.locked, "sonra denince ordugâhta kalınıyor")
	await _steps(600)
	_check(v._flat(e.horse.position, v.PEN) < v.PEN_R - 1.0, "aygır ağıla giriyor")
	await _put(master.position + master.global_basis.z * 1.4)
	await process_frame
	v.use()
	_read()
	v.talk.pick(0)
	await _trial(await _scene(MoveQuest.TRIAL_SCENE))
	v = await _scene(CAMP)
	_check(v.errand.stage == 4, "ordugâh kaldığı yerden sürüyor")
	await _steps(30)
	master = v.npc("terbiyeci")["body"]
	await _put(master.position + master.global_basis.z * 1.4)
	await process_frame
	v.use()
	_read()
	_check(v.errand.page != null and v.player.locked, "deri sayfa açılıyor")
	v.use()
	_check(v.errand.page == null and not v.player.locked, "sayfa kapanıyor")


## İlk seferinde bilerek yerde kalan bot.
func _trial(t: Node) -> void:
	_check(t.move.get("kind") == "yer_sarsan", "talimci Yer Sarsan kullanıyor")
	var results: Array = []
	t.answered.connect(func(ok: bool) -> void: results.append(ok))
	var p: RigidBody2D = t.player
	p.get_node("CharacterController").process_mode = Node.PROCESS_MODE_DISABLED
	var hold: int = 0
	for i in Engine.physics_ticks_per_second * 120:
		if t.over:
			break
		await physics_frame
		hold = maxi(0, hold - 1)
		var dx: float = t.partner.global_position.x - p.global_position.x
		p.move_input = signf(dx) * float(absf(dx) > 130.0) if t._open > 0.0 else 0.0
		if not results.is_empty() and p.is_grounded and bool(t.move.call("is_active")) and hold == 0:
			p.jump_pressed = true
			hold = 60
		if t._open > 0.0 and hold < 20 and absf(dx) < 200.0 and p.is_grounded:
			p.swing_pressed = true
			hold = 24 * Engine.physics_ticks_per_second / 60
	print("[HUNTEST] talim sonuçları ", results)
	_check(results.has(false), "yerde kalınca sayılmıyor")
	_check(t.over and t.count == 3, "üç doğru karşılıkla bitiyor (%d)" % t.count)
	_check(MoveQuest.is_learned("yer_sarsan"), "hareket kaydediliyor")
