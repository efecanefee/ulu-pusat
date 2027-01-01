extends RefCounted
## Serhan'ın, Efehan'ın ve üç muhafızın bütün sözleri. Ad, lakap ya da bir söz değişecekse yalnızca bu dosya değişir.

const NAME := "Serhan"
const KEEPER := "Efehan"
const SCOUT := "Sadık"               # iz sürücü (gozcu)
const RIGHT_HAND := "Yağız"          # Serhan'ın sağ kolu (muhafiz)
const WATCHMAN := "Aziz"             # Çağan'ın kardeşi (nobetci)
const BANNER := "Emir"               # tuğcu (dost)

# --- Yol ---
const MEET := [[NAME, "Yavaş ol. Bu yoldan tek başına geçmeye kalkışan son adamı toprağa ben verdim."],
	["Kayra", "Beni durdurmaya mı geldin?"],
	[NAME, "Hayır. Kervan muhafızlarının başıyım. Serhan derler."],
	["Kayra", "Muhafız aramıyorum."],
	[NAME, "Ben de iş aramıyorum. Kara Tamgalıların izini sürüyorum. İzleri senin yolunla kesişiyor."],
	["Kayra", "Yolum tehlikeli. Peşimden gelme."],
	[NAME, "Aynı yolu kullanıyoruz. Sen önden git, ben arkadan. İkimiz de birbirimizi durdurmaya çalışmayalım."]]
const RIDE_1 := "Atın iyi. Sen biraz kötü oturuyorsun."
const RIDE_2 := "Bu balballar benden yaşlı. Benden az konuşan bir tek onlar var."
const CARAVAN := [NAME, "Bana bakma. Yol senin, karar senin."]
const LIFT := "Sen tekeri tut. Arabayı ben kaldırırım."
const LIFTED := [["Kervancı", "Arabamı Arslan Serhan kaldırdı. Köyde kimse inanmayacak."], [NAME, "Anlatma o zaman."]]      # lakap
const REFUSED := [["Kayra", "Bir şey demeyecek misin?"], [NAME, "Yolu yolcu seçer. Ben o yolda korurum."], [NAME, "Adamlarım köyde. Sabah onu aratırım."]]
## Terk edilmiş oba: at üstünde ok atma. Son söz vurulan hedefe göre seçilir.
const BOW := [[NAME, "Burada bir oba vardı. Hedefleri kalmış, kendileri gitmiş."], [NAME, "Yayın süs değilse göster."]]
const BOW_NONE := [[NAME, "Hedefler sapasağlam. Rüzgârı suçla, ben öyle yaparım."]]
const BOW_SOME := [[NAME, "Fena değil. Yarısı atın marifeti."]]
const BOW_GOOD := [[NAME, "Bunu sana biri öğretmiş."], ["Kayra", "Benden iyi atardı."]]
## Yol kenarındaki eski yazıtlar.
const STONE := "Eski yazıt"
const STONE_1 := [[STONE, "Bu yolu kırk kişi açtık. Taşı diken bir kişi. Geçerken adımızı rüzgâra söyle."], [NAME, "Kırk kişi. Adlarını yazmamışlar."]]
const STONE_2 := [[STONE, "Ben kısa yolu seçtim, kardeşim uzun yolu. O benden önce vardı."], ["Kayra", "Taşı da kardeşi dikmiş."]]
const STONE_3 := [[STONE, "Su burada, üç adım derinde. Susayan kazsın, içen kapatsın."], [NAME, "Hâlâ kapalı. Demek ki buradan iyi insanlar geçmiş."]]
const SHEPHERD := "Çoban gökyüzünü beğenmediyse ben de beğenmem."
const CANYON := "Kısa yol. Pusu kuran da kısa yolu sever. Gözün kayalarda olsun."
const LONG_WAY := "Uzun yol. Burada her şey görünür. Biz de."
const AMBUSH := [[NAME, "Noluyoz yaw!"], [NAME, "Geldiler. Arkana bakma, yola bak!"]]
const MINE_LEFT := "Soldaki benim!"
const MINE_RIGHT := "Sağdaki benim!"
const ARCHER := "Okçu önde! Düz gitme!"
const GONE := "Gitti dedim sanaa!"
const HIT := "Dizgini bırakma! Buradayım!"
const AGAIN := "Nefes al. Bir daha deneriz."
const SECOND := [[NAME, "Kum kalınlaşıyor. Yanımdan ayrılma!"]]
const LIGHT := [[NAME, "Işığı görüyor musun? Ona sür!"]]
const LIGHT_HERE := [[WATCHMAN, "Buraya! Işığa gelin!"]]
const RAIDER := "Kara Tamgalı"
const LIGHT_PASS := [[RAIDER, "Işık orada! Yol göstereni tutun!"], [WATCHMAN, "Siz geçin! Onlar bana bakıyor!"]]
const LIGHT_BACK := [[NAME, "Yine surdan inmişsin."], [WATCHMAN, "Kumda sur görünmüyor. Işık yola gitmeliydi."], ["Kayra", "Atlıları peşine taktın."],
	[WATCHMAN, "Işığa gelirler. Belki bir gün aralarından biri niye geldiğini hatırlar."]]
