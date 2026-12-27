extends SceneTree
## Tek ekranın görüntüsü: godot --path . -s res://tests/auto/screen_shot.gd -- <sahne.tscn> <ad> [kare] [sağ ok sayısı]
## Çıktı: tests/out/screen_<ad>.png (pencere gerekir).

func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var a := OS.get_cmdline_user_args()
	var scene: String = a[0] if a.size() > 0 else "res://scenes/main/tribe_select.tscn"
	var name: String = a[1] if a.size() > 1 else "shot"
	var frames: int = int(a[2]) if a.size() > 2 else 90
	var rights: int = int(a[3]) if a.size() > 3 else 0
	root.warp_mouse(Vector2(960, 540))
	change_scene_to_file(scene)
	for i in 20:
		await process_frame
	for k in rights:
		var e := InputEventKey.new()
		e.physical_keycode = KEY_RIGHT
		e.pressed = true
		root.push_input(e)
		await process_frame
		var u := InputEventKey.new()
		u.physical_keycode = KEY_RIGHT
		root.push_input(u)
		for i in 3:
			await process_frame
	for i in frames:
		await process_frame
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://tests/out"))
	root.get_texture().get_image().save_png("res://tests/out/screen_%s.png" % name)
	print("[SHOT] ", name)
	quit(0)
