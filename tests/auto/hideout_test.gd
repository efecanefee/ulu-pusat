extends SceneTree
## Sığınak baskını sınaması: görme/duyma, bayıltma, esir, reis, düello ve köye dönüş; bir de yakalanma yolu.
## Çalıştırma:  godot --headless --path . --fixed-fps 60 -s res://tests/auto/hideout_test.gd -- <gizli|yakalan>     Son satır: [BASKIN] done errors=N

const Journey := preload("res://scripts/world/journey.gd")
const PROGRESS := "user://progress.cfg"

var errors: int = 0
var h: Node


func _initialize() -> void:
	_run.call_deferred()


func _check(ok: bool, what: String) -> void:
	print("[BASKIN] ", "tamam  " if ok else "HATA   ", what)
	errors += int(not ok)


func _steps(n: int) -> void:
	for i in n:
		await physics_frame


func _scene(path: String, limit: int = 6000) -> Node:
	for i in limit:
		if current_scene and current_scene.scene_file_path == path:
			break
		await process_frame
	await _steps(5)
	return current_scene if current_scene and current_scene.scene_file_path == path else null


func _until(what: Callable, limit: int = 900) -> bool:
	for i in limit:
		if what.call():
			return true
		await physics_frame
	return false


func _skip(talk: Node) -> void:
	for i in 80:
		if not talk.active or talk.asking():
			return
		talk.advance()


## Kayra'yı nöbetçiye göre bir yere koyar ve şüphe hızını ölçer.
func _rate(g: Node3D, off: Vector3, low: bool, lit: float) -> float:
	h.player.global_position = g.global_position + g.global_basis * off
	h.player.low = low
	h.player.body.speed = 0.0
	return g.notice(h.player, lit)


func _run() -> void:
	var had: bool = FileAccess.file_exists(PROGRESS)
	var old: PackedByteArray = FileAccess.get_file_as_bytes(PROGRESS) if had else PackedByteArray()
	var cfg := ConfigFile.new()
	cfg.load(PROGRESS)
	if cfg.has_section("raids"):
		cfg.erase_section("raids")
	cfg.save(PROGRESS)
	Journey.reset()
	var quiet: bool = not "yakalan" in OS.get_cmdline_user_args()
	var scenes: bool = "sahne" in OS.get_cmdline_user_args()
	if quiet and not scenes:
		await _village_offer()
		_check(await _scene(Journey.TRAIL) != null, "önce iz sürme açılıyor")
		Journey.raid_tracks = 0
		change_scene_to_file(Journey.HIDEOUT)
	else:
		change_scene_to_file(Journey.HIDEOUT)
	h = await _scene(Journey.HIDEOUT)
	_check(h != null, "kamp açıldı")
	if h:
		_check(await _until(func() -> bool: return h.talk.active), "başlangıç konuşması")
		_skip(h.talk)
		await _steps(2)
		_check(h.stage == 1 and not h.player.locked, "oyuncu serbest")
		if scenes:
			await _scenes()
		elif quiet:
			await _sneak()
		else:
			await _get_caught()
		await _duel(quiet)
	if had:
		var f := FileAccess.open(PROGRESS, FileAccess.WRITE)
		f.store_buffer(old)
		f.close()
	else:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(PROGRESS))
	print("[BASKIN] done errors=%d" % errors)
	quit(errors)


func _village_offer() -> void:
	change_scene_to_file(Journey.VILLAGE)
	var v: Node = await _scene(Journey.VILLAGE)
	var s: Dictionary = v.company.serhan
	_check(not v.raid.waiting(), "Serhan önce kendi sözlerini söyler")
	s["said"] = s["talks"].size()
	v.company._path = []
	await _steps(3)
	v.player.position = s["root"].position + Vector3(-1.0, 0.1, 0.4)
	await _steps(3)
	v.use()
	_check(v.talk.active and v.talk.speaker() == "Serhan", "Serhan baskını öneriyor")
	_skip(v.talk)
	_check(v.talk.asking(), "karar soruluyor")
	v.talk.pick(1)
	_check(not v.player.locked and v.raid.waiting() and not v.talk.active, "sonra denince öneri duruyor")
	await _steps(3)
	v.use()
	_skip(v.talk)
	v.talk.pick(0)
	_check(v.talk.active, "gidelim denince Serhan karşılık veriyor")
	_skip(v.talk)