const CALM := [["Kayra", "Neden hep yüzlerine bakıyordun?"], [NAME, "Örtülüydü."], [NAME, "Yine de baktım."]]

# --- Kamp ---
const CAMP := [[NAME, "Ateşin küçük, ihtiyar."], ["Kutluğ", "Büyüğünü Kara Tamgalılar da görür."], [NAME, "Bunu bilen azdır."],
	["Kutluğ", "Sen doğmadan önce de azdı. Otur, Arslan."]]                                                                   # lakap
const ASK_BELL := ["Çanın neden çalmıyor?", [["Kayra", "Çalmasın diye susturmuşsun."],
	[NAME, "Öyle."],
	["Kayra", "O hâlde neden yanında taşıyorsun?"],
	[NAME, "Bir kervanın çanıydı. Kırk deve, on bir muhafız. Kum fırtınası bastırdı; Kara Tamgalılar araya girdi. Fırtına dindiğinde geriye bu çan kaldı."],
	["Kayra", "Orada olsaydın belki—"],
	[NAME, "Oradaydım."]], "can"]
## "Oradaydım." sözünden sonra iki saniye susulur, sonra bunlar gelir.
const BELL_END := [[NAME, "Kılıcım da elimdeydi. Yetmedi."], ["Kutluğ", "Ateşe bir dal at, Kayra."]]
const ASK_GUARD := ["Muhafız nasıl korur?", [["Kayra", "Birini nasıl korursun?"], [NAME, "Önünde dururum."], ["Kayra", "Ya yanlış yola giderse?"],
	[NAME, "Yanlış yolda da önünde dururum. Yolu seçmek onun işi."], ["Kayra", "Zorla durdursan, yaşar."],
	[NAME, "Yaşar. Ama o zaman muhafızı olmam, zindancısı olurum."], ["Kutluğ", "Bunu bir zamanlar birine anlatamadım."], ["Kayra", "Kime?"],
	["Kutluğ", "Gece kısa, oğul. Başka şey sor."]], "korumak"]
const AFTER_VISION := [[NAME, "Elin kabzadaydı."], ["Kayra", "Farkında değildim."], [NAME, "Ben farkındaydım."]]
const CAMP_BYE := [[NAME, "Ateş sende kalsın, ihtiyar. Yolcu bende."]]

# --- Köy ---
const WELCOME := "Başımız geldi! Kapıyı açın, yol uzundu!"
const CHILD := ["Arslan Serhan! Kılıcını göstersene!", "Büyüyünce."]                                                          # lakap
const GRANNY := ["Serhan! Yine zayıflamışsın yavrum.", "Zırh öyle gösteriyor nine."]
const LANTERN := "Sabah adamlarımı çıkarırım bacım. Feneri söndürme."
const TALKS := [
	[[NAME, "Ben burada doğdum. Yüzmeyi şu kanalda öğrendim. Düşmeyi de şu duvardan."], ["Kayra", "Köyde herkes seni tanıyor."], [NAME, "Lakabımı tanıyorlar."],
		["Kayra", "Kim taktı onu?"], [NAME, "On bir kişi. Epeydir hiçbirinden duymadım."]],
	[[NAME, "Bitig Er'le bir kere dövüştüm."], ["Kayra", "Kim kazandı?"], [NAME, "O bekledi, ben bekledim. Akşam oldu, eve gittik."], ["Kayra", "Yani?"],
		[NAME, "Yani beklemekte ondan iyisi yok. Onu beklediği yerden çıkar."]],
]
const SHORT := ["Sen konuş. Ben etrafa bakıyorum.", "Çorba güneydeki ocakta. İyidir.", "Hazır olunca kapıya git. Efehan'a benden selam söyle."]
const KEEPER_TALK := [[KEEPER, "Adın?"],
	["Kayra", "Kayra."],
	[KEEPER, "Bu kapıdan giren dövüşür. Çıkan susar."],
	["Kayra", "Ya kaybedersem?"],
	[KEEPER, "O zaman da çıkarsın. Ama kapıdan geçmeden kendine yenilme."],
	["Kayra", "Ya kazanırsam?"],
	[KEEPER, "Kazananı daha görmedim. Kapıyı ben açarım. Girip girmemek senin işin."]]
