extends SceneTree
## Arayüz görüntüleri: her menü ve maç arayüzü ekranının ekran görüntüsünü alır (tests/out/ui_*.png).
## Çalıştırma (proje klasöründe):  godot --path . -s res://tests/auto/ui_shots.gd
## Oyuncunun kayıtları başta yedeklenir, sonda geri yüklenir. Sonda "[UI] done errors=N" yazar.

const Campaign := preload("res://scripts/progression/campaign.gd")
const OUT := "res://tests/out/"
const SAVES := ["user://progress.cfg", "user://settings.cfg", "user://achievements.cfg"]

var _errors: int = 0


func _initialize() -> void:
	_run.call_deferred()


func _log(t: String) -> void:
	print("[UI] ", t)


func _wait(frames: int) -> void:
	for i in frames:
		await process_frame


func _shot(name: String) -> void:
	await process_frame
	var img: Image = root.get_texture().get_image()
	if img == null:
		_log("SHOT FAIL " + name)
		_errors += 1
		return
	img.save_png(ProjectSettings.globalize_path(OUT + "ui_" + name + ".png"))
	_log("shot " + name)


func _open(path: String, frames: int = 45) -> Node:
	if change_scene_to_file(path) != OK:
		_log("OPEN FAIL " + path)
		_errors += 1
		return null
	await _wait(frames)
	return current_scene


func _backup(restore: bool) -> void:
	for p in SAVES:
		var a: String = ProjectSettings.globalize_path(p)
		var b: String = a + ".uibak"
		if restore:
			if FileAccess.file_exists(b):
				DirAccess.copy_absolute(b, a)
				DirAccess.remove_absolute(b)
			elif FileAccess.file_exists(a):
				DirAccess.remove_absolute(a)
		elif FileAccess.file_exists(a):
			DirAccess.copy_absolute(a, b)


func _set_campaign(t: int, m: int) -> void:
	Campaign.start_new("gokturk")
	var cfg := ConfigFile.new()
	cfg.load("user://progress.cfg")
	cfg.set_value("campaign", "t", t)
	cfg.set_value("campaign", "m", m)
	# İlk turnuva kazanılmış say: tamga madalyonu ve Pusat'taki işaret görünsün.
	if t >= 1:
		cfg.set_value("campaign", "beaten", ["gokturk"])
		cfg.set_value("progress", "tamgas", 1)
	cfg.save("user://progress.cfg")
	Campaign.in_match = true


func _set_lang(lang: String) -> void:
	var st: Node = root.get_node_or_null("Settings")
	if st:
		st.set("language", lang)
		st.call("apply_language")


func _press_key(code: Key) -> void:
	var ev := InputEventKey.new()
	ev.physical_keycode = code
	ev.keycode = code
	ev.pressed = true
	root.push_input(ev)
	await process_frame
	ev = ev.duplicate()
	ev.pressed = false
	root.push_input(ev)
	await _wait(20)


## Maçı bitirir: kazanan hedef puana ulaşır.
func _finish_match(sc: Node, player_wins: bool) -> void:
	var combat: Node = sc.get_node_or_null("CombatSystem")
	var p: Node = sc.get_node_or_null("Player")
	var e: Node = sc.get_node_or_null("Enemy")
	if combat == null or p == null or e == null:
		_log("no combat in " + str(sc.name))
		_errors += 1
		return
	var goal: int = int(combat.get("knockdowns_to_win"))
	if player_wins:
		combat.call("_add_points", p, e, goal, false)
	else:
		combat.call("_add_points", e, p, goal, false)
	await _wait(150)


## Teçhizatı aç ve kuşan (boyalı zırh/miğfer görüntüsü için).
func _equip(armor: String, helmet: String) -> void:
	var cfg := ConfigFile.new()
	cfg.load("user://progress.cfg")
	for id in ["pecenek_deri_zirh", "hun_pullu_zirh", "gokturk_kurt_migfer", "kipcak_maske_migfer",
			"selcuklu_cakir_migfer", "uygur_hafif_kabza", "karluk_agir_kabza"]:
		cfg.set_value("unlocks", id, true)
	cfg.set_value("equipment", "armor", armor)
	cfg.set_value("equipment", "helmet", helmet)
	cfg.save("user://progress.cfg")


