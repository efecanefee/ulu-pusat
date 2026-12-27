extends SceneTree
## Otomatik duman testi (1.0.0): bütün ekranları sırayla açar, ekran görüntüsü alır, Destan'ın şampiyon
## ve final maçlarını kısa süre oynatır, hikâye sayfalarını gezer, İngilizceyi dener.
## Çalıştırma (proje klasöründe):  godot --path . -s res://tests/auto/smoke_test.gd
## Çıktı: tests/out/*.png ve konsoldaki "[SMOKE]" satırları. Oyuncunun kayıtları başta yedeklenir, sonda geri yüklenir.

const Campaign := preload("res://scripts/progression/campaign.gd")

const OUT := "res://tests/out/"
const SAVES := ["user://progress.cfg", "user://settings.cfg", "user://achievements.cfg"]

var _errors: int = 0


func _initialize() -> void:
	_run.call_deferred()


func _log(t: String) -> void:
	print("[SMOKE] ", t)


func _wait(frames: int) -> void:
	for i in frames:
		await process_frame


func _shot(name: String) -> void:
	await process_frame
	var img: Image = root.get_texture().get_image()
	if img == null:
		_log("SHOT FAIL " + name)
		return
	img.save_png(ProjectSettings.globalize_path(OUT + name + ".png"))
	_log("shot " + name)


func _open(path: String, frames: int = 45) -> Node:
	var err := change_scene_to_file(path)
	if err != OK:
		_log("OPEN FAIL %s (%d)" % [path, err])
		_errors += 1
		return null
	await _wait(frames)
	if current_scene == null:
		_log("NO SCENE " + path)
		_errors += 1
	return current_scene


func _backup(restore: bool) -> void:
	for p in SAVES:
		var a: String = ProjectSettings.globalize_path(p)
		var b: String = a + ".smokebak"
		if restore:
			if FileAccess.file_exists(b):
				DirAccess.copy_absolute(b, a)
				DirAccess.remove_absolute(b)
			elif FileAccess.file_exists(a):
				DirAccess.remove_absolute(a)
		elif FileAccess.file_exists(a):
			DirAccess.copy_absolute(a, b)


func _set_campaign(t: int, m: int, tribe: String = "gokturk") -> void:
	Campaign.start_new(tribe)
	var cfg := ConfigFile.new()
	cfg.load("user://progress.cfg")
	cfg.set_value("campaign", "t", t)
	cfg.set_value("campaign", "m", m)
	cfg.save("user://progress.cfg")
	Campaign.in_match = true


func _set_lang(lang: String) -> void:
	var st: Node = root.get_node_or_null("Settings")
	if st:
		st.set("language", lang)
		st.call("apply_language")


func _run() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
	# Godot bu klasördeki ekran görüntülerini içe aktarmasın.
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

	# 1) Menüler ve ekranlar.
	Campaign.in_match = false
	await _open("res://scenes/main/main_menu.tscn")
	await _shot("01_menu")
	await _open("res://scenes/main/tribe_select.tscn")
	await _shot("02_tribe_select")
	await _open("res://scenes/main/equipment.tscn")
	await _shot("03_equipment")
	await _open("res://scenes/main/training.tscn", 150)
	await _shot("04_training")
	await _open("res://scenes/main/match.tscn", 300)
	await _shot("05_free_match")

	# 2) Destan: her boyun şampiyon maçı (arena + şampiyon gücü).
	var order: Array = Campaign.tournament_order("gokturk")
	for i in order.size():
		_set_campaign(i, 3)
		var sc: Node = await _open(Campaign.MATCH_SCENE, 720)
		var pw: Node = sc.get_node_or_null("ChampionPower") if sc else null
		_log("champion %s power=%s" % [order[i], "yes" if pw else "NO"])
		if pw == null:
			_errors += 1
		await _shot("10_champion_%d_%s" % [i, order[i]])

	# 3) Final: Kara Tolun, 30 puan, Ulu Zırh; 15 puanda 2. evre.
	_set_campaign(7, 0)
	var fin: Node = await _open(Campaign.MATCH_SCENE, 420)
	if fin:
		var combat: Node = fin.get_node_or_null("CombatSystem")
		var enemy: Node = fin.get_node_or_null("Enemy")
		_log("final points_to_win=%s ulu_zirh=%s power=%s" % [str(combat.get("knockdowns_to_win")),
			str(enemy.has_meta("ulu_zirh")), str(fin.get_node_or_null("ChampionPower") != null)])
		await _shot("20_final_start")
		combat.call("_add_points", fin.get_node("Player"), enemy, 15, false)
		await _wait(420)
		await _shot("21_final_phase2")
	Campaign.in_match = false

	# 4) Harita ve hikâye (yeni resimli sayfalar).
	_set_campaign(2, 1)
	Campaign.in_match = false
	await _open(Campaign.MAP_SCENE)
	await _shot("30_map")
	for sid in ["intro", "ara_1", "ara_2", "ara_3", "ara_4", "before_final", "final_win", "ending_a"]:
		Campaign.story_id = sid
		Campaign.story_next = Campaign.MENU_SCENE
		var story: Node = await _open(Campaign.STORY_SCENE, 50)
		if story == null:
			continue
		# 2.0: sinematikli sahnede önce bir kare al, sonra sinematiği geç.
		if story.get("_cine") != null:
			await _wait(150)
			await _shot("40_story_%s_cine" % sid)
			var cine: Node = story.get("_cine")
			if cine:
				cine.call("_finish")
			await _wait(30)
		var steps: int = (story.get("_steps") as Array).size()
		var picks: Array = []
		for k in 6:
			var idx: int = int(round(k * (steps - 1) / 5.0))
			if not picks.has(idx):
				picks.append(idx)
		for idx in picks:
			story.call("_goto", idx)
			await _wait(20)
			story.get("_box").call("complete")
			await _wait(8)
			await _shot("40_story_%s_%02d" % [sid, idx])
		_log("story %s steps=%d" % [sid, steps])

	# 5) İngilizce.
	_set_lang("en")
	await _open("res://scenes/main/main_menu.tscn")
	await _shot("50_en_menu")
	Campaign.story_id = "intro"
	Campaign.story_next = Campaign.MENU_SCENE
	var en_story: Node = await _open(Campaign.STORY_SCENE, 90)
	if en_story and en_story.get("_cine") != null:
		var cine_en: Node = en_story.get("_cine")
		if cine_en:
			cine_en.call("_finish")
		await _wait(30)
	if en_story:
		en_story.call("_goto", 4)
		await _wait(20)
		en_story.get("_box").call("complete")
		await _wait(8)
	await _shot("51_en_story")
	await _open("res://scenes/main/equipment.tscn")
	await _shot("52_en_equipment")
	await _open("res://scenes/main/tribe_select.tscn")
	await _shot("53_en_tribe_select")
	await _open("res://scenes/main/training.tscn", 150)
	await _shot("54_en_training")
	_set_campaign(3, 3)
	Campaign.in_match = false
	await _open(Campaign.MAP_SCENE)
	await _shot("55_en_map")
	_set_campaign(3, 3)
	await _open(Campaign.MATCH_SCENE, 720)
	await _shot("56_en_champion")
	Campaign.in_match = false
	_set_lang("tr")

	_backup(true)
	_log("done errors=%d" % _errors)
	quit(0)
