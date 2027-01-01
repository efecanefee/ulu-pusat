extends SceneTree
## Sığınak baskını görüntüleri: tests/out/baskin_<ad>.png
## Çalıştırma: godot --path . --fixed-fps 60 -s res://tests/auto/hideout_shots.gd -- <gelis,nobetci,bayilt,kafes,reis,ust,yakalan,duello,donus> [genişlik]

const Journey := preload("res://scripts/world/journey.gd")

var h: Node


func _initialize() -> void:
	_run.call_deferred()


func _save(n: String) -> void:
	RenderingServer.render_loop_enabled = true
	for i in 3:
		await process_frame
	RenderingServer.render_loop_enabled = false            # --fixed-fps ister
	root.get_texture().get_image().save_png("res://tests/out/baskin_%s.png" % n)
	print("[BASKIN] ", n)


func _steps(n: int) -> void:
	for i in n * Engine.physics_ticks_per_second / 60:      # adım = 1/60 saniye
		await physics_frame


func _skip() -> void:
	while h.talk.active:
		h.talk.advance()


func _run() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	var wide: int = int(args[1]) if args.size() > 1 else 1280
	root.get_node("Settings").set("fullscreen", false)
	await process_frame
	root.get_node("Sfx/UiFx").visible = false
	root.mode = Window.MODE_WINDOWED
	root.min_size = Vector2i.ZERO
	root.size = Vector2i(wide, wide * 9 / 16)
	RenderingServer.render_loop_enabled = false
	for n in args[0].split(","):
		await _shot(n)
	quit()


func _shot(n: String) -> void:
	if n.begins_with("duello"):
		Journey.raid_caught = n == "duello_yakalandi"
		change_scene_to_file(Journey.DUEL)
		await _steps(60 * 5)
		await _save(n)
		return
	if n == "donus":                                      # köyde Emir, elinde çıplak tuğ
		Journey.raid_back = true
		change_scene_to_file(Journey.VILLAGE)
		await process_frame
		await process_frame
		h = current_scene
		await _steps(60)
		await _save(n + "_giris")
		h.raid.pick_lines(h.company.serhan)
		h._begin(h.company.serhan)
		await _steps(60)
		h.talk._text.visible_ratio = 1.0
		await _save(n)
		h.talk.advance()
		await _steps(70)
		h.talk._text.visible_ratio = 1.0
		await _save(n + "_emir")
		return
	change_scene_to_file(Journey.HIDEOUT)
	await process_frame
	await process_frame
	h = current_scene
	h.apply_quality(1)
	await _steps(110)
	if n == "gelis":
		h.talk._text.visible_ratio = 1.0
		await _steps(30)
		await _save(n)
		return
	_skip()
	await _steps(3)
	var g: Node3D = h.guards[0]
	match n:
		"nobetci":
			h.player.position = h._at(-0.8, -28.2) + Vector3.UP * 0.05
			h.player.yaw = -0.15
			h.player.test_input = Vector2(0, 0.6)
			await _steps(75)
		"bayilt", "yerde":
			h.player.position = g.position - g.global_basis.z * 0.9 + Vector3.UP * 0.05
			await process_frame
			await process_frame
			h.player.yaw = g.rotation.y + 1.9
			h.use()
			await _steps(40 if n == "bayilt" else 125)
		"aziz", "aziz_kum", "aziz_devriye", "aziz_yerde":
			h.player.position = h._at(-3.4, -6.4) + Vector3.UP * 0.05
			h.player.yaw = -0.75
			h.give_signal()
			var f: Node3D = h.fires[0]
			for i in 2400:
				await physics_frame
				if (n == "aziz" and h.guards[1].held) or (n == "aziz_kum" and h.aziz._gesture > 0.0) or h.guards[3].distracted():
					break
			await _steps(45 if not n in ["aziz_devriye", "aziz_yerde"] else 60)
			var c := Camera3D.new()
			h.add_child(c)
			c.look_at_from_position(f.position + Vector3(-2.6, 1.7, 4.6), f.position + Vector3(0.9, 0.6, 0.2))
			c.fov = 50
			if n == "aziz_yerde":
				var p: Vector3 = h.guards[1].position
				c.look_at_from_position(p + Vector3(1.2, 1.6, 2.2), p + Vector3(0, 0.2, -0.4))
			c.current = true
		"kafes":
			for k: Node3D in h.guards:
				k.out = true
			h.player.position = h.captive.position + Vector3(1.9, 0.05, 0.2)
			await process_frame
			await process_frame
			h.use()
			await _steps(110)
			h.talk._text.visible_ratio = 1.0
		"reis":
			h.stage = 2
			h._meet_chief()
			await _steps(100)
			h.talk._text.visible_ratio = 1.0
		"yakalan":
			h.player.low = false
			h.player.position = g.position + g.global_basis.z * 3.0 + Vector3.UP * 0.05
			h.player.yaw = g.rotation.y
			await _steps(75)
		"ust":
			var c := Camera3D.new()
			h.add_child(c)
			c.look_at_from_position(Vector3(13, 15, 26), Vector3(-1, 0, -5))
			c.fov = 60
			c.current = true
			h._aim.visible = false
			await _steps(20)
	await _save(n)
