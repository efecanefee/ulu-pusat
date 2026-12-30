extends RefCounted
## Kavim listesi ve oyuncunun seçtiği kavmin kaydı (user://progress.cfg, [player] tribe).
## Kullanım: const Tribes := preload("res://scripts/progression/tribes.gd")
##           var t := Tribes.get_selected()   # seçilmemişse Göktürk
##           Tribes.save_selected("hun")

const TribeData := preload("res://scripts/progression/tribe_data.gd")
const PROGRESS_PATH := "user://progress.cfg"

const ALL := [
	preload("res://data/tribes/1_gokturk.tres"),
	preload("res://data/tribes/2_hun.tres"),
	preload("res://data/tribes/3_uygur.tres"),
	preload("res://data/tribes/4_kipcak.tres"),
	preload("res://data/tribes/5_pecenek.tres"),
	preload("res://data/tribes/6_karluk.tres"),
	preload("res://data/tribes/7_selcuklu.tres"),
]


static func get_by_id(id: String) -> TribeData:
	for r in ALL:
		var t := r as TribeData
		if t and t.id == id:
			return t
	return null


## Kayıtlı bir seçim var mı (yeni oyuncu ise false).
static func has_selection() -> bool:
	return get_by_id(_load_id()) != null


static func get_selected() -> TribeData:
	var t := get_by_id(_load_id())
	return t if t else (ALL[0] as TribeData)


static func save_selected(id: String) -> void:
	var cfg := ConfigFile.new()
	cfg.load(PROGRESS_PATH)  # Diğer bölümleri (antrenman ilerlemesi) koru.
	cfg.set_value("player", "tribe", id)
	cfg.save(PROGRESS_PATH)
	(load("res://scripts/progression/campaign.gd") as GDScript).call("_invalidate")  # Campaign'ın kare önbelleği


## Oyuncunun kavmi dışından rastgele bir rakip kavmi.
static func random_opponent(exclude_id: String) -> TribeData:
	var pool: Array[TribeData] = []
	for r in ALL:
		var t := r as TribeData
		if t and t.id != exclude_id:
			pool.append(t)
	return pool[randi() % pool.size()] if not pool.is_empty() else (ALL[0] as TribeData)


static func _load_id() -> String:
	var cfg := ConfigFile.new()
	if cfg.load(PROGRESS_PATH) != OK:
		return ""
	return str(cfg.get_value("player", "tribe", ""))
