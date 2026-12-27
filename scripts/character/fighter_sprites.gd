extends RefCounted
## Boyalı parçalı savaşçılar (Steam hazırlığı, adım 2).
## Her kavim için assets/fighters/<id>/ altında 6 resim: head, torso, upper_arm, forearm, thigh, shin.
## Resimler sağa bakar; kol/bacak resimleri dikeydir (üst kenar = eklem, alt kenar = el/ayak).
## Resim yoksa karakter eskisi gibi kodla çizilir.

const PARTS := ["head", "torso", "upper_arm", "forearm", "thigh", "shin"]
## Başın resimdeki "kafatası" kutusu [x0, y0, x1, y1] (piksel): yüz bu kutuya göre HEAD_C0'a oturur.
const SKULL := {
	"gokturk": [11, 4, 129, 169], "uygur": [5, 5, 220, 287], "hun": [4, 4, 216, 284],
	"kipcak": [4, 4, 169, 281], "pecenek": [4, 4, 169, 199], "karluk": [5, 6, 213, 284],
	"karluk_kadin": [22, 4, 144, 151], "selcuklu": [5, 4, 163, 285], "kara_tolun": [4, 4, 231, 270],
}

## Başın resimdeki tepe (miğfer) kutusu [x0, y0, x1, y1]: giyilen miğfer buraya oturur, alt kenar = alın.
const CROWN := {
	"gokturk": [25, 30, 125, 98], "uygur": [55, 50, 215, 122], "hun": [35, 35, 200, 118],
	"kipcak": [35, 60, 155, 130], "pecenek": [15, 45, 150, 105], "karluk": [65, 45, 215, 125],
	"karluk_kadin": [30, 20, 140, 92], "selcuklu": [35, 55, 150, 135], "kara_tolun": [60, 60, 230, 140],
}

## Ayar değerleri (çizim uzayında, ölçeksiz birim; 1 birim ≈ 1.3 ekran pikseli).
const TORSO_TOP := -21.0     # gövde resminin üst kenarı (yaka)
const TORSO_H := 44.0        # gövde resminin yüksekliği (etek dahil)
const HEAD_SIZE := 27.0      # kafatası kutusunun uzun kenarı bu boya ölçeklenir
const LIMB_WIDTH_MUL := 1.15 # kol/bacak resimlerinin kalınlık çarpanı
const LOWER_EXTRA := 1.32    # ön kol/baldır resmi parçadan bu kadar uzun (el ve çizme taşar)
## Gövde resimleri yandan çizilir (boyun dahil). TORSO_CAP: omuz yuvarlağının resimdeki [x, y] oranı;
## bu nokta omuz eklemine (SHOULDER_C), resmin alt kenarı eteğin bitişine oturur.
const TORSO_CAP := {
	"gokturk": [0.467, 0.17], "uygur": [0.416, 0.15], "kipcak": [0.435, 0.18], "hun": [0.486, 0.20],
	"pecenek": [0.434, 0.19], "karluk": [0.483, 0.17], "karluk_kadin": [0.435, 0.19], "selcuklu": [0.388, 0.17],
	"kara_tolun": [0.355, 0.17], "armor_1": [0.391, 0.20], "armor_2": [0.38, 0.18],
}
const SHOULDER_C := Vector2(0.0, -13.0)  # omuz eklemi (gövde çizim uzayı)
const TORSO_DEPTH := 1.42  # yan gövde kalın kolların arkasında ince kalmasın

## Koyu dış kontur kalınlığı (çizim birimi): savaşçı boyalı arka plandan ayrışsın.
const OUTLINE := 1.3
const OUTLINE_COLOR := Color(0.03, 0.02, 0.015, 0.95)
const OUTLINE_DIRS := [Vector2(1, 0), Vector2(-1, 0), Vector2(0, 1), Vector2(0, -1),
	Vector2(0.7, 0.7), Vector2(-0.7, 0.7), Vector2(0.7, -0.7), Vector2(-0.7, -0.7)]

## Kontur kalınlığı çarpanı: menüde büyük çizilen savaşçıda kontur kalınlaşmasın (draw_figure ayarlar).
static var outline_mul: float = 1.0

