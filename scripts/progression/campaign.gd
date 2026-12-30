extends RefCounted
## Destan modu: Başbuğluk Toyu maç zinciri (hikâye taslağı §7) ve kaydı.
##   7 turnuva: önce oyuncunun kendi boyu, sonra sabit sırayla diğer altı boy.
##   Her turnuva 4 maç: 3 öncü (10 puan) + Boy Şampiyonu (20 puan). Sonra final: Kara Tolun (30 puan, Ulu Zırh).
##   Toplam 29 maç. Kaybedilen maç tekrar oynanır.
##   Şampiyon yenilince: o boyun tamgası + teçhizatı açılır (her yerde, Efecan'ın kararı).
## Kayıt: user://progress.cfg
##   [campaign] active, tribe, t (turnuva 0..7; 7 = final), m (maç 0..3), beaten (boy id listesi), ending
##   [unlocks] <pusat id> = true      [progress] tamgas = yenilen şampiyon sayısı
##   [meta] seen_endings = ["A", "B", "C"]  (yeni destanda silinmez; A ve B görülünce Gizli Son yolu açılır)
## Kullanım: const Campaign := preload("res://scripts/progression/campaign.gd")
## Öncü adları kurgudur (tarihî kişi değildir). Şampiyonlar hikâye taslağı §7.3'ten.

const FriendStory := preload("res://scripts/progression/friend_story.gd")
const Achievements := preload("res://scripts/progression/achievements.gd")
const PROGRESS_PATH := "user://progress.cfg"
const MAP_SCENE := "res://scenes/main/campaign_map.tscn"
const STORY_SCENE := "res://scenes/main/story.tscn"
const MENU_SCENE := "res://scenes/main/main_menu.tscn"
const MATCH_SCENE := "res://scenes/main/match.tscn"
const TRIBE_SCENE := "res://scenes/main/tribe_select.tscn"
const Tribes := preload("res://scripts/progression/tribes.gd")
const Equipment := preload("res://scripts/equipment/equipment.gd")

## Kendi boyundan sonra gelen sabit sıra (oyuncunun boyu çıkarılır).
const ORDER := ["pecenek", "uygur", "kipcak", "hun", "karluk", "gokturk", "selcuklu"]
const TOURNAMENTS := 7
const MATCHES_PER := 4
const ONCU_POINTS := 10
const CHAMPION_POINTS := 20
const FINAL_POINTS := 30
## Raunt düzeni (Efecan, 2026-12-29): öncü ve şampiyon maçları 3 rauntluk; 2 raunt alan kazanır.
## Raunt başına puan buradan ayarlanır. Final (Kara Tolun) tek maç kalır, evreleri puana bağlı.
const ROUNDS_TO_WIN := 2
const ROUND_POINTS := {"oncu": 7, "champion": 10}
## Serbest maçta raunt başına puan.
const FREE_ROUND_POINTS := 10

## Şampiyonların okunabilir dövüş huyu: [huy id, adı, belirtisi, açığı] (enemy_ai.gd habit).
const HABITS := {
	"pecenek": ["dive", "Şahin inişi", "Havaya sıçrayıp tepeden iner", "İndiği an bir nefes açık kalır"],
	"uygur": ["wait", "Bekleyiş", "Yakında savunmada bekler, sen gelmezsen atılır", "Uzun savunur, dengesi erir: üstüne bas"],
	"kipcak": ["chain", "Üçlü akın", "Üç vuruşu art arda getirir", "Üçüncüden sonra soluklanır: o an vur"],
	"hun": ["charge", "Dağ vuruşu", "Kılıcı turuncu parlayınca dolu güç gelir", "Altından kaç; sonra ağır toparlanır"],
	"karluk": ["parry", "Kalkan gözü", "Art arda gelen üçüncü savuruşu savuşturur", "Arka arkaya vurma: sahte hamle yap ya da ara ver"],
	"gokturk": ["read", "Kurt gözü", "Tekrar ettiğin hamleyi çok çabuk okur", "Hamlelerini değiştir, aynı şeyi tekrarlama"],
	"selcuklu": ["edge", "Kenar uçuşu", "Kenar trambolinlerinden uçarak gelir", "İndiği an bir nefes açık kalır"],
}

