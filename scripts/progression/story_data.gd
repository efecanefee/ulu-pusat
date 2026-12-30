extends RefCounted
## Destan metinleri (hikâye taslağı v0.6, Perde 0-9). Her sahne sayfa listesidir: [başlık, metin, görsel].
## Görsel: story_art.gd içindeki çizim adı; res://assets/story/<görsel>.png varsa o resim gösterilir.
## Metinler geçicidir; Aşama 9'da çizimler ve seslendirme gelince kısaltılabilir.
## {boy} yazan yer oyuncunun boyunun adıyla değişir.

## Efecan'ın düzenlediği metin dosyası. Varsa oyun metinleri buradan okur; yoksa aşağıdaki SCENES kullanılır.
## (Dışa aktarırken Proje > Dışa Aktar > Kaynaklar > "Kaynak olmayan dosyalar" kutusuna data/story/*.txt yaz.)
const TEXT_PATH := "res://data/story/hikaye.txt"

static var _cache: Dictionary = {}


## Sahnenin sayfaları: [[başlık, metin, görsel], ...]. Önce hikaye.txt, yoksa yedek SCENES.
static var _cache_locale: String = ""


static func get_scene(id: String) -> Array:
	var loc: String = TranslationServer.get_locale().substr(0, 2)
	if _cache.is_empty() or loc != _cache_locale:
		_cache_locale = loc
		_cache = _load_text()
	if _cache.has(id):
		return _cache[id]
	return SCENES.get(id, [])


static func _load_text() -> Dictionary:
	# İngilizce seçiliyse ve çevirisi varsa data/story/hikaye_en.txt okunur.
	var path: String = TEXT_PATH
	var en_path: String = TEXT_PATH.replace(".txt", "_en.txt")
	if _cache_locale == "en" and FileAccess.file_exists(en_path):
		path = en_path
	return parse_file(path)


## hikaye.txt biçimindeki bir dosyayı okur: {sahne: [[başlık, metin, görsel], ...]}
static func parse_file(path: String) -> Dictionary:
	var out := {}
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		return out
	var scene: String = ""
	var page: Array = []
	var lines: PackedStringArray = []
	for raw in f.get_as_text().split("\n"):
		var line: String = raw.trim_suffix("\r")
		if line.begins_with("//"):
			continue
		var st: String = line.strip_edges()
		if st.begins_with("===") and st.ends_with("===") and st.length() > 6:
			_flush(out, scene, page, lines)
			page = []
			lines = []
			scene = st.trim_prefix("===").trim_suffix("===").strip_edges()
			out[scene] = []
		elif st.begins_with(">>>"):
			_flush(out, scene, page, lines)
			var head: String = st.trim_prefix(">>>")
			var parts: PackedStringArray = head.split("|")
			page = [parts[0].strip_edges(), "", parts[1].strip_edges() if parts.size() > 1 else ""]
			lines = []
		elif not page.is_empty():
			lines.append(line)
	_flush(out, scene, page, lines)
	return out


static func _flush(out: Dictionary, scene: String, page: Array, lines: PackedStringArray) -> void:
	if scene == "" or page.is_empty():
		return
	page[1] = "\n".join(lines).strip_edges()
	(out[scene] as Array).append(page)