static var _cache: Dictionary = {}
## 2.0 canlılık (fighter_art doldurur, çizimden sonra boşaltır): {"breath": -1..1, "sway": Vector2}.
## Boşsa gövde eskisi gibi düz resim çizilir (menü, ekipman ekranı).
static var living: Dictionary = {}
const MESH_COLS := 3
const MESH_ROWS := 5
const BREATH_WIDEN := 0.03   # göğüs nefeste bu oranda genişler
const BREATH_RISE := 0.7     # omuzlar nefeste bu kadar yükselir (çizim birimi)
const SKIRT_FROM := 0.55     # resmin bu yüksekliğinden aşağısı (etek) savrulur
const SHADE_TOP := 1.06      # üstten gelen ışık: üst kenar biraz parlak
const SHADE_BOTTOM := 0.8    # alt kenar (etek) gölgede


## Nefeste baş hafifçe iner/kalkar.
static func _head_bob() -> Vector2:
	if living.is_empty():
		return Vector2.ZERO
	return Vector2(0.0, -float(living.get("breath", 0.0)) * BREATH_RISE * 0.6)


## Gövde resmini (ve gövde zırhını) bükülen ızgara olarak çizer: nefes, etek savrulması ve üstten ışık.
## Zırh ile gövde aynı (u, v) bükülmesini kullandığından zırh bedenle birlikte hareket eder.
static func _tex_living(ci: CanvasItem, tex: Texture2D, r: Rect2, tint: Color, face: float) -> void:
	if living.is_empty():
		_tex(ci, tex, r, tint)
		return
	var oc := Color(OUTLINE_COLOR.r, OUTLINE_COLOR.g, OUTLINE_COLOR.b, OUTLINE_COLOR.a * tint.a)
	if outline_mul > 0.0:
		for d in [Vector2(1, 0), Vector2(-1, 0), Vector2(0, 1), Vector2(0, -1)]:
			_mesh(ci, tex, Rect2(r.position + Vector2(d) * OUTLINE * outline_mul * 1.15, r.size), oc, face, false)
	_mesh(ci, tex, r, tint, face, true)


static func _deform(u: float, v: float, r: Rect2, face: float) -> Vector2:
	var breath: float = float(living.get("breath", 0.0))
	var sway: Vector2 = living.get("sway", Vector2.ZERO)
	var p := Vector2(r.position.x + r.size.x * u, r.position.y + r.size.y * v)
	var cx: float = r.position.x + r.size.x * 0.5
	var chest: float = clampf(1.0 - absf(v - 0.3) * 2.6, 0.0, 1.0)
	p.x = cx + (p.x - cx) * (1.0 + breath * BREATH_WIDEN * chest)
	p.y -= breath * BREATH_RISE * clampf(1.0 - v * 1.6, 0.0, 1.0)
	var k: float = clampf((v - SKIRT_FROM) / (1.0 - SKIRT_FROM), 0.0, 1.0)
	k *= k
	# Resim aynalı çizildiğinden yatay savrulma bakış yönüyle çevrilir.
	p += Vector2(sway.x * (1.0 if face >= 0.0 else -1.0), sway.y * 0.35) * k
	return p


static func _mesh(ci: CanvasItem, tex: Texture2D, r: Rect2, tint: Color, face: float, shade: bool) -> void:
	for row in MESH_ROWS:
		var v0: float = float(row) / MESH_ROWS
		var v1: float = float(row + 1) / MESH_ROWS
		var c0: Color = tint
		var c1: Color = tint
		if shade:
			var s0: float = lerpf(SHADE_TOP, SHADE_BOTTOM, v0)
			var s1: float = lerpf(SHADE_TOP, SHADE_BOTTOM, v1)
			c0 = Color(tint.r * s0, tint.g * s0, tint.b * s0, tint.a)
			c1 = Color(tint.r * s1, tint.g * s1, tint.b * s1, tint.a)
		for col in MESH_COLS:
			var u0: float = float(col) / MESH_COLS
			var u1: float = float(col + 1) / MESH_COLS
			ci.draw_polygon(
				PackedVector2Array([_deform(u0, v0, r, face), _deform(u1, v0, r, face), _deform(u1, v1, r, face), _deform(u0, v1, r, face)]),
				PackedColorArray([c0, c0, c1, c1]),
				PackedVector2Array([Vector2(u0, v0), Vector2(u1, v0), Vector2(u1, v1), Vector2(u0, v1)]), tex)


## Resmi koyu konturla çizer.
static func _tex(ci: CanvasItem, tex: Texture2D, r: Rect2, tint: Color) -> void:
	var oc := Color(OUTLINE_COLOR.r, OUTLINE_COLOR.g, OUTLINE_COLOR.b, OUTLINE_COLOR.a * tint.a)
	if outline_mul > 0.0:
		for d in OUTLINE_DIRS:
			ci.draw_texture_rect(tex, Rect2(r.position + Vector2(d) * OUTLINE * outline_mul, r.size), false, oc)
	ci.draw_texture_rect(tex, r, false, tint)


