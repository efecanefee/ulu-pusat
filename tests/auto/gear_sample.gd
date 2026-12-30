extends SceneTree
## Teçhizat ekranı örnek görüntüsü: tests/out/gear_<n>.png
## godot --path . -s res://tests/auto/gear_sample.gd -- <tribe> <armor_id> <helmet_id> <name>

func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var a: PackedStringArray = OS.get_cmdline_user_args()
	var tribe: String = a[0] if a.size() > 0 else "pecenek"
	var armor: String = a[1] if a.size() > 1 else "pecenek_deri_zirh"
	var helmet: String = a[2] if a.size() > 2 else "kipcak_maske_migfer"
	var name: String = a[3] if a.size() > 3 else "sample"
	var cfg := ConfigFile.new()
	cfg.load("user://progress.cfg")
	for id in ["pecenek_deri_zirh", "hun_pullu_zirh", "gokturk_kurt_migfer", "kipcak_maske_migfer",
			"selcuklu_cakir_migfer", "uygur_hafif_kabza", "karluk_agir_kabza"]:
		cfg.set_value("unlocks", id, true)
	cfg.set_value("player", "tribe", tribe)
	cfg.set_value("equipment", "armor", armor)
	cfg.set_value("equipment", "helmet", helmet)
	cfg.save("user://progress.cfg")
	root.warp_mouse(Vector2(4, 4))
	change_scene_to_file("res://scenes/main/equipment.tscn")
	for i in 60:
		await process_frame
	var img: Image = root.get_texture().get_image()
	img.save_png(ProjectSettings.globalize_path("res://tests/out/gear_%s.png" % name))
	print("[GEAR] shot ", name)
	if a.size() > 4:
		change_scene_to_file("res://scenes/main/match.tscn")
		for i in 240:
			await process_frame
		root.get_texture().get_image().save_png(ProjectSettings.globalize_path("res://tests/out/gear_%s_match.png" % name))
		print("[GEAR] shot match")
	quit()
