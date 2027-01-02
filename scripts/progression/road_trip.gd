extends RefCounted
## Boylar arası geçiş (Destan): şampiyon yenilince sırayla
##   1 ödül ekranı (reward_screen) → 2 canlı bozkır haritası, yolun ilk yarısı → 3 yolda geçen hikâye sayfaları →
##   4 haritanın ikinci yarısı, varış → 5 3D köyü olan boyda istenirse kervan yolu ve köy → turnuva haritası.
## Hikâye metni değişmez; var olan sahnenin sayfaları üçe bölünür: "gidis" (yola çıkmadan), "yol", "varis".
## Yolun gidişi, hava ve gün sayısı aşağıdaki sabitlerden ayarlanır.

const Campaign := preload("res://scripts/progression/campaign.gd")
const StoryData := preload("res://scripts/progression/story_data.gd")
const FriendStory := preload("res://scripts/progression/friend_story.gd")
const Tribes := preload("res://scripts/progression/tribes.gd")

const REWARD_SCENE := "res://scenes/main/reward.tscn"
const STEPPE_SCENE := "res://scenes/world/steppe_map.tscn"
const ROAD_SCENE := "res://scenes/world/caravan_road.tscn"
const ROADS_PATH := "res://data/harita/yollar.json"

## Yeni geçişin açık olduğu varışlar. Listeden çıkarılan varışta eski akış sürer.
const OPEN := ["pecenek", "uygur", "kipcak", "hun", "karluk", "gokturk", "selcuklu", "kut"]
## 3D köyü (ve oraya giden 3D yolu) hazır olan boylar.
const VILLAGES := {"uygur": ROAD_SCENE}
## Kaçıncı turnuvadan sonra hangi mevsimde yola çıkılır.
const SEASONS := ["Bahar sonu", "Yaz başı", "Yaz ortası", "Yaz sonu", "Güz", "Güz sonu", "Kış başı"]
## Bir toy (turnuva) ve ardındaki dinlenme kaç gün sürer: toplam gün sayısına katılır.
const TOY_DAYS := 5
## Haritada dönen her gece ve gündüz kaç güne sayılır: bütün yolculuk bahardan kışa birkaç ay eder.
const STRETCH := 5
## Yol, hikâye sayfaları için kaçta kaçında bölünür.
const HALF := 0.45
## Kut yolunda kamp, arenadan önceki son gecedir.
const HALF_KUT := 0.74
## Yolun adı geçen yerleri [yolun kaçta kaçında, ad] ve havası [tür, başı, sonu].
const LEGS := {
	"gokturk>kut": {"yer": [[0.0, "Ötüken sırtları"], [0.34, "Buz dağlarının eteği"], [0.72, "Kara dumanın altı"]], "hava": [["yagmur", 0.22, 0.66]]},
	"gokturk>pecenek": {"yer": [[0.0, "Ötüken sırtları"], [0.14, "Gök göl"], [0.34, "Güney bozkırı"], [0.86, "Irmak kıyısı"]], "hava": [["yagmur", 0.60, 0.76]]},
	"gokturk>selcuklu": {"yer": [[0.0, "Ötüken sırtları"], [0.34, "Gök göl"], [0.66, "Horasan yolu"]], "hava": [["yagmur", 0.18, 0.36], ["kum", 0.76, 0.94]]},
	"hun>gokturk": {"yer": [[0.0, "Yılkı otlakları"], [0.18, "Kuzey bozkırı"], [0.42, "Buz dağlarının eteği"], [0.76, "Ötüken yolu"]], "hava": [["yagmur", 0.56, 0.74]]},
	"hun>karluk": {"yer": [[0.0, "Yılkı otlakları"], [0.30, "Kuzey bozkırı"], [0.74, "Karluk geçidi"]], "hava": [["yagmur", 0.58, 0.80]]},
	"hun>pecenek": {"yer": [[0.0, "Yılkı otlakları"], [0.22, "Batı bozkırı"], [0.54, "Sığ geçit"], [0.68, "Irmak boyunca güneye"]], "hava": [["yagmur", 0.24, 0.38]]},
	"karluk>gokturk": {"yer": [[0.0, "Karluk geçidi"], [0.20, "Buz dağlarının eteği"], [0.62, "Ötüken yolu"]], "hava": [["yagmur", 0.60, 0.80]]},
	"karluk>pecenek": {"yer": [[0.0, "Karluk geçidi"], [0.14, "Irmağın gözesi"], [0.36, "Irmak boyunca güneye"]], "hava": [["yagmur", 0.22, 0.38]]},
	"karluk>selcuklu": {"yer": [[0.0, "Karluk geçidi"], [0.12, "Buz dağlarının eteği"], [0.45, "Ötüken sırtları"], [0.64, "Gök göl"], [0.84, "Horasan yolu"]], "hava": [["yagmur", 0.16, 0.34], ["kum", 0.86, 0.97]]},
	"kipcak>hun": {"yer": [[0.0, "Balballı tepeler"], [0.30, "Batı bozkırı"], [0.68, "Yılkı otlakları"]], "hava": [["yagmur", 0.64, 0.84]]},
	"kipcak>karluk": {"yer": [[0.0, "Balballı tepeler"], [0.28, "Yılkı otlakları"], [0.50, "Kuzey bozkırı"], [0.84, "Karluk geçidi"]], "hava": [["yagmur", 0.60, 0.78]]},
	"kipcak>pecenek": {"yer": [[0.0, "Balballı tepeler"], [0.12, "Batı bozkırı"], [0.38, "Sığ geçit"], [0.54, "Irmak boyunca güneye"]], "hava": [["yagmur", 0.18, 0.35]]},
	"pecenek>kipcak": {"yer": [[0.0, "Irmak boyunca kuzeye"], [0.52, "Sığ geçit"], [0.68, "Batı bozkırı"]], "hava": [["yagmur", 0.14, 0.32]]},
	"pecenek>uygur": {"yer": [[0.0, "Irmak boyunca kuzeye"], [0.42, "Tepelerin eteği"], [0.74, "Turfan çölü"]], "hava": [["yagmur", 0.20, 0.37], ["kum", 0.76, 0.95]]},
	"selcuklu>kut": {"yer": [[0.0, "Horasan yolu"], [0.17, "Gök göl"], [0.34, "Ötüken sırtları"], [0.74, "Kara dumanın altı"]], "hava": [["yagmur", 0.36, 0.70]]},
	"selcuklu>pecenek": {"yer": [[0.0, "Horasan yolu"], [0.18, "Güney bozkırı"], [0.84, "Irmak kıyısı"]], "hava": [["kum", 0.05, 0.16], ["yagmur", 0.58, 0.74]]},
	"uygur>hun": {"yer": [[0.0, "Turfan çölü"], [0.27, "Sığ geçit"], [0.44, "Batı bozkırı"], [0.78, "Yılkı otlakları"]], "hava": [["kum", 0.05, 0.20], ["yagmur", 0.62, 0.78]]},
	"uygur>kipcak": {"yer": [[0.0, "Turfan çölü"], [0.38, "Sığ geçit"], [0.56, "Batı bozkırı"]], "hava": [["kum", 0.06, 0.26], ["yagmur", 0.66, 0.84]]},
	"uygur>pecenek": {"yer": [[0.0, "Turfan çölü"], [0.32, "Tepelerin eteği"], [0.60, "Irmak boyunca güneye"]], "hava": [["kum", 0.05, 0.24], ["yagmur", 0.64, 0.82]]},
}
## Hikâyede sabahı sisli olan yolculuklar (yoldaki adam, bozkurt): ikinci yarı sisle açılır.
const MISTY := [2, 5]
## Yola çıkmadan okunan sayfalar: sahnenin kendi sayfalarından ilk kaçı.
const BEFORE := {"ara_1": 1, "ara_4": 3, "ara_6": 5}
const LEAVING := ["tug_nobeti", "cikan_susar", "emanet", "yedi_tug"]
const ARRIVING := ["firtina", "karsilama", "kapi"]