## id için parça sözlüğü döndürür ({} = resim yok, kodla çiz).
static func get_set(id: String) -> Dictionary:
	if id == "":
		return {}
	if _cache.has(id):
		return _cache[id]
	var s := {}
	for p in PARTS:
		var path := "res://assets/fighters/%s/%s.png" % [id, p]
		if not ResourceLoader.exists(path):
			s = {}
			break
		s[p] = load(path)
	if not s.is_empty():
		s["id"] = id
		var tex: Texture2D = s["head"]
		var sk: Array = SKULL.get(id, [0, 0, tex.get_width(), tex.get_height()])
		s["skull"] = Rect2(sk[0], sk[1], sk[2] - sk[0], sk[3] - sk[1])
		var cr: Array = CROWN.get(id, [sk[0], sk[1], sk[2], sk[1] + (sk[3] - sk[1]) * 0.42])
		s["crown"] = Rect2(cr[0], cr[1], cr[2] - cr[0], cr[3] - cr[1])
	_cache[id] = s
	return s


## Kol/bacak resmini a'dan b'ye çizer (a eklem, b uç). flip: bakış yönü (+1 sağ / -1 sol).
## lower: ön kol/baldır (el ve çizme ucun ötesine taşar).
static func draw_limb(ci: CanvasItem, base: Transform2D, tex: Texture2D, a: Vector2, b: Vector2, flip: float,
		lower: bool, tint: Color = Color.WHITE, wmul: float = 1.0) -> void:
	if tex == null:
		return
	var d: Vector2 = b - a
	var length: float = d.length()
	if length < 0.01:
		return
	var aspect: float = float(tex.get_width()) / float(tex.get_height())
	var start: float = -length * 0.18
	var h: float = length * (LOWER_EXTRA if lower else 1.0) - start + length * (0.0 if lower else 0.12)
	var w: float = h * aspect * LIMB_WIDTH_MUL * wmul
	# Resim uzayında aşağı (+y) yönü uzvun yönüne döner; sola bakarken yatay aynalanır.
	var xf: Transform2D = base * Transform2D(d.angle() - PI * 0.5, a) * Transform2D(0.0, Vector2(signf(flip) if flip != 0.0 else 1.0, 1.0), 0.0, Vector2.ZERO)
	ci.draw_set_transform_matrix(xf)
	_tex(ci, tex, Rect2(-w * 0.5, start, w, h), tint)
	ci.draw_set_transform_matrix(base)


## Yandan gövde resminin çizim kutusu: omuz yuvarlağı omuz eklemine, alt kenar `bottom` hizasına.
static func torso_rect(tex: Texture2D, id: String, bottom: float) -> Rect2:
	var cap: Array = TORSO_CAP.get(id, [0.4, 0.18])
	var h: float = (bottom - SHOULDER_C.y) / (1.0 - float(cap[1]))
	var w: float = h * float(tex.get_width()) / float(tex.get_height()) * TORSO_DEPTH
	return Rect2(SHOULDER_C.x - w * float(cap[0]), bottom - h, w, h)


## Gövde ve başı çizer. up: gövde çiziminin dönüşümü (fighter_art'taki "up").
static func draw_body(ci: CanvasItem, up: Transform2D, s: Dictionary, face: float, head_c: Vector2,
		tint: Color, down: bool, armor: int = 0) -> void:
	var mirror: Transform2D = up * Transform2D(0.0, Vector2(1.0 if face >= 0.0 else -1.0, 1.0), 0.0, Vector2.ZERO)
	ci.draw_set_transform_matrix(mirror)
	var worn_torso: Texture2D = armor_tex(armor, "torso")
	if worn_torso:
		# Zırh giyilir: kavmin gövde resmi yerine zırhlı gövde çizilir (üst üste iki kat değil).
		_tex_living(ci, worn_torso, torso_rect(worn_torso, "armor_%d" % armor, ARMOR_BOTTOM), tint * GEAR_DIM, face)
	else:
		_tex_living(ci, s["torso"], torso_rect(s["torso"], String(s.get("id", "")), TORSO_TOP + TORSO_H), tint, face)
	var head: Texture2D = s["head"]
	var sk: Rect2 = s["skull"]
	var k: float = HEAD_SIZE / maxf(maxf(sk.size.x, sk.size.y), 1.0)
	var hc: Vector2 = head_c + _head_bob()
	if down:  # yere yığılınca baş hafif öne düşer
		ci.draw_set_transform_matrix(mirror * Transform2D(0.35, hc) * Transform2D(0.0, -hc))
	var pos: Vector2 = hc - (sk.position + sk.size * 0.5) * k
	_tex(ci, head, Rect2(pos, Vector2(head.get_width(), head.get_height()) * k), tint)
	ci.draw_set_transform_matrix(up)


