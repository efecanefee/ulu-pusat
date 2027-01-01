extends Node3D
## Kapalı alan (otağ, çadır): yuvarlak duvar, içe eğimli çatı. Oyuncunun kamerası bu kabuğun dışına çıkmaz (world_walker.gd).
## Kapalı bir yer kuran sahne bunu çocuk olarak ekler, başka bir şey gerekmez.

const GROUP := "kapali_alan"

var radius: float = 3.5            # duvarın yarıçapı
var wall: float = 1.75             # duvarın yüksekliği
var neck: float = 0.55             # çatının tepesindeki açıklığın yarıçapı
var top: float = 2.95              # tepenin yüksekliği


func _init(r: float = 3.5, w: float = 1.75, n: float = 0.55, t: float = 2.95) -> void:
	radius = r
	wall = w
	neck = n
	top = t
	add_to_group(GROUP)


## Dünyadaki nokta kabuğun yüzeyinden kaç metre içeride; eksi değer dışarısı.
func depth(p: Vector3) -> float:
	var q: Vector3 = to_local(p)
	var r: float = Vector2(q.x, q.z).length()
	var slope := Vector2(wall - top, neck - radius).normalized()           # çatının içe bakan dikmesi (yatay, dikey)
	var roof: float = (r - radius) * slope.x + (q.y - wall) * slope.y
	return minf(minf(radius - r, roof), q.y + 0.3)


func holds(p: Vector3) -> bool:
	return is_visible_in_tree() and depth(p) > 0.0


## from'dan dir yönünde, kabuğa margin kalana kadar gidilebilecek yol.
func reach(from: Vector3, dir: Vector3, most: float, margin: float) -> float:
	var s: float = 0.0
	for i in 24:
		var room: float = depth(from + dir * s) - margin
		if room < 0.01 or s >= most:
			break
		s += room                    # en yakın yüzey bu kadar uzakta: o kadar ilerlemek güvenli
	return clampf(s, 0.0, most)


## Noktayı kabuğun en az margin içine çeker.
func inside(p: Vector3, margin: float) -> Vector3:
	var q: Vector3 = to_local(p)
	for i in 6:
		var lack: float = margin - depth(to_global(q))
		if lack <= 0.0:
			break
		q = q.move_toward(Vector3(0, minf(q.y, wall * 0.8), 0), lack + 0.01)
	return to_global(q)
