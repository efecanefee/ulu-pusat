extends RefCounted
## Hareket keşfi: 3D köyde öğrenilen boy hareketleri (Efecan seçti, 2026-12-30).
## Öğrenilen hareket maçta güç vermez; yalnızca tanıdık işareti ve zayıf an parıltısını açar (move_signs.gd).
## Kayıt: user://progress.cfg  [moves] <hareket> = true. Yeni destanda silinmez: bilen oyuncudur.
## Yeni bir hareket eklemek için PAGES'e sayfasını yaz, move_trial.gd'ye talimini ekle.

const PROGRESS_PATH := "user://progress.cfg"
const TRIAL_SCENE := "res://scenes/main/move_trial.tscn"

## Kâtip'in defterindeki sayfalar.
const PAGES := {
	"yan_kayis": {
		"tribe": "uygur",
		"title": "Yan Kayış",
		"does": "Sen vururken yana kayar. O an kılıç ona değmez. Arkanda biter.",
		"weak": "Kayışı bitince kısa bir an ne vurabilir ne savunabilir.",
		"answer": "Önce boşa vur, kaysın. Sonra hemen dön ve vur.",
		"note": "Maçta mavi dönen ok: kayabilir. Altın yıldızlar: açık, vur.",
	},
	"karsi_durus": {                       # Bitig Er'in özel gücü: sığınak baskınındaki tuğcu anlatır
		"tribe": "",
		"title": "Karşı Duruş",
		"does": "Bitig Er mavi ışıkla bekler. Yarım vurursan yana kayar, seni sersemletir.",
		"weak": "Tam gerilmiş vuruş duruşunu bozar.",
		"answer": "Ya sonuna kadar ger ya da hiç vurma, duruşu bitene kadar bekle.",
		"note": "Bunu kafesten çıkardığın tuğcu anlattı.",
	},
}

static var trial: String = "yan_kayis"     # açılacak talim
static var just_learned: String = ""       # köye dönünce gösterilecek sayfa


static func is_learned(kind: String) -> bool:
	var cfg := ConfigFile.new()
	return cfg.load(PROGRESS_PATH) == OK and bool(cfg.get_value("moves", kind, false))


static func learn(kind: String) -> void:
	var cfg := ConfigFile.new()
	cfg.load(PROGRESS_PATH)                 # diğer bölümler kalsın
	cfg.set_value("moves", kind, true)
	cfg.save(PROGRESS_PATH)
	just_learned = kind
	(load("res://scripts/progression/campaign.gd") as GDScript).call("_invalidate")
