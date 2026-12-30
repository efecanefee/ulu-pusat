extends SceneTree
## Hareketlerin önce/sonra filmi: solda yalnızca hazır hareket, sağda soft_motion.gd ile. Kareler <klasör>/k_0000.jpg
## Çalıştırma: xvfb-run ... godot --path . --fixed-fps 60 --rendering-method gl_compatibility -s res://tests/auto/motion_shots.gd -- <klasör> [ad]

const Folk := preload("res://scripts/world/folk_body.gd")


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	var who: String = args[1] if args.size() > 1 else "nobetci"
	seed(7)
	root.get_node("Settings").set("fullscreen", false)
	await process_frame
	root.mode = Window.MODE_WINDOWED
	root.min_size = Vector2i.ZERO
	root.size = Vector2i(960, 540)
	RenderingServer.render_loop_enabled = false            # --fixed-fps ister
	change_scene_to_node(Node3D.new())
	await process_frame
	await process_frame
	var w: Node3D = current_scene
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.20, 0.17, 0.15)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.8, 0.8, 0.85)
	env.ambient_light_energy = 0.6
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-38, 35, 0)
	sun.light_energy = 1.3
	sun.shadow_enabled = true
	w.add_child(sun)
	var floor := MeshInstance3D.new()
	floor.mesh = PlaneMesh.new()
	floor.mesh.size = Vector2(30, 30)
	var fm := StandardMaterial3D.new()
	fm.albedo_color = Color(0.42, 0.34, 0.26)
	floor.material_override = fm
	w.add_child(floor)
	for i in range(-12, 13):                               # ayak kayıyor mu görünsün
		var line := MeshInstance3D.new()
		line.mesh = BoxMesh.new()
		line.mesh.size = Vector3(20, 0.004, 0.02)
		line.position.z = i * 0.5
		var lm := StandardMaterial3D.new()
		lm.albedo_color = Color(0.3, 0.24, 0.18)
		line.material_override = lm
		w.add_child(line)
	var cam := Camera3D.new()
	cam.environment = env
	cam.fov = 30
	w.add_child(cam)
	cam.look_at_from_position(Vector3(0, 1.35, 5.6), Vector3(0, 0.92, 0))
	var two: Array = []
	for i in 2:
		var f := Folk.new()
		w.add_child(f)
		f.build(who, "dur")
		f.position = Vector3(-0.62 + 1.24 * i, 0, -2.6)
		two.append(f)
	two[0].skeleton().remove_child(two[0].soft)
	if two[0].face:
		for s: String in ["L", "R"]:
			two[0].face.grip(s, "tut")                       # eski hâli: parmaklar modelin duruşunda
	var n: int = 0
	for i in 60 * 17:
		var t: float = i / 60.0
		for f: Folk in two:
			f.speed = 1.3 if t > 0.6 and t < 2.7 else 0.0
			f.position.z += f.speed / 60.0
			f.talking = t > 3.6 and t < 11.5
			f.look.target = cam.position if t > 3.0 and t < 11.5 else Vector3.INF
			f.rotation.y = lerp_angle(f.rotation.y, 0.0 if t < 11.8 else (1.7 if t < 14.2 else -0.5), 1.0 - exp(-6.0 / 60.0))
		var near: float = smoothstep(2.6, 4.0, t) - smoothstep(11.3, 12.4, t)       # konuşurken yakından
		cam.look_at_from_position(Vector3(0, lerpf(1.35, 1.45, near), lerpf(4.9, 3.1, near)), Vector3(0, lerpf(0.92, 1.18, near), 0))
		await process_frame
		if i % 3 == 0:
			RenderingServer.force_draw(false)
			root.get_texture().get_image().save_jpg("%s/k_%04d.jpg" % [args[0], n], 0.88)
			n += 1
	print("[HAREKET] done ", n)
	quit()
