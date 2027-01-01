extends SceneTree
## Anlatıcı kayıtları: her dosya gerçekten bir anlatıcı sözüne denk geliyor mu, sessiz kalan anlatıcı sözü var mı?
## Çalıştırma:  godot --headless --path . -s res://tests/auto/voice_test.gd        Son satır: [SES] done errors=N

const DIR := "res://assets/audio/voice/"
const SILENT := ["ending_b", "dost_karanlik"]    # ihtiyar Umay anlatır; sesi seçilmedi

var errors: int = 0
var used: Dictionary = {}


func _initialize() -> void:
	_run.call_deferred()


func _bad(what: String) -> void:
	errors += 1
	print("[SES] HATA   ", what)


func _run() -> void:
	root.get_node("Settings").language = "tr"
	root.get_node("Settings").apply_language()
	var Steps: GDScript = load("res://scripts/ui/story/story_steps.gd")
	var Data: GDScript = load("res://scripts/progression/story_data.gd")
	var Friends: GDScript = load("res://scripts/progression/friend_story.gd")
	var number: Callable = load("res://scripts/world/opening/opening.gd")._numbered
	var any := func(_t: String) -> bool: return true
	var half := func(t: String) -> bool: return t.length() < 90
	var quiet: int = 0
	var all: Dictionary = {}
	for id: String in Data.parse_file("res://data/story/hikaye.txt"):
		all[id] = number.call(Data.get_scene(id), id)
	for sec: String in Friends._data():
		var pages: Array = []
		for p: Array in Friends._data()[sec]:
			pages.append([p[0], p[1], p[2], p[3], p[3], 0])
		all["dost_" + sec] = pages
	for id: String in all:
		for tribe: String in ["hun", "gokturk", "uygur", "pecenek", "kipcak", "karluk", "selcuklu"]:
			for s: Dictionary in Steps.build(id, all[id], "Boylar", any, tribe):
				var path: String = s["audio_path"]
				if path != "":
					used[path] = true
					if s["type"] != "narrator" and s["speaker"] != "Ozan":      # Ozan, anlatıcının kendisidir
						_bad("konuşma satırına anlatıcı sesi düştü: %s  %s" % [path, s["text"]])
				elif s["type"] == "narrator" and tribe == "hun":
					quiet += 1
					print("[SES] sessiz  %s: %s" % [id, str(s["text"]).left(70)])
					if not SILENT.any(func(x: String) -> bool: return id.begins_with(x)) and not "SON" in str(s["text"]) and not str(s["text"]).begins_with("(İpucu"):
						errors += 1
		# Bölünen sözün payları toplamı paragrafı aşmaz, ses yalnız ilk parçada başlar.
		var sum: float = 0.0
		for s: Dictionary in Steps.build(id, all[id], "Boylar", half, "hun"):
			sum = float(s["voice_share"]) + (sum if s["continues"] else 0.0)
			if sum > 1.001 or (s["continues"] and s["audio_path"] != ""):
				_bad("bölünen söz: " + str(s["text"]))
	var files: int = 0
	for f: String in ResourceLoader.list_directory(DIR):
		if f.ends_with(".ogg"):
			files += 1
			if not used.has(DIR + f):
				_bad("hiçbir söze denk gelmeyen kayıt: " + f)
			elif (load(DIR + f) as AudioStream).get_length() < 0.4:
				_bad("boş kayıt: " + f)
	print("[SES] kayıt %d, sessiz anlatıcı sözü %d" % [files, quiet])
	print("[SES] done errors=%d" % errors)
	quit(1 if errors > 0 else 0)
