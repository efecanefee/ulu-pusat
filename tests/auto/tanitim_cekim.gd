extends "res://tests/auto/opening_test.gd"
## Tanıtım filmi çekimleri, 1080p, saniyede 60 kare, yazısız.
##   <godot> --path . --fixed-fps 60 -s res://tests/auto/tanitim_cekim.gd -- c06[,c07…] [büyütme 2.0] [kare aralığı 1] [genişlik 1920] [ilk kare 0]   (son üçü yalnızca hızlı deneme için)
## Çıktı: user://cekim/c06/0000.png …   Sonra: ffmpeg -framerate 60 -i %04d.png -c:v libx264 -crf 12 -preset slow -pix_fmt yuv420p c06.mp4

const Reel := preload("res://tests/auto/tanitim_sahne.gd")
var _busy: Array[int] = []


func _run() -> void:
	var a: PackedStringArray = OS.get_cmdline_user_args()
	var big: float = float(a[1]) if a.size() > 1 else 2.0
	var step: int = int(a[2]) if a.size() > 2 else 1
	var st: Node = root.get_node("Settings")
	st.set("fullscreen", false)
	st.graphics = 2
	root.mode = Window.MODE_WINDOWED
	root.min_size = Vector2i.ZERO
	var w: int = int(a[3]) if a.size() > 3 else 1920
	root.size = Vector2i(w, w * 9 / 16)
	var first: int = int(a[4]) if a.size() > 4 else 0
	for id: String in a[0].split(","):
		RenderingServer.render_loop_enabled = false
		var o: GDScript = load("res://scripts/world/opening/opening.gd")
		var c: Node = await _open(o.ORDER.find("baskin"))
		c.scene.queue_free()
		var s: Node3D = Reel.new()
		s.which = id
		s.d = c
		s.steps = []
		c.scene = s
		c.add_child(s)
		c.apply_quality(2)
		root.scaling_3d_mode = Viewport.SCALING_3D_MODE_BILINEAR
		root.scaling_3d_scale = big
		for g in s.find_children("*", "MultiMeshInstance3D", true, false):
			g.multimesh.visible_instance_count = -1
		s.start()
		var dir: String = "user://cekim/%s" % id
		DirAccess.make_dir_recursive_absolute(dir)
		var n: int = 0
		while not s.over:
			await process_frame
			if s.rolling:
				if n >= first and step > 1 and n % step == step - 1:                  # seyrek denemede hareket izi doğru çıksın
					RenderingServer.force_draw(false, (step - 1) / 60.0)
				if n >= first and n % step == 0:
					RenderingServer.force_draw(false, 1.0 / 60.0)
					var im: Image = root.get_texture().get_image()
					var to: String = "%s/%04d.png" % [dir, n]
					_busy.append(WorkerThreadPool.add_task(func() -> void: im.save_png(to)))
					while _busy.size() > 8:
						WorkerThreadPool.wait_for_task_completion(_busy.pop_front())
				n += 1
			elif s.warm:
				RenderingServer.force_draw(false, 1.0 / 60.0)
		print("[CEKIM] %s %d kare" % [id, n])
		while not _busy.is_empty():
			WorkerThreadPool.wait_for_task_completion(_busy.pop_front())
	print("[CEKIM] bitti -> ", ProjectSettings.globalize_path("user://cekim"))
	quit()
