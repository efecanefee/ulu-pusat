extends RefCounted
## Serhan'ın, Efehan'ın ve üç muhafızın bütün sözleri. Ad, lakap ya da bir söz değişecekse yalnızca bu dosya değişir.

const NAME := "Serhan"
const KEEPER := "Efehan"
const SCOUT := "Sadık"               # iz sürücü (gozcu)
const RIGHT_HAND := "Yağız"          # Serhan'ın sağ kolu (muhafiz)
const WATCHMAN := "Aziz"             # Çağan'ın kardeşi (nobetci)
const BANNER := "Emir"               # tuğcu (dost)

# --- Yol ---
const MEET := [[NAME, "Yavaşla. Bu yolu tek başına geçmek isteyen son adamı ben gömdüm."], ["Kayra", "Yolumu mu kesiyorsun?"],
	[NAME, "Hayır. Kervan muhafızlarının başıyım. Adım Serhan."], ["Kayra", "Muhafız tutacak param yok."],
	[NAME, "Para sormadım. Kara Tamgalıların izini sürüyorum. İz, senin gittiğin yere gidiyor."], ["Kayra", "Ben yalnız giderim."],
	[NAME, "Git. Ben de aynı yoldan, aynı hızla gideceğim."]]
const RIDE_1 := "Atın iyi. Sen biraz kötü oturuyorsun."
const RIDE_2 := "Bu balballar benden yaşlı. Benden az konuşan bir tek onlar var."
const CARAVAN := [NAME, "Bana bakma. Yol senin, karar senin."]
const LIFT := "Sen tekeri tut. Arabayı ben kaldırırım."
const LIFTED := [["Kervancı", "Arabamı Arslan Serhan kaldırdı. Köyde kimse inanmayacak."], [NAME, "Anlatma o zaman."]]      # lakap
const REFUSED := [["Kayra", "Bir şey demeyecek misin?"], [NAME, "Yolu yolcu seçer. Ben o yolda korurum."], [NAME, "Adamlarım köyde. Sabah onu aratırım."]]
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
const CALM := [["Kayra", "Neden hep yüzlerine bakıyordun?"], [NAME, "Örtülüydü."], [NAME, "Yine de baktım."]]

# --- Kamp ---
const CAMP := [[NAME, "Ateşin küçük, ihtiyar."], ["Kutluğ", "Büyüğünü Kara Tamgalılar da görür."], [NAME, "Bunu bilen azdır."],
	["Kutluğ", "Sen doğmadan önce de azdı. Otur, Arslan."]]                                                                   # lakap
const ASK_BELL := ["Çanın neden çalmıyor?", [["Kayra", "Çanının içine keçe doldurmuşsun."], [NAME, "Çalmasın diye."], ["Kayra", "Çalmayan çanı niye taşıyorsun?"],
	[NAME, "Bir kervanın çanıydı. Kırk deve, on bir muhafız. Kum kalktı, Kara Tamgalılar geldi. Kum dinince yalnızca çan kaldı."],
	["Kayra", "Orada olsaydın..."], [NAME, "Oradaydım."]], "can"]
## "Oradaydım." sözünden sonra iki saniye susulur, sonra bunlar gelir.
const BELL_END := [[NAME, "Kılıcım da elimdeydi. Yetmedi."], ["Kutluğ", "Ateşe bir dal at, Kayra."]]
const ASK_GUARD := ["Muhafız nasıl korur?", [["Kayra", "Birini nasıl korursun?"], [NAME, "Önünde dururum."], ["Kayra", "Ya yanlış yola giderse?"],
	[NAME, "Yanlış yolda da önünde dururum. Yolu seçmek onun işi."], ["Kayra", "Zorla durdursan, yaşar."],
	[NAME, "Yaşar. Ama o zaman muhafızı olmam, zindancısı olurum."], ["Kutluğ", "Bunu bir zamanlar birine anlatamadım."], ["Kayra", "Kime?"],
	["Kutluğ", "Gece kısa, oğul. Başka şey sor."]], "korumak"]
const AFTER_VISION := [[NAME, "Elin kabzadaydı."], ["Kayra", "Farkında değildim."], [NAME, "Ben farkındaydım."]]
const CAMP_BYE := [[NAME, "Ateş sende kalsın, ihtiyar. Yolcu bende."]]

# --- Köy ---
const WELCOME := "Başımız geldi! Açın kapıyı!"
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
const KEEPER_TALK := [[KEEPER, "Dur. Adın?"], ["Kayra", "Kayra."], [KEEPER, "Bu kapıdan giren dövüşür. Çıkan susar."], ["Kayra", "Kazanan da mı?"],
	[KEEPER, "Kazananı daha görmedim."], [KEEPER, "Kapıyı ben açarım. Girip girmemek senin işin."]]
const KEEPER_AND_SERHAN := [[NAME, "Hâlâ bu kapıda mısın Efehan?"], [KEEPER, "Kapı hâlâ burada, ağabey."], [KEEPER, "Beni ne zaman yola alacaksın?"],
	[NAME, "Kapını bırakabildiğin gün."], [KEEPER, "Bırakamam ki."], [NAME, "Biliyorum. O yüzden bu kapıda sen varsın."]]
const KEEPER_NONE := "Kimseye bir şey sormamışsın. Bitig Er sorar ama. Kılıçla."
const KEEPER_SOME := "Biraz öğrenmişsin. Biraz daha sorsan fena olmaz."
const KEEPER_ALL := "Yüzünden belli, hazırsın. Geç."
const PARTING := [[NAME, "İçeri giremem. Töre böyle."], ["Kayra", "Biliyorum."], [NAME, "Çıkınca buradayım."]]
const GUARD_1 := ["Serhan yolda konuştu mu? Konuştuysa seni sevmiştir.", "Kapı bizde. Sen uyuyabilirsin."]
const GUARD_2 := ["Kılıcın kınında kalsın yolcu. Burada pazar kurulur.", "Serhan bize üç şey öğretti: bak, dinle, az konuş. Ben üçüncüsünde kaldım."]
const GUARD_3 := ["Efehan gülmez. Bir kere güldü, üç gün yağmur yağdı.", "O çan bir gün çalarsa bütün köy duyar."]

# --- Dövüşten sonra (dövüşler bağlanınca kullanılacak) ---
const WON := [[KEEPER, "Kâtibe haber verin! Sayfanın o yanına bir ad yazılacak!"], [NAME, "Hakket haa!"], [NAME, "Buradayım. Çorban soğudu."]]
const LOST := [[KEEPER, "Kapı bir yere gitmiyor. Yine gel."], [NAME, "Buradayım. Otur, nefes al. Sonra yine girersin."]]
