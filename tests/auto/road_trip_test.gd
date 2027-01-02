extends SceneTree
## Boylar arası geçiş testi: şampiyon yenilir → ödül → harita → hikâye → harita → varış → turnuva haritası / 3D yol.
## Çalıştırma:  godot --headless --path . -s res://tests/auto/road_trip_test.gd
## Çıktı: "[GECIS] ..." satırları, sonda "[GECIS] done errors=N".

const Campaign := preload("res://scripts/progression/campaign.gd")
const RoadTrip := preload("res://scripts/progression/road_trip.gd")
const StoryData := preload("res://scripts/progression/story_data.gd")
const FriendStory := preload("res://scripts/progression/friend_story.gd")
const SAVES := ["user://progress.cfg", "user://settings.cfg", "user://achievements.cfg"]

var _errors: int = 0


func _initialize() -> void:
	_run.call_deferred()


func _bad(ok: bool, what: String) -> void:
	if not ok:
		_errors += 1
	print("[GECIS] ", "ok   " if ok else "HATA ", what)


func _key(code: Key) -> void:
	for down in [true, false]:
		var ev := InputEventKey.new()
		ev.physical_keycode = code
		ev.keycode = code
		ev.pressed = down
		Input.parse_input_event(ev)


func _wait(frames: int) -> void:
	for i in frames:
		await process_frame


func _scene() -> String:
	return str(current_scene.scene_file_path) if current_scene else ""


## path sahnesi açılana kadar bekle; bu arada key verilirse ona basılır.
func _until(path: String, key: Key = KEY_NONE, limit: int = 40) -> bool:
	var i: int = 0
	var end: int = Time.get_ticks_msec() + limit * 1000
	while Time.get_ticks_msec() < end:
		if _scene() == path:
			return true
		i += 1
		if key != KEY_NONE and i % 6 == 0:
			_key(key)
		await process_frame
	return false


func _pages() -> void:
	# Bölünen sayfalar eksiksiz ve aynı sırada olmalı.
	for own: String in Campaign.ORDER:
		Campaign.start_new(own)
		var order: Array = Campaign.tournament_order()
		for i in range(1, 7):
			RoadTrip.story = "ara_%d" % i
			var all: Array = FriendStory.merge(RoadTrip.story, StoryData.get_scene(RoadTrip.story), order)
			var parts: Array = RoadTrip.pages_of("gidis") + RoadTrip.pages_of("yol") + RoadTrip.pages_of("varis")
			if parts != all:
				_bad(false, "sayfalar bozuk: %s ara_%d" % [own, i])
		for i in order.size() - 1:
			if RoadTrip.days(order[i], order[i + 1]) < 4 or RoadTrip.road(order[i], order[i + 1]).size() < 2:
				_bad(false, "yol yok %s>%s" % [order[i], order[i + 1]])
		RoadTrip.t = order.size() - 1
		var whole: int = RoadTrip.first_day()
		if whole < 120 or whole > 215:
			_bad(false, "yolculuk birkaç ay değil: %s, %d gün" % [own, whole])
		print("[GECIS] ", own, " son toydan çıkış günü ", whole)
	_bad(true, "hikâye sayfaları ve yollar tarandı")


## Bütün boyların bütün yolları: harita iki yarısıyla baştan sona yürür, saat geri gitmez, yer ve hava tanımlıdır.
func _all_legs() -> void:
	var done: Dictionary = {}
	for own: String in Campaign.ORDER:
		Campaign.start_new(own)
		var order: Array = Campaign.tournament_order() + ["kut"]
		for i in order.size() - 1:
			var key: String = "%s>%s %d" % [order[i], order[i + 1], i]
			if done.has(key):
				continue
			done[key] = true
			RoadTrip.from_id = order[i]
			RoadTrip.to_id = order[i + 1]
			RoadTrip.t = i
			RoadTrip.story = str(Campaign.AFTER_TOURNAMENT_STORY[i])
			if RoadTrip.leg()["yer"].is_empty():
				_bad(false, "yer adı yok " + key)
			for h in 2:
				RoadTrip.half = h
				change_scene_to_file(RoadTrip.STEPPE_SCENE)
				await process_frame
				await process_frame
				var map: Node = current_scene
				map.set_process(false)
				var last: float = map.clock
				var n: int = 0
				var fine: bool = true
				while n < 3000 and not map.phase in ["bekle", "varis"]:
					map._step(0.05)
					n += 1
					if map.clock < last - 0.0001 or map.clock - last > 0.12:
						fine = false
					last = map.clock
				_bad(fine and map.phase == ("bekle" if h == 0 else "varis") and map.horses.size() == (2 if RoadTrip.friend_rides() else 1),
						"%s yarı %d: %.0f sn, %d gün, %d atlı" % [key, h, n * 0.05, map.total_days, map.horses.size()])
	RoadTrip.story = ""


