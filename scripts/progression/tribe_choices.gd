extends RefCounted
## Her boyun şampiyonu yenilince bir seçim (Destan). Seçimler kaydedilir ve sonlarda "Yedi boyun hâli" sayfasını değiştirir.
## "a" = bağ kurmak / merhamet, "b" = güç / kendi yolu. Metinler taslaktır; Efecan değiştirebilir.
## Kaydı: user://progress.cfg [choices] <boy> = "a" | "b". Yeni destanda silinir.

const PROGRESS_PATH := "user://progress.cfg"

const BY_TRIBE := {
	"pecenek": {
		"q": "Kangar Alp yaralı akıncılarını nehrin öbür yakasına geçirmek için salını istiyor. Sal giderse geç kalırsın.",
		"a": "Salı ver, akıncılar geçsin",
		"b": "Salı al, yola devam et",
		"end_a": "Peçenek akıncıları nehri her geçişte Kayra'nın adını anar.",
		"end_b": "Peçenekler Kayra'yı hızlı biri olarak hatırlar; adını anmazlar.",
	},
	"uygur": {
		"q": "Bitig Er, turnuvayı deftere yazmak istiyor. Kayra'nın öfkesini de mi yazsın, yalnızca zaferini mi?",
		"a": "Öfkemi de yaz, eksik kalmasın",
		"b": "Yalnızca zaferi yaz",
		"end_a": "Turfan'daki defterde Kayra'nın öfkesi de yazılıdır; okuyanlar ondan ders alır.",
		"end_b": "Uygur defterinde parlak bir zafer yazılıdır. Gerisi unutulur.",
	},
	"kipcak": {
		"q": "Yenilen Kurtbay'ın maskesi yerde. Kıpçak töresinde yenenin hakkıdır.",
		"a": "Maskeyi ona geri ver",
		"b": "Maskeyi al, töre böyle",
		"end_a": "Kurtbay maskesini yeniden takar ve Kıpçak tepesinde bir balbal Kayra için dikilir.",
		"end_b": "Kurtbay'ın maskesi Kayra'nın çadırında asılı kalır. Kıpçaklar susar.",
	},
	"hun": {
		"q": "Dağbars, ordugâhın atlarını Kayra'nın yoluna katmak istiyor. Kabul edersen Hunlar sana bağlanır.",
		"a": "Atları obasına geri gönder",
		"b": "Atları al, ordu büyüsün",
		"end_a": "Hun atları otlaklarında kalır; Dağbars kendi yolunu kendi seçer.",
		"end_b": "Hun atlıları Ulu Başbuğ'un ordusunun önünde yürür. Dağbars bunu hiç sevmez.",
	},
	"karluk": {
		"q": "Aybike kale kapısını açtı. Kale avlusunda Demir Ordu'dan kaçmış bir esir saklanıyor.",
		"a": "Esiri koru, ona yol ver",
		"b": "Esiri sorgula, bilgi al",
		"end_a": "Kaçan esir obasına döner ve Demir Ordu'nun ilk zincirsiz askeri olur.",
		"end_b": "Esirden alınan bilgi işe yarar. Ama Aybike kale kapısını bir daha açmaz.",
	},
	"gokturk": {
		"q": "Işbara Alp, yazıt taşına adının kazınmasını öneriyor. Taş bin yıl kalır.",
		"a": "Taşa Umay'ın adını kazı",
		"b": "Taşa kendi adımı kazı",
		"end_a": "Ötüken'deki taşta Umay'ın adı yazılıdır. Kayra'nınki yazılı değildir.",
		"end_b": "Ötüken'deki taşta Kayra'nın adı yazılıdır. Rüzgâr onu yavaş yavaş siler.",
	},
	"selcuklu": {
		"q": "Ilgaz Bey, kervanın en hızlı atını sana vermek istiyor. Atın sahibi yaşlı bir kervancı.",
		"a": "Atı kervancıya bırak",
		"b": "Atı al, Kut Arenası beklemez",
		"end_a": "Yaşlı kervancı yolunu sürer ve her handa Kayra'nın hikâyesini anlatır.",
		"end_b": "Kayra Kut Arenası'na erken varır. Yaşlı kervancı yolda kalır.",
	},
}


## Seçimlerin maçlardaki küçük etkisi (Destan'da, seçimden sonraki bütün maçlarda): [anahtar, çarpan, açıklama].
## Oyuncu tarafı: dodge_cd, speed, charge, my_drain, strength, parry, regen, poise, rearm. Rakip: foe_drain, ai_learn, ai_cool, ai_feint.
const EFFECTS := {
	"pecenek": {"a": ["dodge_cd", 0.75, "Akıncılar kaçmayı öğretti: alçak kaçış daha sık"],
		"b": ["speed", 1.07, "Yolun kısaldı: biraz daha hızlı koşarsın"]},
	"uygur": {"a": ["ai_learn", 0.8, "Öfkeni biliyorsun: rakipler seni daha geç okur"],
		"b": ["charge", 0.88, "Zafer hırsı: güçlü vuruşun daha çabuk dolar"]},
	# 2027-01-01: savunma artık erimiyor; Kıpçak seçimleri başka bir şeye bağlandı.
	"kipcak": {"a": ["ai_learn", 0.85, "Balbalın gölgesi: rakipler seni daha geç okur"],
		"b": ["ai_cool", 1.06, "Maskenin korkusu: rakipler biraz daha çekingen saldırır"]},
	"hun": {"a": ["ai_cool", 1.08, "Dağbars'ın saygısı: rakipler biraz daha temkinli saldırır"],
		"b": ["strength", 1.08, "Hun atlıları arkanda: güçlü vuruşun biraz daha sert"]},
	"karluk": {"a": ["parry", 1.25, "Zincirsiz asker: savuşturma anın daha geniş"],
		"b": ["ai_feint", 0.6, "Esirin bilgisi: rakipler daha az sahte hamle yapar"]},
	"gokturk": {"a": ["regen", 1.2, "Umay'ın adı: dengen daha çabuk toplanır"],
		"b": ["poise", 1.1, "Taştaki ad: denge çubuğun biraz daha uzun"]},
	"selcuklu": {"a": ["rearm", 0.8, "Kervancının duası: savuşturmayı daha çabuk yeniden denersin"],
		"b": ["speed", 1.05, "Erken varış: biraz daha hızlı koşarsın"]},
}


