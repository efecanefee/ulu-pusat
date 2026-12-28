extends RefCounted
## Teçhizat listesi ("pusat" yalnızca efsanevi kılıç), kuşanılan ve açılan teçhizat (user://progress.cfg).
##   [equipment] armor / hilt / helmet = kuşanılan pusatın id'si
##   [unlocks]   <id> = true            (Aşama 8: Boy Şampiyonu yenilince açılır)
##   [progress]  tamgas = kazanılan tamga sayısı (Pusat'ın gizli gücü için)
## Aşama 8'e kadar prototipte bütün pusatlar açıktır (PROTOTYPE_ALL_UNLOCKED).

const EquipmentData := preload("res://scripts/equipment/equipment_data.gd")
const PROGRESS_PATH := "user://progress.cfg"
## Test için true yap: bütün teçhizat açılır. Oyunda false: şampiyon yenilince açılır.
const PROTOTYPE_ALL_UNLOCKED := false

const ALL := [
	preload("res://data/equipment/0_oba_zirh.tres"),
	preload("res://data/equipment/0_oba_kabza.tres"),
	preload("res://data/equipment/0_oba_migfer.tres"),
	preload("res://data/equipment/1_pecenek_deri_zirh.tres"),
	preload("res://data/equipment/2_hun_pullu_zirh.tres"),
	preload("res://data/equipment/3_uygur_hafif_kabza.tres"),
	preload("res://data/equipment/4_karluk_agir_kabza.tres"),
	preload("res://data/equipment/5_gokturk_kurt_migfer.tres"),
	preload("res://data/equipment/6_kipcak_maske_migfer.tres"),
	preload("res://data/equipment/7_selcuklu_cakir_migfer.tres"),
]
const SLOT_KEYS := ["armor", "hilt", "helmet"]
const SLOT_NAMES := ["Zırh", "Kabza", "Miğfer"]
const DEFAULTS := ["oba_zirh", "oba_kabza", "oba_migfer"]


static func get_by_id(id: String) -> EquipmentData:
	for r in ALL:
		var e := r as EquipmentData
		if e and e.id == id:
			return e
	return null


## Bir boyun teçhizatı (şampiyonu yenince açılan parçalar).
static func items_of_tribe(tribe_id: String) -> Array:
	var out: Array = []
	for r in ALL:
		var e := r as EquipmentData
		if e and e.tribe_id == tribe_id:
			out.append(e)
	return out


static func items_for_slot(slot: int) -> Array:
	var out: Array = []
	for r in ALL:
		var e := r as EquipmentData
		if e and int(e.slot) == slot:
			out.append(e)
	return out


static func is_unlocked(id: String) -> bool:
	var e := get_by_id(id)
	if e == null:
		return false
	if e.tribe_id == "" or PROTOTYPE_ALL_UNLOCKED:
		return true
	var cfg := _load()
	return bool(cfg.get_value("unlocks", id, false))


static func get_equipped(slot: int) -> EquipmentData:
	var cfg := _load()
	var id: String = str(cfg.get_value("equipment", SLOT_KEYS[slot], DEFAULTS[slot]))
	var e := get_by_id(id)
	if e == null or int(e.slot) != slot or not is_unlocked(id):
		e = get_by_id(DEFAULTS[slot])
	return e


## Kuşanılan üç pusat (zırh, kabza, miğfer).
static func get_equipped_items() -> Array:
	return [get_equipped(0), get_equipped(1), get_equipped(2)]


static func equip(item: EquipmentData) -> void:
	var cfg := _load()
	cfg.set_value("equipment", SLOT_KEYS[int(item.slot)], item.id)
	cfg.save(PROGRESS_PATH)
	(load("res://scripts/progression/campaign.gd") as GDScript).call("_invalidate")  # Campaign'ın kare önbelleği


static func get_tamga_count() -> int:
	return int(_load().get_value("progress", "tamgas", 0))


static func _load() -> ConfigFile:
	var cfg := ConfigFile.new()
	cfg.load(PROGRESS_PATH)
	return cfg
