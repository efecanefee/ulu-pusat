extends RefCounted
## Maç konuşmaları (Destan): rakip maç başında, maç ortasında ve sonunda bir cümle söyler; Kayra yanıt verir.
## Metinler taslaktır; Efecan değiştirebilir. İngilizceleri data/lang/en.txt'te (aynı Türkçe satır = anahtar).
## Anahtarlar: start (geri sayımda), mid (biri maçın yarısına gelince), lose (rakip kaybedince), win (rakip kazanınca).
## "kayra_*" satırları Kayra'nın yanıtıdır.

const CHAMPIONS := {
	"pecenek": {
		"start": "Sal sallanır, ayak kayar. Nehir kimin yanında, göreceğiz.",
		"kayra_start": "Ben nehirle değil, seninle dövüşmeye geldim Kangar Alp.",
		"mid": "Havada bile dengedesin. Bunu kim öğretti sana?",
		"lose": "Al tamgamızı. Akıncının sözü tek olur.",
		"win": "Suya düşen kalkar, Kayra. Yine gel.",
	},
	"uygur": {
		"start": "Kılıç acele eder, kalem bekler. Ben beklerim.",
		"kayra_start": "Bekledikçe Umay uzaklaşıyor, Bitig Er.",
		"mid": "Vuruşlarında bir öfke var. Öfke iz bırakır.",
		"lose": "Yazılacak bir şey gördüm bugün. Adını deftere geçireceğim.",
		"win": "Sabırsızlık, en eski düşman.",
	},
	"kipcak": {
		"start": "Balballar seni izliyor. Utandırma onları.",
		"kayra_start": "Taşlar konuşmaz Kurtbay. Ben konuşurum.",
		"mid": "Hah! Sonunda bir dövüş!",
		"lose": "Yüzümdeki maske düştü, alnım açık. Tamga senin.",
		"win": "Bozkır yumuşakları sevmez.",
	},
	"hun": {
		"start": "Ordugâhta herkes bir kez düşer. İkincisinde kalkan, alp olur.",
		"kayra_start": "Ben ilkinde kalkarım Dağbars.",
		"mid": "Ağır vururum ama yavaş değilim, çocuk.",
		"lose": "Atalarımız Roma'yı titretti. Sen beni titrettin.",
		"win": "Pullu zırh kolay delinmez.",
	},
	"karluk": {
		"start": "Kale kapısı benim. Geçmek isteyen önce beni geçer.",
		"kayra_start": "Kapıyı kırmaya değil, açtırmaya geldim Aybike.",
		"mid": "Açık arıyorsun. Ben açık vermem.",
		"lose": "Kapı açıldı. Yolun açık olsun Kayra.",
		"win": "Dağ geçidini kimse zorla aşamaz.",
	},
	"gokturk": {
		"start": "Yazıt taşları bakıyor. Bilge Kağan'ın sözünü bilir misin?",
		"kayra_start": "\"Üstte gök çökmedikçe, altta yer delinmedikçe...\" Bilirim.",
		"mid": "Kurt sürüden ayrılınca ne olur, bilir misin?",
		"lose": "Kurt yolunu buldu. Ötüken senin arkanda.",
		"win": "Sürüye dön, yavru kurt.",
	},
	"selcuklu": {
		"start": "Kervan durmaz, Kayra. Ya yetişirsin ya toz yutarsın.",
		"kayra_start": "Çakır kuşu da avına iner Ilgaz Bey. Bekle.",
		"mid": "Kanat çırpıyorsun ama yükselmiyorsun.",
		"lose": "Yolun açık olsun. Çakır gibi uç.",
		"win": "Kervan geçti. Sen geride kaldın.",
	},
	"final": {
		"start": "Bu kez farklı olacak, değil mi? Herkes öyle der.",
		"kayra_start": "Umay'ı bırak Kara Tolun.",
		"mid": "Pusat sana fısıldıyor mu? Bana da fısıldamıştı.",
		"lose": "Nihayet... zincir kırıldı mı?",
		"win": "Yedi boy seni de unutacak.",
	},
}

## Öncüler: boyuna göre ortak sözler (adı ne olursa olsun).
const ONCU := {
	"pecenek": ["Şampiyona varmak için önce beni geçeceksin.", "Nehir ayağını bilir. Seninkini de öğrenecek."],
	"uygur": ["Turfan'ın meydanında dövüşmek onurdur.", "Fener ışığında herkes dürüst görünür."],
	"kipcak": ["Kurtbay'a ulaşamayacaksın!", "Tepede rüzgâr da benden yana."],
	"hun": ["Atlı ordugâha hoş geldin.", "Dağbars'ın öncüsüyüm. Ağır gel!"],
	"karluk": ["Kalenin ilk kapısı benim.", "Taşlar düşer, ben düşmem."],
	"gokturk": ["Ötüken'in taşları seni tanımıyor.", "Göğün altında herkes eşit dövüşür."],
	"selcuklu": ["Kervansaraya misafir gibi gelmedin.", "Balkondan bakanlar senin düşüşünü bekliyor."],
}


## Maçın konuşmaları. kind: "oncu", "champion", "final". seed: öncü adı (aynı öncü hep aynı sözü söylesin).
static func lines_for(kind: String, tribe_id: String, seed: String) -> Dictionary:
	if kind == "final":
		return CHAMPIONS["final"]
	if kind == "champion":
		return CHAMPIONS.get(tribe_id, {})
	var pool: Array = ONCU.get(tribe_id, [])
	if pool.is_empty():
		return {}
	return {"start": pool[absi(seed.hash()) % pool.size()]}
