extends Node
## 3D bölümün kendi kendine denemesi ve akıcılık ölçümü. Oyunu şöyle açınca çalışır:
##   UluPusat.exe -- --3d-test
##   UluPusat.exe -- --3d-test --maliyet     (yalnızca köyde neyin ne kadar yorduğunu ölçer, bir dakika)
##   UluPusat.exe -- --3d-test --baskin      (yalnızca sığınak baskını ve köyün suyu, iki dakika)
## Menüdeki düğmeye basar, yolu ve köyü baştan sona oynar, sonra üç kalitede aynı yerleri ölçer ve oyunu kapatır.
## Sonuç: user://3d_test/sonuc.txt ve ekran görüntüleri. Ayarları kaydetmez. Bir tuşa ya da fareye basılırsa hemen kapanır.

const Journey := preload("res://scripts/world/journey.gd")
const Folk := preload("res://scripts/world/folk_body.gd")
const OUT := "user://3d_test"
## Ölçüm yerleri: ad, ilerleme, kol, hız, fırtına
const SPOTS := [["yol", 70.0, 0, 6.0, 0.0], ["kervan", 206.0, 0, 0.0, 0.0], ["kanyon", 545.0, -1, 10.0, 0.0], ["firtina", 800.0, 0, 10.0, 1.0]]
const VILLAGE_SPOTS := [["koy_giris", Vector3(-1.6, 0.1, 17.0), 0.0], ["koy_meydan", Vector3(-2.0, 0.1, 6.6), -0.4], ["koy_pazar", Vector3(-1.8, 0.1, -1.0), 1.2]]
const QUALITY := ["Dusuk", "Orta", "Yuksek"]

var _log: FileAccess
var _times: PackedFloat32Array = []
var _on: bool = false
var _last: int = 0
var _busy: bool = false           # görüntü kaydedilirken geçen süre oyunun değildir
var _from := Vector3.INF          # yol akıyor mu denetimi
var _due: float = 0.0
var _ticks: int = 0
var _seconds: int = 0
var _stuck: int = 0
var errors: int = 0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	DirAccess.make_dir_recursive_absolute(OUT)
	_log = FileAccess.open(OUT + "/sonuc.txt", FileAccess.WRITE)
	_run.call_deferred()


func _say(t: String) -> void:
	print("[3DTEST] ", t)
	_log.store_line(t)
	_log.flush()


func _input(event: InputEvent) -> void:
	if (event is InputEventKey or event is InputEventMouseButton) and event.is_pressed():
		_say("DURDURULDU: bilgisayarı kullanan biri tuşa bastı")
		get_tree().quit(2)


func _process(_delta: float) -> void:
	var now: int = Time.get_ticks_usec()
	if _on and _last > 0:
		_times.append((now - _last) / 1000.0)
		if now - _last > 50000 and not _busy:
			var c: Node = get_tree().current_scene
			_say("  yavas kare: %.0f ms, yer: %s" % [(now - _last) / 1000.0, ("yol %.0f m" % c.s) if c and "s" in c else c.name if c else "gecis"])
	_last = now


func _begin() -> void:
	_times.clear()
	_last = 0
	_on = true


func _end(what: String) -> void:
	_on = false
	if _times.is_empty():
		return
	var t: Array = Array(_times)
	t.sort()
	var sum: float = 0.0
	for x: float in t:
		sum += x
	var slow: int = t.filter(func(x: float) -> bool: return x > 50.0).size()
	_say("%s: ortalama %.0f FPS, en yavas yuzde birde %.0f FPS, en uzun kare %.0f ms, 50 ms ustu %d kare (%d kare)" % [what,
		1000.0 * t.size() / sum, 1000.0 / t[int(t.size() * 0.99)], t[-1], slow, t.size()])


func _wait(sec: float) -> void:
	await get_tree().create_timer(sec, true, false, true).timeout