static func effect_text(tribe_id: String, pick: String) -> String:
	if not EFFECTS.has(tribe_id) or not (EFFECTS[tribe_id] as Dictionary).has(pick):
		return ""
	return str(EFFECTS[tribe_id][pick][2])


static func _active_effects() -> Array:
	var out: Array = []
	var cfg := ConfigFile.new()
	if cfg.load(PROGRESS_PATH) != OK or not cfg.has_section("choices"):
		return out
	for tid in cfg.get_section_keys("choices"):
		var pick: String = str(cfg.get_value("choices", tid, ""))
		if EFFECTS.has(tid) and (EFFECTS[tid] as Dictionary).has(pick):
			out.append(EFFECTS[tid][pick])
	return out


## Maç başında bir kez: oyuncuya ve rakibin dövüşçüsüne seçim etkileri.
static func apply_fighters(player: Node, enemy: Node) -> void:
	for e in _active_effects():
		var k: String = str(e[0])
		var m: float = float(e[1])
		var sw: Object = player.get("sword")
		match k:
			"dodge_cd": player.set("dodge_cooldown_mult", float(player.get("dodge_cooldown_mult")) * m)
			"speed": player.set("max_ground_speed", float(player.get("max_ground_speed")) * m)
			"charge":
				if sw: sw.set("charge_full_time", float(sw.get("charge_full_time")) * m)
			"strength":
				if sw: sw.set("charged_strength_mult", float(sw.get("charged_strength_mult")) * m)
			"my_drain": player.set("guard_drain", float(player.get("guard_drain")) * m)
			"foe_drain": enemy.set("guard_drain", float(enemy.get("guard_drain")) * m)
			"parry": player.set("parry_window", float(player.get("parry_window")) * m)
			"regen": player.set("guard_regen", float(player.get("guard_regen")) * m)
			"poise":
				player.set("max_poise", float(player.get("max_poise")) * m)
				player.set("poise", float(player.get("max_poise")))
			"rearm": player.set("parry_rearm_time", float(player.get("parry_rearm_time")) * m)


## Her yapay zekâ ayarından sonra (öfke evresi de yeniden ayarlar).
static func apply_ai(ai: Object) -> void:
	for e in _active_effects():
		var m: float = float(e[1])
		match str(e[0]):
			"ai_learn": ai.set("learn_rate", float(ai.get("learn_rate")) * m)
			"ai_cool": ai.set("attack_cooldown", float(ai.get("attack_cooldown")) * m)
			"ai_feint": ai.set("feint_chance", float(ai.get("feint_chance")) * m)


static func has_choice(tribe_id: String) -> bool:
	return BY_TRIBE.has(tribe_id)


static func get_choice(tribe_id: String) -> String:
	var cfg := ConfigFile.new()
	cfg.load(PROGRESS_PATH)
	return str(cfg.get_value("choices", tribe_id, ""))


static func set_choice(tribe_id: String, pick: String) -> void:
	var cfg := ConfigFile.new()
	cfg.load(PROGRESS_PATH)
	cfg.set_value("choices", tribe_id, pick)
	cfg.save(PROGRESS_PATH)
	(load("res://scripts/progression/campaign.gd") as GDScript).call("_invalidate")  # Campaign'ın kare önbelleği


static func clear_all() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(PROGRESS_PATH) != OK:
		return
	if cfg.has_section("choices"):
		cfg.erase_section("choices")
		cfg.save(PROGRESS_PATH)
		(load("res://scripts/progression/campaign.gd") as GDScript).call("_invalidate")  # Campaign'ın kare önbelleği


## Kaç boyla bağ kuruldu ("a" seçimi).
static func bond_count() -> int:
	var n := 0
	for t in BY_TRIBE:
		if get_choice(t) == "a":
			n += 1
	return n


## Sonların sonuna eklenen sayfa: [başlık, metin, görsel]. Hiç seçim yoksa boş.
static func epilogue_page(order: Array) -> Array:
	var lines: PackedStringArray = []
	for t in order:
		var c: String = get_choice(str(t))
		if c == "" or not BY_TRIBE.has(t):
			continue
		lines.append(str(TranslationServer.translate(str(BY_TRIBE[t]["end_" + c]))))
	if lines.is_empty():
		return []
	var n: int = bond_count()
	var close: String
	if n >= 5:
		close = "Ozan: Yedi boy, Kayra'yı bir başbuğ olarak değil, bir yoldaş olarak hatırladı."
	elif n >= 3:
		close = "Ozan: Kimi boy onu sevdi, kimi ondan korktu. Bozkır ikisini de unutmadı."
	else:
		close = "Ozan: Boylar Kayra'nın gücünü hatırladı. Yüzünü hatırlayan pek olmadı."
	lines.append(str(TranslationServer.translate(close)))
	return [str(TranslationServer.translate("Yedi boyun hâli")), "\n\n".join(lines), "ozan"]
