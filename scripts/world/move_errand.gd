extends Node
## Köydeki keşif görevi: Yan Kayış.
##   0 Kâtip'in defterinde bir boşluk var, hareketi görenleri aratır.
##   1 Fener ustası ne yaptığını anlatır, Çocuk oyunla gösterir (Kayra'nın arkasına dolanır).
##   2 Kâtip 2D talimi önerir. Talim geçilince (move_quest.gd) köye dönülür.
##   3 Sayfa yazıldı: Kâtip'le konuşunca yeniden okunur.
## Görev isteğe bağlıdır, arena kapısını kapatmaz. Köyün o anki durumu Journey.village'da saklanır.

const MoveQuest := preload("res://scripts/progression/move_quest.gd")
const Journey := preload("res://scripts/world/journey.gd")
const UiStyle := preload("res://scripts/ui/ui_style.gd")
const Villager := preload("res://scripts/world/villager.gd")

const KIND := "yan_kayis"
const WITNESSES := ["fenerci", "cocuk"]

const GAP := [["Kâtip", "Bir boşluk daha var. Bizim eski bir hareketimiz: Yan Kayış. Adını yazdım, zayıf yanını yazamadım."],
	["Kayra", "Kim bilir?"], ["Kâtip", "Fener ustası gençken gördü. Çocuk da her gün taklidini yapar. İkisine sor, sonra bana gel."]]
const LAMP_MAKER := [["Kayra", "Yan Kayış'ı gördün mü?"], ["Fener ustası", "Gördüm. Karşısındaki vurdu, kılıç boşluğu kesti. Adam çoktan arkasındaydı."],
	["Kayra", "Yani durdurulmaz."], ["Fener ustası", "Fener de sönmez sanırsın. Kayan adam yeniden basana kadar kılıcını kaldıramaz. Işık bende, gördüm."]]
const CHILD := [["Çocuk", "Yan Kayış mı? En iyi ben yaparım! Kılıcını sallar gibi yap."], ["Kayra", "Salladım say."], ["Çocuk", "Bak şimdi!"]]
const CHILD_DONE := "Arkandayım! Dönmeyi unuttun!"
const WAITING := [["Kâtip", "Sayfa hâlâ boş. Fener ustasına ve çocuğa sor."]]
const READY := [["Kayra", "Vurunca arkana geçiyor. Ama ayağı yere basana kadar açık."], ["Kâtip", "Güzel. Duyduğunu yazarım, ama denenmemiş söz deftere girmez."]]
const OFFER := [["Kâtip", "Meydanda bir talimci var. Seni bekler."]]
const ASK := "Talime çıkar mısın? Üç kez doğru karşılık ver, sayfayı yazayım."
const LEARNED := [["Kâtip", "Gördüm. Üçünde de döndün. Bu sayfada artık boşluk yok."]]
const READ := [["Kâtip", "Sayfan burada. Bir daha oku."]]
const START := "Yan Kayış'ı bilen iki kişiyle konuş: fener ustası ve çocuk."
const WRITTEN := "Kâtip sayfayı yazıyor. Yanına git."
const BACK := "İkisini de dinledin. Kâtip'e dön."

var village: Node3D
var stage: int = 0
var heard: Dictionary = {}
var page: Control
var _asked: bool = false
var _asking: bool = false             # talim sorusu ekranda
var _run: Dictionary = {}             # çocuğun Kayra'nın arkasına dolanışı


func build(to: Node3D) -> void:
	village = to
	village.talk.chosen.connect(_chosen)
	if MoveQuest.is_learned(KIND):
		stage = 3


func _person(id: String) -> Dictionary:
	for f: Dictionary in village.folk:
		if f["def"]["id"] == id:
			return f
	return {}