func _shot(n: String) -> void:
	if DisplayServer.get_name() == "headless":
		return
	await RenderingServer.frame_post_draw
	_busy = true
	get_viewport().get_texture().get_image().save_jpg(OUT + "/" + n + ".jpg", 0.88)
	_last = 0
	_busy = false


func _check(ok: bool, what: String) -> void:
	_say(("tamam  " if ok else "HATA   ") + what)
	if not ok:
		errors += 1


func _scene(path: String) -> Node:
	for i in 600:
		await get_tree().process_frame
		var s: Node = get_tree().current_scene
		if s and s.scene_file_path == path:
			await get_tree().process_frame
			return s
	return null


func _run() -> void:
	var st: Node = get_node("/root/Settings")
	var ds: Vector2i = DisplayServer.window_get_size()
	_say("Ekran karti: %s | %s | %s" % [RenderingServer.get_video_adapter_name(), RenderingServer.get_video_adapter_api_version(), RenderingServer.get_current_rendering_method()])
	_say("Islemci: %s | pencere %dx%d | ekran %.0f Hz" % [OS.get_processor_name(), ds.x, ds.y, DisplayServer.screen_get_refresh_rate()])
	await _wait(2.5)
	if "--maliyet" in OS.get_cmdline_user_args():
		await _costs(st)
		_say("BITTI hata=0")
		get_tree().quit()
		return
	if "--baskin" in OS.get_cmdline_user_args():
		await _raid(st)
		_say("BITTI hata=%d" % errors)
		get_tree().quit(errors)
		return
	st.graphics = 1
	var button: Button = null
	for b: Button in get_tree().current_scene.find_children("*", "Button", true, false):
		if b.text.begins_with("3D"):
			button = b
	_check(button != null, "ana menude 3D dugmesi var")
	if button == null:
		get_tree().quit(1)
		return
	button.pressed.emit()
	var t0: int = Time.get_ticks_msec()
	var r: Node = await _scene(Journey.ROAD)
	while get_tree().root.has_node("WorldLoader"):
		await get_tree().process_frame
	_check(r != null, "kervan yolu aciliyor (perde kalkana kadar %.1f sn)" % ((Time.get_ticks_msec() - t0) / 1000.0))
	await _play_road(r)
	var c: Node = await _scene(Journey.CAMP)
	_check(c != null, "ates basi sahnesi aciliyor")
	if c:
		await _play_camp(c)
	var v: Node = await _scene(Journey.VILLAGE)
	_check(v != null and v.clues.has("kervanci"), "koye variliyor, kervancinin ipucu geliyor")
	if v:
		await _play_village(v)
	await _measure(st)
	_check(_stuck == 0, "olcum yerlerinde de yol akiyor (toplam %d saniye)" % _seconds)
	_say("BITTI hata=%d" % errors)
	get_tree().quit(errors)


## Normal hızda baştan sona sürer: kayalardan ve vuruşlardan kaçar.
func _play_road(r: Node) -> void:
	_begin()
	var shots := {"oyun_yol": 60.0, "oyun_yolcu": 88.0, "oyun_coban": 304.0, "oyun_ayrim": 385.0, "oyun_kanyon": 540.0, "oyun_firtina": 805.0, "oyun_aziz": 1140.0, "oyun_kapi": 1225.0}
	var t0: int = Time.get_ticks_msec()
	var worst: int = 3
	var asked: bool = false
	var took: Dictionary = {}
	while is_instance_valid(r) and get_tree().current_scene == r and Time.get_ticks_msec() - t0 < 300000:
		await get_tree().physics_frame
		if not is_instance_valid(r) or get_tree().current_scene != r:
			break
		if r.talk.active:
			await _wait(0.8)
			if r.talk.asking():
				asked = true
				await _shot("oyun_karar")
				r.talk.pick(0)
			else:
				r.talk.advance()
			continue
		for n in shots.keys():
			if r.s > shots[n]:
				shots.erase(n)
				await _shot(n)
				break
		if r.chased and r._reveal > 0.9 and r._reveal < 1.3 and not took.has("d"):
			took["d"] = true
			await _shot("oyun_donus")
		if r.shot != null and r.shot.left < 0.45 and not took.has("o"):
			took["o"] = true
			await _shot("oyun_okcu")
		if r.raiders.any(func(a: Node3D) -> bool: return a.warn > 0.0 and a.warn < 0.4) and not took.has("s"):
			took["s"] = true
			await _shot("oyun_saldiri")
		worst = mini(worst, r.lives)
		_steer(r)
		_watch(r)
	_end("Yolun tamami, Orta kalite, gercek oyun")
	_check(asked, "kervanci karari soruluyor")
	_check(_stuck == 0 and _seconds > 60, "at kosarken yol da akiyor (%d saniye denetlendi, %d takilma)" % [_seconds, _stuck])
	_say("yol suresi %.0f sn, en az kalan can %d" % [(Time.get_ticks_msec() - t0) / 1000.0, worst])


