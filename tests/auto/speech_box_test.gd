extends SceneTree
## Konuşma kutusu sınaması: kutu herkes için aynı ölçüde mi, portre ve bütün sözler (Türkçe, İngilizce) üç boyda kutuya sığıyor mu.
## Çalıştırma:  godot --headless --path . -s res://tests/auto/speech_box_test.gd     Son satır: [KUTU] done errors=N
## Resim için (pencereli):  ... -- <klasör>

const SpeechBox := preload("res://scripts/world/speech_box.gd")
const SOURCES := ["serhan_lines", "hideout_lines", "camp", "uygur_village", "village_life", "caravan_road", "road_life", "move_errand", "raid_errand", "trail", "hideout", "memory_bow"]
var errors: int = 0


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var st: Node = root.get_node("Settings")
	var was: Array = [st.talk_size, st.language]
	var words: Array = []
	var rx := RegEx.create_from_string("\"((?:[^\"\\\\]|\\\\.)*)\"")
	for f: String in SOURCES:
		for m: RegExMatch in rx.search_all(FileAccess.get_file_as_string("res://scripts/world/%s.gd" % f)):
			var w: String = m.get_string(1).c_unescape()
			if w.contains(" ") and not w.contains("res://"):
				words.append(w)
	var host := Control.new()
	root.add_child(host)
	var box := SpeechBox.new(host)
	for size in 3:
		st.talk_size = size
		var smallest: int = 99
		var bad: int = 0
		var frames: Dictionary = {}
		for lang: String in ["tr", "en"]:
			st.language = lang
			st.apply_language()
			for w: String in words:
				for face: String in ["", "res://assets/world/portre/nobetci.webp"]:
					box.fill("Aziz", face, tr(w))
					var t: Label = box.text_label
					var n: int = t.get_theme_font_size("font_size")
					var h: float = t.get_theme_font("font").get_multiline_string_size(tr(w), HORIZONTAL_ALIGNMENT_LEFT, t.size.x, n).y
					smallest = mini(smallest, n)
					bad += int(h > t.size.y + 0.5 or t.position.y + h > box.panel.size.y)
					frames[[box.panel.size, box._frame.size, box._frame.position]] = true
		var f: Rect2 = Rect2(box._frame.position, box._frame.size)
		_check(bad == 0 and words.size() > 200, "boy %d: %d söz kutuya sığıyor (en küçük yazı %d)" % [size, words.size() * 2, smallest])
		_check(frames.size() == 1 and Rect2(Vector2.ZERO, box.panel.size).encloses(f), "boy %d: kutu ve portre herkeste aynı, portre kutunun içinde" % size)
	st.talk_size = was[0]
	st.language = was[1]
	st.apply_language()
	host.queue_free()
	if not OS.get_cmdline_user_args().is_empty():
		await _pictures(OS.get_cmdline_user_args()[0], st)
	print("[KUTU] done errors=", errors)
	quit(errors)


func _check(ok: bool, what: String) -> void:
	print("[KUTU] ", "tamam  " if ok else "HATA   ", what)
	errors += int(not ok)


func _pictures(dir: String, st: Node) -> void:
	st.set("fullscreen", false)
	root.mode = Window.MODE_WINDOWED
	root.size = Vector2i(1920, 1080)
	var back := ColorRect.new()
	back.color = Color(0.42, 0.33, 0.25)
	back.size = Vector2(1920, 1080)
	root.add_child(back)
	var talk: CanvasLayer = load("res://scripts/world/talk_box.gd").new()
	root.add_child(talk)
	for i in 3:
		st.talk_size = i
		talk.start([["Aziz" if i != 2 else "Çocuk", "Giderken bana \"Işığı söndürme, yolu bulayım\" dedi. Ben de her gece nöbeti alıyorum. Ötekiler çalışkanım sanıyor."]])
		talk._text.visible_ratio = 1.0
		for k in 4:
			await process_frame
		root.get_texture().get_image().save_png("%s/kutu_%d.png" % [dir, i])
	st.talk_size = 1
	talk.queue_free()
	var p: CanvasLayer = load("res://scripts/ui/settings_panel.gd").new()
	root.add_child(p)
	for k in 5:
		await process_frame
	root.get_texture().get_image().save_png("%s/ayarlar.png" % dir)
