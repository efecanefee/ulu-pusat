extends RefCounted
## Boy töreleri: her boyun arenasında maçın puan kuralı biraz değişir (Destan ve serbest maç).
## combat_system.gd uygular; yazılar maç başında ve haritada gösterilir. Dengeyi buradan değiştir.
##
##   air_bonus    Peçenek: havadan (ayaklar yerden kesikken) vurulan puanlık vuruş +1.
##   parry_point  Uygur: tam zamanlı savunma (parry) savunana 1 puan.
##   heavy_three  Kıpçak: güçlü vuruş 3 puan.
##   break_two    Hun: savunmayı kırmak 2 puan.
##   comeback     Karluk: 3 puan ve daha fazla gerideyken her puanlık vuruş +1.
##   chain_bonus  Göktürk: rakip puan almadan arka arkaya 3. puanlık vuruş +1 (kurt sürüsü).
##   timed        Selçuklu: maç 120 saniye; süre bitince önde olan kazanır (eşitse ilk puan kazanır).

const BY_TRIBE := {
	"pecenek": "air_bonus", "uygur": "parry_point", "kipcak": "heavy_three", "hun": "break_two",
	"karluk": "comeback", "gokturk": "chain_bonus", "selcuklu": "timed",
}
const TITLES := {
	"air_bonus": "Sal töresi", "parry_point": "Bilge töresi", "heavy_three": "Kurultay töresi",
	"break_two": "Ordugâh töresi", "comeback": "Kale töresi", "chain_bonus": "Kurt sürüsü töresi",
	"timed": "Kervan töresi",
}
const TEXTS := {
	"air_bonus": "Havadan vurulan puanlık vuruş +1 puan.",
	"parry_point": "Tam zamanlı savunma (savuşturma) savunana 1 puan getirir.",
	"heavy_three": "Güçlü vuruş 3 puan.",
	"break_two": "Savunmayı kırmak 2 puan.",
	"comeback": "3 puan ya da daha çok gerideyken her puanlık vuruş +1.",
	"chain_bonus": "Rakip puan almadan arka arkaya 3. vuruş +1 puan.",
	"timed": "Maç 2 dakika. Süre bitince önde olan kazanır.",
}
const TIME_LIMIT := 120.0


static func for_tribe(tribe_id: String) -> String:
	return str(BY_TRIBE.get(tribe_id, ""))


static func title(rule: String) -> String:
	return str(TITLES.get(rule, ""))


static func text(rule: String) -> String:
	return str(TEXTS.get(rule, ""))
