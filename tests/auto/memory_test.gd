extends SceneTree
## Kamp ateşindeki hatıranın testi: ateş başı baştan sona oynanır; sabırlı, aceleci ve soruyu atlayan oyuncu.
## Çalıştırma:  godot --headless --path . --fixed-fps 60 -s res://tests/auto/memory_test.gd     Son satır: [ANITEST] done errors=N

const Journey := preload("res://scripts/world/journey.gd")
const CAMP := "res://scenes/world/camp.tscn"

var errors: int = 0


func _initialize() -> void:
	_run.call_deferred()


func _check(ok: bool, what: String) -> void:
	print("[ANITEST] ", "tamam  " if ok else "HATA   ", what)
	if not ok:
		errors += 1


## gap: basışlar arası kare; leave: soru sormadan kalkar. Görülenleri döndürür.
func _play(gap: int, leave: bool) -> Dictionary:
	change_scene_to_file(CAMP)
	await process_frame
	await process_frame
	var c: Node = current_scene
	var out := {"said": [], "secs": 0.0, "shown": false, "wide": 0.0, "back": true, "freed": false}
	var last: String = ""
	var t: int = 0
	while current_scene == c and t < 60 * 200:
		await physics_frame
		if current_scene != c:
			break
		t += 1
		if t > 60 and c.memory and c.memory.on:
			out["shown"] = true
			out["secs"] += 1.0 / 60.0
			out["wide"] += 1.0 / 60.0 if not c.talk.active and c.memory._line == 0 else 0.0
			out["back"] = out["back"] and c.memory.camera.current and not c.moon.visible and c.memory.sun.is_visible_in_tree()
		elif t > 60:
			out["back"] = out["back"] and c.camera.current and c.moon.visible
		out["freed"] = c.memory == null
		var who: String = c.talk.speaker()
		if who != "" and not c.talk.asking():
			var line: String = c.talk._lines[c.talk._i][1]
			if line != last:
				out["said"].append([who, line])
				last = line
		if t % gap == 0:
			if c.talk.asking():
				c.talk.pick(c.talk._options.size() - 1 if leave else 0)
			else:
				c.use()                          # hatıranın geniş çekiminde de basar
	out["village"] = current_scene != null and current_scene.scene_file_path == Journey.VILLAGE
	await process_frame
	return out


func _has(said: Array, lines: Array) -> int:
	for i in said.size() - lines.size() + 1:
		if said.slice(i, i + lines.size()) == lines:
			return i
	return -1


func _run() -> void:
	root.get_node("Settings").set("fullscreen", false)
	change_scene_to_file(CAMP)
	await process_frame
	await process_frame
	var c: Node = current_scene
	var m: Node = c.memory
	var lines: Array = m.LINES + c.VISION + c.AFTER
	_check(m.umay.player.has_animation(m.umay.idle), "Umay hazır (%s)" % m.umay.idle)
	for i in 8:
		await process_frame
	_check(not m.on and not m.visible and c.camera.current and c.moon.visible, "hatıra kapalı başlıyor")
	for q in 3:
		c.apply_quality(q)
	_check(not m.env.volumetric_fog_enabled and m.sun.directional_shadow_max_distance <= 70.0, "kalite düzeyleri uygulanıyor")
	for d in [[90, "sabırlı"], [7, "aceleci"], [1, "her karede basan"]]:
		var r: Dictionary = await _play(d[0], false)
		var at: int = _has(r["said"], lines)
		_check(r["shown"] and at >= 0, "%s: hatıra, ardından ses ve Kutluğ (%.1f sn, geniş %.1f sn)" % [d[1], r["secs"], r["wide"]])
		_check(r["back"] and r["freed"], "%s: kamera ve ışık yerinde, hatıra silindi" % d[1])
		_check(r["village"], "%s: köye geçiliyor" % d[1])
	var s: Dictionary = await _play(10, true)
	_check(not s["shown"] and s["village"], "sormadan kalkınca hatıra açılmıyor, köye geçiliyor")
	# hatıranın ortasında menüye dönüş
	change_scene_to_file(CAMP)
	await process_frame
	await process_frame
	c = current_scene
	for i in 20:
		await process_frame
	c._memory()
	for i in 120:
		await process_frame
	_check(c.memory.on, "hatıra açık")
	var e := InputEventKey.new()
	e.physical_keycode = KEY_ESCAPE
	e.pressed = true
	c._unhandled_input(e)
	for i in 200:
		await process_frame
	_check(current_scene != null and current_scene.scene_file_path.ends_with("main_menu.tscn"), "hatıranın ortasında menüye dönülüyor")
	print("[ANITEST] done errors=", errors)
	quit(1 if errors > 0 else 0)
