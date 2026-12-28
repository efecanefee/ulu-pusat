extends SceneTree
## Uygur köyünün ekran görüntüleri (tests/out/koy_<kalite>_<ad>.png).
## Çalıştırma:  godot --path . -s res://tests/auto/village_shots.gd -- <kalite 0..2> [ad,ad...]

const VIEWS := {
	"kanal": [Vector3(1.0, 1.75, 10.5), Vector3(0.7, 3.2, -9.0), 62.0],
	"giris": [Vector3(-1.6, 1.9, 19.0), Vector3(0.4, 2.6, 0.0), 65.0],
	"pazar": [Vector3(-2.2, 1.7, -1.0), Vector3(-6.4, 1.5, -5.2), 58.0],
	"at": [Vector3(-2.0, 1.7, 16.6), Vector3(-5.4, 1.3, 17.7), 58.0],
	"fenerci": [Vector3(-1.5, 1.6, 4.9), Vector3(-3.3, 1.35, 5.2), 50.0],
	"katip": [Vector3(2.7, 1.65, -7.9), Vector3(3.6, 1.4, -9.4), 45.0],
	"demirci": [Vector3(4.4, 1.6, 9.3), Vector3(6.3, 1.25, 8.1), 50.0],
	"halk_1": [Vector3(-1.3, 1.75, 9.9), Vector3(-4.6, 1.0, 2.0), 62.0],
	"halk_2": [Vector3(3.6, 1.8, 9.0), Vector3(6.0, 1.0, 0.0), 62.0],
	"ates": [Vector3(4.2, 1.75, 13.6), Vector3(8.0, 0.8, 16.6), 55.0],
	"guvercin": [Vector3(0.0, 1.5, -4.6), Vector3(0.8, 0.5, -8.8), 50.0],
	"hayvan": [Vector3(-7.4, 1.4, -3.6), Vector3(-9.6, 0.3, -6.0), 52.0],
	"supurge": [Vector3(4.6, 1.65, -7.2), Vector3(6.6, 0.95, -9.0), 50.0],
	"koyun": [Vector3(8.8, 1.3, -4.6), Vector3(11.0, 0.4, -7.0), 52.0],
	"kapi": [Vector3(0.6, 1.65, -6.9), Vector3(0.75, 1.35, -11.0), 48.0],
	"kopru": [Vector3(-0.2, 1.6, 6.4), Vector3(-1.2, 1.3, 2.6), 46.0],
	"nobet_1": [Vector3(-0.9, 1.6, 15.9), Vector3(-2.3, 1.25, 18.4), 46.0],
	"nobet_2": [Vector3(-2.4, 1.6, 4.6), Vector3(-4.3, 1.2, 2.6), 46.0],
	"geri": [Vector3(3.4, 2.6, -9.5), Vector3(0.6, 2.0, 10.0), 65.0],
}

func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	var q: int = int(args[0]) if args.size() > 0 else 2
	var want: PackedStringArray = args[1].split(",") if args.size() > 1 else PackedStringArray(VIEWS.keys())
	root.get_node("Settings").set("fullscreen", false)
	var wide: int = int(args[2]) if args.size() > 2 else 1280      # küçük genişlik = hızlı deneme
	await process_frame
	root.get_node("Sfx/UiFx").visible = false
	root.mode = Window.MODE_WINDOWED
	root.min_size = Vector2i.ZERO
	root.size = Vector2i(wide, wide * 9 / 16)
	RenderingServer.render_loop_enabled = false                   # sahne kurulurken boşuna çizme
	change_scene_to_file("res://scenes/world/uygur_village.tscn")
	await process_frame
	await process_frame
	var v: Node = current_scene
	v.apply_quality(q)
	v.env.volumetric_fog_temporal_reprojection_enabled = false   # sis tek karede otursun
	RenderingServer.render_loop_enabled = true
	print("[KOY] pencere=", root.size, " mod=", RenderingServer.get_current_rendering_method(), " kalite=", q)
	var cam := Camera3D.new()
	cam.far = 400.0
	v.add_child(cam)
	for n in want:
		if n == "kopru" or n == "kapi":          # Serhan köprü başında ya da arena kapısında
			v.company._path = []
			v.company.serhan["root"].position = Vector3(-0.95, v.company.serhan["root"].position.y, 2.7)
			if n == "kapi":
				v.company.come_to_gate()
		if n == "oyun":                     # gerçek oyun kamerası ve arayüz
			v.player.camera.current = true
			v.player.position = Vector3(-2.0, 0.1, 6.6)
			v.player.yaw = 0.15
			v.player.test_input = Vector2(0, 0.6)
		elif n == "halk":                     # duvara sıkışan oyun kamerası
			v.player.camera.current = true
			v.player.position = Vector3(-1.3, 0.1, 9.9)
			v.player.yaw = 0.5
		elif VIEWS.has(n):
			v.talk.visible = false
			cam.current = true
			cam.fov = VIEWS[n][2]
			cam.look_at_from_position(VIEWS[n][0], VIEWS[n][1])
		if n.begins_with("konus_"):          # konuşma kamerası ve kutusu: konus_fenerci gibi
			for f: Dictionary in v.folk:
				if f["def"]["id"] == n.trim_prefix("konus_"):
					var to: Vector3 = f["root"].position
					v.player.camera.current = true
					v.player.position = to + Vector3(-to.x, 0, 0.6).normalized() * 1.5 + Vector3.UP * 0.1
			RenderingServer.render_loop_enabled = false
			for i in 20:
				await physics_frame
			v.use()
			for i in 50:
				await physics_frame
			RenderingServer.render_loop_enabled = true
		if n == "oyun":
			RenderingServer.render_loop_enabled = false
			for i in 40:
				await physics_frame
			RenderingServer.render_loop_enabled = true
		if n == "supurge" or n == "halk_1":     # söz balonu da görünsün
			v.life.people[7 if n == "supurge" else 8].say(v.life.people[7 if n == "supurge" else 8].def["lines"][0])
		var t0: int = Time.get_ticks_msec()
		for i in 3:                         # yansıma önceki kareyi kullanır: en az 2 kare gerekir
			await process_frame
			print("[KOY] kare ", i, " ", Time.get_ticks_msec() - t0, " ms")
		v.talk.visible = true
		root.get_texture().get_image().save_png("res://tests/out/koy_%d_%s.png" % [q, n])
		print("[KOY] ", n, " cizim=", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME),
			" ucgen=", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME),
			" bellek_MB=", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_VIDEO_MEM_USED) / 1048576)
	quit()
