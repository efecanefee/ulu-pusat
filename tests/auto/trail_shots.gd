extends SceneTree
## İz sürme görüntüleri: tests/out/iz_<ad>.png
## Çalıştırma: godot --path . --fixed-fps 60 -s res://tests/auto/trail_shots.gd -- <basla,yol,kac,kac_cevap,taze,sol,sag,catal,ust,yan> [genişlik]

const Journey := preload("res://scripts/world/journey.gd")

var h: Node


func _initialize() -> void:
	_run.call_deferred()


func _steps(n: int) -> void:
	for i in n:
		await physics_frame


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
		RenderingServer.render_loop_enabled = true
		for i in 3:
			await process_frame
		RenderingServer.render_loop_enabled = false
		root.get_texture().get_image().save_png("res://tests/out/iz_%s.png" % n)
		print("[IZ] ", n)
	quit()


func _shot(n: String) -> void:
	change_scene_to_file(Journey.HIDEOUT if n.begins_with("yan") else Journey.TRAIL)
	if n.begins_with("yan"):
		Journey.raid_tracks = 3
	await process_frame
	await process_frame
	h = current_scene
	h.apply_quality(1)
	await _steps(110)
	h.talk._text.visible_ratio = 1.0
	if n in ["basla", "yan"]:
		await _steps(30)
		return
	while h.talk.active and not h.talk.asking():
		h.talk.advance()
	if n == "yan_giris":
		h.player.test_input = Vector2(0, 0.6)
		await _steps(80)
		return
	h.talk.pick(0)
	match n:
		"yol":
			h.player.test_input = Vector2(0, 1)
			await _steps(150)
		"indir":
			h.look(0)
			await _steps(75)
			h.talk.pick(3)
			await _steps(75)
		"kac", "kac_cevap", "taze":
			h.look(1 if n == "taze" else 0)
			await _steps(90)
			if n == "kac_cevap":
				h.talk.pick(2)
				h.talk._text.visible_ratio = 1.0
				await _steps(10)
		"sol", "sag":
			h.look(2 if n == "sol" else 3)
			await _steps(90)
		"catal":
			h.player.position = h._at(h.ground.middle(-1.0), -1.0) + Vector3.UP * 0.1
			await _steps(60)
		"ust":
			var c := Camera3D.new()
			h.add_child(c)
			c.look_at_from_position(Vector3(3, 42, 34), Vector3(0, 0, 8))
			c.current = true
			await _steps(10)
