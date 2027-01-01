extends RefCounted
## Hikâye metnini (data/story/hikaye.txt sayfaları) sıralı ADIMLARA çevirir.
## Her paragraf bir adımdır:
##   {"type": "narrator" | "dialogue", "speaker": "Kutluğ", "text": "Nereye?", "art": "baskam",
##    "audio_path": "res://assets/audio/voice/intro_03.ogg" ya da "", "page_voice": "intro_1"}
## "Konuşan: söz" biçimindeki paragraf diyalog olur (ad metinden çıkarılır, portrenin altında yazar);
## gerisi anlatıcıdır. Kutuya sığmayacak kadar uzun paragraflar cümle sınırından bölünür.
##
## Seslendirme (isteğe bağlı): res://assets/audio/voice/<sahne>_<adım no, 2 hane>.ogg|mp3|wav
## (İngilizcede yalnızca assets/audio/voice/en/). Adım numaraları: assets/audio/voice/SES_LISTESI.txt
## {boy} geçen paragraf her boy için ayrı okunur: <sahne>_<no>__<boy kimliği>.ogg; yoksa <sahne>_<no>.ogg aranır.

const VOICE_DIR := "res://assets/audio/voice/"
const ART_MARK := "[resim:"
const VOICE_EXT: Array[String] = ["ogg", "mp3", "wav"]


## pages: [[başlık, metin, görsel, sayfa_ses_anahtarı, sahne, paragraf_başı], ...]
##   sahne / paragraf_başı: seslendirme numarası için (sayfa başka sahneden gelmiş olabilir: intro_gizli).
## boy: metne yazılan ad ("Göktürkler"); tribe: ses dosyasındaki kimlik ("gokturk").
## fits: Callable(text: String) -> bool — metin kutuya sığıyor mu (bölme için).
static func build(scene: String, pages: Array, boy: String, fits: Callable, tribe: String = "") -> Array:
	var steps: Array = []
	for p in pages:
		var art: String = str(p[2]) if p.size() > 2 else ""
		var page_voice: String = str(p[3]) if p.size() > 3 and p[3] != null else ""
		var src: String = str(p[4]) if p.size() > 4 and p[4] != null else scene
		var para_no: int = int(p[5]) if p.size() > 5 and p[5] != null else 0
		var first_in_page: bool = true
		for para in str(p[1]).split("\n"):
			var t: String = para.strip_edges().replace("{boy}", boy)
			if t == "":
				continue
			if t.begins_with(ART_MARK) and t.ends_with("]"):      # sayfanın ortasında resim değişir; söz sayılmaz
				art = t.trim_prefix(ART_MARK).trim_suffix("]").strip_edges()
				continue
			para_no += 1
			var step: Dictionary = parse_line(t)
			step["art"] = art
			var key: String = "%s_%02d" % [src, para_no]
			var voice: String = voice_path(key + "__" + tribe) if tribe != "" and para.contains("{boy}") else ""
			if voice == "":
				voice = voice_path(key)
			var whole: float = maxf(1.0, str(step["text"]).length())
			var before: float = 0.0
			var first_piece: bool = true
			for piece in _split_to_fit(str(step["text"]), fits):
				var s: Dictionary = step.duplicate()
				s["text"] = piece
				s["page_voice"] = page_voice if first_in_page else ""
				# Bölünen paragrafın sesi ilk parçada başlar, sonrakilerde sürer.
				s["audio_path"] = voice if first_piece else ""
				s["voice_from"] = before / whole        # bu parça paragrafın neresinde başlar, ne kadarıdır (0-1)
				s["voice_share"] = minf(str(piece).length() / whole, 1.0 - before / whole)
				before = minf(before + str(piece).length() + 1.0, whole)
				s["continues"] = not first_piece
				first_in_page = false
				first_piece = false
				steps.append(s)
	return steps


## Metindeki söz sayısı (resim satırları sayılmaz): sonraki sayfanın ses numarası bununla başlar.
static func count_paras(text: String) -> int:
	var n: int = 0
	for para in text.split("\n"):
		if para.strip_edges() != "" and not para.strip_edges().begins_with(ART_MARK):
			n += 1
	return n


## "Ad: söz" → diyalog; değilse anlatıcı.
static func parse_line(t: String) -> Dictionary:
	var i: int = t.find(":")
	if i >= 2 and i <= 22:
		var nm: String = t.substr(0, i).strip_edges()
		var rest: String = t.substr(i + 1).strip_edges()
		if rest != "" and not nm.begins_with("—") and not nm.begins_with("(") and not nm.begins_with("\"") and nm.split(" ").size() <= 3:
			return {"type": "dialogue", "speaker": nm, "text": rest}
	return {"type": "narrator", "speaker": "", "text": t}


static func _split_to_fit(text: String, fits: Callable) -> Array:
	if fits.call(text):
		return [text]
	# Cümlelere ayır, sığdığı kadarını birleştir.
	var sentences: Array = []
	var cur: String = ""
	for i in text.length():
		cur += text[i]
		if text[i] in [".", "!", "?", "…"] and (i + 1 >= text.length() or text[i + 1] == " "):
			sentences.append(cur.strip_edges())
			cur = ""
	if cur.strip_edges() != "":
		sentences.append(cur.strip_edges())
	var out: Array = []
	var chunk: String = ""
	for s in sentences:
		var test: String = s if chunk == "" else chunk + " " + s
		if chunk != "" and not fits.call(test):
			out.append(chunk)
			chunk = s
		else:
			chunk = test
	if chunk != "":
		out.append(chunk)
	return _close_quotes(out)


## Tırnak içindeki söz iki parçaya bölündüyse her parça kendi tırnağını açar ve kapatır.
static func _close_quotes(parts: Array) -> Array:
	var open: bool = false
	for i in parts.size():
		var p: String = parts[i]
		var odd: bool = p.count("\"") % 2 == 1
		if open:
			p = "\"" + p
		open = open != odd
		if open:
			p += "\""
		parts[i] = p
	return parts


## Seslendirme dosyası (yoksa "").
static func voice_path(key: String, dir: String = VOICE_DIR) -> String:
	var dirs: Array[String] = []
	if TranslationServer.get_locale().begins_with("en"):
		dirs.append(dir + "en/")       # Türkçe okuma İngilizce yazının üstünde çalmaz
	else:
		dirs.append(dir)
	for d in dirs:
		for ext in VOICE_EXT:
			var path: String = "%s%s.%s" % [d, key, ext]
			if ResourceLoader.exists(path):
				return path
	return ""