func _sneak() -> void:
	h.set_physics_process(false)                      # ölçerken nöbetçiler kıpırdamasın
	var g: Node3D = h.guards[0]
	g.global_position = h._at(0.0, -34.0)
	g.rotation.y = PI
	await _steps(2)
	var near: float = _rate(g, Vector3(0, 0, 3.5), false, 0.0)
	await _steps(1)
	_check(near > 1.0, "önündeki ayakta Kayra'yı görüyor (%.2f)" % near)
	_check(_rate(g, Vector3(0, 0, 6.0), false, 0.0) > 0.0 and _rate(g, Vector3(0, 0, 6.0), true, 0.0) == 0.0, "altı metrede karanlıkta çömelen görünmüyor, ayakta görünüyor")
	_check(_rate(g, Vector3(0, 0, 6.0), true, 1.0) > 0.0, "ışıkta çömelen de görünüyor")
	_check(_rate(g, Vector3(0, 0, -2.0), true, 0.0) == 0.0, "arkadan çömelerek duyulmuyor")
	h.player.body.speed = 1.9
	h.player.low = false
	_check(g.notice(h.player, 0.0) > 0.0, "arkadan ayakta yürüyen duyuluyor")
	h.player.body.speed = 4.0
	h.player.global_position = g.global_position - g.global_basis.z * 6.0
	_check(g.notice(h.player, 0.0) > 0.0, "koşan uzaktan duyuluyor")
	h.set_physics_process(true)
	h.player.position = h._at(-3.0, -36.0) + Vector3.UP * 0.05
	h.player.low = true
	await _aziz()
	# kalanları arkadan bayılt
	for i in h.guards.size():
		if h.guards[i].out:
			continue
		var k: Node3D = h.guards[i]
		h.player.low = true
		h.player.velocity = Vector3.ZERO
		h.player.position = k.position - k.global_basis.z * 0.9 + Vector3.UP * 0.05
		await process_frame
		await process_frame
		_check(h._use == "bayilt" and h._near == k, "nöbetçi %d: bayılt seçeneği" % (i + 1))
		h.use()
		await _until(func() -> bool: return k.out and not h._busy)
		_check(k.out and not h.caught, "nöbetçi %d bayıldı" % (i + 1))
	await _steps(140)
	var hip: Vector3 = h.guards[0].body.skeleton().get_bone_global_pose(1).origin
	_check(hip.y < 0.5, "bayılan yerde yatıyor (%.2f)" % hip.y)
	h.player.position = h.captive.position + Vector3(1.6, 0.05, 0)
	await process_frame
	await process_frame
	_check(h._use == "kafes", "kafes açılabiliyor")
	h.use()
	_check(await _until(func() -> bool: return h.talk.active), "esir konuşuyor")
	_skip(h.talk)
	_check(await _until(func() -> bool: return h.talk.active), "sessizlikten sonra sürüyor")
	_skip(h.talk)
	_check(await _until(func() -> bool: return h.stage == 2 and not h.player.locked), "sıradaki hedef reis")
	h.give_signal()
	_check(await _until(func() -> bool: return h.light_at(h.fires[1].position) < 0.05, 1500), "çadırın önündeki ateş de sönüyor")
	h.player.position = h._at(h.TENT[0], h.TENT[1] - 3.4) + Vector3.UP * 0.05
	await process_frame
	await process_frame
	_check(h._use == "reis", "çadıra seslenilebiliyor")
	h.use()


