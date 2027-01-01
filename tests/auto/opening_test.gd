extends SceneTree
## 3D açılışın testi: on sahne baştan sona bot ile oynanır; sözlerin hepsi sırayla söylendi mi, atlama, kayıt, gizli başlangıç, yedek.
## Çalıştırma:  godot --headless --path . --fixed-fps 60 -s res://tests/auto/opening_test.gd -- <tr|en> [sahne,sahne] [atla]
## Son satır: [ACILIS] done errors=N

const OPENING := "res://scenes/world/opening.tscn"

var errors: int = 0


func _initialize() -> void:
	_run.call_deferred()


func _check(ok: bool, what: String) -> void:
	print("[ACILIS] ", "tamam  " if ok else "HATA   ", what)
	if not ok:
		errors += 1


func _open(at: int) -> Node:
	var o: GDScript = load("res://scripts/world/opening/opening.gd")
	o.start_at = at
	change_scene_to_file(OPENING)
	await process_frame
	await process_frame
	return current_scene


func _run() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	var st: Node = root.get_node("Settings")
	st.language = "en" if args.size() > 0 and args[0] == "en" else "tr"
	st.apply_language()
	var o: GDScript = load("res://scripts/world/opening/opening.gd")
	if args.size() > 2 and args[2] == "atla":
		await _skips(o)
	else:
		var only: PackedStringArray = args[1].split(",") if args.size() > 1 and args[1] != "" else PackedStringArray(o.ORDER)
		for id in only:
			await _play(o.ORDER.find(id))
	print("[ACILIS] done errors=%d" % errors)
	quit(1 if errors > 0 else 0)


## Görüntü alan betik (opening_shots.gd) burayı doldurur; since: son sözden beri geçen kare.
func _seen(_id: String, _said: int, _since: int) -> void:
	pass


## Bir sahneyi oyuncu gibi oynar; ekrana gelen sözleri toplar.
func _play(i: int) -> void:
	var c: Node = await _open(i)
	while c.film:                                         # önce sözsüz film oynar
		await physics_frame
	var s: Node = c.scene
	var id: String = c.ORDER[i]
	var want: Array = []
	for x in s.steps:
		want.append(x["text"])
	var got: Array = []
	var f: int = 0
	var draw: int = 0
	var stuck: String = ""
	var since: int = 0
	while current_scene == c and c.index == i and f < 60 * 240:
		await physics_frame
		f += 1
		if current_scene != c or c.index != i or not is_instance_valid(s):
			break
		var line: String = c.hud._line.text if c.hud.telling() else ""
		if c.talk.active:
			line = c.talk._lines[c.talk._i][1]
			if f % 70 == 0:
				c.use()
		if line != "" and (got.is_empty() or got[-1] != line):
			got.append(line)
			since = 0
		since += 1
		await _seen(id, got.size(), since)
		stuck = c.hud.hint_text()
		var w: Node = s.walker
		if w:
			w.test_input = Vector2.ZERO
			if s.goal != Vector3.INF and not w.locked:
				var v: Vector3 = s.goal - w.global_position
				w.yaw = atan2(-v.x, -v.z)
				w.test_input = Vector2(0, 1)
				if s._flat(w.global_position, s.goal) < 1.0 and f % 30 == 0:
					c.use()
		if "aim_bot" in s:
			s.aim_bot = s.TARGET + s.MIDDLE + Vector3([0.2, -0.3, 1.8][s.SHOTS - maxi(s.left, 1)], 0.1, 0)
			draw += 1
			c.bot_lift = s._aiming and draw % 90 > 30
		elif "lift" in s:
			c.bot_lift = not c.talk.active and (s.lift < 0.3 or f % 200 > 40) and f % 200 > 20
		c.bot_back = "strain" in s and "S" in stuck and f % 120 < 100
	if is_instance_valid(c):
		c.bot_lift = false
	_check(f < 60 * 240, "%s bitti (%.0f sn)%s" % [id, f / 60.0, "" if f < 60 * 240 else " takıldı: " + stuck])
	_check(got == want, "%s: sözler eksiksiz ve sırasında (%d)" % [id, want.size()])
	if got != want:
		print("   beklenen: ", want, "\n   gelen:    ", got)
	if id == "bir_soru" and is_instance_valid(c):
		_check(c.my_arrows.size() == 3, "üç ok saklandı")
		var r: float = INF                                # en yakın hedefin göbeğine uzaklığı
		for m: Vector3 in [Vector3(-3.7, 1.22, -31.76), Vector3(0.6, 1.22, -32.96), Vector3(4.8, 1.22, -34.36)]:
			r = minf(r, c.my_arrows[2][0].distance_to(m))
		_check(r > 0.5 and r < 0.66, "son ok hedefin kenarında (%.2f)" % r)



## Her sahnede "Bu sahneyi atla", kaldığın yer, "Açılışı atla" ve açılış metninin gizli hâli.
func _skips(o: GDScript) -> void:
	var c: Node = await _open(0)
	for i in c.ORDER.size() - 1:
		for k in 25:
			await process_frame
		_check(c.index == i, "sahne %d açık: %s" % [i, c.ORDER[i]])
		_check(o.saved() == i, "yer kaydedildi")
		c.pause.open()
		await process_frame
		_check(paused, "duraklatma oyunu durdurur")
		if c.film:                                         # filmi atlayınca aynı sahnenin oynanan yeri gelir
			c.skip_scene()
			_check(c.index == i and not c.film, "film ayrı atlanır")
		c.skip_scene()
		await process_frame
	_check(not paused and c.index == 9, "son sahneye atlanarak gelindi")
	c.finish()
	for k in 4:
		await process_frame
	_check(current_scene.scene_file_path == "res://scenes/main/tribe_select.tscn", "atlayınca boy seçimi açılır")
	_check(o.saved() == -1, "kayıt temizlendi")
	c = await _open(3)
	_check(c.index == 3, "kaldığı sahneden açılır")
	var strong: bool = RenderingServer.get_current_rendering_method() == "forward_plus"
	_check(o.wanted() == strong, "3D açılış yalnızca Forward+ ile (%s)" % strong)
	root.get_node("Settings").opening_pictures = true
	_check(not o.wanted(), "ayar Resimli iken resimli açılış")
	root.get_node("Settings").opening_pictures = false
	c.finish()
	await process_frame