## Boy -> şampiyon, tarzı, arena ve öncüler.
const INFO := {
	"pecenek": {"champion": "Kangar Alp", "style": "jumper", "style_text": "Sürekli zıplar, havadan saldırır",
		"arena": "Nehir geçidinde sallanan sal-davul", "oncu": ["Tonga", "Kür Arslan", "Yula"]},
	"uygur": {"champion": "Bitig Er", "style": "counter", "style_text": "Bekler, savunur, karşı saldırı yapar",
		"arena": "Turfan vahasında fenerli şehir meydanı", "oncu": ["Kutadmış", "Tokuz", "Sevinç Tegin"]},
	"kipcak": {"champion": "Kurtbay", "style": "aggressive", "style_text": "Saldırgan, ağır vuruşlar",
		"arena": "Taş heykellerin olduğu tepe", "oncu": ["Bolat", "Toktamış", "Ilbek"]},
	"hun": {"champion": "Dağbars", "style": "heavy", "style_text": "Yavaş ama çok güçlü",
		"arena": "Büyük atlı ordugâh", "oncu": ["Oktar", "Tarkan", "Barsbek"]},
	"karluk": {"champion": "Aybike", "style": "defender", "style_text": "Mükemmel savunma, açık vermesi zor",
		"arena": "Dağ geçidinde kale avlusu", "oncu": ["Kutluk Er", "Bilgesu", "Alpagu"]},
	"gokturk": {"champion": "Işbara Alp", "style": "balanced", "style_text": "Her şeyden biraz",
		"arena": "Ötüken'de yazıt taşları önü", "oncu": ["Erdem Alp", "Sungur", "Yaruk"]},
	"selcuklu": {"champion": "Ilgaz Bey", "style": "edge", "style_text": "Kenar trambolinlerinden ortaya uçarak saldırır",
		"arena": "Kervansaray avlusu", "oncu": ["Akkuş", "Doğan Er", "Sarıca"]},
}

## Turnuva sonrası hikâye sahnesi (story_data.gd anahtarı). 5. boydan sonra yalnız sessiz yol vardır (konuşma yok).
## Kadın karakterler (uzun saç, sakalsız). Öncü adları kurgudur.
const FEMALE_NAMES := ["Aybike", "Bilgesu", "Umay", "Künay"]
const AFTER_TOURNAMENT_STORY := {0: "ara_1", 1: "ara_2", 2: "ara_3", 3: "ara_4", 4: "yol_5", 5: "ara_5", 6: "ara_6"}

## Sahneler arası geçici bilgi (statik: sahne değişince kaybolmaz).
static var in_match: bool = false          # maç Destan'dan mı açıldı
static var choosing_tribe: bool = false    # kavim seçimi Destan için mi
static var story_id: String = ""           # gösterilecek hikâye
static var story_next: String = ""         # hikâyeden sonra açılacak sahne
static var from_map: bool = false          # teçhizat/antrenman ekranı haritadan mı açıldı
static var _input_block_until: int = 0     # ms: sahne geçişinden hemen sonra tuşlar yutulur


## Sahne değişirken art arda basılan tuşlar (Enter/Space/Esc/tık) yeni ekrana geçip
## onu da atlatmasın: kısa süre bütün girdi yok sayılır.
static func block_input(tree: SceneTree, sec: float = 0.5) -> void:
	_input_block_until = Time.get_ticks_msec() + int(sec * 1000.0)
	tree.root.gui_disable_input = true
	tree.create_timer(sec, true, false, true).timeout.connect(func() -> void:
		tree.root.gui_disable_input = false)


static func input_blocked() -> bool:
	return Time.get_ticks_msec() < _input_block_until


# ------------------------------------------------------------------ kayıt

## Kayıt dosyası bir karede yalnızca bir kez diskten okunur: harita ekranı her karede
## onlarca kez soruyordu (45 FPS). Her çağıran kendi ConfigFile kopyasını alır.
static var _cache_text := ""
static var _cache_frame := -1


static func _load() -> ConfigFile:
	var frame: int = Engine.get_process_frames()
	if frame != _cache_frame:
		_cache_text = FileAccess.get_file_as_string(PROGRESS_PATH) if FileAccess.file_exists(PROGRESS_PATH) else ""
		_cache_frame = frame
	var cfg := ConfigFile.new()
	if _cache_text != "":
		cfg.parse(_cache_text)
	return cfg


## Kayıt yazıldı: aynı karedeki sonraki okumalar diskten yapılsın.
static func _invalidate() -> void:
	_cache_frame = -1


static func is_active() -> bool:
	return bool(_load().get_value("campaign", "active", false))


static func is_finished() -> bool:
	return get_t() >= TOURNAMENTS + 1


static func get_t() -> int:
	return int(_load().get_value("campaign", "t", 0))


static func get_m() -> int:
	return int(_load().get_value("campaign", "m", 0))


static func get_beaten() -> Array:
	return Array(_load().get_value("campaign", "beaten", []))


