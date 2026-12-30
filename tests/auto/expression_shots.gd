extends SceneTree
## Yüz ifadeleri ve el tutuşları: user://ifade_<ad>_<ne>.png
## Çalıştırma: xvfb-run ... godot --path . --fixed-fps 24 -s res://tests/auto/expression_shots.gd -- <ad> [genişlik]     Son satır: [IFADE] done

const Folk := preload("res://scripts/world/folk_body.gd")
const Quality := preload("res://scripts/world/world_quality.gd")


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	var who: String = args[0]
	var wide: int = int(args[1]) if args.size() > 1 else 480
	root.get_node("Settings").set("fullscreen", false)
	await process_frame
	root.get_node("Sfx/UiFx").visible = false
	root.mode = Window.MODE_WINDOWED
	root.min_size = Vector2i.ZERO
	root.size = Vector2i(wide, wide)
	RenderingServer.render_loop_enabled = false
	change_scene_to_node(Node3D.new())
	await process_frame
	await process_frame
	var w: Node3D = current_scene
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.17, 0.16, 0.15)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.75, 0.75, 0.8)
	env.ambient_light_energy = 0.55
	env.tonemap_mode = Environment.TONE_MAPPER_AGX
	env.tonemap_exposure = 1.4
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-32, 35, 0)
	sun.light_energy = 1.6
	sun.shadow_enabled = true
	w.add_child(sun)
	var cam := Camera3D.new()
	cam.environment = env
	cam.near = 0.02
	w.add_child(cam)
	Quality.apply(1, env, sun, [], root)
	env.volumetric_fog_enabled = false
	var f := Folk.new()
	w.add_child(f)
	f.build(who, "dur")
	f.player.seek(0.4, true)
	f.player.pause()
	f.face._next = 1e6
	var head: Vector3 = f.head_point()
	for k: Array in [["sakin", "", 0.0, 0.2], ["yan", "", 0.0, 1.35], ["kapali", "", 1.0, 0.2], ["gulus", "gulus", 0.0, 0.2], ["cat", "cat", 0.0, 0.2], ["uzul", "uzul", 0.0, 0.2]]:
		f.face.mood(k[1])
		f.face.shut(k[2])
		f.face.snap()
		cam.fov = 26
		cam.look_at_from_position(head + Vector3(sin(k[3]), 0.02, cos(k[3])) * 0.95, head + Vector3(0, 0.02, 0))
		await _snap(who, k[0])
	f.face.mood()
	f.face.shut(0.0)
	var sk: Skeleton3D = f.skeleton()
	for g: String in f.face.GRIPS:
		f.face.grip("L", g)
		f.face.snap()
		await process_frame
		var h: Vector3 = sk.to_global(sk.get_bone_global_pose(sk.find_bone("finger3-1_L")).origin)
		cam.fov = 24
		cam.look_at_from_position(h + Vector3(0.28, 0.05, 0.5), h - Vector3(0, 0.03, 0))
		await _snap(who, "el_" + g)
	print("[IFADE] done")
	quit()


func _snap(who: String, what: String) -> void:
	for i in 10:
		await process_frame
		RenderingServer.force_draw(false)
	root.get_texture().get_image().save_png("user://ifade_%s_%s.png" % [who, what])
	print("[IFADE] ", what)