## Kayalardan ve vuruşlardan kaçan basit oyuncu.
func _steer(r: Node) -> void:
	var goal: float = -2.0 if r.s > 330.0 and r.s < 402.0 else 0.0
	for k in r.rocks:
		if (k[3] == 0 or k[3] == r.branch) and k[0] > r.s and k[0] < r.s + 13.0 and absf(k[1] - goal) < k[2] + 1.0:
			goal = k[1] + (k[2] + 1.15) * (-1.0 if k[1] > 0.0 else 1.0)
			break
	for a in r.raiders:
		if a.warn >= 0.0:
			goal = r.lat + (3.0 if a.lat < r.lat else -3.0)
			if absf(goal) > 3.7:
				goal = r.lat - signf(goal) * 3.0
	if r.shot != null and r.shot.left < 0.65 and absf(r.lat - r.shot.lat) < 1.4:
		goal = r.shot.lat + (2.6 if r.shot.lat < 0.0 else -2.6)
	r.test_input = Vector2(clampf((goal - r.lat) * 2.0, -1.0, 1.0), 1.0 if r.breath > 0.4 or (r.chased and not r.tired) else 0.01)


## At koşarken yolun da gerçekten aktığını denetler: her saniye atın aldığı yolu hızıyla karşılaştırır.
func _watch(r: Node) -> void:
	var now: Vector3 = r.horse.position
	if not is_finite(_from.x) or r.locked or r.done:
		_from = now
		_due = 0.0
		_ticks = 0
		return
	_due += r.speed / Engine.physics_ticks_per_second
	_ticks += 1
	if _ticks < Engine.physics_ticks_per_second:
		return
	var went: float = Vector2(now.x - _from.x, now.z - _from.z).length()
	if _due > 3.0:
		_seconds += 1
		if went < _due * 0.7:
			_stuck += 1
			_say("  at kosuyor ama yol gitmiyor: %.1f m yerine %.1f m, yol %.0f m" % [_due, went, r.s])
	_from = now
	_due = 0.0
	_ticks = 0


## Ateş başı: üç soruyu da sorar, Pusat'ın hatırasını görüntüler.
func _play_camp(c: Node) -> void:
	while get_tree().root.has_node("WorldLoader"):
		await get_tree().process_frame
	_begin()
	await _wait(1.0)
	await _shot("oyun_kamp_genis")
	var t0: int = Time.get_ticks_msec()
	var seen: Dictionary = {}
	while is_instance_valid(c) and get_tree().current_scene == c and Time.get_ticks_msec() - t0 < 120000:
		await _wait(0.5)
		if not is_instance_valid(c) or get_tree().current_scene != c:
			break
		var who: String = "Soru" if c.talk.asking() else c.talk.speaker()
		if who != "" and not seen.has(who):
			seen[who] = true
			await _wait(0.4)
			await _shot("oyun_kamp_%d" % seen.size())
		if c.talk.asking():
			c.talk.pick(0)
		elif c.talk.active:
			c.talk.advance()
	_end("Ates basi, Orta kalite, gercek oyun")
	_check(seen.size() >= 4, "ates basinda konusma, sorular ve hatira (%d cekim)" % seen.size())


