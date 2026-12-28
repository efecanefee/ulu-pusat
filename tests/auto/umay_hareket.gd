extends SceneTree
## ok_gevset hareketinin kareleri
func _initialize() -> void:
	_run.call_deferred()
func _run() -> void:
	root.min_size = Vector2i.ZERO
	root.size = Vector2i(1280, 720)
	RenderingServer.render_loop_enabled = false
	change_scene_to_node(Node3D.new())
	await process_frame
	await process_frame
	var w: Node3D = current_scene
	root.get_node("Sfx/UiFx").visible = false
	var we := WorldEnvironment.new()
	we.environment = Environment.new()
	we.environment.background_mode = Environment.BG_COLOR
	we.environment.background_color = Color(0.3, 0.32, 0.37)
	we.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	we.environment.ambient_light_color = Color(0.7, 0.75, 0.85)
	w.add_child(we)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-32, 38, 0)
	w.add_child(sun)
	var cam := Camera3D.new()
	cam.fov = 26
	w.add_child(cam)
	cam.look_at_from_position(Vector3(1.3, 1.3, 4.6), Vector3(0, 0.95, 0))
	for i in 6:
		var f: Node3D = load("res://scripts/world/folk_body.gd").new()
		w.add_child(f)
		f.build("umay", "ok_gevset")
		f.position = Vector3(-1.75 + i * 0.7, 0, 0)
		f.set_process(false)
		f.player.play("ok_gevset")
		f.player.seek([0.0, 0.6, 1.2, 1.8, 2.4, 2.95][i], true)
		f.player.pause()
	for i in 10:
		await process_frame
	RenderingServer.render_loop_enabled = true
	for i in 4:
		await process_frame
	root.get_texture().get_image().save_png("res://tests/out/umay_hareket.png")
	quit()
