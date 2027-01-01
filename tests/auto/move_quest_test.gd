extends SceneTree
## Hareket keşfi sınaması: köydeki görev, 2D talim, köye dönüş, defter ve maçtaki işaretler.
## Çalıştırma:  godot --headless --path . --fixed-fps 60 -s res://tests/auto/move_quest_test.gd     Son satır: [KESIF] done errors=N
## Kayıt dosyasını (progress.cfg) sınamadan sonra eski hâline getirir.

const MoveQuest := preload("res://scripts/progression/move_quest.gd")
const MoveSigns := preload("res://scripts/combat/move_signs.gd")
const Tribes := preload("res://scripts/progression/tribes.gd")
const FighterStats := preload("res://scripts/equipment/fighter_stats.gd")
const VILLAGE := "res://scenes/world/uygur_village.tscn"

var errors: int = 0
var v: Node


func _initialize() -> void:
	_run.call_deferred()


func _check(ok: bool, what: String) -> void:
	print("[KESIF] ", "tamam  " if ok else "HATA   ", what)
	errors += int(not ok)


## Saniyenin altmışta biri: fizik adımı değişse de botun zamanlaması aynı kalır.
func _tick() -> void:
	for i in maxi(1, roundi(Engine.physics_ticks_per_second / 60.0)):
		await physics_frame


func _steps(n: int) -> void:
	for i in n:
		await _tick()


func _scene(path: String, limit: int = 3000) -> Node:
	for i in limit:
		if current_scene and current_scene.scene_file_path == path:
			break
		await process_frame
	await _steps(5)
	return current_scene


func _talk(id: String) -> void:
	var f: Dictionary = v.errand._person(id)
	v.player.position = f["root"].position + Vector3(0.9, 0.1, 0.5)
	v.player.velocity = Vector3.ZERO
	await process_frame
	await process_frame
	v.use()
	_check(v.talk.active and v._speaking == f, id + " konuşuyor")
	for i in 60:
		if not v.talk.active or v.talk.asking():
			break
		v.use()


func _run() -> void:
	var path: String = MoveQuest.PROGRESS_PATH
	var old: PackedByteArray = FileAccess.get_file_as_bytes(path) if FileAccess.file_exists(path) else PackedByteArray()
	var had: bool = FileAccess.file_exists(path)
	var cfg := ConfigFile.new()
	cfg.load(path)
	if cfg.has_section("moves"):
		cfg.erase_section("moves")
	cfg.save(path)
	await _all()
	if had:
		var w := FileAccess.open(path, FileAccess.WRITE)
		w.store_buffer(old)
		w.close()
	else:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	print("[KESIF] done errors=", errors)
	quit(1 if errors > 0 else 0)


func _all() -> void:
	change_scene_to_file(VILLAGE)
	v = await _scene(VILLAGE)
	await _talk("cocuk")
	_check(v.errand.stage == 0 and v.errand._run.is_empty(), "görev başlamadan çocuk her zamanki sözünü söylüyor")
	await _talk("katip")
	_check(v.errand.stage == 1 and v.clues.has("katip"), "Kâtip görevi veriyor, ipucu da sayılıyor")
	await _talk("katip")
	_check(v.errand.stage == 1, "tanıklar dinlenmeden sayfa ilerlemiyor")
	await _talk("fenerci")
	_check(v.errand.stage == 1 and v.errand.heard.size() == 1, "fener ustası anlatıyor")
	await _talk("cocuk")
	_check(v.errand.stage == 2 and not v.errand._run.is_empty(), "çocuk gösteriyor, görev ilerliyor")
	var child: Node3D = v.errand._person("cocuk")["root"]
	var before: Vector3 = (child.position - v.player.position).normalized()
	await _steps(70)
	var after: Vector3 = (child.position - v.player.position).normalized()
	_check(before.dot(after) < -0.5, "çocuk Kayra'nın öbür yanına geçiyor (%.2f)" % before.dot(after))
	await _steps(200)
	_check(v.errand._run.is_empty(), "çocuk oyununu bitiriyor")
	await _talk("katip")
	_check(v.talk.asking() and v.player.locked, "Kâtip talimi soruyor")
	v.talk.pick(1)
	_check(not v.player.locked and current_scene == v, "'Sonra' denince köyde kalınıyor")
	v.company.serhan["said"] = 2
	await _talk("katip")
	v.talk.pick(0)
	var t: Node = await _scene(MoveQuest.TRIAL_SCENE)
	await _trial(t)
	v = await _scene(VILLAGE)
	_check(v.errand.stage == 3 and v.clues.has("katip") and v.company.serhan["said"] == 2, "köy kaldığı yerden sürüyor")
	_check(not v.talk._toast.text.begins_with("Uygur köyü"), "köyün ilk yazısı yeniden çıkmıyor")
	await _talk("katip")
	_check(v.errand.page != null and v.player.locked, "defter sayfası açılıyor")
	v.use()
	_check(v.errand.page == null and not v.player.locked, "sayfa kapanıyor")
	await _match(true)
	var c := ConfigFile.new()
	c.load(MoveQuest.PROGRESS_PATH)
	c.erase_section("moves")
	c.save(MoveQuest.PROGRESS_PATH)
	await _match(false)


