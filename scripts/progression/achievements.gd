extends RefCounted
## Başarımlar ve istatistikler (Steam hazırlığı, adım 7).
## Kayıt: user://achievements.cfg (Destan'a yeniden başlamak bunları silmez).
## Açılan başarım ekranın sağ üstünde kısa bir bildirimle gösterilir.
## Steam: oyun GodotSteam ile çalışıyorsa (Engine'de "Steam" tekili varsa) aynı kimlikle Steam'e de bildirilir.
## Kullanım: Achievements.add_stat("strong_hits"), Achievements.unlock("ilk_zafer")

const PATH := "user://achievements.cfg"

## [kimlik, ad, açıklama]. Kimlik Steam'deki API adıyla aynı olmalı (büyük harfe çevrilir).
const LIST := [
	["ilk_kan", "İlk Kan", "Bir maçta ilk puanını al."],
	["ilk_zafer", "İlk Zafer", "Bir maç kazan."],
	["guclu_vurus", "Kılıç Ustası", "Güçlü bir vuruşla puan al."],
	["guclu_50", "Gök Gürültüsü", "Toplam 50 güçlü vuruş yap."],
	["kusursuz", "Kusursuz", "Rakibe tek puan vermeden bir maç kazan."],
	["son_nefes", "Son Nefeste", "10 puan gerideyken maçı çevir ve kazan."],
	["usta_ogrencisi", "Ustanın Öğrencisi", "Antrenmandaki bütün dersleri bitir."],
	["ilk_tamga", "İlk Tamga", "Destan'da bir boy şampiyonunu yen."],
	["yedi_tamga", "Ulu Başbuğ", "Yedi tamganın hepsini topla."],
	["kut_arenasi", "Kut Arenası", "Kara Tolun'u yen."],
	["son_destan", "Destan", "Destan Sonu'nu gör."],
	["son_karanlik", "Karanlık", "Karanlık Son'u gör."],
	["son_gizli", "Bu Kez Farklı", "Gizli Son'u gör."],
	["yedi_boy", "Yedi Boyun Savaşçısı", "Serbest maçta yedi boyun her biriyle en az bir kez kazan."],
	["bozkir_efsanesi", "Bozkır Efsanesi", "Toplam 50 maç kazan."],
]

## İstatistik adları ve ekranda görünen adları.
const STATS := [
	["matches_played", "Oynanan maç"],
	["matches_won", "Kazanılan maç"],
	["points_scored", "Alınan puan"],
	["strong_hits", "Güçlü vuruş"],
	["flawless_wins", "Kusursuz zafer"],
]

static var _cfg: ConfigFile
static var _active_toasts: int = 0


static func _load() -> ConfigFile:
	if _cfg == null:
		_cfg = ConfigFile.new()
		_cfg.load(PATH)
	return _cfg


static func _save() -> void:
	_load().save(PATH)


static func is_unlocked(id: String) -> bool:
	return bool(_load().get_value("unlocked", id, false))


static func unlocked_count() -> int:
	var n := 0
	for a in LIST:
		if is_unlocked(str(a[0])):
			n += 1
	return n


static func get_stat(stat: String) -> int:
	return int(_load().get_value("stats", stat, 0))


static func add_stat(stat: String, amount: int = 1) -> int:
	var v: int = get_stat(stat) + amount
	_load().set_value("stats", stat, v)
	_save()
	match stat:
		"strong_hits":
			if v >= 1:
				unlock("guclu_vurus")
			if v >= 50:
				unlock("guclu_50")
		"points_scored":
			if v >= 1:
				unlock("ilk_kan")
		"matches_won":
			if v >= 1:
				unlock("ilk_zafer")
			if v >= 50:
				unlock("bozkir_efsanesi")
	return v


## Serbest maçta hangi boyla kazanıldığını kaydeder; yedisi de olunca başarım açılır.
static func record_tribe_win(tribe_id: String) -> void:
	var won: Array = Array(_load().get_value("stats", "tribe_wins", []))
	if not won.has(tribe_id):
		won.append(tribe_id)
		_load().set_value("stats", "tribe_wins", won)
		_save()
	if won.size() >= 7:
		unlock("yedi_boy")


static func unlock(id: String) -> void:
	if is_unlocked(id):
		return
	_load().set_value("unlocked", id, true)
	_save()
	if Engine.has_singleton("Steam"):
		var steam: Object = Engine.get_singleton("Steam")
		steam.call("setAchievement", id.to_upper())
		steam.call("storeStats")
	for a in LIST:
		if a[0] == id:
			_toast(str(a[1]), str(a[2]))
			break


## Sağ üstte birkaç saniyelik "Başarım açıldı" bildirimi (oyun duraklasa da görünür).
static func _toast(title: String, desc: String) -> void:
	var tree := Engine.get_main_loop() as SceneTree
	if tree == null or tree.root == null:
		return
	var layer := CanvasLayer.new()
	layer.layer = 90
	layer.process_mode = Node.PROCESS_MODE_ALWAYS
	var panel := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.06, 0.045, 0.03, 0.92)
	sb.border_color = Color(0.95, 0.75, 0.35)
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(10)
	sb.content_margin_left = 22
	sb.content_margin_right = 22
	sb.content_margin_top = 14
	sb.content_margin_bottom = 14
	panel.add_theme_stylebox_override("panel", sb)
	panel.position = Vector2(1920 - 520, 40 + _active_toasts * 130)
	_active_toasts += 1
	layer.tree_exited.connect(func() -> void: _active_toasts = maxi(_active_toasts - 1, 0))
	panel.custom_minimum_size = Vector2(480, 0)
	var box := VBoxContainer.new()
	panel.add_child(box)
	var head := Label.new()
	head.text = TranslationServer.translate("Başarım açıldı") + ":  " + TranslationServer.translate(title)
	head.add_theme_font_size_override("font_size", 26)
	head.add_theme_color_override("font_color", Color(1.0, 0.85, 0.45))
	box.add_child(head)
	var body := Label.new()
	body.text = TranslationServer.translate(desc)
	body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	body.add_theme_font_size_override("font_size", 19)
	box.add_child(body)
	layer.add_child(panel)
	panel.modulate.a = 0.0
	layer.ready.connect(func() -> void:
		var tw := layer.create_tween()
		tw.set_ignore_time_scale(true)
		tw.tween_property(panel, "modulate:a", 1.0, 0.3)
		tw.tween_interval(3.5)
		tw.tween_property(panel, "modulate:a", 0.0, 0.6)
		tw.tween_callback(layer.queue_free))
	tree.root.add_child.call_deferred(layer)
	var sfx: Node = tree.root.get_node_or_null("Sfx")
	if sfx:
		sfx.call("play", "go", -6.0, 1.3)