func _play_village(v: Node) -> void:
	_begin()
	await _wait(1.5)
	var p: Node3D = v.player
	var from: Vector3 = p.position
	p.test_input = Vector2(0, 1)
	await _wait(3.0)
	p.test_input = Vector2.ZERO
	_check(p.position.distance_to(from) > 3.0, "koyde yurunuyor (%.1f m)" % p.position.distance_to(from))
	for f: Dictionary in v.folk:
		if f["def"].has("wander"):
			continue
		var to: Vector3 = f["root"].position
		var ok: bool = false
		for go in 3:                       # Serhan yürüyor olabilir: uzaklaştıysa yeniden yanına gidilir
			to = f["root"].position
			p.position = _beside(v, f)
			p.velocity = Vector3.ZERO
			p.yaw = atan2(p.position.x - to.x, p.position.z - to.z)
			await _wait(0.8)
			ok = v._near == f
			if ok:
				break
		v.use()
		ok = ok and v.talk.active
		await _wait(1.0)
		await _shot("oyun_" + str(f["def"]["id"]))
		while v.talk.active:
			v.talk.advance()
			await _wait(0.15)
		_check(ok, "%s ile konusuluyor" % f["def"]["id"])
	_check(v.clues.size() == v.clue_total(), "butun ipuclari toplaniyor (%d/%d)" % [v.clues.size(), v.clue_total()])
	for spot in [["oyun_halk_1", Vector3(-1.3, 0.1, 9.9), 0.5], ["oyun_halk_2", Vector3(3.9, 0.1, 8.6), -0.3], ["oyun_ates", Vector3(4.4, 0.1, 13.8), -2.2], ["oyun_guvercin", Vector3(0.6, 0.1, -5.6), 0.0]]:
		p.position = spot[1]
		p.yaw = spot[2]
		await _wait(2.2)
		await _shot(spot[0])
	_end("Koy, Orta kalite, gercek oyun")


## Kişinin yanında boş bir yer: duvara, kanala ve başka birinin dibine denk gelmez.
func _beside(v: Node, f: Dictionary) -> Vector3:
	var to: Vector3 = f["root"].position
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = SphereShape3D.new()
	q.shape.radius = 0.4
	q.exclude = [v.player.get_rid()]
	var best: Vector3 = to
	var room: float = -1.0
	for i in 16:
		var at: Vector3 = to + Vector3.BACK.rotated(Vector3.UP, i * TAU / 16.0) * 1.4 + Vector3.UP * 0.1
		q.transform.origin = at + Vector3.UP * 0.9
		if not v.get_world_3d().direct_space_state.intersect_shape(q, 1).is_empty():
			continue
		var down := PhysicsRayQueryParameters3D.create(at + Vector3.UP * 0.9, at + Vector3.DOWN * 0.35, 0xFFFFFFFF, [v.player.get_rid()])
		if v.get_world_3d().direct_space_state.intersect_ray(down).is_empty():
			continue                       # altı boş: kanalın içi
		var free: float = INF
		for o: Dictionary in v.folk:
			if o != f:
				free = minf(free, o["root"].position.distance_to(at))
		if free > room:
			room = free
			best = at
	return best


## Ölçüm sırasında da at yolda ilerler: hem görüntü doğru olur hem ölçüm gerçek oyuna benzer.
func _drive(r: Node, sec: float) -> void:
	var until: int = Time.get_ticks_msec() + int(sec * 1000.0)
	while Time.get_ticks_msec() < until:
		await get_tree().physics_frame
		_steer(r)
		_watch(r)


