extends SceneTree
## Kovalamacayı gerçekten oynatıp anlık görüntü alır: tests/out/kovala_<ad>.png
## Önce ekransız oynatılır ve anlar user://kovala.dat dosyasına yazılır, sonra çizilir:
##   godot --headless --path . --fixed-fps 60 -s res://tests/auto/chase_shots.gd -- kaydet
##   godot --path . --fixed-fps 60 -s res://tests/auto/chase_shots.gd -- <kalite> <ad,ad> <genişlik>
## Adlar: donus (kamera atlılarda), yan (saldırı arası), saldiri (ünlem)

const FILE := "user://kovala.dat"

var r: Node
var moments: Dictionary = {}


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	var record: bool = args.size() == 0 or args[0] == "kaydet"
	if not record:
		root.get_node("Settings").set("fullscreen", false)
		await process_frame
		var wide: int = int(args[2]) if args.size() > 2 else 1280
		root.mode = Window.MODE_WINDOWED
		root.min_size = Vector2i.ZERO
		root.size = Vector2i(wide, wide * 9 / 16)
		RenderingServer.render_loop_enabled = false          # sahne kurulurken boşuna çizme (--fixed-fps ister)
	change_scene_to_file("res://scenes/world/caravan_road.tscn")
	await process_frame
	await process_frame
	r = current_scene
	if record:
		await _play()
		FileAccess.open(FILE, FileAccess.WRITE).store_var(moments)
	else:
		moments = FileAccess.open(FILE, FileAccess.READ).get_var()
		await _draw(int(args[0]), args[1].split(",") if args.size() > 1 else PackedStringArray(moments.keys()))
	quit()


func _keep(n: String) -> void:
	var all: Array = []
	for a in r.raiders:
		all.append([a.position, a.rotation, a.speed, a.body.rider.lean if a.body.rider else 0.0, a.warn >= 0.0])
	moments[n] = {"s": r.s, "lat": r.lat, "speed": r.speed, "storm": r.storm, "cam": r.camera.global_transform, "fov": r.camera.fov, "raiders": all}
	print("[KOVALA] kaydedildi: ", n, " s=", roundf(r.s))


func _draw(q: int, want: PackedStringArray) -> void:
	r.apply_quality(q)
	r.env.volumetric_fog_temporal_reprojection_enabled = false
	r.set_physics_process(false)
	r.hud._black.color.a = 0.0
	r.talk._toast.visible = false
	r._start_chase()
	for n in want:
		var m: Dictionary = moments[n]
		r.s = m.s
		r.lat = m.lat
		r.speed = m.speed
		r.storm = m.storm
		r._weather()
		for i in r.raiders.size():
			var a: Node3D = r.raiders[i]
			var d: Array = m.raiders[i]
			a.position = d[0]
			a.rotation = d[1]
			a.body.speed = d[2]
			if a.body.rider:
				a.body.rider.lean = d[3]
			a._mark.visible = d[4]
		r.hud.show_state(0.6, false, 3, true, 962.0 - r.s)
		for i in 34:
			r.place()
			await process_frame
		r.set_process(false)
		r.hud._black.visible = false          # açılış karartması karışmasın
		r.camera.global_transform = m.cam
		r.camera.fov = m.fov
		RenderingServer.render_loop_enabled = true
		for i in 4:
			await process_frame
		RenderingServer.render_loop_enabled = false
		r.set_process(true)
		root.get_texture().get_image().save_png("res://tests/out/kovala_%s.png" % n)
		print("[KOVALA] ", n)


func _play() -> void:
	var want: Array = ["donus", "yan", "saldiri"]
	r.met = true
	r._said["karar"] = 1
	r.branch = 0
	r.s = 690.0
	r.storm = 0.4
	r.breath = 0.6
	var since: float = 0.0
	while r.s < 905.0 and not want.is_empty():
		await physics_frame
		r.lives = 3
		var goal: float = 0.0
		for k in r.rocks:
			if k[0] > r.s and k[0] < r.s + 13.0 and absf(k[1] - goal) < k[2] + 1.0:
				goal = k[1] + (k[2] + 1.15) * (-1.0 if k[1] > 0.0 else 1.0)
				break
		r.test_input = Vector2(clampf((goal - r.lat) * 2.0, -1.0, 1.0), 1.0 if not r.tired else 0.01)
		if not r.chased:
			continue
		since += 1.0 / 60.0
		if "donus" in want and since > 1.4:
			want.erase("donus")
			_keep("donus")
		elif "yan" in want and since > 6.0 and r.raiders.filter(func(a: Node3D) -> bool: return r.camera.is_position_in_frustum(a.position + Vector3.UP)).size() >= 2:
			want.erase("yan")
			_keep("yan")
		elif "saldiri" in want and since > 7.0 and r.raiders.any(func(a: Node3D) -> bool: return a.warn > 0.0 and a.warn < 0.4):
			want.erase("saldiri")
			_keep("saldiri")