## Aziz işaretle ateşi söndürür; başındaki nöbetçi bayılır, devriye bakmaya gelir.
func _aziz() -> void:
	var fire: Node3D = h.fires[0]
	_check(h.light_at(fire.position) > 0.9 and h.can_signal(), "ateş yanıyor, işaret verilebiliyor")
	h.give_signal()
	_check(not h.can_signal(), "işaret bir kez")
	_check(await _until(func() -> bool: return h.guards[1].out, 1500), "Aziz ateşin başındakini bayıltıyor")
	_check(await _until(func() -> bool: return h.light_at(fire.position) < 0.05, 900), "ateş sönüyor")
	_check(await _until(func() -> bool: return h.guards[3].distracted(), 2400), "devriye yolunun ucunda durup ateşe bakıyor")
	_check(await _until(func() -> bool: return not h.guards[3].watching(), 2400), "devriye yoluna dönüyor")
	_check(not h.caught, "Aziz yakalatmıyor")
	# yerde yatan arkadaşını gören devriye onu sızmış sanır: durur, söylenir, yoluna döner
	var g: Node3D = h.guards[3]
	var b: Node3D = h.guards[1]
	var was: Vector3 = b.position
	g._known.clear()
	g._look = 0.0
	g.doubt = 0.0
	b.position = g.position + g.facing() * 3.0
	_check(await _until(func() -> bool: return b in g._known, 1500), "devriye yerde yatanı görüyor")
	b.position = was
	_check(await _until(func() -> bool: return g._look <= 0.0, 900) and not h.caught and g.doubt < 0.1, "uyuyor sanıp yoluna dönüyor")
	h.player.position = h.captive.position + Vector3(-1.7, 0.05, 0)
	await process_frame
	await process_frame
	_check(h._use == "ters", "kafesin arkasında kapı açılmıyor")
	h.player.position = h._at(-3.0, -36.0) + Vector3.UP * 0.05


func _esc() -> void:
	var e := InputEventKey.new()
	e.physical_keycode = KEY_ESCAPE
	e.pressed = true
	h._unhandled_input(e)


## Nöbetçiler ayaktayken kafes ve reis sahneleri: kimse araya girmez, sahneler bir kez oynar.
func _scenes() -> void:
	var g: Node3D = h.guards[3]
	# şüphelenen devriye gelip bakar, sonra yoluna döner
	var from: Vector3 = g.position
	g.doubt = 0.9
	g._spot = from + Vector3(0, 0, -6.0)
	g._look = 2.6
	_check(await _until(func() -> bool: return g.position.distance_to(from) > 0.7, 200), "şüphelenen devriye birkaç adım gelip bakıyor")
	_check(g.position.distance_to(from) < g.SEEK_FAR, "yolundan fazla uzaklaşmıyor")
	_check(await _until(func() -> bool: return g._look <= 0.0 and g._post == Vector3.INF, 900), "bulamayınca yoluna dönüyor")
	# menü: herkes durur
	await _until(func() -> bool: return g.body.speed > 0.5, 900)
	_esc()
	_check(h.talk.asking(), "menü açılıyor")
	await _steps(3)
	_check(h.guards.all(func(x: Node) -> bool: return x.body.speed == 0.0), "menüde nöbetçiler yerinde adım atmıyor")
	_check(not h.can_signal(), "menüde işaret verilemiyor")
	h.talk.pick(0)
	# kafes sahnesi: devriye Kayra'nın tam önünde
	h.player.position = h.captive.position + Vector3(1.6, 0.05, 0)
	h.player.low = true
	await process_frame
	await process_frame
	h.use()
	g.position = h.player.position + Vector3(3.0, 0, 0)
	g.rotation.y = -PI * 0.5
	g._yaw = -PI * 0.5
	_check(await _until(func() -> bool: return h.talk.active), "esir konuşuyor")
	_skip(h.talk)
	await _steps(30)
	_esc()
	_check(not h.talk.active, "sessizlikte menü açılmıyor")
	_check(await _until(func() -> bool: return h.talk.active), "sessizlikten sonra sürüyor")
	_skip(h.talk)
	g.position = h._at(5.8, 11.4)
	_check(await _until(func() -> bool: return h.stage == 2 and not h.player.locked), "sıradaki hedef reis")
	_check(not h.caught and g.doubt == 0.0, "ara sahnede nöbetçi araya girmiyor (%.2f)" % g.doubt)
	h.player.position = h._at(h.TENT[0], h.TENT[1] - 3.4) + Vector3.UP * 0.05
	await process_frame
	await process_frame
	var met: Array = []
	h.chief.visibility_changed.connect(func() -> void: met.append(1))
	h.use()
	await _steps(5)
	h.use()
	h.use()
	_check(h.stage == 3, "reis sahnesi başladı")