## Ekran yenileme sınırını kaldırıp aynı yerleri üç kalitede ölçer.
func _measure(st: Node) -> void:
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = 0
	_say("--- Sinirsiz olcum")
	for q in 3:
		st.graphics = q
		get_tree().change_scene_to_file(Journey.ROAD)
		var r: Node = await _scene(Journey.ROAD)
		r.met = true
		for d in SPOTS:
			r.s = d[1]
			r.branch = d[2]
			r.lat = 0.0
			r.speed = d[3]
			r.storm = d[4]
			r.breath = 1.0
			r.locked = d[3] == 0.0                # kervanın yanında durur, öbür yerlerde gerçekten sürer
			_from = Vector3.INF
			if d[0] == "firtina":
				r._start_chase()
				r._reveal = 0.0
			r.place()
			r._camera(1.0)
			await _drive(r, 1.2)
			_begin()
			await _drive(r, 3.0)
			_end("%s / %s" % [QUALITY[q], d[0]])
			await _shot("%s_%s" % [QUALITY[q].to_lower(), d[0]])
		get_tree().change_scene_to_file(Journey.VILLAGE)
		var v: Node = await _scene(Journey.VILLAGE)
		for d in VILLAGE_SPOTS:
			v.player.position = d[1]
			v.player.yaw = d[2]
			await _wait(1.2)
			_begin()
			await _wait(3.0)
			_end("%s / %s" % [QUALITY[q], d[0]])
			await _shot("%s_%s" % [QUALITY[q].to_lower(), d[0]])


## Köy meydanında, Yüksek kalitede her etkiyi tek tek kapatıp kare süresindeki farkı yazar.
func _costs(st: Node) -> void:
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = 0
	st.graphics = 2
	get_tree().change_scene_to_file(Journey.VILLAGE)
	var v: Node = await _scene(Journey.VILLAGE)
	v.player.position = VILLAGE_SPOTS[1][1]
	v.player.yaw = VILLAGE_SPOTS[1][2]
	await _wait(3.0)
	var vp: Viewport = get_viewport()
	var env: Environment = v.env
	var people: Array = v.find_children("*", "Node3D", true, false).filter(func(n: Node) -> bool: return n.get_script() == Folk)
	var part: Callable = func(on: bool, n: String) -> void:
		for mi: Node in v.find_children(n, "MeshInstance3D", true, false):
			mi.visible = on
	var tests: Array = [
		["hepsi acik", func(_o: bool) -> void: pass],
		["ayna", func(o: bool) -> void: v.mirror._scale = 0.75 if o else 0.0],
		["ayna yarim", func(o: bool) -> void: v.mirror._scale = 0.75 if o else 0.5],
		["kenar yumusatma 4x yerine 2x", func(o: bool) -> void: vp.msaa_3d = Viewport.MSAA_4X if o else Viewport.MSAA_2X],
		["kenar yumusatma", func(o: bool) -> void: vp.msaa_3d = Viewport.MSAA_4X if o else Viewport.MSAA_DISABLED],
		["ssil", func(o: bool) -> void: env.ssil_enabled = o],
		["ssao", func(o: bool) -> void: env.ssao_enabled = o],
		["hacimli sis", func(o: bool) -> void: env.volumetric_fog_enabled = o],
		["ten isik gecirgenligi", func(o: bool) -> void: RenderingServer.sub_surface_scattering_set_quality(RenderingServer.SUB_SURFACE_SCATTERING_QUALITY_MEDIUM if o else RenderingServer.SUB_SURFACE_SCATTERING_QUALITY_DISABLED)],
		["fener golgeleri", func(o: bool) -> void:
			for l: OmniLight3D in v.lamps:
				l.shadow_enabled = o and l.get_meta("golge", false)],
		["ay golgesi", func(o: bool) -> void: v.moon.shadow_enabled = o],
		["fenerler", func(o: bool) -> void:
			for l: OmniLight3D in v.lamps:
				l.visible = o],
		["yakin sac", part.bind("tel")], ["uzak sac", part.bind("teluzak")], ["insan golgesi", part.bind("golge")], ["govdeler", part.bind("govde")],
		["butun insanlar", func(o: bool) -> void:
			for f: Node3D in people:
				f.visible = o],
		["insan hareketi", func(o: bool) -> void:
			for f: Node3D in people:
				f.process_mode = Node.PROCESS_MODE_INHERIT if o else Node.PROCESS_MODE_DISABLED],
		["yarim cozunurluk", func(o: bool) -> void: vp.scaling_3d_scale = 1.0 if o else 0.5],
		["hepsi acik (son)", func(_o: bool) -> void: pass],
	]
	for x: Array in tests:
		if x[1].get_argument_count() == 1:
			x[1].call(false)
		await _wait(0.6)
		_begin()
		await _wait(1.8)
		_end("KAPALI " + x[0])
		x[1].call(true)