## Peçenek şampiyonunu yendir, sonucu döndür.
func _win() -> Dictionary:
	Campaign.start_new("gokturk")
	var r: Dictionary = {}
	for i in 40:
		r = Campaign.record_win()
		if str(r.get("champion", "")) == "pecenek":
			return r
	return {}


func _trip(ride: bool) -> void:
	var r: Dictionary = _win()
	var order: Array = Campaign.tournament_order()
	print("[GECIS] sıra ", order, " sonuç ", r)
	_bad(RoadTrip.begin(self, r), "geçiş başladı")
	_bad(await _until(RoadTrip.REWARD_SCENE), "ödül ekranı")
	await _wait(60)
	var item = load("res://scripts/equipment/equipment.gd").get_by_id(RoadTrip.reward)
	_bad(item != null, "armağan: %s" % [item.display_name if item else "yok"])
	_bad(await _until(RoadTrip.STEPPE_SCENE, KEY_ENTER), "harita, ilk yarı")
	_bad(load("res://scripts/equipment/equipment.gd").get_equipped(int(item.slot)) == item, "armağan kuşanıldı")
	var map: Node = current_scene
	var seen: Array = []
	var last: float = 0.0
	for i in 6000:
		if not is_instance_valid(map) or current_scene != map:
			break
		if not str(map.phase) in seen:
			seen.append(str(map.phase))
		if map.clock < last:
			_bad(false, "saat geri gitti")
		if last > 0.0 and map.clock - last > 0.03 and map.phase == "yol":
			_bad(false, "saat sıçradı: %.3f" % (map.clock - last))
		last = map.clock
		await process_frame
	_bad(seen == ["inis", "yol", "bekle", "kamp"], "evreler %s, gün %.2f" % [seen, last])
	_bad(await _until(Campaign.STORY_SCENE), "yol hikâyesi")
	await _wait(20)
	_bad(await _until(RoadTrip.STEPPE_SCENE, KEY_ENTER), "harita, ikinci yarı")
	map = current_scene
	for i in 6000:
		if str(map.phase) == "varis" and map.t > 3.0:
			break
		await process_frame
	_bad(str(map.phase) == "varis" and map.day() == map.total_days, "varış, %d. gün / %d" % [map.day(), map.total_days])
	map.go(ride)
	if ride:
		_bad(await _until(RoadTrip.ROAD_SCENE, KEY_NONE, 90), "3D kervan yolu")
		await _wait(200)
		RoadTrip.leave_3d(self)
	else:
		if not RoadTrip.pages_of("varis").is_empty():
			_bad(await _until(Campaign.STORY_SCENE), "varış hikâyesi")
			await _wait(20)
	_bad(await _until(Campaign.MAP_SCENE, KEY_NONE if ride else KEY_ENTER), "turnuva haritası")
	await _wait(20)


func _run() -> void:
	for p: String in SAVES:
		if FileAccess.file_exists(p):
			DirAccess.copy_absolute(ProjectSettings.globalize_path(p), ProjectSettings.globalize_path(p) + ".gecisbak")
	_pages()
	RoadTrip.story = ""
	_bad(not RoadTrip.begin(self, {"champion": ""}) and RoadTrip.take([1, 2]) == [1, 2], "sıradan maçta eski akış")
	await _all_legs()
	await _trip(false)
	if not "--yolsuz" in OS.get_cmdline_user_args():
		await _trip(true)
	for p: String in SAVES:
		var a: String = ProjectSettings.globalize_path(p)
		if FileAccess.file_exists(a):
			DirAccess.remove_absolute(a)
		if FileAccess.file_exists(a + ".gecisbak"):
			DirAccess.rename_absolute(a + ".gecisbak", a)
	print("[GECIS] done errors=%d" % _errors)
	quit(_errors)