# ---------------------------------------------------------------------------
# Giyilen teçhizat boyalı savaşçının üstünde görünür (Efecan: "giydiklerimiz oyunda gözüksün").
# armor: 0 oba (görünmez), 1 hafif deri, 2 ağır pullu. helmet: TribeData.Headgear (-1 = yok).
const LEATHER := Color(0.45, 0.29, 0.16)
const LEATHER_DARK := Color(0.27, 0.16, 0.08)
const STEEL := Color(0.66, 0.67, 0.7)
const STEEL_DARK := Color(0.33, 0.34, 0.38)
const TRIM_GOLD := Color(0.86, 0.68, 0.3)
const GEAR_INK := Color(0.05, 0.035, 0.025, 0.95)


## Boyalı teçhizat resimleri (assets/gear/): zırh başına gövde, ön kol (kolluk) ve baldır (dizlik),
## miğfer başına tek resim. Resim varsa kodla çizilen eski zırhın yerine kullanılır.
##   assets/gear/armor_<stil>/{torso,forearm,shin}.png · assets/gear/helmet_<stil>.png
## Miğfer resimleri siperlik bandının altından kesilidir (yüz açık kalır, zincir/maske yok).
## HELMET_FIT: [alın noktasının resimdeki x, y oranı, genişlik çarpanı (tepe kutusuna göre)].
const HELMET_FIT := {
	7: [0.689, 0.405, 2.55], 3: [0.546, 0.93, 1.36], 6: [0.58, 0.93, 1.35],
}
## Zırh gövdesi kavmin gövdesinden biraz uzun (diz üstüne iner).
const ARMOR_BOTTOM := 25.5
static var _gear_cache: Dictionary = {}


static func _gear(path: String) -> Texture2D:
	if not _gear_cache.has(path):
		_gear_cache[path] = load(path) if ResourceLoader.exists(path) else null
	return _gear_cache[path]


static func armor_tex(armor: int, part: String) -> Texture2D:
	if armor <= 0:
		return null
	return _gear("res://assets/gear/armor_%d/%s.png" % [armor, part])


static func helmet_tex(kind: int) -> Texture2D:
	if kind < 0:
		return null
	return _gear("res://assets/gear/helmet_%d.png" % kind)


## Gövde zırhı ve miğfer. draw_body'den hemen sonra çağrılır.
static func draw_gear(ci: CanvasItem, up: Transform2D, s: Dictionary, face: float, head_c_in: Vector2,
		armor: int, helmet: int, down: bool) -> void:
	if s.is_empty() or (armor <= 0 and helmet < 0):
		return
	var head_c: Vector2 = head_c_in + _head_bob()
	var mirror: Transform2D = up * Transform2D(0.0, Vector2(1.0 if face >= 0.0 else -1.0, 1.0), 0.0, Vector2.ZERO)
	ci.draw_set_transform_matrix(mirror)
	if armor > 0:
		# Boyalı zırh gövdesi draw_body'de kavmin gövdesinin YERİNE çizilir; burada yalnız kodla çizilen eski zırh.
		if armor_tex(armor, "torso") == null:
			var torso: Texture2D = s["torso"]
			var tw: float = TORSO_H * float(torso.get_width()) / float(torso.get_height())
			_draw_cuirass(ci, minf(tw, 34.0), armor)
	var htex: Texture2D = helmet_tex(helmet)
	if htex and HELMET_FIT.has(helmet):
		# Boyalı miğfer: resmin alın noktası başın tepe kutusunun alt ortasına (alına) oturur.
		var sk2: Rect2 = s["skull"]
		var k2: float = HEAD_SIZE / maxf(maxf(sk2.size.x, sk2.size.y), 1.0)
		var origin2: Vector2 = head_c - (sk2.position + sk2.size * 0.5) * k2
		var cr2: Rect2 = s.get("crown", Rect2(sk2.position, Vector2(sk2.size.x, sk2.size.y * 0.42)))
		var brow := origin2 + Vector2(cr2.position.x + cr2.size.x * 0.5, cr2.end.y) * k2
		var fit: Array = HELMET_FIT[helmet]
		var hw: float = cr2.size.x * k2 * float(fit[2])
		var hh: float = hw * float(htex.get_height()) / float(htex.get_width())
		var xf2: Transform2D = mirror
		if down:
			xf2 = xf2 * Transform2D(0.35, head_c) * Transform2D(0.0, -head_c)
		ci.draw_set_transform_matrix(xf2)
		_tex(ci, htex, Rect2(brow - Vector2(hw * float(fit[0]), hh * float(fit[1])), Vector2(hw, hh)), Color.WHITE)
	elif helmet >= 0:
		# Miğfer, boyalı başın tepesine (kendi miğferinin/saçının üstüne) tam oturur.
		var sk: Rect2 = s["skull"]
		var k: float = HEAD_SIZE / maxf(maxf(sk.size.x, sk.size.y), 1.0)
		var origin: Vector2 = head_c - (sk.position + sk.size * 0.5) * k
		var cr: Rect2 = s.get("crown", Rect2(sk.position, Vector2(sk.size.x, sk.size.y * 0.42)))
		var c := origin + Vector2(cr.position.x + cr.size.x * 0.5, cr.end.y) * k
		var r: float = cr.size.x * 0.5 * k * 1.08
		var sy: float = clampf(cr.size.y * k / (0.9 * r), 0.6, 1.6)
		var xf: Transform2D = mirror
		if down:
			xf = xf * Transform2D(0.35, head_c) * Transform2D(0.0, -head_c)
		ci.draw_set_transform_matrix(xf * Transform2D(0.0, Vector2(1.0, sy), 0.0, c) * Transform2D(0.0, -c))
		_draw_helmet(ci, c, r, helmet)
	ci.draw_set_transform_matrix(up)


