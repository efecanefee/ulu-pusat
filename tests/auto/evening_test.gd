extends SceneTree
## Köydeki dost anları: baskından sonraki sofra ve Yağız'ın arena kapısına kadar eşliği.
## Çalıştırma: godot --headless --path . -s res://tests/auto/evening_test.gd    Son satır: [SOFRATEST] done errors=N
## Resim için (pencereli):  ... -- <klasör>

const VILLAGE := "res://scenes/world/uygur_village.tscn"
var errors: int = 0
var v: Node
var out: String = ""


func _initialize() -> void:
	_run.call_deferred()


func _check(ok: bool, what: String) -> void:
	print("[SOFRATEST] ", "tamam  " if ok else "HATA   ", what)
	if not ok:
		errors += 1


func _steps(n: int) -> void:
	for i in n * Engine.physics_ticks_per_second / 60:      # adım = 1/60 saniye
		await physics_frame


func _shot(name: String) -> void:
	if out == "":
		return
	RenderingServer.render_loop_enabled = true
	await process_frame
	await process_frame
	root.get_texture().get_image().save_jpg(out + "/" + name + ".jpg", 0.9)
	RenderingServer.render_loop_enabled = false             # arada boşuna çizme (--fixed-fps ister)
	printerr("[SOFRATEST] resim ", name)


func _run() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	out = args[0] if args.size() > 0 else ""
	if out != "":
		root.get_node("Settings").set("fullscreen", false)
		await process_frame
		root.mode = Window.MODE_WINDOWED
		root.min_size = Vector2i.ZERO
		root.size = Vector2i(960, 540)
		RenderingServer.render_loop_enabled = false
	var cfg := ConfigFile.new()
	cfg.load("user://progress.cfg")
	cfg.set_value("raids", "uygur", true)
	cfg.set_value("raids", "sofra", false)
	cfg.save("user://progress.cfg")
	var j: GDScript = load("res://scripts/world/journey.gd")
	j.by_road = true
	j.helped = false
	j.raid_back = false
	change_scene_to_file(VILLAGE)
	await process_frame
	await process_frame
	v = current_scene
	await _steps(30)
	if out != "":
		v.apply_quality(1)
	var e: Node = v.evening
	var p: Node3D = v.player
	p.position = Vector3(0.6, 0.1, -5.0)
	await _steps(3)
	_check(e.table != null and e.table.get_child_count() == 10, "sofra kurulu, yedi tas var")
	_check(not e.near_table(), "uzaktan sofraya oturulmuyor")
	p.position = Vector3(0.6, 0.1, -6.2)
	await _steps(4)
	var home: Vector3 = v.company.aziz["root"].position
	v.use()
	_check(e.busy() and p.locked, "sofraya oturuluyor")
	await _steps(120)
	_check(v.talk.active and e._who.size() == 7, "yedi kişi sofrada (%d)" % e._who.size())
	var seen: Dictionary = {}
	var clear: bool = true
	var n: int = 0
	while v.talk.active and n < 40:
		seen[v.talk.speaker()] = true
		await _steps(12)
		if out != "" and v.talk.index() in [2, 5, 8, 11]:
			await _shot("sofra_%02d" % v.talk.index())
		var ps: Array = e._who.values().map(func(w: Array) -> Vector3: return w[0].global_position)
		for a in ps.size():
			for b in a:
				clear = clear and ps[a].distance_to(ps[b]) > 0.6
		v.use()
		v.use()
		n += 1
	_check(n == 14 and seen.has("Emir") and seen.has("Aziz") and seen.has("Efehan"), "sofranın bütün sözleri geçti (%d)" % n)
	_check(clear, "kimse kimsenin içinde oturmuyor")
	await _steps(150)
	_check(not e.busy() and not p.locked and e.table == null and p.camera.current, "sofra bitti, yürüyüş geri geldi")
	_check(j.feast_done() and v.company.aziz["root"].position.distance_to(home) < 4.0, "sofra kaydedildi, herkes yerine döndü")
	# Yağız'ın eşliği
	var y: Dictionary = v.company.yagiz
	y["said"] = y["talks"].size()
	p.position = Vector3(0.4, 0.1, -0.6)
	await _steps(20)
	_check(e._walk == "yuruyor", "Yağız yanına takılıyor")
	p.yaw = 0.0
	for i in 900:
		p.position.z = maxf(p.position.z - 0.02, -9.4)
		await _steps(1)
		if i == 200:
			await _shot("yagiz_yol")
	await _steps(600)
	var ry: Vector3 = y["root"].position
	_check(e._step == 4 and ry.distance_to(p.position) < 2.2 and ry.distance_to(p.position) > 0.7, "kapıya kadar yanında yürüdü (%d söz, %.1f m)" % [e._step, ry.distance_to(p.position)])
	print("[SOFRATEST] done errors=", errors)
	quit(1 if errors > 0 else 0)