static func get_ending() -> String:
	return str(_load().get_value("campaign", "ending", ""))


## Yeni destan: ilerleme, açılan pusatlar ve tamgalar sıfırlanır; kuşanılan pusatlar oba'ya döner.
static func start_new(tribe_id: String) -> void:
	var cfg := _load()
	for sec in ["campaign", "unlocks", "equipment", "choices", "raids"]:
		if cfg.has_section(sec):
			cfg.erase_section(sec)
	cfg.set_value("campaign", "active", true)
	cfg.set_value("campaign", "tribe", tribe_id)
	cfg.set_value("campaign", "t", 0)
	cfg.set_value("campaign", "m", 0)
	cfg.set_value("campaign", "beaten", [])
	cfg.set_value("progress", "tamgas", 0)
	cfg.set_value("player", "tribe", tribe_id)
	cfg.save(PROGRESS_PATH)
	_invalidate()


static func set_ending(ending: String) -> void:
	Achievements.unlock({"A": "son_destan", "B": "son_karanlik", "C": "son_gizli"}.get(ending, "son_destan"))
	var cfg := _load()
	cfg.set_value("campaign", "ending", ending)
	var seen: Array = Array(cfg.get_value("meta", "seen_endings", []))
	if not seen.has(ending):
		seen.append(ending)
	cfg.set_value("meta", "seen_endings", seen)
	cfg.save(PROGRESS_PATH)
	_invalidate()


static func seen_endings() -> Array:
	return Array(_load().get_value("meta", "seen_endings", []))


## Gizli Son yolu: Destan (A) ve Karanlık (B) sonlarının ikisi de görüldüyse açık.
static func secret_unlocked() -> bool:
	var seen := seen_endings()
	return seen.has("A") and seen.has("B")


# ------------------------------------------------------------------ sıra ve maçlar

static func player_tribe_id() -> String:
	var id: String = str(_load().get_value("campaign", "tribe", ""))
	return id if id != "" else Tribes.get_selected().id


## Bu destandaki 7 turnuvanın boy sırası.
static func tournament_order(own: String = "") -> Array:
	if own == "":
		own = player_tribe_id()
	var out: Array = [own]
	for id in ORDER:
		if id != own:
			out.append(id)
	return out


static func _t(text: String) -> String:
	return String(TranslationServer.translate(text))


## Bir maçın bilgileri (t: turnuva 0..6 ya da 7 = final, m: 0..3).
static func match_info(t: int, m: int) -> Dictionary:
	if t >= TOURNAMENTS:
		return {"kind": "final", "t": t, "m": 0, "tribe_id": "", "name": "Kara Tolun",
			"title": _t("Final — Kut Arenası"), "points": FINAL_POINTS, "style": "aggressive",
			"style_text": _t("Ulu Zırh: yalnız güçlü vuruşlar sayılır; 15 puandan sonra kara duman"), "level": 1.3}
	var tribe_id: String = tournament_order()[t]
	var info: Dictionary = INFO[tribe_id]
	var tribe := Tribes.get_by_id(tribe_id)
	var champ: bool = m == MATCHES_PER - 1
	var level: float = float(t * MATCHES_PER + m) / float(TOURNAMENTS * MATCHES_PER - 1)
	return {
		"kind": "champion" if champ else "oncu", "t": t, "m": m, "tribe_id": tribe_id,
		"name": info["champion"] if champ else info["oncu"][m],
		"title": "%s — %s" % [_t("%s Turnuvası") % _t(tribe.display_name if tribe else tribe_id),
			_t("Boy Şampiyonu") if champ else _t("%d. öncü") % (m + 1)],
		# Raunt başına puan; maç 3 rauntluk (ROUNDS_TO_WIN raunt alan kazanır).
		"points": int(ROUND_POINTS["champion" if champ else "oncu"]), "rounds": ROUNDS_TO_WIN,
		# Öncüler de boylarının dövüş tarzıyla dövüşür (her boy kendine özgü hissettirsin).
		"style": info["style"],
		"style_text": _t(info["style_text"]),
		"habit": str(HABITS[tribe_id][0]) if champ and HABITS.has(tribe_id) else "",
		"arena": _t(info["arena"]), "level": level,
	}


static func current_match() -> Dictionary:
	return match_info(get_t(), get_m())