static func _poly(ci: CanvasItem, pts: PackedVector2Array, fill: Color, ink: float = 1.1) -> void:
	ci.draw_colored_polygon(pts, fill)
	var closed := pts.duplicate()
	closed.append(pts[0])
	ci.draw_polyline(closed, GEAR_INK, ink, true)


static func _draw_cuirass(ci: CanvasItem, tw: float, armor: int) -> void:
	# Boyalı gövdenin göğüs kısmına oturur (kollar ve etek görünür kalır).
	var top: float = TORSO_TOP + 6.0
	var waist: float = TORSO_TOP + TORSO_H * 0.56
	var hw: float = tw * 0.29
	var ww: float = tw * 0.25
	var body := PackedVector2Array([Vector2(-hw, top + 2.0), Vector2(-hw * 0.4, top - 1.0), Vector2(hw * 0.4, top - 1.0),
		Vector2(hw, top + 2.0), Vector2(ww, waist), Vector2(-ww, waist)])
	if armor == 1:
		_poly(ci, body, LEATHER)
		# Dikiş çizgileri ve göğüste ışık.
		for i in 3:
			var y: float = top + 4.0 + i * 5.0
			ci.draw_dashed_line(Vector2(-hw * 0.8, y), Vector2(hw * 0.8, y), LEATHER_DARK, 0.7, 1.6)
		ci.draw_line(Vector2(hw * 0.2, top + 2.0), Vector2(hw * 0.5, waist - 4.0), LEATHER.lightened(0.3), 1.2)
		# Kemer ve toka.
		ci.draw_rect(Rect2(-ww - 1.0, waist - 1.0, ww * 2.0 + 2.0, 3.6), LEATHER_DARK)
		ci.draw_rect(Rect2(ww * 0.25, waist - 1.4, 3.6, 4.4), TRIM_GOLD)
		# Deri etek şeritleri.
		for i in 4:
			var x: float = -ww + i * (ww * 2.0 / 4.0)
			_poly(ci, PackedVector2Array([Vector2(x + 0.4, waist + 2.6), Vector2(x + ww * 0.5 - 0.4, waist + 2.6),
				Vector2(x + ww * 0.5 - 0.8, waist + 6.5), Vector2(x + 0.8, waist + 6.5)]), LEATHER.darkened(0.12), 0.8)
	else:
		_poly(ci, body, STEEL)
		# Pul sıraları.
		var rows: int = 5
		for r in rows:
			var y: float = top + 3.0 + r * ((waist - top - 3.0) / float(rows))
			var t: float = float(r) / float(rows - 1)
			var w: float = lerpf(hw, ww, t) * 0.92
			var n: int = 5
			for c in n:
				var x: float = -w + (c + 0.5 + (0.5 if r % 2 == 1 else 0.0)) * (w * 2.0 / float(n + 1))
				ci.draw_arc(Vector2(x, y), 1.8, 0.0, PI, 6, STEEL_DARK, 0.7)
		ci.draw_line(Vector2(hw * 0.15, top + 1.0), Vector2(hw * 0.45, waist - 3.0), STEEL.lightened(0.35), 1.2)
		ci.draw_rect(Rect2(-ww - 1.0, waist - 1.0, ww * 2.0 + 2.0, 3.0), TRIM_GOLD.darkened(0.2))
		# Pullu etek (lamel).
		for i in 5:
			var x: float = -ww + i * (ww * 2.0 / 5.0)
			_poly(ci, PackedVector2Array([Vector2(x + 0.3, waist + 2.0), Vector2(x + ww * 0.4 - 0.3, waist + 2.0),
				Vector2(x + ww * 0.4 - 0.3, waist + 7.5), Vector2(x + 0.3, waist + 7.5)]), STEEL.darkened(0.1), 0.8)
	# Yaka kenarı.
	ci.draw_line(Vector2(-hw * 0.4, top - 1.0), Vector2(hw * 0.4, top - 1.0), TRIM_GOLD, 1.2)


