extends SceneTree
## Hikâye sonu testi: hikâye ekranlarını gerçek tuş/tık olaylarıyla sonuna kadar geçer ve
## bitince doğru sahneye (seçim / harita / boy seçimi / maç) geçildiğini, oyunun kapanmadığını denetler.
## Çalıştırma:  godot --path . -s res://tests/auto/story_end_test.gd
## Çıktı: "[STORY] ..." satırları, sonda "[STORY] done errors=N".

const Campaign := preload("res://scripts/progression/campaign.gd")
const SAVES := ["user://progress.cfg", "user://settings.cfg", "user://achievements.cfg"]

var _errors: int = 0


func _initialize() -> void:
	_run.call_deferred()


func _log(t: String) -> void:
	print("[STORY] ", t)


func _wait(frames: int) -> void:
	for i in frames:
		await process_frame


func _backup(restore: bool) -> void:
	for p in SAVES:
		var a: String = ProjectSettings.globalize_path(p)
		var b: String = a + ".storybak"
		if restore:
			if FileAccess.file_exists(b):
				DirAccess.copy_absolute(b, a)
				DirAccess.remove_absolute(b)
			elif FileAccess.file_exists(a):
				DirAccess.remove_absolute(a)
		elif FileAccess.file_exists(a):
			DirAccess.copy_absolute(a, b)


func _key(code: Key) -> void:
	var ev := InputEventKey.new()
	ev.physical_keycode = code
	ev.keycode = code
	ev.pressed = true
	Input.parse_input_event(ev)
	var up := ev.duplicate() as InputEventKey
	up.pressed = false
	Input.parse_input_event(up)


func _click() -> void:
	var ev := InputEventMouseButton.new()
	ev.button_index = MOUSE_BUTTON_LEFT
	ev.position = Vector2(800, 600)
	ev.global_position = ev.position
	ev.pressed = true
	Input.parse_input_event(ev)
	var up := ev.duplicate() as InputEventMouseButton
	up.pressed = false
	Input.parse_input_event(up)


## Hikâyeyi aç, tuşlarla sonuna kadar geç; geçilen sahnenin yolunu döndür.
func _play(sid: String, next: String, mode: String) -> String:
	Campaign.story_id = sid
	Campaign.story_next = next
	change_scene_to_file(Campaign.STORY_SCENE)
	await _wait(30)
	var story: Node = current_scene
	if story == null or str(story.scene_file_path) != Campaign.STORY_SCENE:
		_log("OPEN FAIL " + sid)
		_errors += 1
		return ""
	# 2.0: bazı sahneler atlanabilir sinematikle açılır; önce onu geç.
	var tries := 0
	while is_instance_valid(story) and story.get("_cine") != null and tries < 40:
		await _wait(45)
		_key(KEY_ENTER)
		tries += 1
	await _wait(20)
	var steps: int = (story.get("_steps") as Array).size()
	_log("%s steps=%d mode=%s" % [sid, steps, mode])
	var presses := 0
	while is_instance_valid(story) and current_scene == story and presses < steps * 3 + 20:
		if bool(story.get("_choosing")):
			_log("%s -> choice screen" % sid)
			return "choice"
		match mode:
			"enter":
				_key(KEY_ENTER)
			"space":
				_key(KEY_SPACE)
			"click":
				_click()
			"mash":  # sonda hızlı art arda basış
				_key(KEY_ENTER)
				_click()
				_key(KEY_SPACE)
		presses += 1
		await _wait(2 if mode == "mash" else 4)
	await _wait(40)
	var now: String = str(current_scene.scene_file_path) if current_scene else "<none>"
	_log("%s ended after %d presses -> %s" % [sid, presses, now])
	if now != next:
		_log("WRONG NEXT for %s: expected %s" % [sid, next])
		_errors += 1
	return now


func _run() -> void:
	_backup(false)
	Campaign.start_new("gokturk")
	root.size = Vector2i(1600, 900)
	_log("start")
	var cases := [["intro", Campaign.TRIBE_SCENE], ["after_tribe", Campaign.MAP_SCENE]]
	for sid in _story_ids():
		cases.append([sid, Campaign.MAP_SCENE])
	cases.append(["before_final", Campaign.MATCH_SCENE])
	var modes := ["enter", "click", "mash", "space"]
	var i := 0
	for c in cases:
		await _play(str(c[0]), str(c[1]), modes[i % modes.size()])
		i += 1
		Campaign.in_match = false
	# Final sonrası: seçim ekranı, son seçilir, son okunur -> ana menü.
	var r: String = await _play("final_win", Campaign.MAP_SCENE, "enter")
	if r != "choice":
		_log("final_win did not reach the choice screen")
		_errors += 1
	else:
		current_scene.call("_choose", "ending_a")
		await _wait(20)
		var story: Node = current_scene
		var n := 0
		while is_instance_valid(story) and current_scene == story and n < 200:
			_key(KEY_ENTER)
			_click()
			n += 1
			await _wait(2)
		await _wait(40)
		var now: String = str(current_scene.scene_file_path) if current_scene else "<none>"
		_log("ending_a ended -> " + now)
		if now != Campaign.MENU_SCENE:
			_errors += 1
	_backup(true)
	_log("done errors=%d" % _errors)
	quit(0)


func _story_ids() -> Array:
	var out: Array = []
	var f := FileAccess.open("res://data/story/hikaye.txt", FileAccess.READ)
	if f == null:
		return out
	while not f.eof_reached():
		var line := f.get_line().strip_edges()
		if line.begins_with("=== ") and line.ends_with(" ==="):
			var id := line.trim_prefix("===").trim_suffix("===").strip_edges()
			if id.begins_with("ara_"):
				out.append(id)
	return out
