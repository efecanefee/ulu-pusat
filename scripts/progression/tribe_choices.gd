extends RefCounted
## Her boyun şampiyonu yenilince bir seçim (Destan). Seçimler kaydedilir ve sonlarda "Yedi boyun hâli" sayfasını değiştirir.
## "a" = bağ kurmak / merhamet, "b" = güç / kendi yolu. Metinler taslaktır; Efecan değiştirebilir.
## Kaydı: user://progress.cfg [choices] <boy> = "a" | "b". Yeni destanda silinir.

const PROGRESS_PATH := "user://progress.cfg"

const BY_TRIBE := {
	"pecenek": {
		"q": "Kangar Alp yaralı akıncılarını nehrin öbür yakasına geçirmek için salını istiyor. Sal gidersen geç kalırsın.",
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
