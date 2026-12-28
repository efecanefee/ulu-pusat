extends SceneTree
## Yakın yüz çekimleri: saç, sakal, kürk ve yüz kontrolü. tests/out/yuz_<ad>.png
## Çalıştırma: godot --path . --fixed-fps 24 -s res://tests/auto/face_shots.gd -- <kalite> <ad,ad> [genişlik]     ad: kayra, kayra:sag, kayra:arka, kayra:gece

const Folk := preload("res://scripts/world/folk_body.gd")
const Quality := preload("res://scripts/world/world_quality.gd")
const TalkLight := preload("res://scripts/world/talk_light.gd")
const SIDES := {"yuz": 0.0, "tam": 25.0, "tamarka": 200.0, "isik": 22.0, "on": 22.0, "sag": 80.0, "sol": -70.0, "arka": 160.0, "gece": 22.0}


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	var q: int = int(args[0]) if args.size() > 0 else 1
	var names: PackedStringArray = args[1].split(",") if args.size() > 1 else PackedStringArray(["kayra"])
	var wide: int = int(args[2]) if args.size() > 2 else 640
	root.get_node("Settings").set("fullscreen", false)
	await process_frame
	root.get_node("Sfx/UiFx").visible = false
	root.mode = Window.MODE_WINDOWED
	root.min_size = Vector2i.ZERO
	root.size = Vector2i(wide, wide)
	RenderingServer.render_loop_enabled = false               # --fixed-fps ister
	change_scene_to_node(Node3D.new())
	await process_frame
	await process_frame
	var w: Node3D = current_scene
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.20, 0.22, 0.27)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.62, 0.68, 0.85)
	env.tonemap_mode = Environment.TONE_MAPPER_AGX
	var we := WorldEnvironment.new()
	we.environment = env
	w.add_child(we)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-32, 38, 0)
	sun.shadow_enabled = true
	w.add_child(sun)
	var cam := Camera3D.new()
	cam.fov = float(args[3]) if args.size() > 3 else 26.0
	w.add_child(cam)
	Quality.apply(q, env, sun, [], root)
	env.volumetric_fog_enabled = false
	env.fog_enabled = false
	for n in names:
		var id: String = n.get_slice(":", 0)
		var side: String = n.get_slice(":", 1) if ":" in n else "on"
		var night: bool = side in ["gece", "isik"]
		sun.light_energy = (0.45 if side == "isik" else 1.1) if night else 2.2
		sun.light_color = Color(1.0, 0.55, 0.28) if night else Color(1.0, 0.93, 0.84)
		env.ambient_light_energy = 0.3 if night else 0.8
		var f := Folk.new()
		w.add_child(f)
		f.build(id, "dur")
		f.player.seek(0.4, true)
		for i in 20:
			await process_frame
		var skel: Skeleton3D = f.find_children("*", "Skeleton3D", true, false)[0]
		var head: Vector3 = skel.to_global(skel.get_bone_global_pose(skel.find_bone("head")).origin) + Vector3(0, 0.07, 0)
		var a: float = deg_to_rad(SIDES[side])
		cam.look_at_from_position(head + Vector3(sin(a), 0.06, cos(a)) * 1.15, head)
		if side.begins_with("tam"):                         # boydan çekim
			cam.look_at_from_position(head + Vector3(sin(a) * 5.4, -0.4, cos(a) * 5.4), head + Vector3(0, -0.72, 0))
		var tl := TalkLight.new()
		w.add_child(tl)
		if side == "isik":                         # oyundaki kamp konuşması gibi
			tl.look(Color(1.0, 0.62, 0.36), Color(0.62, 0.66, 0.95), Color(0.55, 0.70, 1.0), Vector3(0.55, 0.22, 1.5), q)
			tl.aim(head, cam.position)
			tl.snap()
		RenderingServer.render_loop_enabled = true
		for i in 4:
			await process_frame
		RenderingServer.render_loop_enabled = false
		root.get_texture().get_image().save_png("res://tests/out/yuz_%s.png" % n.replace(":", "_"))
		print("[YUZ] ", n)
		f.queue_free()
		tl.queue_free()
	quit()
