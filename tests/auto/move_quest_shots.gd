extends SceneTree
## Hareket keşfi görüntüleri (tests/out/kesif_<ad>.png).
## Çalıştırma:  godot --path . -s res://tests/auto/move_quest_shots.gd -- <koy|defter|talim> [genişlik]

const MoveQuest := preload("res://scripts/progression/move_quest.gd")


func _initialize() -> void:
	_run.call_deferred()


func _save(n: String) -> void:
	RenderingServer.render_loop_enabled = true
	for i in 3:
		await process_frame
	root.get_texture().get_image().save_png("res://tests/out/kesif_%s.png" % n)
	print("[KESIF] ", n)


func _run() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://tests/out"))
	var args: PackedStringArray = OS.get_cmdline_user_args()
	var wide: int = int(args[1]) if args.size() > 1 else 1280
	root.get_node("Settings").set("fullscreen", false)
	await process_frame
	root.get_node("Sfx/UiFx").visible = false
	root.mode = Window.MODE_WINDOWED
	root.min_size = Vector2i.ZERO
	root.size = Vector2i(wide, wide * 9 / 16)
	RenderingServer.render_loop_enabled = false
	if args[0] != "talim":
		await _village(args[0] == "defter")
	else:
		await _trial()
	print("[KESIF] bitti")
	quit()


func _steps(n: int) -> void:
	RenderingServer.render_loop_enabled = false
	for i in n:
		await physics_frame


func _village(only_page: bool) -> void:
	change_scene_to_file("res://scenes/world/uygur_village.tscn")
	await process_frame
	await process_frame
	var v: Node = current_scene
	v.apply_quality(1)
	v.player.camera.current = true
	if only_page:
		v.errand.open_page()
		v.talk._toast.visible = false
		await _steps(10)
		await _save("defter")
		return
	v.errand.stage = 1
	v.errand.heard = {"fenerci": true}
	var child: Dictionary = v.errand._person("cocuk")
	v.player.position = child["root"].position + Vector3(1.3, 0.1, 0.3)
	v.player.yaw = PI * 0.5
	await _steps(4)
	v.use()
	await _steps(50)
	await _save("cocuk")
	for i in 20:
		if not v.talk.active:
			break
		v.use()
	v.talk._toast.modulate.a = 0.0
	await _steps(24)
	await _save("dolaniyor")
	await _steps(60)
	v.player.yaw = -PI * 0.5                 # dönüp arkasındaki çocuğa bakar
	v.player.face(Vector3(1, 0, 0))
	await _steps(30)
	await _save("arkanda")
	var k: Dictionary = v.errand._person("katip")
	v.player.position = k["root"].position + Vector3(-1.2, 0.1, 0.6)
	await _steps(4)
	v.use()
	for i in 30:
		if v.talk.asking():
			break
		v.use()
	await _steps(40)
	await _save("soru")
	v.talk.pick(1)
	v.errand.open_page()
	await _steps(10)
	await _save("defter")


func _trial() -> void:
	change_scene_to_file(MoveQuest.TRIAL_SCENE)
	await process_frame
	await process_frame
	var t: Node = current_scene
	var p: RigidBody2D = t.player
	p.get_node("CharacterController").process_mode = Node.PROCESS_MODE_DISABLED
	var hold: int = 0
	var taken: Dictionary = {}
	for i in 60 * 40:
		await _steps(1)
		hold = maxi(0, hold - 1)
		var active: bool = t.move.call("is_active")
		var dx: float = t.partner.global_position.x - p.global_position.x
		p.move_input = signf(dx) if absf(dx) > 130.0 else 0.0
		if not taken.has("isaret") and t.signs.sign_on > 0.9 and i > 60:
			taken["isaret"] = true
			await _save("talim_isaret")
		if not taken.has("kayis") and active and t.move._t > 0.12:
			taken["kayis"] = true
			await _save("talim_kayis")
		if not taken.has("acik") and t._open > 0.0 and t._open < t.OPEN[t.count] - 0.25:
			taken["acik"] = true
			await _save("talim_acik")
		if not taken.has("dogru") and t.count == 1:
			taken["dogru"] = true
			await _save("talim_dogru")
		if taken.size() == 4:
			return
		if hold == 0 and not active and absf(dx) < 210.0 and (t._open > 0.0 and taken.has("acik") or t._open <= 0.0 and t._rest <= 0.0 and taken.has("isaret")):
			p.swing_pressed = true
			hold = 24
