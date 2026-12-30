extends SceneTree
## Maçta kol-kılıç bağını kontrol için oyuncunun yakın kareleri: tests/out/arm_frames.png
var _frames: Array[Image] = []
func _initialize() -> void:
	_run.call_deferred()
func _grab(p: Node2D) -> void:
	var img: Image = root.get_texture().get_image()
	var c: Vector2 = p.get_global_transform_with_canvas().origin
	var r := Rect2i(int(c.x) - 80, int(c.y) - 120, 160, 180).intersection(Rect2i(0, 0, img.get_width(), img.get_height()))
	var sub := img.get_region(r)
	sub.resize(sub.get_width() * 3, sub.get_height() * 3, Image.INTERPOLATE_LANCZOS)
	_frames.append(sub)
func _run() -> void:
	change_scene_to_file("res://scenes/main/match.tscn")
	for i in 220: await process_frame
	var p: Node2D = current_scene.get("player")
	for k in 12:
		if k % 3 == 0:
			Input.action_press("swing")
		for i in 6: await process_frame
		Input.action_release("swing")
		if k % 4 == 1:
			Input.action_press("guard")
		if k % 4 == 3:
			Input.action_release("guard")
		for i in 9: await process_frame
		_grab(p)
	var w := 0
	for f in _frames: w += f.get_width()
	var out := Image.create(w / 2, _frames[0].get_height() * 2, false, Image.FORMAT_RGBA8)
	var x := 0
	var row := 0
	for f in _frames:
		if row == 0 and x + f.get_width() > w / 2:
			x = 0
			row = 1
		out.blit_rect(f, Rect2i(0, 0, f.get_width(), f.get_height()), Vector2i(x, row * _frames[0].get_height()))
		x += f.get_width()
	out.save_png(ProjectSettings.globalize_path("res://tests/out/arm_frames.png"))
	print("[ARM] done")
	quit()
