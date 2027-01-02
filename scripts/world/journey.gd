extends RefCounted
## Yolda olanları köye taşır (sahne değişirken kaybolmasın diye static).

const ROAD := "res://scenes/world/caravan_road.tscn"
const CAMP := "res://scenes/world/camp.tscn"
const VILLAGE := "res://scenes/world/uygur_village.tscn"
const HUN := "res://scenes/world/hun_visit.tscn"
const TRAIL := "res://scenes/world/trail.tscn"
const HIDEOUT := "res://scenes/world/hideout.tscn"
const DUEL := "res://scenes/main/hideout_duel.tscn"
const CARAVAN_CLUE := "Bitig Er karşı duruşa geçince ona vurma: darben sana döner."

static var by_road: bool = false        # köye yoldan mı gelindi
static var helped: bool = false         # kervancıya yardım edildi mi
static var village: Dictionary = {}     # 2D talime gidip dönerken köyün durumu (move_errand.gd)
static var hun: Dictionary = {}         # 2D talime gidip dönerken Hun ordugâhının durumu (stallion_errand.gd)
static var raid_caught: bool = false    # baskında yakalanıldı mı (düelloyu etkiler)
static var raid_tracks: int = 0         # iz sürerken doğru okunan durak sayısı (0-3), baskının başlangıcını belirler
static var gate_answer: int = -1         # Efehan'ın kapıdaki sorusuna verilen cevap (0-2), maçtan sonra hatırlanır
static var raid_back: bool = false      # baskın kazanıldı, köyde anlatılacak


static func reset() -> void:
	by_road = false
	helped = false
	village = {}
	hun = {}
	raid_caught = false
	raid_back = false
	raid_tracks = 0
	gate_answer = -1


## Sığınak baskını daha önce kazanıldı mı (kayıtlı).
static func raid_won() -> bool:
	var cfg := ConfigFile.new()
	return cfg.load("user://progress.cfg") == OK and bool(cfg.get_value("raids", "uygur", false))


static func win_raid() -> void:
	var cfg := ConfigFile.new()
	cfg.load("user://progress.cfg")       # diğer bölümler kalsın
	cfg.set_value("raids", "uygur", true)
	cfg.save("user://progress.cfg")
	raid_back = true
	(load("res://scripts/progression/campaign.gd") as GDScript).call("_invalidate")


## Baskından sonraki sofra kuruldu mu (kayıtlı).
static func feast_done() -> bool:
	var cfg := ConfigFile.new()
	return cfg.load("user://progress.cfg") == OK and bool(cfg.get_value("raids", "sofra", false))


static func end_feast() -> void:
	var cfg := ConfigFile.new()
	cfg.load("user://progress.cfg")
	cfg.set_value("raids", "sofra", true)
	cfg.save("user://progress.cfg")
	(load("res://scripts/progression/campaign.gd") as GDScript).call("_invalidate")
