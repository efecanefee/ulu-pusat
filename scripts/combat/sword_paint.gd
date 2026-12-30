extends RefCounted
## Boyalı kılıç resimleri (2.1): assets/gear/sword_<kabza>.png. Resim sağa bakar; balçak ve uç
## sütunları aşağıdaki oranlarda. Kılıç, balçak ile uç arasına oturacak biçimde ölçeklenip çizilir.
## Resim yoksa çizim false döner ve eski kod çizimi kullanılır.

const GUARD := {0: 0.1797, 1: 0.1855, 2: 0.1914}   # balçağın resim genişliğine oranı
const TIP := 0.996
static var _cache: Dictionary = {}


static func tex(hilt: int) -> Texture2D:
	if not _cache.has(hilt):
		var p := "res://assets/gear/sword_%d.png" % hilt
		_cache[hilt] = load(p) if ResourceLoader.exists(p) else null
	return _cache[hilt]


## grip: balçağın yeri, dir: uca doğru yön, length: balçaktan uca uzunluk, thick: kalınlık çarpanı.
static func draw(ci: CanvasItem, hilt: int, grip: Vector2, dir_in: Vector2, length: float,
		thick: float = 1.0, tint: Color = Color.WHITE) -> bool:
	var t: Texture2D = tex(hilt)
	if t == null:
		return false
	var dir: Vector2 = dir_in.normalized()
	var n := Vector2(-dir.y, dir.x)
	var g: float = float(GUARD.get(hilt, 0.185))
	var tw: float = float(t.get_width())
	var s: float = length / ((TIP - g) * tw)
	var x0: float = -g * tw * s
	var x1: float = (1.0 - g) * tw * s
	var hh: float = float(t.get_height()) * s * thick * 0.5
	var pts := PackedVector2Array([grip + dir * x0 - n * hh, grip + dir * x1 - n * hh,
		grip + dir * x1 + n * hh, grip + dir * x0 + n * hh])
	var uvs := PackedVector2Array([Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)])
	ci.draw_polygon(pts, PackedColorArray([tint, tint, tint, tint]), uvs, t)
	return true