static func _draw_helmet(ci: CanvasItem, c: Vector2, r: float, kind: int) -> void:
	# Yüz +x yönüne bakar (aynalama draw_gear'da yapıldı).
	match kind:
		7:  # Göktürk kurt başlı miğfer: kurt postu başlık, kulaklar, burun öne.
			var fur := Color(0.5, 0.47, 0.42)
			var hood := PackedVector2Array()
			for i in 13:
				var a: float = PI + i * (PI / 12.0)
				hood.append(c + Vector2(cos(a), sin(a)) * r * 1.08 + Vector2(-1.0, 0.0))
			hood.append(c + Vector2(-r * 0.9, r * 0.9))
			hood.append(c + Vector2(-r * 1.25, r * 0.4))
			_poly(ci, hood, fur)
			_poly(ci, PackedVector2Array([c + Vector2(-r * 0.55, -r * 0.8), c + Vector2(-r * 0.35, -r * 1.55),
				c + Vector2(-r * 0.1, -r * 0.95)]), fur.darkened(0.1))
			_poly(ci, PackedVector2Array([c + Vector2(r * 0.05, -r * 0.98), c + Vector2(r * 0.3, -r * 1.6),
				c + Vector2(r * 0.5, -r * 0.85)]), fur.darkened(0.1))
			# Kurt burnu alnın üstünde öne uzanır.
			_poly(ci, PackedVector2Array([c + Vector2(r * 0.55, -r * 0.75), c + Vector2(r * 1.45, -r * 0.45),
				c + Vector2(r * 1.4, -r * 0.2), c + Vector2(r * 0.7, -r * 0.18)]), fur.lightened(0.08))
			ci.draw_circle(c + Vector2(r * 1.42, -r * 0.35), 1.3, GEAR_INK)
			ci.draw_circle(c + Vector2(r * 0.85, -r * 0.55), 1.0, Color(0.95, 0.75, 0.25))
			ci.draw_line(c + Vector2(-r * 1.0, -r * 0.1), c + Vector2(r * 0.95, -r * 0.1), STEEL, 1.6)
		3:  # Kıpçak yüz maskeli miğfer: sivri tepe + yüzü örten çelik maske.
			var dome := PackedVector2Array()
			for i in 11:
				var a: float = PI + i * (PI / 10.0)
				dome.append(c + Vector2(cos(a) * r * 1.02, sin(a) * r * 0.95) + Vector2(0.0, -r * 0.05))
			dome.insert(5, c + Vector2(0.0, -r * 1.75))
			_poly(ci, dome, STEEL)
			ci.draw_line(c + Vector2(-r * 1.02, 0.0), c + Vector2(r * 1.02, 0.0), TRIM_GOLD, 1.8)
			var mask := PackedVector2Array([c + Vector2(r * 0.05, -r * 0.05), c + Vector2(r * 1.05, -r * 0.05),
				c + Vector2(r * 1.1, r * 0.45), c + Vector2(r * 0.8, r * 0.95), c + Vector2(r * 0.15, r * 0.9)])
			_poly(ci, mask, STEEL.lightened(0.1))
			ci.draw_line(c + Vector2(r * 0.45, r * 0.22), c + Vector2(r * 1.0, r * 0.22), GEAR_INK, 1.6)
			ci.draw_arc(c + Vector2(r * 0.75, r * 0.62), r * 0.22, 0.2, PI - 0.2, 6, STEEL_DARK, 1.0)
			ci.draw_line(c + Vector2(r * 0.85, r * 0.25), c + Vector2(r * 0.95, r * 0.55), STEEL_DARK, 1.0)
		6:  # Selçuklu çakır kanatlı miğfer: sivri miğfer, turkuaz bant, iki kanat tüyü.
			var dome2 := PackedVector2Array()
			for i in 11:
				var a: float = PI + i * (PI / 10.0)
				dome2.append(c + Vector2(cos(a) * r * 1.02, sin(a) * r * 0.9))
			dome2.insert(5, c + Vector2(r * 0.1, -r * 1.85))
			_poly(ci, dome2, STEEL)
			ci.draw_line(c + Vector2(-r * 1.02, 0.0), c + Vector2(r * 1.02, 0.0), Color(0.15, 0.6, 0.6), 2.4)
			ci.draw_line(c + Vector2(-r * 1.02, 1.3), c + Vector2(r * 1.02, 1.3), TRIM_GOLD, 0.9)
			for side in [-1.0, 1.0]:
				var base := c + Vector2(r * 0.85 * side, -r * 0.45)
				for f in 3:
					var tip := base + Vector2(side * (r * 0.5 + f * 1.5), -r * (0.9 + f * 0.25))
					ci.draw_line(base, tip, Color(0.55, 0.42, 0.28).lightened(f * 0.12), 2.0)
			ci.draw_circle(c + Vector2(r * 0.1, -r * 1.85), 1.4, TRIM_GOLD)
		_:
			# Diğer başlıklar: sade sivri çelik miğfer.
			var dome3 := PackedVector2Array()
			for i in 11:
				var a: float = PI + i * (PI / 10.0)
				dome3.append(c + Vector2(cos(a) * r, sin(a) * r * 0.9))
			dome3.insert(5, c + Vector2(0.0, -r * 1.5))
			_poly(ci, dome3, STEEL)
			ci.draw_line(c + Vector2(-r, 0.0), c + Vector2(r, 0.0), TRIM_GOLD, 1.4)


