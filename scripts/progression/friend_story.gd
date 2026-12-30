extends RefCounted
## Serhan ve arkadaşların sahneleri: data/story/dostlar.txt bölümlerini hikâyenin doğru yerlerine ekler.
## Onaylı hikâye (hikaye.txt) değişmez; buradaki sayfalar yalnız araya girer.
##   merge(id, pages, order)  → ara_1, ending_a gibi var olan sahneye arkadaş sayfalarını ekler
##   between(t, m, order)     → t. turnuvanın m. maçı kazanılınca gösterilecek kısa sahne ("" = yok)
## order: Campaign.tournament_order() (Uygur köyü sahnelerinin yeri buna bağlıdır).
## İngilizce metin (dostlar_en.txt) yazılana kadar İngilizcede bu sahneler gösterilmez.

const TEXT_PATH := "res://data/story/dostlar.txt"
const PREFIX := "dost_"

## Boydan bağımsız ekler: sahne → [[kaçıncı sayfadan sonra (-1 = sonda), bölüm], ...]
const FIXED := {
	"ara_1": [[-1, "tanisma"]],
	"ara_2": [[-1, "uyanik"]],
	"ara_3": [[-1, "cagan"]],
	"ara_4": [[-1, "kardes"], [-1, "temiz_yol"]],
	"yol_5": [[-1, "sessiz_yol"]],
	"ara_5": [[-1, "uzun_adimlar"], [-1, "demir_tozu"], [-1, "iyi_sebep"]],
	"ara_6": [[1, "yedi_tug"], [-1, "son_ates"], [-1, "son_gece"]],
	"before_final": [[0, "merdiven"]],
	"ending_a": [[1, "destan_1"], [2, "destan_2"]],
	"ending_b": [[2, "karanlik"]],
	"ending_c": [[2, "gizli_1"], [3, "gizli_2"]],
}
## Maç aralarında açılan bölümler: [turnuva, kazanılan maç] → bölüm.
const FIXED_BETWEEN := {[4, 0]: "tutam", [4, 1]: "tuz", [6, 1]: "dinleyen"}

static var _cache: Dictionary = {}


## Serhan'la Uygur köyüne uğranan turnuva. Oyuncu Uygur'u seçtiyse köye 3. turnuvada dönülür
## (ilk turnuvada Serhan daha yoktur).
static func _village(order: Array) -> int:
	var u: int = order.find("uygur")
	return u if u >= 1 else 2


static func _slots(id: String, order: Array) -> Array:
	var out: Array = []
	var own_uygur: bool = order.find("uygur") == 0
	var v: int = _village(order)
	if id == "ara_%d" % (v + 1):  # köyden ayrılış, sahnenin başında
		out.append([0, "tug_nobeti"])
		if not own_uygur:
			out.append([0, "cikan_susar"])
		out.append([0, "emanet"])
	if own_uygur and id == "ara_1":
		out.append([0, "cikan_susar"])
	out += FIXED.get(id, [])
	if own_uygur and id == "after_tribe":
		out.append([-1, "kapi"])
	if id == "ara_%d" % v:  # köye varış, sahnenin sonunda
		out.append([-1, "firtina"])
		out.append([-1, "karsilama"])
		if not own_uygur:
			out.append([-1, "kapi"])
	return out


static func merge(id: String, pages: Array, order: Array) -> Array:
	var data := _data()
	if id.begins_with(PREFIX):
		var only: Array = []
		for sec in _between_sections(id, order):
			only += _untold(sec, data.get(sec, []))
		return only
	if data.is_empty():
		return pages
	var slots := _slots(id, order)
	if slots.is_empty():
		return pages
	var out: Array = []
	for i in pages.size() + 1:
		for s in slots:
			var at: int = pages.size() if int(s[0]) < 0 else mini(int(s[0]), pages.size())
			if at == i:
				out += data.get(s[1], [])
		if i < pages.size():
			out.append(pages[i])
	return out


static func between(t: int, m: int, order: Array) -> String:
	var id: String = "%s%d_%d" % [PREFIX, t, m]
	return id if not merge(id, [], order).is_empty() else ""


static func _between_sections(id: String, order: Array) -> Array:
	var p: PackedStringArray = id.trim_prefix(PREFIX).split("_")
	if p.size() != 2:
		return []
	var t: int = int(p[0])
	var m: int = int(p[1])
	var own_uygur: bool = order.find("uygur") == 0
	if own_uygur and t == 0:  # Serhan'sız ilk köy
		return [["meydan"], ["sur"], []][m] if m < 3 else []
	if t == _village(order):
		match m:
			0:
				return ["agabey", "cira"] if own_uygur else ["agabey", "meydan", "sur", "cira"]
			1:
				return ["baskin", "ates"]
			2:
				return ["dosek", "sofra"]
	if FIXED_BETWEEN.has([t, m]):
		return [FIXED_BETWEEN[[t, m]]]
	return []


## Oyuncunun bu destanda 3D bölümde yaşadığı olaylar resimle yeniden anlatılmaz: baskın, ateş başındaki haber ve sofra.
static func _untold(section: String, pages: Array) -> Array:
	if not section in ["baskin", "ates", "sofra"]:
		return pages
	var cfg := ConfigFile.new()
	if cfg.load("user://progress.cfg") != OK or not bool(cfg.get_value("raids", "sofra" if section == "sofra" else "uygur", false)):
		return pages
	return pages.filter(func(p: Array) -> bool: return p[0] == "On bir çentik")      # bu sahne 3D'de yok


## {bölüm: [[başlık, metin, görsel, seslendirme kaynağı], ...]}
static func _data() -> Dictionary:
	var en: bool = TranslationServer.get_locale().begins_with("en")
	var path: String = TEXT_PATH.replace(".txt", "_en.txt") if en else TEXT_PATH
	if not _cache.has(path):
		var StoryData = load("res://scripts/progression/story_data.gd")
		var d: Dictionary = StoryData.parse_file(path)
		for sec in d:
			for i in (d[sec] as Array).size():
				(d[sec][i] as Array).append("%s%s_%d" % [PREFIX, sec, i + 1])
		_cache[path] = d
	return _cache[path]