func _get_caught() -> void:
	var g: Node3D = h.guards[0]
	h.player.low = false
	h.player.position = h._at(0.3, -22.0) + Vector3.UP * 0.05
	h.player.test_input = Vector2(1, 0)
	h.player.test_run = true
	_check(await _until(func() -> bool:
		h.player.position.x = clampf(h.player.position.x, -4.0, 4.0)
		return h.caught, 900), "koşan Kayra yakalanıyor")
	h.player.test_input = Vector2.ZERO
	h.player.test_run = false
	_check(g.doubt > 0.0 or h.guards.any(func(x: Node) -> bool: return x.doubt >= 1.0), "nöbetçi alarmda")
	var was: Array = h.guards.map(func(x: Node3D) -> float: return x.position.distance_to(h.player.position))
	await _steps(140)
	_check(h.guards.any(func(x: Node3D) -> bool: return x.position.distance_to(h.player.position) < was[h.guards.find(x)] - 1.0), "alarmda devriye Kayra'ya koşuyor")
	_check(h.guards.all(func(x: Node3D) -> bool: return x.facing().dot((h.player.position - x.position).normalized()) > 0.8), "hepsi Kayra'ya dönüyor, ateşe değil")


func _duel(quiet: bool) -> void:
	_check(await _until(func() -> bool: return h.talk.active and h.stage == 3), "reis konuşuyor")
	_check(h.caught != quiet and h.chief.visible, "reis göründü, yakalanma=%s" % h.caught)
	_skip(h.talk)
	var d: Node = await _scene(Journey.DUEL)
	_check(d != null, "düello açıldı")
	if d == null:
		return
	await _steps(10)
	_check(d.combat.get_score(d.enemy) == (0 if quiet else d.HEAD_START), "reisin baştaki puanı %d" % d.combat.get_score(d.enemy))
	_check(d.combat.knockdowns_to_win == d.POINTS and d.enemy.display_name == "Kara Tamgalı reis", "tek raunt, reis")
	_check(await _until(func() -> bool: return not d.enemy.input_locked), "geri sayım bitti")
	d._on_match_over(d.enemy)
	_check(d._result.visible and not Journey.raid_won(), "kaybedince baskın açık kalıyor")
	d._restart()
	await _steps(3)
	_check(d.combat.get_score(d.enemy) == (0 if quiet else d.HEAD_START), "tekrar denince aynı başlangıç")
	d._on_match_over(d.player)
	_check(Journey.raid_won() and Journey.raid_back, "kazanınca kaydedildi")
	d._home()
	var v: Node = await _scene(Journey.VILLAGE)
	_check(v != null, "köye dönüldü")
	if v == null:
		return
	var s: Dictionary = v.company.serhan
	await _steps(5)
	v.player.position = s["root"].position + Vector3(1.0, 0.1, 0.6)
	await _steps(3)
	v.use()
	_check(v.talk.active and v.talk.speaker() == ("Aziz" if quiet else "Serhan"), "dönüşte Emir'in haberi")
	_skip(v.talk)
	_check(v.errand.page != null and v.clues.has("tugcu"), "Karşı Duruş sayfası ve ipucu")
	v.use()
	_check(v.errand.page == null and not v.raid.waiting(), "baskın bir kez yapılıyor")