## Maç kazanıldı: ilerler. Dönen sözlük: champion (yenilen boy id ya da ""), reward (pusat id),
## story (gösterilecek hikâye ya da ""), final (final kazanıldı mı).
static func record_win() -> Dictionary:
	var cfg := _load()
	var t: int = int(cfg.get_value("campaign", "t", 0))
	var m: int = int(cfg.get_value("campaign", "m", 0))
	var res := {"champion": "", "reward": "", "story": "", "final": false}
	if t >= TOURNAMENTS:
		res["final"] = true
		res["story"] = "final_win"
		cfg.set_value("campaign", "t", TOURNAMENTS + 1)
		cfg.save(PROGRESS_PATH)
		_invalidate()
		return res
	if m < MATCHES_PER - 1:
		cfg.set_value("campaign", "m", m + 1)
		cfg.save(PROGRESS_PATH)
		_invalidate()
		# Serhan ve arkadaşların maç arası kısa sahneleri.
		res["story"] = FriendStory.between(t, m, tournament_order(str(cfg.get_value("campaign", "tribe", ""))))
		return res
	# Şampiyon yenildi: tamga + pusat.
	var tribe_id: String = tournament_order(str(cfg.get_value("campaign", "tribe", "")))[t]
	var beaten: Array = Array(cfg.get_value("campaign", "beaten", []))
	if not beaten.has(tribe_id):
		beaten.append(tribe_id)
	cfg.set_value("campaign", "beaten", beaten)
	cfg.set_value("progress", "tamgas", beaten.size())
	var reward: String = reward_for(tribe_id)
	if reward != "":
		cfg.set_value("unlocks", reward, true)
	cfg.set_value("campaign", "t", t + 1)
	cfg.set_value("campaign", "m", 0)
	cfg.save(PROGRESS_PATH)
	_invalidate()
	res["champion"] = tribe_id
	res["reward"] = reward
	res["story"] = str(AFTER_TOURNAMENT_STORY.get(t, ""))
	if res["story"] == "yol_5" and FriendStory.merge("yol_5", [], tournament_order()).is_empty():
		res["story"] = ""  # İngilizcede arkadaş sahneleri henüz yok
	if t + 1 >= TOURNAMENTS and res["story"] == "":
		res["story"] = "ara_6"
	return res


## Boyun şampiyonunun armağan ettiği teçhizat.
static func reward_for(tribe_id: String) -> String:
	for r in Equipment.ALL:
		if str(r.tribe_id) == tribe_id:
			return str(r.id)
	return ""


# ------------------------------------------------------------------ yapay zekâ zorluğu

## Zorluk sıraya göre artar (rakip boya göre değil, §7.2). level: 0 (ilk öncü) .. 1 (son şampiyon).
## Pusat'ın gizli gücü (§7.6) de sırayla arttığı için zorluk eğrisi onu dengeler.
static func ai_settings(level: float, style: String) -> Dictionary:
	var l: float = clampf(level, 0.0, 1.4)
	var s := {
		"reaction_time": lerpf(0.45, 0.2, minf(l, 1.0)),
		"block_chance": lerpf(0.1, 0.5, l),
		"attack_cooldown": lerpf(1.3, 0.6, l),
		"charge_chance": lerpf(0.15, 0.45, l),
		"feint_chance": lerpf(0.05, 0.25, l),
		"jump_attack_chance": lerpf(0.05, 0.25, l),
		"counter_chance": lerpf(0.15, 0.6, l),
		"punish_chance": lerpf(0.2, 0.7, l),
		"parry_chance": lerpf(0.05, 0.4, l / 1.4),
		"guard_break_chance": lerpf(0.2, 0.7, l / 1.4),
		"move_chance": lerpf(0.12, 0.45, l / 1.4),
		"dodge_chance": lerpf(0.04, 0.22, l / 1.4),
	}
	match style:
		"jumper":
			s["jump_attack_chance"] += 0.35
		"counter":
			s["counter_chance"] += 0.3
			s["block_chance"] += 0.15
			s["attack_cooldown"] *= 1.25
		"aggressive":
			s["attack_cooldown"] *= 0.75
			s["charge_chance"] += 0.25
		"heavy":
			s["charge_chance"] += 0.35
			s["attack_cooldown"] *= 1.15
		"defender":
			s["block_chance"] += 0.25
			s["punish_chance"] += 0.2
		"balanced":
			for k in ["block_chance", "counter_chance", "feint_chance", "jump_attack_chance"]:
				s[k] += 0.05
		"edge":
			s["jump_attack_chance"] += 0.3
			s["feint_chance"] += 0.15
	for k in s:
		if k.ends_with("_chance"):
			s[k] = clampf(s[k], 0.0, 0.9)
	s["attack_cooldown"] = maxf(s["attack_cooldown"], 0.4)
	return s


static func apply_ai(ai: Object, settings: Dictionary) -> void:
	for k in settings:
		ai.set(k, settings[k])
