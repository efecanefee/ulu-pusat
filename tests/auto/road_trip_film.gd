extends SceneTree
## Boylar arası geçişin filmi ve hız ölçümü (ekranlı çalışır).
##   film: godot --path . --write-movie <dosya>.avi --fixed-fps 60 --resolution 1920x1080 -s res://tests/auto/road_trip_film.gd
##   hız:  godot --path . --resolution 1920x1080 --disable-vsync -s res://tests/auto/road_trip_film.gd -- --hiz
##   tur:  film satırının sonuna  -- --tur  (her boya varış ve Kut yolu) ; hız için  -- --hiz --tur
## Kayıt dosyaları geri konur. Çıktı: "[FILM] ..." satırları.

const Campaign := preload("res://scripts/progression/campaign.gd")
const RoadTrip := preload("res://scripts/progression/road_trip.gd")
const SAVES := ["user://progress.cfg", "user://settings.cfg", "user://achievements.cfg"]

var _clock: float = 0.0


func _initialize() -> void:
	_run.call_deferred()


func _process(delta: float) -> bool:
	_clock += delta
	return false


func _sec(s: float) -> void:
	var end: float = _clock + s
	while _clock < end:
		await process_frame


func _key(code: Key) -> void:
	for down in [true, false]:
		var ev := InputEventKey.new()
		ev.physical_keycode = code
		ev.keycode = code
		ev.pressed = down
		Input.parse_input_event(ev)


func _at(path: String) -> bool:
	return current_scene != null and str(current_scene.scene_file_path) == path


func _open(path: String) -> void:
	while not _at(path):
		await process_frame
	print("[FILM] %.1f sn: %s" % [_clock, path.get_file()])


## Hikâye: ilk sayfalar okunacak kadar durur, kalanlar atlanır (film uzamasın).
func _story(next: String, hold: float) -> void:
	await _open(Campaign.STORY_SCENE)
	await _sec(hold)
	change_scene_to_file(next)
	while _at(Campaign.STORY_SCENE):
		await process_frame


func _setup() -> void:
	var st: Node = root.get_node("Settings")
	st.set("graphics", 2)
	st.set("fullscreen", false)
	root.mode = Window.MODE_WINDOWED
	root.size = Vector2i(1920, 1080)
	Campaign.start_new("gokturk")
	for i in 40:
		var r: Dictionary = Campaign.record_win()
		if str(r.get("champion", "")) == "pecenek":
			load("res://scripts/progression/tribe_choices.gd").set_choice("pecenek", "a")
			RoadTrip.begin(self, r)
			return


func _film() -> void:
	await _open(RoadTrip.REWARD_SCENE)
	await _sec(8.0)
	_key(KEY_ENTER)
	if not RoadTrip.pages_of("gidis").is_empty():
		await _story(RoadTrip.STEPPE_SCENE, 2.5)
	await _open(RoadTrip.STEPPE_SCENE)
	await _story(RoadTrip.STEPPE_SCENE, 3.0)
	await _open(RoadTrip.STEPPE_SCENE)
	while str(current_scene.phase) != "varis":
		await process_frame
	await _sec(7.0)


## Her boya varışın son yarım dakikası, sonda Kut'tan önceki son gece ve Kut Arenası.
const TOUR := [["gokturk", "pecenek", 0], ["uygur", "kipcak", 2], ["kipcak", "hun", 3], ["hun", "karluk", 4], ["karluk", "gokturk", 4], ["gokturk", "selcuklu", 5], ["selcuklu", "kut", 6]]


func _leg(e: Array, h: int) -> Node:
	RoadTrip.from_id = e[0]
	RoadTrip.to_id = e[1]
	RoadTrip.t = e[2]
	RoadTrip.half = h
	RoadTrip.story = ""
	change_scene_to_file(RoadTrip.STEPPE_SCENE)
	await process_frame
	await process_frame
	print("[FILM] %.1f sn: %s>%s yarı %d" % [_clock, e[0], e[1], h])
	return current_scene


func _tour() -> void:
	for e: Array in TOUR:
		var map: Node
		if e[1] == "kut":
			map = await _leg(e, 0)
			map._enter("yol")
			map.along = map._half_s - 16.0
			map._cam_at = Vector3.ZERO
			while map.phase != "kamp":
				await process_frame
			await _sec(3.6)
		map = await _leg(e, 1)
		map._enter("yol")
		map.along = maxf(map.along, map._to_s - (40.0 if e[1] == "kut" else 15.0))
		map._cam_at = Vector3.ZERO
		while map.phase != "varis":
			await process_frame
		await _sec(5.0)


func _tour_speed() -> void:
	for q in [0, 1, 2]:
		root.get_node("Settings").set("graphics", q)
		for e: Array in TOUR:
			var map: Node = await _leg(e, 1)
			map._enter("yol")
			map.along = maxf(map.along, map._to_s - 12.0)
			map._cam_at = Vector3.ZERO
			await _sec(1.0)
			var t0: int = Time.get_ticks_usec()
			var n: int = 0
			while Time.get_ticks_usec() - t0 < 4000000:
				await process_frame
				n += 1
			print("[FILM] kalite %d %s: %.0f FPS, %d çizim" % [q, e[1], n * 1e6 / (Time.get_ticks_usec() - t0), RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)])


func _speed() -> void:
	for q in [0, 1, 2]:
		root.get_node("Settings").set("graphics", q)
		for h in [0, 1]:
			RoadTrip.half = h
			change_scene_to_file(RoadTrip.STEPPE_SCENE)
			await process_frame
			await process_frame
			var map: Node = current_scene
			await _sec(1.5)
			var t0: int = Time.get_ticks_usec()
			var n: int = 0
			var worst: int = 0
			var last: int = t0
			while Time.get_ticks_usec() - t0 < 9000000 and not str(map.phase) in ["bekle", "varis"]:
				await process_frame
				n += 1
				worst = maxi(worst, Time.get_ticks_usec() - last)
				last = Time.get_ticks_usec()
			print("[FILM] kalite %d yarı %d: %.0f FPS, en uzun kare %.1f ms, %d üçgen, %d çizim" % [q, h, n * 1e6 / (Time.get_ticks_usec() - t0), worst / 1000.0,
				RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME), RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)])


func _run() -> void:
	for p: String in SAVES:
		if FileAccess.file_exists(p):
			DirAccess.copy_absolute(ProjectSettings.globalize_path(p), ProjectSettings.globalize_path(p) + ".filmbak")
	_setup()
	var tour: bool = "--tur" in OS.get_cmdline_user_args()
	if "--hiz" in OS.get_cmdline_user_args():
		await _open(RoadTrip.REWARD_SCENE)
		if tour:
			await _tour_speed()
		else:
			await _speed()
	elif tour:
		await _tour()
	else:
		await _film()
	for p: String in SAVES:
		var a: String = ProjectSettings.globalize_path(p)
		if FileAccess.file_exists(a):
			DirAccess.remove_absolute(a)
		if FileAccess.file_exists(a + ".filmbak"):
			DirAccess.rename_absolute(a + ".filmbak", a)
	print("[FILM] done")
	quit()
