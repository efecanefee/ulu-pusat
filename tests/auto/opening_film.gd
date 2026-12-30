extends "res://tests/auto/opening_test.gd"
## Resmin 3D'ye canlanışını kare kare çeker. -- <tr|en> <sahne> [genişlik] [saniye]   Çıktı: user://film_NNN.jpg (12 kare/sn, --fixed-fps 60 ile)

var _f: int = -1
var _max: int = 84


func _run() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	var st: Node = root.get_node("Settings")
	st.set("fullscreen", false)
	st.graphics = 1
	st.language = args[0]
	st.apply_language()
	root.mode = Window.MODE_WINDOWED
	root.min_size = Vector2i.ZERO
	var w: int = int(args[2]) if args.size() > 2 else 960
	root.size = Vector2i(w, w * 9 / 16)
	_max = int(float(args[3]) * 12.0) if args.size() > 3 else 84
	RenderingServer.render_loop_enabled = false
	process_frame.connect(_film)
	await _play(load("res://scripts/world/opening/opening.gd").ORDER.find(args[1]))
	print("[ACILIS] done")
	quit()


func _film() -> void:
	if _f < 0:
		for n: Node in root.find_children("*", "TextureRect", true, false):
			if n.material is ShaderMaterial and n.is_visible_in_tree() and "resim_canlanir" in n.material.shader.resource_path:
				_f = 0
		if _f < 0:
			return
	if _f % 5 == 0:
		RenderingServer.force_draw(false)
		root.get_texture().get_image().save_jpg("user://film_%03d.jpg" % (_f / 5), 0.92)
	_f += 1
	if _f / 5 >= _max:
		print("[ACILIS] done")
		quit()