## Baskını gerçek oyun gibi oynar (bayılt, kafes, reis, düello), üç kalitede ölçer; köyün suyunu görüntüler.
func _raid(st: Node) -> void:
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = 0
	for q in 3:
		st.graphics = q
		get_tree().change_scene_to_file(Journey.HIDEOUT)
		var h: Node = await _scene(Journey.HIDEOUT)
		_check(h != null, "kamp aciliyor")
		while not h.talk.active:
			await get_tree().process_frame
		await _wait(1.2)
		await _shot("%s_baskin_gelis" % QUALITY[q].to_lower())
		while h.talk.active:
			h.talk.advance()
			await get_tree().process_frame
		h.set_physics_process(false)                      # nöbetçiler ölçerken alarm vermesin
		h.player.position = h._at(-0.8, -28.2) + Vector3.UP * 0.05
		await _wait(1.0)
		_begin()
		await _wait(3.0)
		_end("%s / baskin girisi" % QUALITY[q])
		await _shot("%s_baskin_giris" % QUALITY[q].to_lower())
		h.player.position = h._at(-3.4, 5.0) + Vector3.UP * 0.05
		h.player.yaw = -0.6
		await _wait(1.0)
		_begin()
		await _wait(3.0)
		_end("%s / baskin kampi" % QUALITY[q])
		await _shot("%s_baskin_kamp" % QUALITY[q].to_lower())
		if q == 1:
			await _raid_play(h)
		get_tree().change_scene_to_file(Journey.VILLAGE)
		var v: Node = await _scene(Journey.VILLAGE)
		for d in VILLAGE_SPOTS:
			v.player.position = d[1]
			v.player.yaw = d[2]
			await _wait(1.0)
			await _shot("%s_su_%s" % [QUALITY[q].to_lower(), d[0]])


func _raid_play(h: Node) -> void:
	var g: Node3D = h.guards[0]
	h.player.position = g.position - g.global_basis.z * 0.9 + Vector3.UP * 0.05
	h.player.yaw = g.rotation.y + 1.9
	await _wait(0.1)
	h.use()
	await _wait(0.7)
	await _shot("oyun_baskin_bayilt")
	await _wait(2.0)
	_check(g.out and not h.caught, "nobetci bayiliyor")
	h.player.position = h.captive.position + Vector3(1.9, 0.05, 0.2)
	await _wait(0.2)
	h.use()
	await _wait(2.4)
	_check(h.talk.active, "kafes aciliyor, esir konusuyor")
	await _shot("oyun_baskin_kafes")
	while h.stage != 2 or h.player.locked:
		if h.talk.active:
			h.talk.advance()
		await _wait(0.05)
	h.player.position = h._at(h.TENT[0], h.TENT[1] - 3.4) + Vector3.UP * 0.05
	await _wait(0.3)
	h.use()
	await _wait(2.0)
	await _shot("oyun_baskin_reis")
	while h.talk.active:
		h.talk.advance()
		await _wait(0.05)
	var d: Node = await _scene(Journey.DUEL)
	_check(d != null, "duello aciliyor")
	await _wait(6.0)
	await _shot("oyun_baskin_duello")
