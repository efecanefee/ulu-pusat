extends SceneTree
## Hun ordugâhındaki görevden kareler: <klasör> <genişlik> <kare,kare>. Kareler: konus, aygir, vurus, sayfa, gezi
const W := "res://scenes/world/hun_visit.tscn"

var v: Node


func _initialize() -> void:
	_run.call_deferred()


func _wait(n: int) -> void:
	for i in n:
		await process_frame


func _shot(path: String) -> void:
	for i in 5:
		await process_frame
		RenderingServer.force_draw(false)
		OS.delay_msec(700 if i < 3 else 0)
	root.get_texture().get_image().save_png(path)
	print("[HUN] ", path, " ", Time.get_ticks_msec())


func _put(at: Vector3, to: Vector3) -> void:
	v.player.position = v._on(at.x, at.z, 0.1)
	v.player.velocity = Vector3.ZERO
	v.player.yaw = atan2(at.x - to.x, at.z - to.z)
	v.player.face(to - at)


func _run() -> void:
	var a: PackedStringArray = OS.get_cmdline_user_args()
	var w: int = int(a[1])
	root.mode = Window.MODE_WINDOWED
	root.size = Vector2i(w, w * 9 / 16)
	RenderingServer.render_loop_enabled = false        # --fixed-fps ile çalışır
	v = (load(W) as PackedScene).instantiate()
	root.add_child(v)
	current_scene = v
	root.msaa_3d = Viewport.MSAA_DISABLED
	root.screen_space_aa = Viewport.SCREEN_SPACE_AA_SMAA
	await _wait(90)
	v.talk._toast.modulate.a = 0.0
	var e: Node = v.errand
	for n in a[2].split(","):
		match n:
			"gezi":
				_put(Vector3(6.6, 0, 20.5), Vector3(1.0, 0, 0))
				v.player.test_input = Vector2(0, 1)
				await _wait(70)
			"konus":
				v.player.test_input = Vector2.ZERO
				var m: Node3D = v.npc("terbiyeci")["body"]
				_put(m.position + Vector3(-1.1, 0, 0.9), m.position)
				await _wait(40)
				v.use()
				v.use()
				v.use()
				await _wait(50)
				v.use()
				v.use()
				await _wait(50)
			"aygir":
				while v.talk.active:
					v.use()
				e.stage = 1
				var h: Vector3 = e.horse.position
				_put(h + Vector3(-4.6, 0, 2.4), h + Vector3(1.5, 0, -2.0))
				await _wait(30)
				e.alert = true
				e._t = 9.0
				await _wait(50)
				v.talk._toast.modulate.a = 0.0
			"vurus":
				e.stage = 2
				e.horse.position = e.gate()
				_put(e.gate() + Vector3(-3.6, 0, 3.0), e.gate())
				e.horse.rotation.y = 2.4
				e.mode = "vur"
				e._t = 3.4
				await _wait(84)
			"sayfa":
				e.stage = 4
				e.mode = "agil"
				v.talk.add_child(_page())
				await _wait(10)
		await _shot(a[0] + "/hun_%s.png" % n)
	quit()


func _page() -> Control:
	return v.errand.NotebookPage.make(v.MoveQuest.page("yer_sarsan"), true)