## Oyuncunun yerine geçen basit bot. İlk denemede bilerek geç kalır.
func _trial(t: Node) -> void:
	_check(t.move.get("kind") == "yan_kayis", "talimci Uygur hareketini kullanıyor")
	var results: Array = []
	t.answered.connect(func(ok: bool) -> void: results.append(ok))
	var p: RigidBody2D = t.player
	p.get_node("CharacterController").process_mode = Node.PROCESS_MODE_DISABLED        # tuşlar botu ezmesin
	var late: bool = true
	var hold: int = 0
	var slips: int = 0
	var crossed: int = 0
	var was: bool = false
	var side: float = 0.0
	for i in 60 * 90:
		if t.over:
			break
		await _tick()
		hold = maxi(0, hold - 1)
		var active: bool = t.move.call("is_active")
		var dx: float = t.partner.global_position.x - p.global_position.x
		if active and not was:
			slips += 1
		if was and not active and signf(dx) != side:
			crossed += 1
		if not active:
			side = signf(dx)
		was = active
		p.move_input = signf(dx) if absf(dx) > 130.0 else 0.0
		if late and results.has(false):
			late = false
		if hold == 0 and not active and absf(dx) < 210.0 and (t._open > 0.0 and not late or t._open <= 0.0 and t._rest <= 0.0):
			p.swing_pressed = true
			hold = 24
	print("[KESIF] talim: %d kayış, %d kez arkaya geçti, sonuçlar %s" % [slips, crossed, str(results)])
	_check(results.has(false), "geç kalınca sayılmıyor")
	_check(t.over and t.count == 3, "üç doğru karşılıkla bitiyor")
	_check(crossed > 0, "talimci arkaya geçiyor")
	_check(t.signs.weak_seen >= 3, "zayıf anda parıltı yanıyor (%d)" % t.signs.weak_seen)
	_check(MoveQuest.is_learned("yan_kayis"), "hareket kaydediliyor")


## Gerçek maç: öğrenilmişse işaret var, öğrenilmemişse yok.
func _match(learned: bool) -> void:
	change_scene_to_file("res://scenes/main/match.tscn")
	var m: Node = await _scene("res://scenes/main/match.tscn")
	m.player.get_node("CharacterController").process_mode = Node.PROCESS_MODE_DISABLED
	FighterStats.apply(m.enemy, Tribes.get_by_id("uygur"), [])
	var s: Node = MoveSigns.attach(m, m.enemy, m.player)
	_check((s != null) == learned, "maçta işaret %s" % ("var" if learned else "yok"))
	if s == null:
		return
	m.ai.set("move_chance", 1.0)
	m.ai.set("reaction_time", 0.05)
	var lit: int = 0
	var honest: bool = true
	for i in 60 * 40:
		await _tick()
		if i % 40 == 0:
			m.player.swing_pressed = true
		var gap: float = m.enemy.global_position.x - m.player.global_position.x
		m.player.move_input = signf(gap) if absf(gap) > 140.0 else 0.0
		lit += int(s.sign_on > 0.9)
		if s.weak_left > 0.05 and float(m.enemy.attack_lock) <= 0.0 and float(m.enemy.stun_time) <= 0.0:
			honest = false
	_check(lit > 0, "işaret yanıyor (%d kare)" % lit)
	_check(s.weak_seen > 0 and honest, "parıltı yalnızca rakip açıkken (%d kez)" % s.weak_seen)