## Kol ve bacak zırhı. part: upper_arm / forearm / thigh / shin. a eklem, b uç (base uzayında).
## Zırhın çizim rengi: savaşçının tonu ile hafif koyulaştırma (resim bedenden parlak durmasın).
static var gear_tint: Color = Color.WHITE
const GEAR_DIM := Color(0.9, 0.9, 0.9)


static func armor_tint() -> Color:
	return gear_tint * GEAR_DIM


## Giyilen parça: boyalı zırhın kolluğu/çizmesi kavmin ön kol/baldır resminin yerine geçer.
static func worn(part: String, base_tex: Texture2D, armor: int) -> Texture2D:
	if armor > 0 and part in ["upper_arm", "forearm", "thigh", "shin"] and armor_tex(armor, "torso") != null:
		var t: Texture2D = armor_tex(armor, part)
		if t:
			return t
	return base_tex


## Zırh parçası kavim parçasından ince boyalıysa genişlik çarpanı (bilek/baldır kavimdekiyle aynı kalınlıkta).
static func worn_wmul(part: String, base_tex: Texture2D, armor: int) -> float:
	var t: Texture2D = worn(part, base_tex, armor)
	if t == base_tex or base_tex == null:
		return 1.0
	var a0: float = float(base_tex.get_width()) / float(base_tex.get_height())
	var a1: float = float(t.get_width()) / float(t.get_height())
	return clampf(a0 / a1 * 0.82, 1.0, 1.6)


## Zırh kolu: gövde zırhından kesilmiş kol (armor_<n>/sleeve.png) üst kolun üst yarısını sarar.
static func _draw_sleeve(ci: CanvasItem, base: Transform2D, tex: Texture2D, a: Vector2, b: Vector2, face: float) -> void:
	var d: Vector2 = b - a
	var L: float = d.length()
	if L < 0.01:
		return
	var h: float = L * 0.95
	var w: float = h * float(tex.get_width()) / float(tex.get_height()) * 1.05
	var xf: Transform2D = base * Transform2D(d.angle() - PI * 0.5, a) * Transform2D(0.0, Vector2(signf(face) if face != 0.0 else 1.0, 1.0), 0.0, Vector2.ZERO)
	ci.draw_set_transform_matrix(xf)
	_tex(ci, tex, Rect2(-w * 0.5, -L * 0.22, w, h), armor_tint())
	ci.draw_set_transform_matrix(base)