## Konuşma başlamadan sözleri görevin durumuna göre seçer.
func pick_lines(f: Dictionary) -> void:
	if f.has("talks"):
		return                            # Serhan ile Efehan sözlerini kendileri seçer (village_company.gd)
	var d: Dictionary = f["def"]
	var id: String = str(d["id"])
	if not d.has("own"):
		d["own"] = d["lines"]
	d["lines"] = d["own"]
	if id == "katip":
		match stage:
			0: d["lines"] = d["own"] + GAP
			1: d["lines"] = WAITING
			2: d["lines"] = OFFER if _asked else READY
			3: d["lines"] = LEARNED if MoveQuest.just_learned == KIND else READ
	elif stage == 1 and WITNESSES.has(id) and not heard.has(id):
		d["lines"] = LAMP_MAKER if id == "fenerci" else CHILD


## Konuşma bitti: görevi ilerletir. true: köyün kendi ipucu yazısı gösterilmesin.
func spoke(d: Dictionary) -> bool:
	var id: String = str(d["id"])
	if id == "katip":
		match stage:
			0:
				stage = 1
				village.talk.toast(tr(str(d["clue"])) + "\n" + tr(START))
				return true
			2:
				_asked = true
				_asking = true
				village.player.locked = true
				village.talk.ask("Kâtip", ASK, ["Talime çık", "Sonra"])
				return true
			3:
				MoveQuest.just_learned = ""
				open_page()
				return true
	elif stage == 1 and WITNESSES.has(id) and not heard.has(id):
		heard[id] = true
		if id == "cocuk":
			_circle(_person(id))
		if heard.size() == WITNESSES.size():
			stage = 2
			village.talk.toast(BACK)
	return false


func _chosen(i: int) -> void:
	if not _asking:
		return
	_asking = false
	village.player.locked = false
	if DisplayServer.get_name() != "headless":
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	if i == 0:
		MoveQuest.trial = KIND
		save()
		village._leaving = true
		get_tree().change_scene_to_file(MoveQuest.TRIAL_SCENE)


# ---------------------------------------------------------------- çocuğun gösterisi

func _circle(f: Dictionary) -> void:
	_run = {"f": f, "t": 0.0, "from": f["root"].position, "yaw": village.player.body.rotation.y}


func busy(f: Dictionary) -> bool:
	return not _run.is_empty() and _run["f"] == f


## Çocuk yarım daire çizip Kayra'nın sırtına geçer, orada durup seslenir.
func _process(delta: float) -> void:
	if _run.is_empty():
		return
	_run["t"] += delta
	var f: Dictionary = _run["f"]
	var root: Node3D = f["root"]
	var mid: Vector3 = village.player.position
	var out: Vector3 = _run["from"] - mid
	out.y = 0.0
	var k: float = clampf(_run["t"] / 0.75, 0.0, 1.0)
	var spot: Vector3 = mid + out.normalized().rotated(Vector3.UP, PI * k) * lerpf(out.length(), 1.15, k)
	spot.y = root.position.y
	spot.x = maxf(spot.x, 2.55)                       # kanalın üstünden geçmesin
	var step: Vector3 = spot - root.position
	if k < 1.0:
		f["body"].speed = 3.6
		if step.length() > 0.001:
			root.rotation.y = lerp_angle(root.rotation.y, atan2(step.x, step.z), 1.0 - exp(-18.0 * delta))
		root.position = spot
		return
	if not _run.has("said"):
		_run["said"] = true
		_run["bubble"] = preload("res://scripts/world/balloon.gd").make("Çocuk")
		_run["bubble"].words = tr(CHILD_DONE)
		_run["bubble"].position.y = 1.6
		root.add_child(_run["bubble"])
	f["body"].speed = 0.0
	var to: Vector3 = village.player.global_position - root.global_position
	root.rotation.y = lerp_angle(root.rotation.y, atan2(to.x, to.z), 1.0 - exp(-10.0 * delta))
	var a: float = clampf(minf((_run["t"] - 0.75) * 5.0, (3.6 - _run["t"]) * 3.0), 0.0, 1.0)
	_run["bubble"].modulate.a = a
	_run["bubble"].outline_modulate.a = a
	if _run["t"] > 3.6:
		_run["bubble"].queue_free()
		f["turn"] = root.rotation.y
		_run = {}


# ---------------------------------------------------------------- defter sayfası

