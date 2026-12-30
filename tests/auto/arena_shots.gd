extends SceneTree
## Her boyun arenasından bir maç görüntüsü: tests/out/arena_<boy>.png (pencere gerekir).
## Çalıştırma: godot --path . -s res://tests/auto/arena_shots.gd

const Campaign := preload("res://scripts/progression/campaign.gd")
const SAVES := ["user://progress.cfg", "user://settings.cfg", "user://achievements.cfg"]


func _initialize() -> void:
	_run.call_deferred()


func _backup(restore: bool) -> void:
	for p in SAVES:
		var a: String = ProjectSettings.globalize_path(p)
		var b: String = a + ".arenabak"
		if restore:
			if FileAccess.file_exists(b):
				DirAccess.copy_absolute(b, a)
				DirAccess.remove_absolute(b)
			elif FileAccess.file_exists(a):
				DirAccess.remove_absolute(a)
		elif FileAccess.file_exists(a):
			DirAccess.copy_absolute(a, b)


func _run() -> void:
	_backup(false)
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://tests/out"))
	Campaign.start_new("gokturk")
	for t in 8:
		var cfg := ConfigFile.new()
		cfg.load("user://progress.cfg")
		cfg.set_value("campaign", "t", t)
		cfg.set_value("campaign", "m", 3 if t < 7 else 0)
		cfg.save("user://progress.cfg")
		Campaign.in_match = true
		change_scene_to_file("res://scenes/main/match.tscn")
		for i in 260:
			await physics_frame
		await process_frame
		var cm: Dictionary = Campaign.current_match()
		var id: String = "kut" if str(cm.get("kind", "")) == "final" else str(cm.get("tribe_id", t))
		var img: Image = root.get_texture().get_image()
		img.save_png("res://tests/out/arena_%s.png" % id)
		print("[ARENA] ", id)
	Campaign.in_match = false
	_backup(true)
	print("[ARENA] done")
	quit(0)
