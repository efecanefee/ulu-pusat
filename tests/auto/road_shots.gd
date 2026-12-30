extends SceneTree
## Kervan yolunun ekran görüntüleri (tests/out/yol_<kalite>_<ad>.png), oyun kamerasından.
## Çalıştırma:  godot --path . --fixed-fps 30 -s res://tests/auto/road_shots.gd -- <kalite 0..2> [ad,ad...] [genişlik]

## ad: [s, yan, kol, hız, fırtına]
const VIEWS := {
	"yol": [62.0, 0.4, 0, 6.0, 0.0], "kervan": [205.0, -0.6, 0, 0.0, 0.0], "ayrim": [398.0, -0.8, 0, 6.0, 0.0],
	"kanyon": [545.0, 0.3, -1, 10.6, 0.0], "kumul": [545.0, 0.0, 1, 10.6, 0.0], "firtina": [800.0, 0.6, 0, 10.6, 1.0], "kapi": [1238.0, 0.0, 0, 6.0, 0.25],
}


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	var q: int = int(args[0]) if args.size() > 0 else 2
	var want: PackedStringArray = args[1].split(",") if args.size() > 1 else PackedStringArray(VIEWS.keys())
	var wide: int = int(args[2]) if args.size() > 2 else 1280
	root.get_node("Settings").set("fullscreen", false)
	await process_frame
	root.mode = Window.MODE_WINDOWED
	root.min_size = Vector2i.ZERO
	root.size = Vector2i(wide, wide * 9 / 16)
	RenderingServer.render_loop_enabled = false                   # sahne kurulurken boşuna çizme (--fixed-fps ister)
	change_scene_to_file("res://scenes/world/caravan_road.tscn")
	await process_frame
	await process_frame
	var r: Node = current_scene
	r.apply_quality(q)
	r.env.volumetric_fog_temporal_reprojection_enabled = false
	r.set_physics_process(false)
	r.hud._black.color.a = 0.0
	r.talk._toast.visible = false
	for n in want:
		var d: Array = VIEWS[n]
		r.s = d[0]
		r.lat = d[1]
		r.branch = d[2]
		r.speed = d[3]
		r.storm = d[4]
		r._weather()
		r.place()
		if n == "firtina":
			r.chased = true
			r._start_chase()
			for i in 3:
				var a: Node3D = r.raiders[i]
				a.position = r.map.point(d[0] + [0.6, -1.4, 7.5][i], [3.0, -2.6, -2.2][i])
				a.rotation.y = PI - atan(r.map.slope_x(d[0]))
				a.body.speed = 9.0
			r.raiders[0]._mark.visible = true
			r.raiders[0].body.rider.lean = 0.3
		r.hud.show_state(0.7, false, 3, n == "firtina", r.GATE - d[0])
		for i in 34:
			r.place()
			await process_frame
		r._camera(1.0)
		r.set_process(false)
		RenderingServer.render_loop_enabled = true
		for i in 7 if d[3] > 7.0 else 3:
			await process_frame
		RenderingServer.render_loop_enabled = false
		r.set_process(true)
		root.get_texture().get_image().save_png("res://tests/out/yol_%d_%s.png" % [q, n])
		print("[YOL] ", n, " cizim=", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), " ucgen=", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME))
	quit()