static var from_id: String = ""
static var to_id: String = ""
static var reward: String = ""
static var story: String = ""
static var t: int = 0                  # yenilen şampiyonun turnuvası (0..6)
static var half: int = 0               # haritanın hangi yarısı
static var in_3d: bool = false         # 3D yola Destan'dan mı girildi
static var _part: String = ""          # hikâye ekranının göstereceği bölüm

static var _roads: Dictionary = {}


## Maç kazanılınca çağrılır. false: bu varış için yeni geçiş kapalı, eski akış sürsün.
static func begin(tree: SceneTree, result: Dictionary) -> bool:
	var champ: String = str(result.get("champion", ""))
	if champ == "":
		return false
	var order: Array = Campaign.tournament_order()
	var at: int = order.find(champ)
	var next: String = str(order[at + 1]) if at + 1 < order.size() else "kut"
	if not next in OPEN:
		return false
	from_id = champ
	to_id = next
	reward = str(result.get("reward", ""))
	story = str(result.get("story", ""))
	t = at
	half = 0
	in_3d = false
	tree.change_scene_to_file(REWARD_SCENE)
	return true


static func after_reward(tree: SceneTree) -> void:
	half = 0
	_tell(tree, "gidis", STEPPE_SCENE)


## Haritanın ilk yarısı bitti. false: yolda anlatılacak sayfa yok, harita hiç kesilmeden sürsün.
static func after_half(tree: SceneTree) -> bool:
	half = 1
	if pages_of("yol").is_empty():
		return false
	_tell(tree, "yol", STEPPE_SCENE)
	return true


static func has_village() -> bool:
	return VILLAGES.has(to_id)