## Yedek metinler (hikaye.txt bulunamazsa).
const SCENES := {
	"intro": [
		["Ozan anlatır", "Ulu Bozkır'da yedi Türk boyu ile kadim düşmanları Kuzeyin Demir Ordusu arasında eski bir sınır töresi vardır:\n\n\"Ordu yürütülmez. Ancak yedi boyun turnuvasını kazanan Ulu Başbuğ, düşman komutanını Kut Arenası'nda düelloya çağırabilir.\"\n\nYıllardır kimse yedi turnuvayı kazanamadı. Demir Ordu'nun komutanı Kara Tolun bu yüzden yenilmez kaldı.", "ozan"],
		["Sakin hayat", "Kayra ile Umay iki komşu obanın gençleridir. Bahar şenliğinde nişanlanacaklardır.\n\nGünler at sürmekle, şenlik hazırlığıyla, ok ve kılıç üzerine şakalaşmakla geçer. Umay'ın babası Bilge İnal, eski bir kılıcı herkesten gizli, sandığında saklar.", "oba"],
		["Baskın", "Şenlik gecesi Kara Tolun'un akıncıları, Kara Tamgalılar, obayı basar. Kayra o gece avdadır.\n\nDöndüğünde çadırlar yanmış, Umay götürülmüştür. Yerde Umay'ın kırık bıçağı ve demir bir tamga kalmıştır.\n\nKara Tolun'un Bilge İnal'e bıraktığı söz: \"Bekçilerin sakladığı kılıcı bana getir, kızını al.\"", "baskin"],
		["Ustanın yolu", "Kayra öfkeyle Demir Ordu'nun peşine düşmek ister. Obanın yaşlı ustası Ak Sakal Kutluğ onu durdurur:\n\n\"Tek başına gidersen ölürsün. Ama töre açıktır: yedi boyun turnuvasını kazanırsan Ulu Başbuğ olursun ve Kara Tolun'u teke tek düelloya çağırabilirsin. O da reddedemez.\"", "usta"],
		["Kayınpederin armağanı", "Bilge İnal kılıcı Kara Tolun'a vermez, Kayra'ya verir:\n\n\"Bu, atalarımdan kalma eski bir kılıç. Kızımı bununla kurtar.\"\n\nKılıç paslı ve sıradan görünür. Adı Pusat'tır. Kabzasında silik bir işaret vardır; Kayra fark etmez.\n\nTurnuvaya girmek için Kayra önce bir boyun adına yemin etmelidir.", "kilic"],
	],
	"after_tribe": [
		["Yemin", "Kayra {boy} boyunun beyinin önünde diz çöker ve boyunun adına yemin eder.\n\nBaşbuğluk Toyu önce kendi boyunda başlayacak, sonra diğer altı boyun turnuvasına uzanacaktır. Diğer boylar düşman değildir: bu turnuvalar, Kara Tolun'a meydan okuyacak Ulu Başbuğ'u seçme töresidir.", "yemin"],
		["Eğitim", "Ak Sakal Kutluğ, Kayra'yı Pusat'la eğitmeye başlar. Usta kılıca ara sıra uzun uzun bakar ama bir şey söylemez.\n\n(İpucu: Turnuva haritasından istediğin zaman Antrenman'a girebilirsin.)", "egitim"],
	],
	"ara_1": [["Boyun arkanda", "{boy} boyunun beyi Kayra'yı uğurlar:\n\n\"Artık bütün boyumuz senin arkanda. Git, öteki boyların da güvenini kazan.\"", "yemin"]],
	"ara_2": [["İz", "Kayra yolda Kara Tamgalıların izini bulur: söndürülmüş bir ocak, kırık bir zincir.\n\nUmay yaşıyor. Ve kaçmaya çalışmış.", "iz"]],
	"ara_3": [["Pusat parlıyor", "Gece ateşin başında Pusat ilk kez parlar. Kazanılan tamgalar kılıcın üzerinde harf gibi belirmeye başlamıştır.\n\nKayra bunu yorgunluğa yorar ve uyur.", "parlama"]],
	"ara_4": [["Büyük Sır", "Bilge İnal gelir ve gerçeği anlatır: Kayra'nın taşıdığı kılıç Ulu Pusat'ın ta kendisidir. Umay da Pusat Bekçileri soyundandır.\n\nKara Tolun'un giydiği zırh, Ulu Pusat'ın diğer parçasıdır: Ulu Zırh.\n\nAynı gece Ak Sakal Kutluğ'un gerçek kimliği ortaya çıkar: o, yıllar önce Pusat'ı mühürleyen Baş-Kam'dır. İkisi de iki parça birleşince ne olacağını söylemez. Kutluğ yalnızca uyarır:\n\n\"Zırha dokunma.\"", "sir"]],
	"ara_5": [["Bozkurt", "Sisli bir sabah bir bozkurt Kayra'nın yolunda belirir. Bir süre bakışırlar. Sonra kurt yürümeye başlar.\n\nKayra onu izler. Kurt onu son turnuvanın yapılacağı yere götürür.", "bozkurt"]],
	"ara_6": [["Ulu Başbuğ", "Yedi boyun tamgası Pusat'ın üzerinde parlar. Kayra Ulu Başbuğ ilan edilir.\n\nGökyüzü kararır. Kara Tolun kara bir duman içinde görünür:\n\n\"Kılıcı bana kendi elinle getiriyorsun, Başbuğ. Töre ne der, bilirsin: kazanan, yenilenin pusatını alır.\"", "basbug"]],
	"before_final": [["Kut Arenası", "Kayra bulutların üstündeki dev kam davuluna, Kut Arenası'na çıkar.\n\nKara Tolun Ulu Zırh'ı kuşanmıştır. Pusat zırha yaklaştıkça kılıç Kayra'nın elinde titrer.\n\nArenanın kenarında, demir bir kafeste Umay vardır.", "kut"]],
	"final_win": [
		["Zafer", "Kara Tolun dizlerinin üstüne çöker. Töreye göre Ulu Zırh kazanana geçer.\n\nZırh Pusat'a dokunduğu an iki parça birleşir, mühür çözülür. Kayra ilk kez büyük gücü hisseder.", "zafer"],
		["Gizli güç", "Ve anlar: bütün turnuva boyunca Pusat ona sessizce yardım etmişti. Her tamgayla biraz daha.\n\nŞimdi Kutluğ'un neden \"Zırha dokunma\" dediğini de anlar.\n\nGüç mü, sevgi mi?", "gizli"],
	],
	"ending_a": [
		["Destan Sonu", "Kayra birleşen gücün çekimine direnir. Kılıcı ve zırhı Pusat Bekçisi Umay'a, töreye teslim eder. İki parça yeniden ayrı ayrı mühürlenip saklanır.\n\nKayra ile Umay obalarına döner. Yedi boyun katıldığı büyük bir toyla evlenirler.", "son_a"],
		["Ozan", "\"Pusat bileğe değil, töreye boyun eğer.\"\n\n— SON —", "son_a"],
	],
	"ending_b": [
		["Karanlık Son", "Zafer sarhoşluğuna ve Pusat'ın kudretine yenik düşen Kayra, kılıcı ve zırhı birlikte kuşanır. Kara Tolun'un etrafındaki kara duman bu kez Kayra'nın üzerine siner.\n\nUmay hayal kırıklığıyla geri çekilir; Bekçi soyunun görevini sürdürecektir. Kayra ise Kut Arenası'nın yeni yenilmez, yalnız ve korkulan hükümdarı olur.", "son_b"],
		["Ozan", "\"Bazen ejderhayı yenen alp, onun tahtına oturur...\"\n\n— SON —", "son_b"],
	],
}

## Son seçimi bu sahneden sonra sorulur.
const CHOICE_AFTER := "final_win"
const CHOICES := [
	["Gücü bırak (Destan Sonu)", "ending_a"],
	["Gücü kuşan (Karanlık Son)", "ending_b"],
]
## Destan ve Karanlık Son görüldükten sonra açılan üçüncü düğme (Gizli Son).
const SECRET_CHOICE := ["Tahtı da bırak", "ending_c"]
## Gizli yol açıkken yeni destanda intro'nun ilk iki sayfası yerine bu sahne gösterilir.
const SECRET_INTRO := "intro_gizli"
const SECRET_INTRO_REPLACES := 2
