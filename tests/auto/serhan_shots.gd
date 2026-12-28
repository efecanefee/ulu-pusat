extends SceneTree
## Serhan'ın yoldaki görüntüleri: yolu gerçekten sürer, sırası gelince çeker (tests/out/serhan_<ad>.png).
## Çalıştırma:  godot --path . --fixed-fps 30 -s res://tests/auto/serhan_shots.gd -- <kalite> <genişlik> [ad,ad...]

## ad: [başlangıç s, çekime kadar geçen süre, konuşmayı kaç kez ilerlet]
const VIEWS := {"tanis_uzak": [30.0, 0.9, 0], "tanis": [44.5, 3.2, 0], "tanis_kayra": [44.5, 3.2, 1], "yan": [80.0, 3.5, 0], "kervan": [204.0, 5.0, 0], "ayrim": [402.0, 5.0, 0],
	"pusu": [714.0, 2.0, 0], "duello": [716.0, 8.6, 0], "kapi": [916.0, 2.6, 0]}


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	var q: int = int(args[0])
	var wide: int = int(args[1])
	var want: PackedStringArray = args[2].split(",") if args.size() > 2 else PackedStringArray(VIEWS.keys())
	root.get_node("Settings").set("fullscreen", false)
	await process_frame
	root.mode = Window.MODE_WINDOWED
	root.min_size = Vector2i.ZERO
	root.size = Vector2i(wide, wide * 9 / 16)
	RenderingServer.render_loop_enabled = false
	for n in want:
		var d: Array = VIEWS[n]
		change_scene_to_file("res://scenes/world/caravan_road.tscn")
		for i in 12:
			await process_frame
		var r: Node = current_scene
		r.apply_quality(q)
		r.env.volumetric_fog_temporal_reprojection_enabled = false
		r.s = d[0]
		if d[0] > 60.0:
			r.mate.riding = true
			r._said["tanis"] = true
			r.mate.reset(r.s, r.lat)
			r.speed = 6.0
			r.mate.speed = 6.0
		if d[0] > 230.0:
			r.met = true
			r._said["karar"] = 1
		if d[0] > 650.0:
			r.storm = 0.9
		r.place()
		r.hud._black.color.a = 0.0
		r._camera(1.0)
		var steps: int = 0
		for i in int(d[1] * 30.0):
			r.breath = 1.0
			r.test_input = Vector2(0.01, 1.0 if d[0] > 700.0 else 0.01)
			await process_frame
		while steps < d[2]:
			r.talk._text.visible_ratio = 1.0
			r.talk.advance()
			steps += 1
			for i in 25:
				await process_frame
		r.talk._text.visible_ratio = 1.0
		RenderingServer.render_loop_enabled = true
		for i in 3:
			await process_frame
		RenderingServer.render_loop_enabled = false
		root.get_texture().get_image().save_png("res://tests/out/serhan_%s.png" % n)
		print("[SERHAN] ", n, " s=", r.s, " serhan=", r.mate.s, ",", r.mate.lat, " kayra=", r.lat)
	quit()