## Varış: ride = 3D yoldan git; değilse varış sayfaları okunur ve turnuva haritası açılır.
static func arrive(tree: SceneTree, ride: bool) -> void:
	if ride and has_village():
		in_3d = true
		(load("res://scripts/world/world_loader.gd") as GDScript).call("open", tree, VILLAGES[to_id], "Kervan yoluna çıkılıyor")
		return
	_tell(tree, "varis", Campaign.MAP_SCENE)


## 3D bölümlerin çıkışı: Destan'dan gelindiyse turnuva haritası, yoksa ana menü.
static func leave_3d(tree: SceneTree) -> void:
	var home: bool = not in_3d or not Campaign.is_active()
	in_3d = false
	tree.change_scene_to_file(Campaign.MENU_SCENE if home else Campaign.MAP_SCENE)


static func _tell(tree: SceneTree, part: String, next: String) -> void:
	Campaign.block_input(tree, 0.4)
	if story == "" or pages_of(part).is_empty():
		tree.change_scene_to_file(next)
		return
	_part = part
	Campaign.story_id = story
	Campaign.story_next = next
	tree.change_scene_to_file(Campaign.STORY_SCENE)


# ------------------------------------------------------------------ hikâye sayfaları

static func pages_of(part: String) -> Array:
	if story == "":
		return []
	return _cut(FriendStory.merge(story, StoryData.get_scene(story), Campaign.tournament_order()), part)


## Hikâye ekranı sayfaları (ses numaraları verildikten sonra) buradan geçirir; geçiş dışında hepsi aynen döner.
static func take(pages: Array) -> Array:
	var part: String = _part
	_part = ""
	return pages if part == "" else _cut(pages, part)


static func _section(page: Array) -> String:
	var key: String = str(page[3]) if page.size() > 3 else ""
	if not key.begins_with(FriendStory.PREFIX):
		return ""
	key = key.trim_prefix(FriendStory.PREFIX)
	return key.substr(0, key.rfind("_"))


static func _cut(pages: Array, part: String) -> Array:
	var a: int = 0
	var own: int = 0
	var most: int = int(BEFORE.get(story, 0))
	while a < pages.size():
		var s: String = _section(pages[a])
		if s == "" and own < most:
			own += 1
		elif not s in LEAVING:
			break
		a += 1
	var b: int = a
	while b < pages.size() and not _section(pages[b]) in ARRIVING:
		b += 1
	match part:
		"gidis":
			return pages.slice(0, a)
		"yol":
			return pages.slice(a, b)
	return pages.slice(b)


# ------------------------------------------------------------------ yol ve günler

static func _data() -> Dictionary:
	if _roads.is_empty():
		_roads = JSON.parse_string(FileAccess.get_file_as_string(ROADS_PATH))
	return _roads


## Boyun haritadaki yeri (x doğu, y güney).
static func place(id: String) -> Vector2:
	var p: Array = _data()["yerler"][id]
	return Vector2(p[0], p[1])


static func road(a: String, b: String) -> PackedVector2Array:
	var all: Dictionary = _data()["yollar"]
	var out := PackedVector2Array()
	for p: Array in all.get("%s>%s" % [a, b], []):
		out.append(Vector2(p[0], p[1]))
	if out.is_empty():
		out = PackedVector2Array([place(a), place(b)])
	return out


## Yolun haritada kaç kez gün dönümü gördüğü (gerçek gün sayısı: STRETCH katı).
static func days(a: String, b: String) -> int:
	var line := road(a, b)
	var long: float = 0.0
	for i in line.size() - 1:
		long += line[i].distance_to(line[i + 1])
	return clampi(roundi(4.0 + (long - 60.0) / 40.0), 4, 6)


## Bu yola çıkıldığı sabah, ilk obadan beri kaçıncı gün.
static func first_day() -> int:
	var order: Array = Campaign.tournament_order()
	var n: int = 1 + TOY_DAYS
	for i in t:
		n += days(order[i], order[i + 1]) * STRETCH + TOY_DAYS
	return n


static func season() -> int:
	return clampi(t, 0, SEASONS.size() - 1)


static func leg() -> Dictionary:
	return LEGS.get("%s>%s" % [from_id, to_id], {"yer": [], "hava": []})


## Yolun havası: bölgenin havasına hikâyenin istediği sis ve kum eklenir.
static func weather() -> Array:
	var out: Array = (leg()["hava"] as Array).duplicate()
	if t in MISTY:
		out.append(["sis", HALF - 0.06, HALF + 0.11])
	if to_id != "uygur" and from_id != "uygur" and not pages_of("varis").is_empty() and _section(pages_of("varis")[0]) == "firtina":
		out.append(["kum", 0.76, 0.95])
	return out


static func half_at() -> float:
	return HALF_KUT if to_id == "kut" else HALF


## Serhan: ilk yolculukta yolda katılır, Kut'tan önceki son geceden sonra arkada kalır.
static func friend_rides() -> bool:
	return half == 1 if t == 0 else not (to_id == "kut" and half == 1)


static func name_of(id: String) -> String:
	var tribe := Tribes.get_by_id(id)
	return str(tribe.display_name) if tribe else "Kut Arenası"
