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

## Ayar değerleri (çizim uzayında, ölçeksiz birim; 1 birim ≈ 1.3 ekran pikseli).
const TORSO_TOP := -21.0     # gövde resminin üst kenarı (yaka)
const TORSO_H := 44.0        # gövde resminin yüksekliği (etek dahil)
const HEAD_SIZE := 27.0      # kafatası kutusunun uzun kenarı bu boya ölçeklenir
const LIMB_WIDTH_MUL := 1.15 # kol/bacak resimlerinin kalınlık çarpanı
const LOWER_EXTRA := 1.32    # ön kol/baldır resmi parçadan bu kadar uzun (el ve çizme taşar)

## Koyu dış kontur kalınlığı (çizim birimi): savaşçı boyalı arka plandan ayrışsın.
const OUTLINE := 1.3
const OUTLINE_COLOR := Color(0.03, 0.02, 0.015, 0.95)
const OUTLINE_DIRS := [Vector2(1, 0), Vector2(-1, 0), Vector2(0, 1), Vector2(0, -1),
	Vector2(0.7, 0.7), Vector2(-0.7, 0.7), Vector2(0.7, -0.7), Vector2(-0.7, -0.7)]

static var _cache: Dictionary = {}


## Resmi koyu konturla çizer.
static func _tex(ci: CanvasItem, tex: Texture2D, r: Rect2, tint: Color) -> void:
	var oc := Color(OUTLINE_COLOR.r, OUTLINE_COLOR.g, OUTLINE_COLOR.b, OUTLINE_COLOR.a * tint.a)
	for d in OUTLINE_DIRS:
		ci.draw_texture_rect(tex, Rect2(r.position + Vector2(d) * OUTLINE, r.size), false, oc)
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
		var tex: Texture2D = s["head"]
		var sk: Array = SKULL.get(id, [0, 0, tex.get_width(), tex.get_height()])
		s["skull"] = Rect2(sk[0], sk[1], sk[2] - sk[0], sk[3] - sk[1])
	_cache[id] = s
	return s


## Kol/bacak resmini a'dan b'ye çizer (a eklem, b uç). flip: bakış yönü (+1 sağ / -1 sol).
## lower: ön kol/baldır (el ve çizme ucun ötesine taşar).
static func draw_limb(ci: CanvasItem, base: Transform2D, tex: Texture2D, a: Vector2, b: Vector2, flip: float,
		lower: bool, tint: Color = Color.WHITE) -> void:
	if tex == null:
		return
	var d: Vector2 = b - a
	var length: float = d.length()
	if length < 0.01:
		return
	var aspect: float = float(tex.get_width()) / float(tex.get_height())
	var start: float = -length * 0.18
	var h: float = length * (LOWER_EXTRA if lower else 1.0) - start + length * (0.0 if lower else 0.12)
	var w: float = h * aspect * LIMB_WIDTH_MUL
	# Resim uzayında aşağı (+y) yönü uzvun yönüne döner; sola bakarken yatay aynalanır.
	var xf: Transform2D = base * Transform2D(d.angle() - PI * 0.5, a) * Transform2D(0.0, Vector2(signf(flip) if flip != 0.0 else 1.0, 1.0), 0.0, Vector2.ZERO)
	ci.draw_set_transform_matrix(xf)
	_tex(ci, tex, Rect2(-w * 0.5, start, w, h), tint)
	ci.draw_set_transform_matrix(base)


## Gövde ve başı çizer. up: gövde çiziminin dönüşümü (fighter_art'taki "up").
static func draw_body(ci: CanvasItem, up: Transform2D, s: Dictionary, face: float, head_c: Vector2,
		tint: Color, down: bool) -> void:
	var mirror: Transform2D = up * Transform2D(0.0, Vector2(1.0 if face >= 0.0 else -1.0, 1.0), 0.0, Vector2.ZERO)
	ci.draw_set_transform_matrix(mirror)
	var torso: Texture2D = s["torso"]
	var tw: float = TORSO_H * float(torso.get_width()) / float(torso.get_height())
	_tex(ci, torso, Rect2(-tw * 0.5, TORSO_TOP, tw, TORSO_H), tint)
	var head: Texture2D = s["head"]
	var sk: Rect2 = s["skull"]
	var k: float = HEAD_SIZE / maxf(maxf(sk.size.x, sk.size.y), 1.0)
	var hc: Vector2 = head_c
	if down:  # yere yığılınca baş hafif öne düşer
		ci.draw_set_transform_matrix(mirror * Transform2D(0.35, hc) * Transform2D(0.0, -hc))
	var pos: Vector2 = hc - (sk.position + sk.size * 0.5) * k
	_tex(ci, head, Rect2(pos, Vector2(head.get_width(), head.get_height()) * k), tint)
	ci.draw_set_transform_matrix(up)
