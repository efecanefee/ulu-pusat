extends RefCounted
## Arena düzeneklerini boyalı dokularla çizmek için yardımcılar (assets/arena/tex/*.png).
## Kullanım (bir CanvasItem'ın _draw'ında):
##   ArenaPaint.tpoly(self, pts, "stone")          # dokulu çokgen + ışık/gölge + koyu kontur
##   ArenaPaint.tpoly(self, pts, "wood", Color(0.7, 0.7, 0.7), 0.5, false)

const INK := Color(0.05, 0.035, 0.025, 0.95)
const TEX_DIR := "res://assets/arena/tex/%s.png"

static var _cache: Dictionary = {}


static func tex(tex_name: String) -> Texture2D:
	if not _cache.has(tex_name):
		var path: String = TEX_DIR % tex_name
		_cache[tex_name] = load(path) if ResourceLoader.exists(path) else null
	return _cache[tex_name]


## Dokulu çokgen. scale: dokunun ekrandaki büyüklüğü (1 = 256 px). shade: üstte ışık, altta gölge.
## offset: dokuyu kaydırır (hareketli parçada doku kaymasın diye yerel koordinat kullanılır zaten).
static func tpoly(ci: CanvasItem, pts: PackedVector2Array, tex_name: String, tint: Color = Color.WHITE,
		scale: float = 0.5, shade: bool = true, ink: float = 2.5, offset: Vector2 = Vector2.ZERO) -> void:
	if pts.size() < 3:
		return
	if ci.texture_repeat != CanvasItem.TEXTURE_REPEAT_ENABLED:
		ci.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	var t: Texture2D = tex(tex_name)
	if t == null:
		ci.draw_colored_polygon(pts, tint * Color(0.5, 0.45, 0.4))
	else:
		var uvs := PackedVector2Array()
		var size: float = 256.0 * scale
		for p in pts:
			uvs.append((p + offset) / size)
		ci.draw_polygon(pts, PackedColorArray([tint]), uvs, t)
	if shade:
		shade_poly(ci, pts)
	if ink > 0.0:
		outline(ci, pts, ink)


## Üstten alta: ince ışık, aşağıda koyulaşan gölge (boyalı hacim hissi).
static func shade_poly(ci: CanvasItem, pts: PackedVector2Array, light: float = 0.16, dark: float = 0.38) -> void:
	var y0: float = INF
	var y1: float = -INF
	for p in pts:
		y0 = minf(y0, p.y)
		y1 = maxf(y1, p.y)
	var h: float = maxf(y1 - y0, 1.0)
	var cols := PackedColorArray()
	for p in pts:
		var k: float = (p.y - y0) / h
		if k < 0.25:
			cols.append(Color(1.0, 0.95, 0.85, light * (1.0 - k / 0.25)))
		else:
			cols.append(Color(0.0, 0.0, 0.0, dark * (k - 0.25) / 0.75))
	ci.draw_polygon(pts, cols)


static func outline(ci: CanvasItem, pts: PackedVector2Array, w: float = 2.5, col: Color = INK) -> void:
	var o := pts.duplicate()
	o.append(pts[0])
	ci.draw_polyline(o, col, w, true)


static func rect_pts(r: Rect2, bevel: float = 0.0) -> PackedVector2Array:
	if bevel <= 0.0:
		return PackedVector2Array([r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)])
	var b: float = minf(bevel, minf(r.size.x, r.size.y) * 0.45)
	var a := r.position
	var e := r.end
	return PackedVector2Array([Vector2(a.x + b, a.y), Vector2(e.x - b, a.y), Vector2(e.x, a.y + b), Vector2(e.x, e.y - b),
		Vector2(e.x - b, e.y), Vector2(a.x + b, e.y), Vector2(a.x, e.y - b), Vector2(a.x, a.y + b)])


## Yuvarlak (tekerlek, kütük ucu) dokulu daire.
static func tcircle(ci: CanvasItem, c: Vector2, r: float, tex_name: String, tint: Color = Color.WHITE, ink: float = 2.0) -> void:
	var pts := PackedVector2Array()
	for i in 20:
		pts.append(c + Vector2.from_angle(i * TAU / 20.0) * r)
	tpoly(ci, pts, tex_name, tint, 0.35, true, ink)


## Yüzeyin üst kenarındaki ışık çizgisi.
static func top_light(ci: CanvasItem, a: Vector2, b: Vector2, col: Color = Color(1.0, 0.92, 0.75, 0.35), w: float = 3.0) -> void:
	ci.draw_line(a + Vector2(0, 2), b + Vector2(0, 2), col, w)