## Omuzluk: gövde zırhı resminin üst köşesi üst kola oturur, kolla birlikte döner.
static func _draw_pauldron(ci: CanvasItem, base: Transform2D, tex: Texture2D, a: Vector2, b: Vector2, face: float) -> void:
	var d: Vector2 = b - a
	var L: float = d.length()
	if L < 0.01:
		return
	var tw: float = tex.get_width()
	var th: float = tex.get_height()
	var src := Rect2(0.0, 0.0, tw * 0.42, th * 0.3)
	var w: float = L * 1.05
	var h: float = w * src.size.y / src.size.x
	var xf: Transform2D = base * Transform2D(d.angle() - PI * 0.5, a) * Transform2D(0.0, Vector2(signf(face) if face != 0.0 else 1.0, 1.0), 0.0, Vector2.ZERO)
	ci.draw_set_transform_matrix(xf)
	var r := Rect2(-w * 0.5, -h * 0.35, w, h)
	var oc := OUTLINE_COLOR
	for dd in OUTLINE_DIRS:
		ci.draw_texture_rect_region(tex, Rect2(r.position + Vector2(dd) * OUTLINE * outline_mul, r.size), src, oc)
	ci.draw_texture_rect_region(tex, r, src, armor_tint())
	ci.draw_set_transform_matrix(base)


static func draw_limb_gear(ci: CanvasItem, base: Transform2D, part: String, a: Vector2, b: Vector2, armor: int,
		face: float = 1.0) -> void:
	if armor <= 0:
		return
	# Boyalı zırh varsa: ön kol ve baldır worn() ile kavim resminin yerine çizilmiştir (kolluk, çizme);
	# üst kolu gövde zırhının kolu sarar, uyluk zırhın eteği altında kalır.
	if armor_tex(armor, "torso") != null:
		if part == "upper_arm" and armor_tex(armor, "upper_arm") == null:
			var sl: Texture2D = armor_tex(armor, "sleeve")
			if sl:
				_draw_sleeve(ci, base, sl, a, b, face)
			else:
				_draw_pauldron(ci, base, armor_tex(armor, "torso"), a, b, face)
		return
	var d: Vector2 = b - a
	var L: float = d.length()
	if L < 0.01:
		return
	ci.draw_set_transform_matrix(base * Transform2D(d.angle(), a))
	var fill: Color = LEATHER if armor == 1 else STEEL
	var dark: Color = LEATHER_DARK if armor == 1 else STEEL_DARK
	var w: float = L * (0.3 if part in ["upper_arm", "forearm"] else 0.34)
	match part:
		"upper_arm":
			# Omuzluk.
			_poly(ci, PackedVector2Array([Vector2(-w * 0.6, -w * 0.75), Vector2(L * 0.5, -w * 0.62),
				Vector2(L * 0.55, w * 0.62), Vector2(-w * 0.6, w * 0.75)]), fill)
			for i in (2 if armor == 1 else 3):
				var x: float = L * (0.1 + i * 0.16)
				ci.draw_line(Vector2(x, -w * 0.65), Vector2(x, w * 0.65), dark, 0.8)
		"forearm":
			# Kolluk.
			_poly(ci, PackedVector2Array([Vector2(L * 0.3, -w * 0.48), Vector2(L * 0.85, -w * 0.42),
				Vector2(L * 0.85, w * 0.42), Vector2(L * 0.3, w * 0.48)]), fill, 0.9)
			ci.draw_line(Vector2(L * 0.32, 0.0), Vector2(L * 0.83, 0.0), dark, 0.7)
		"thigh":
			# Uyluk koruması (etek altında).
			_poly(ci, PackedVector2Array([Vector2(L * 0.05, -w * 0.56), Vector2(L * 0.62, -w * 0.5),
				Vector2(L * 0.62, w * 0.5), Vector2(L * 0.05, w * 0.56)]), fill, 0.9)
			for i in (1 if armor == 1 else 3):
				var x2: float = L * (0.2 + i * 0.13)
				ci.draw_line(Vector2(x2, -w * 0.5), Vector2(x2, w * 0.5), dark, 0.7)
		"shin":
			if armor == 2:  # Ağır zırhta baldır zırhı.
				_poly(ci, PackedVector2Array([Vector2(L * 0.12, -w * 0.45), Vector2(L * 0.75, -w * 0.4),
					Vector2(L * 0.75, w * 0.4), Vector2(L * 0.12, w * 0.45)]), fill, 0.9)
				ci.draw_line(Vector2(L * 0.14, 0.0), Vector2(L * 0.73, 0.0), dark, 0.7)
	ci.draw_set_transform_matrix(base)
