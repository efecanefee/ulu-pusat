extends SceneTree
## İz sürme sınaması. Çalıştırma: godot --headless --path . --fixed-fps 60 -s res://tests/auto/trail_test.gd -- <dogru|yanlis|atla>     Son satır: [IZ] done errors=N

const Journey := preload("res://scripts/world/journey.gd")

var errors: int = 0
var h: Node


func _initialize() -> void:
	_run.call_deferred()


func _check(ok: bool, what: String) -> void:
	print("[IZ] ", "tamam  " if ok else "HATA   ", what)
	errors += int(not ok)


func _until(what: Callable, limit: int = 900) -> bool:
	for i in limit:
		if what.call():
			return true
		await physics_frame
	return false


func _skip() -> void:
	for i in 40:
		if not h.talk.active or h.talk.asking():
			return
		h.talk.advance()


## Kayra'yı (x, y)'ye gerçekten yürütür.
func _walk(x: float, y: float, limit: int = 1500) -> bool:
	h.player.yaw = 0.0
	h.player.test_run = true
	for i in limit:
		var d := Vector2(x - h.player.position.x, y + h.player.position.z)
		if d.length() < 0.6 or h.player.locked:
			break
		h.player.test_input = d.normalized()
		await physics_frame
	h.player.test_input = Vector2.ZERO
	h.player.test_run = false
	return Vector2(x - h.player.position.x, y + h.player.position.z).length() < 1.2 or h.player.locked


func _run() -> void:
	var mode: String = OS.get_cmdline_user_args()[0]
	var t0: int = Time.get_ticks_msec()
	change_scene_to_file(Journey.TRAIL)
	await _until(func() -> bool: return current_scene != null and current_scene.scene_file_path == Journey.TRAIL)
	h = current_scene
	print("[IZ] acilis %d ms" % (Time.get_ticks_msec() - t0))
	_check(await _until(func() -> bool: return h.talk.active), "Sadık karşılıyor")
	_skip()
	_check(h.talk.asking(), "bakayım mı, sen götür mü soruluyor")
	if mode == "atla":
		h.talk.pick(1)
	else:
		h.talk.pick(0)
		_check(not h.player.locked, "oyuncu serbest")
		await _stops(mode == "dogru")
	var want: int = 3 if mode == "dogru" else 0
	_check(Journey.raid_tracks == want or await _until(func() -> bool: return Journey.raid_tracks == want, 120), "doğru sayısı %d" % Journey.raid_tracks)
	_check(await _until(func() -> bool: return current_scene != null and current_scene.scene_file_path == Journey.HIDEOUT, 6000), "kamp açıldı")
	h = current_scene
	if h and h.scene_file_path == Journey.HIDEOUT:
		_check(await _until(func() -> bool: return h.talk.active), "kampın başında konuşuluyor")
		_check((h.player.position.x < -14.0) == (mode == "dogru"), "giriş yeri (%.1f, %.1f)" % [h.player.position.x, -h.player.position.z])
		_skip()
		await physics_frame
		_check(h.guards[0].find_children("*", "Sprite3D", true, false).size() == (1 if mode == "dogru" else 0), "nöbetçi işareti")
		if mode == "dogru":
			_check(await _walk(-9.0, -13.0), "geçitten kampa yürünüyor (%.1f, %.1f)" % [h.player.position.x, -h.player.position.z])
	print("[IZ] done errors=%d" % errors)
	quit(errors)


func _stops(good: bool) -> void:
	for i in 2:
		var s: Vector3 = h.spot(i)
		_check(await _walk(s.x - 1.9, s.y - 2.0), "%d. durağa yürünüyor" % (i + 1))
		await process_frame
		await process_frame
		_check(h._use == i, "ize bakılabiliyor")
		h.use()
		_check(await _until(func() -> bool: return h.talk.asking()), "soru soruluyor")
		h.talk.pick(3)
		_check(h.talk.speaker() == "Aziz", "Aziz ışığı indiriyor")
		await _until(func() -> bool: return false, 200 if i == 0 else 20)      # ikincide ışık daha gezerken geçilir
		_skip()
		_check(h.talk.asking() and h.looking == i, "soru yeniden soruluyor")
		var answer: int = 1 if i == 0 else (0 if h.fresh < 0 else 1)
		h.talk.pick(answer if good else (answer + 1) % 3 if i == 0 else 2)
		_check(h.right[i] == good and h.talk.active and h._marks.size() > 0, "cevap ve gösterme")
		_skip()
		_check(not h.player.locked and h.looking < 0, "ayağa kalkıyor")
		await _until(func() -> bool: return false, 60)
		_check(h.aziz.idle == "dur" and h.arm.lift == 1.0, "Aziz de ayakta, izin başına geri çekilmiyor")
	_check(await _walk(h.ground.middle(-1.0), -1.0), "yol ayrımına yürünüyor")
	var side: int = h.cart if good else -h.cart
	if not good:
		await _arm(side)
		_check(h._wrong_arm and not h._leaving, "yanlış kolda Sadık geri çağırıyor")
		await _walk(h.ground.arm(8.0, side), 8.0)
		await _walk(h.ground.middle(1.0), 1.0)
	await _arm(h.cart)
	_check(await _until(func() -> bool: return h.talk.active), "doğru kolda Sadık önden gidiyor")
	_skip()


func _arm(side: int) -> void:
	for y: float in [4.0, 7.0, 10.0, 13.0, 15.2]:
		await _walk(h.ground.arm(y, side), y)
