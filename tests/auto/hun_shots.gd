extends SceneTree
## Hun ordugâhının kareleri. Sıra: <klasör> <genişlik> <kare,kare> [kalite]
const VIEWS := {
	"genel": [Vector3(-13, 9.5, 36), Vector3(13, 0.3, -15), 52.0],
	"kusbakisi": [Vector3(-6, 62, 66), Vector3(6, 0, -8), 50.0],
	"meydan": [Vector3(-3.6, 1.75, 9.5), Vector3(0.9, 2.5, -20), 46.0],
	"irmak": [Vector3(44.5, 1.9, 5.5), Vector3(56, -0.6, -19), 42.0],
	"agil": [Vector3(13.2, 2.1, 4.6), Vector3(32, 1.0, -12), 44.0],
	"konak": [Vector3(-7.5, 1.9, -12.0), Vector3(0.8, 4.6, -32), 50.0],
	"cadir": [Vector3(-7.0, 1.8, 17.5), Vector3(-22, 1.6, 4), 46.0],
}

func _initialize() -> void:
	_run()

func _run() -> void:
	var a: PackedStringArray = OS.get_cmdline_user_args()
	var w: int = int(a[1])
	root.mode = Window.MODE_WINDOWED
	root.min_size = Vector2i.ZERO
	root.size = Vector2i(w, w * 9 / 16)
	RenderingServer.render_loop_enabled = false
	var t0: int = Time.get_ticks_msec()
	var s: Node = (load("res://scenes/world/hun_camp.tscn") as PackedScene).instantiate()
	root.add_child(s)
	await process_frame
	if a.size() > 3:
		s.quality(int(a[3]))
	if s.Quality.advanced() and a.size() > 4:            # yazılımla çizerken: örnekleme yerine SMAA
		root.msaa_3d = Viewport.MSAA_DISABLED
		root.screen_space_aa = Viewport.SCREEN_SPACE_AA_SMAA
	print("[HUN] kuruldu ", Time.get_ticks_msec() - t0, " ms")
	for i in 150:
		await process_frame
	for name in a[2].split(","):
		var v: Array = VIEWS[name]
		s.shot(v[0] + Vector3.UP * (0.0 if name == "kusbakisi" else s._height(v[0].x, v[0].z)), v[1], v[2])
		for i in 3:
			await process_frame
		for i in 6:
			await process_frame
			var ms: int = Time.get_ticks_msec()
			RenderingServer.force_draw(false)
			print("[HUN] çizim ", Time.get_ticks_msec() - ms)
			if i < 3:
				OS.delay_msec(900)
		root.get_texture().get_image().save_png(a[0] + "/hun_%s.png" % name)
		print("[HUN] ", name, " ", Time.get_ticks_msec() - t0, " ms")
	quit()