const KEEPER_AND_SERHAN := [[NAME, "Hâlâ bu kapıda mısın Efehan?"],
	[KEEPER, "Kapı yerinde duruyor, ağabey."],
	[KEEPER, "Beni ne zaman yanına alacaksın?"],
	[NAME, "Kapıyı bırakabildiğin gün."],
	[KEEPER, "O gün gelmeyecek."],
	[NAME, "Belki de kapının senden başka birine ihtiyacı olduğunu anladığın gün gelir."]]
const KEEPER_NONE := "Kimseye bir şey sormamışsın. Bitig Er sorar ama. Kılıçla."
const KEEPER_SOME := "Biraz öğrenmişsin. Biraz daha sorsan fena olmaz."
const KEEPER_ALL := "Yüzünden belli, hazırsın. Geç."
const PARTING := [[NAME, "İçeri giremem. Töre böyle."], ["Kayra", "Biliyorum."], [NAME, "Çıkınca buradayım."]]
## Üç arkadaş: önce uzun konuşma, bittikçe kısa sözler.
const SCOUT_SEES := "Atının sol ön nalı gevşek. Dün sabahtan beri."
const SCOUT_TALK := [["Kayra", "Dün sabah beni nerede gördün?"], [SCOUT, "Seni görmedim. İzini gördüm."]]
const SCOUT_SHORT := ["Serhan yolda konuştu mu? Konuştuysa seni sevmiştir.", "Kapı bizde. Sen uyuyabilirsin."]
const RIGHT_TALK := [[RIGHT_HAND, "...ben de dedim ki, o deve benimse bu zırh kimin?"],
	[RIGHT_HAND, "Serhan bize üç şey öğretti: önce bak, sonra dinle, en son konuş. Ben ilk ikisini deniyorum. Üçüncüde hâlâ çalışıyorum."],
	["Kayra", "Çalıştığın pek belli değil."],
	[RIGHT_HAND, "İyi. Demek ki doğal yeteneğim var."],
	[RIGHT_HAND, "Kapıda Demirkapı Efehan durur. Surda Sönmez Aziz. İz süren de Kartalgöz Sadık. Hepsinin lakabını ben taktım."],
	["Kayra", "Seninkini?"],
	[RIGHT_HAND, "Sözüpek. Onu Serhan taktı. Övdü mü, kızdı mı, hâlâ bilmiyorum. Olsun. Kılıç bir kişiyi durdurur; laf bütün meydanı."]]      # lakaplar
const RIGHT_SHORT := ["Kılıcın kınında kalsın yolcu. Burada pazar kurulur.", "Efehan gülmez. Bir kere güldü, üç gün yağmur yağdı."]
const WATCH_TALK := [["Kayra", "Bu saatte kimi bekliyorsun?"],
	[WATCHMAN, "Ağabeyim Çağan'ı. Serhan'ın kervanındaydı. Giderken \"Işığı söndürme, yolu bulurum\" dedi."],
	["Kayra", "Ya yolunu bulamazsa?"],
	[WATCHMAN, "O zaman en azından döndüğünde karanlıkta kalmaz."],
	[WATCHMAN, "Serhan'ın eyerinde bir çan var. O çan bir gün çalarsa bütün köy duyar. Ben herkesten önce duyarım."]]