func open_page(kind: String = KIND) -> void:
	if page:
		return
	var p: Dictionary = MoveQuest.PAGES[kind]
	page = Control.new()
	page.position = Vector2(510, 170)
	page.size = Vector2(900, 700)
	page.draw.connect(_paper)
	village.talk.add_child(page)
	_ink(tr(p["title"]), 60, 60, true)
	var y: float = 190.0
	for part: Array in [["Ne yapar", p["does"]], ["Zayıf anı", p["weak"]], ["Karşılığı", p["answer"]]]:
		_ink(tr(part[0]), y, 32, false, Color(0.55, 0.16, 0.08))
		_ink(tr(part[1]), y + 42.0, 32)
		y += 142.0
	_ink(tr(p["note"]), 602.0, 26, true, Color(0.36, 0.25, 0.14))
	village.player.locked = true
	village.talk.hint("E: Defteri kapat")


func close_page() -> void:
	page.queue_free()
	page = null
	village.player.locked = false
	village.talk.hint("")


func _ink(text: String, y: float, font: int, center: bool = false, col: Color = Color(0.17, 0.11, 0.07)) -> void:
	var l := Label.new()
	l.text = text
	l.position = Vector2(80, y)
	l.size = Vector2(740, 90)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER if center else HORIZONTAL_ALIGNMENT_LEFT
	l.add_theme_font_size_override("font_size", font)
	l.add_theme_color_override("font_color", col)
	l.add_theme_constant_override("outline_size", 0)           # mürekkep: menü yazılarının koyu konturu olmasın
	l.add_theme_color_override("font_shadow_color", Color.TRANSPARENT)
	page.add_child(l)


func _paper() -> void:
	if page == null:
		return
	var r := Rect2(Vector2.ZERO, page.size)
	page.draw_rect(Rect2(r.position + Vector2(10, 14), r.size), Color(0, 0, 0, 0.45))
	page.draw_rect(r, Color(0.86, 0.76, 0.57))
	for i in 26:                                      # kâğıdın lifleri
		var y: float = 14.0 + i * 26.5
		page.draw_line(Vector2(8, y), Vector2(r.size.x - 8, y + 5.0 * sin(i * 2.3)), Color(0.62, 0.48, 0.29, 0.10), 5.0)
	page.draw_rect(r.grow(-22), Color(0.55, 0.16, 0.08, 0.75), false, 3.0)
	page.draw_rect(r.grow(-30), Color(0.55, 0.16, 0.08, 0.35), false, 1.0)
	page.draw_line(Vector2(250, 158), Vector2(650, 158), Color(0.55, 0.16, 0.08, 0.7), 2.0)


# ---------------------------------------------------------------- 2D'ye gidiş dönüş

## Köyün durumunu saklar: talimden dönünce herkes kaldığı yerde olsun.
func save() -> void:
	var c: Node3D = village.company
	Journey.village = {"stage": stage, "heard": heard.duplicate(), "asked": _asked, "clues": village.clues.duplicate(),
		"at": village.player.position, "yaw": village.player.yaw, "serhan_at": c.serhan["root"].position, "serhan_said": c.serhan["said"],
		"keeper_said": c.keeper["said"], "company_heard": c._heard.duplicate(), "path": c._path.duplicate(), "count": c._count}


func restore() -> bool:
	var s: Dictionary = Journey.village
	if s.is_empty():
		return false
	Journey.village = {}
	stage = 3 if MoveQuest.is_learned(KIND) else int(s["stage"])
	heard = s["heard"]
	_asked = s["asked"]
	village.clues = s["clues"]
	village.player.position = s["at"]
	village.player.yaw = s["yaw"]
	var c: Node3D = village.company
	c.serhan["root"].position = s["serhan_at"]
	c.serhan["said"] = s["serhan_said"]
	c.keeper["said"] = s["keeper_said"]
	c._heard = s["company_heard"]
	c._path = s["path"]
	c._count = s["count"]
	if MoveQuest.just_learned == KIND:
		village.talk.toast(WRITTEN)
	return true
