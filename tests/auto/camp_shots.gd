extends SceneTree
## Kamp ateşi sahnesinin görüntüleri: tests/out/kamp_<ad>.png
## Çalıştırma: godot --path . --fixed-fps 60 -s res://tests/auto/camp_shots.gd -- <kalite> <ad,ad> [genişlik]
## Adlar: genis, kutlug, kayra, serhan, soru, hatira, ani_genis, ani_umay, ani_kayra, ani_son, ani_gecis, ani_ates


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	var wide: int = int(args[2]) if args.size() > 2 else 1280
	root.get_node("Settings").set("fullscreen", false)
	await process_frame
	root.get_node("Sfx/UiFx").visible = false
	root.mode = Window.MODE_WINDOWED
	root.min_size = Vector2i.ZERO
	root.size = Vector2i(wide, wide * 9 / 16)
	RenderingServer.render_loop_enabled = false               # --fixed-fps ister
	change_scene_to_file("res://scenes/world/camp.tscn")
	await process_frame
	await process_frame
	var c: Node = current_scene
	c.apply_quality(int(args[0]) if args.size() > 0 else 1)
	c.env.volumetric_fog_temporal_reprojection_enabled = false
	c.hud.visible = false
	for i in 8:                                  # hatıraların ısınma kareleri bitsin
		await process_frame
	for i in (0 if args.size() > 1 and args[1].begins_with("genis") else 90):      # açılış konuşması sonraki çekimi ezmesin
		await process_frame
	for n in (args[1] if args.size() > 1 else "genis,kutlug,kayra,soru,hatira").split(","):
		c._ghost.visible = n == "hatira"
		if n == "kutlug":
			c.talk.start([c.GATE[1]])
		elif n == "kayra":
			c.talk.start([c.GATE[0]])
		elif n == "serhan":
			c.talk.start([c.Serhan.CAMP[2]])
		elif n == "soru":
			c._ask()
		elif n == "hatira":
			c._haunt(1.0)
			c.talk.start(c.VISION)
		elif n == "ani_ates":
			c.talk.active = false
			c.talk._panel.visible = false
			c._gazing = true
			c._who = "Ateş"
			c.kayra.look.target = c._center + Vector3(0, 0.35, 0)
		elif n.begins_with("ani_"):
			c.talk.active = false
			c.talk._panel.visible = false
			if not c.memory.on:
				c._swap(true)
			c.memory.veil(0.45 if n == "ani_gecis" else 0.0)
			var k: int = ["ani_umay", "ani_kayra", "ani_son"].find(n)
			if k >= 0:
				c.memory._line = k
				c.memory._who = ""
				c._then = Callable()
				c.talk.start([c.MemoryBow.LINES[k]])
		for i in 60:
			await process_frame
			if n == "genis" and c.talk.active:
				break
		RenderingServer.render_loop_enabled = true
		for i in 4:
			await process_frame
		RenderingServer.render_loop_enabled = false
		root.get_texture().get_image().save_png("res://tests/out/kamp_%s.png" % n)
		print("[KAMP] ", n)
	quit()