## Köyde nöbet turu atarken.
const WATCH_ROUND := ["Tur atıyorum. Işık hep aynı yerde durursa ağabeyim onu yıldız sanır.", "Kanalın orası karanlıktı. Şimdi değil.", "Fırtınada ışığımı gördün ya, demek uzaktan da görünüyor."]
const WATCH_SHORT := ["Işık sönmesin yeter.", "O çan bir gün çalarsa bütün köy duyar."]
## Baskında kurtarılan tuğcu arena kapısının yanında durur.
const BANNER_TALK := [["Kayra", "O sopa ne?"],
	[BANNER, "Yedi boyun tuğu. Her boy bir tutam at kılı bağlardı. Reis hepsini kesti."],
	["Kayra", "Yapacak bir şey kalmamış."],
	[BANNER, "Sopa duruyor. Kıllar atlarda yeniden uzar."],
	[BANNER, "Sen her boyun meydanına çıkacaksın. Kazandığın her yerden bir tutam isteyeceğim."]]
const BANNER_SHORT := ["Sopa ağırlaşıyor. İyiye işaret.", "Kimse \"neden\" diye sormuyor artık."]
## Baskından sonra arena kapısının önündeki sofra. Adsız satırlar anlatımdır.
const FEAST := [["", "Sofrayı arena kapısının önüne kurdular; Efehan kapısından ayrılmak istemiyordu. Nine altı tas doldurdu, Emir'i görünce yedincisini de sofraya koydu."],
	[RIGHT_HAND, "Kafeste sana hiç hikâye anlatan olmadı mı?"],
	[BANNER, "Olmadı."],
	[RIGHT_HAND, "Büyük ayıp. O zaman açığı kapatıyorum. Bir deve varmış..."],
	[NAME, "Efehan, otur artık."],
	[KEEPER, "Oturursam kapı arkamda kalır."],
	["", "Sadık hiçbir şey söylemeden kalktı ve ona kendi yerini verdi. Oradan kapı görünüyordu. Efehan oturdu."],
	["", "Aziz tasına dokunmamıştı. Emir yanına geçti."],
	[BANNER, "Çağan senden söz ederdi."],
	[WATCHMAN, "Ne derdi?"],
	[BANNER, "\"Kardeşim ışığı söndürmez.\""],
	["", "Aziz ilk kez tasını eline aldı."],
	["", "Kayra'nın obası yandığından beri ilk kez bir sofrası vardı. Bunu kimseye söylemedi. Serhan fark etti, o da söylemedi."]]
const FEAST_SWAP := 6                 # bu satırda Sadık yerini Efehan'a verir
const FEAST_TRADER := [RIGHT_HAND, "Bu arada kervancıyı buldum. Yol boyu uyutmadım."]
## Arenaya girmeden önce Efehan'ın sorusu. Doğru cevap yoktur.
const GATE_ASK := "Herkese bir şey sorarım. Neden giriyorsun?"
const GATE_OPTIONS := ["Birini kurtarmak için", "Başbuğ olmak için", "Bilmiyorum"]
const GATE_ANSWERS := ["O zaman çıkmayı unutma. Seni bekleyen, kazananı değil seni bekliyor.", "Çok başbuğ adayı gördüm. Kapıdan girerken hepsi aynı boydaydı.", "İlk doğru cevap. Geç."]
## Yağız meydandan arena kapısına kadar yanında yürür.
const ESCORT := ["Açılın! Adam dövüşe gidiyor!", "Korkuyorsan konuş. Ben öyle yapıyorum.", "Nine sana iki tas ayırdı. Kaybetsen de.", "Bak, sustum. Üç adım sustum."]
## Fırtınada, Peçeneklere salı veren Kayra'nın yardımına gelenler.
const RAFT_KEPT := "Salı unutmamışlar. Getirdim."

# --- Dövüşten sonra (dövüşler bağlanınca kullanılacak) ---
const WON := [[KEEPER, "Kâtibe haber verin! Sayfanın o yanına bir ad yazılacak!"], [NAME, "Hakket haa!"], [NAME, "Buradayım. Çorban soğudu."]]
const LOST := [[KEEPER, "Kapı bir yere gitmiyor. Yine gel."], [NAME, "Buradayım. Otur, nefes al. Sonra yine girersin."]]
