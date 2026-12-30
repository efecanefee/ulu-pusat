extends SceneTree
## Baskın hareketlerinin kare kare görüntüsü: tests/out/hareket_<ad>.png
## Çalıştırma: godot --path . --fixed-fps 24 -s res://tests/auto/sneak_pose_shots.gd -- <kişi:hareket,...> [genişlik]

const Folk := preload("res://scripts/world/folk_body.gd")
const Sneak := preload("res://scripts/world/sneak_moves.gd")
const COUNT := 6


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	var wide: int = int(args[1]) if args.size() > 1 else 1500
	root.get_node("Settings").set("fullscreen", false)
	await process_frame
	root.get_node("Sfx/UiFx").visible = false
	root.mode = Window.MODE_WINDOWED
	root.min_size = Vector2i.ZERO
	root.size = Vector2i(wide, wide * 3 / 10)
	RenderingServer.render_loop_enabled = false               # --fixed-fps ister
	change_scene_to_node(Node3D.new())
	await process_frame
	await process_frame
	var w: Node3D = current_scene
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.30, 0.33, 0.38)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.8, 0.85, 1.0)
	var we := WorldEnvironment.new()
	we.environment = env
	w.add_child(we)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-42, 60, 0)
	sun.shadow_enabled = true
	w.add_child(sun)
	var floor_mi := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(40, 40)
	floor_mi.mesh = pm
	w.add_child(floor_mi)
	var cam := Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.size = 4.7
	w.add_child(cam)
	cam.look_at_from_position(Vector3(8, 3.2, 0.9), Vector3(0, 0.95, 0))
	for n in args[0].split(","):
		var folk: Array = []
		for i in COUNT:
			var f := Folk.new()
			w.add_child(f)
			f.build(n.get_slice(":", 0), "dur")
			Sneak.teach(f.skeleton(), f.player)
			f.position.z = (COUNT * 0.5 - 0.5 - i) * 1.35
			f.set_process(false)
			var a: String = ("sn/" if n.get_slice(":", 1) in ["comel", "comel_yuru", "bayilt", "bayil", "goster"] else "") + n.get_slice(":", 1)
			f.player.play(a, 0.0)
			f.player.seek(f.player.get_animation(a).length * (float(i) / (COUNT if f.player.get_animation(a).loop_mode else COUNT - 1)), true)
			f.player.pause()
			folk.append(f)
		for i in 4:
			await process_frame
		RenderingServer.render_loop_enabled = true
		for i in 3:
			await process_frame
		RenderingServer.render_loop_enabled = false
		root.get_texture().get_image().save_png("res://tests/out/hareket_%s.png" % n.replace(":", "_"))
		print("[HAREKET] ", n)
		for f: Node in folk:
			f.queue_free()
	quit()
