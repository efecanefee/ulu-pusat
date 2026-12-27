extends SceneTree
## Maçta oyuncunun dururken / yürürken / vururken / savunurken yakın görüntüleri (tests/out/pose_<ad>.png).
## godot --path . -s res://tests/auto/pose_shots.gd -- <ad>   (boy ve teçhizat progress.cfg'den)

var _frames: Array[Image] = []
var _mm: Node


func _initialize() -> void:
	_run.call_deferred()


func _wait(n: int) -> void:
	for i in n:
		await process_frame


func _grab() -> void:
	await process_frame
	var p: Node2D = _mm.get("player")
	var img: Image = root.get_texture().get_image()
	var c: Vector2 = p.get_global_transform_with_canvas().origin
	var r := Rect2i(int(c.x) - 110, int(c.y) - 170, 220, 260)
	r = r.intersection(Rect2i(0, 0, img.get_width(), img.get_height()))
	var sub: Image = img.get_region(r)
	sub.resize(sub.get_width() * 2, sub.get_height() * 2, Image.INTERPOLATE_LANCZOS)
	_frames.append(sub)


func _run() -> void:
	var a: PackedStringArray = OS.get_cmdline_user_args()
	var name: String = a[0] if a.size() > 0 else "x"
	change_scene_to_file("res://scenes/main/match.tscn")
	await _wait(10)
	_mm = current_scene
	var enemy_ai: Node = current_scene.find_child("EnemyAI", true, false)
	if enemy_ai:
		enemy_ai.set("enabled", false)
		enemy_ai.process_mode = Node.PROCESS_MODE_DISABLED
	await _wait(230)
	await _grab()  # dururken
	Input.action_press("move_right")
	await _wait(14)
	await _grab()  # yürürken
	await _wait(8)
	await _grab()
	Input.action_release("move_right")
	await _wait(20)
	Input.action_press("swing")
	await _wait(2)
	Input.action_release("swing")
	await _wait(5)
	await _grab()  # kılıç kalkarken
	await _wait(8)
	await _grab()  # vuruş
	await _wait(30)
	Input.action_press("guard")
	await _wait(20)
	await _grab()  # savunma
	Input.action_release("guard")
	var w := 0
	var h := 0
	for f in _frames:
		w += f.get_width()
		h = maxi(h, f.get_height())
	var out := Image.create(w, h, false, Image.FORMAT_RGBA8)
	var x := 0
	for f in _frames:
		out.blit_rect(f, Rect2i(0, 0, f.get_width(), f.get_height()), Vector2i(x, 0))
		x += f.get_width()
	out.save_png(ProjectSettings.globalize_path("res://tests/out/pose_%s.png" % name))
	print("[POSE] shot ", name)
	quit()