func _gear_shots() -> void:
	var sets := [["pecenek_deri_zirh", "gokturk_kurt_migfer"], ["hun_pullu_zirh", "kipcak_maske_migfer"],
			["oba_zirh", "selcuklu_cakir_migfer"]]
	var i := 0
	for g in sets:
		i += 1
		_equip(g[0], g[1])
		Campaign.in_match = false
		var eq: Node = await _open("res://scenes/main/equipment.tscn")
		await _shot("4%d_gear_screen" % i)
		eq.call("_select_slot", 2)
		await _wait(10)
		await _shot("4%d_gear_screen_helmet" % i)
		await _open("res://scenes/main/match.tscn", 240)
		await _shot("4%d_gear_match" % i)
	_equip("oba_zirh", "oba_migfer")


func _screens(prefix: String) -> void:
	Campaign.in_match = false
	var menu: Node = await _open("res://scenes/main/main_menu.tscn")
	await _shot(prefix + "01_menu")
	menu.call("_open_settings")
	await _wait(20)
	await _shot(prefix + "02_settings")
	var sp: Node = menu.get_node_or_null("SettingsPanel")
	if sp:
		sp.queue_free()
	await _wait(5)
	menu.call("_open_achievements")
	await _wait(20)
	await _shot(prefix + "03_achievements")
	await _open("res://scenes/main/tribe_select.tscn")
	await _shot(prefix + "04_tribe_select")
	var eq: Node = await _open("res://scenes/main/equipment.tscn")
	await _shot(prefix + "05_equipment_armor")
	eq.call("_select_slot", 2)
	await _wait(10)
	await _shot(prefix + "06_equipment_helmet")


func _run() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
	var gi := FileAccess.open(OUT + ".gdignore", FileAccess.WRITE)
	if gi != null:
		gi.close()
	_backup(false)
	var st: Node = root.get_node_or_null("Settings")
	if st:
		st.set("fullscreen", false)
		st.call("apply_video")
	root.size = Vector2i(1600, 900)
	_set_lang("tr")
	_log("start")

	await _screens("")

	# Serbest maç: başlangıç, bir süre sonra (kurallar yazısı), duraklatma, kazanma, kaybetme.
	Campaign.in_match = false
	var m: Node = await _open("res://scenes/main/match.tscn", 200)
	await _shot("10_match_start")
	await _wait(500)
	await _shot("11_match_later")
	var pause: Node = m.get("_pause")
	if pause:
		pause.call("open")
		await _wait(15)
		await _shot("12_pause")
		pause.call("close")
		await _wait(10)
	await _finish_match(m, true)
	await _shot("13_match_win")
	m = await _open("res://scenes/main/match.tscn", 200)
	await _finish_match(m, false)
	await _shot("14_match_lose")

	# Antrenman.
	await _open("res://scenes/main/training.tscn", 200)
	await _shot("20_training")
	await _wait(240)
	await _shot("21_training_later")

	# Destan: harita, şampiyon maçı kazanma (ödül), kaybetme.
	_set_campaign(1, 3)
	Campaign.in_match = false
	await _open(Campaign.MAP_SCENE)
	await _shot("30_map")
	_set_campaign(1, 3)
	m = await _open(Campaign.MATCH_SCENE, 300)
	await _shot("31_champion")
	await _finish_match(m, true)
	await _shot("32_champion_win")
	_set_campaign(1, 3)
	m = await _open(Campaign.MATCH_SCENE, 300)
	await _finish_match(m, false)
	await _shot("33_champion_lose")
	Campaign.in_match = false

	# Boyalı teçhizat: ekran ve maçta görünüş.
	await _gear_shots()

	# İngilizce.
	_set_lang("en")
	await _screens("en_")
	_set_lang("tr")

	_backup(true)
	_log("done errors=%d" % _errors)
	quit(0)
