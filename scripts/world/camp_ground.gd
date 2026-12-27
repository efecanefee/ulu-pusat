extends "res://scripts/world/road_map.gd"
## Kamp yerinin zemini: yolun köye yakın parçası; ateşin çevresi düzleştirilmiştir.

const CAMP_S := 912.0
const CAMP_LAT := -15.0


func center() -> Vector3:
	var x: float = road_x(CAMP_S) + CAMP_LAT
	return Vector3(x, _base(x), -CAMP_S)


func gate() -> Vector3:
	return point(976.0, 0.0)


func _base(x: float) -> float:
	return super.shape(x, CAMP_S).x


func shape(x: float, s: float) -> Vector3:
	var q: Vector3 = super.shape(x, s)
	var cx: float = road_x(CAMP_S) + CAMP_LAT
	var d: float = Vector2(x - cx, s - CAMP_S).length()
	q.x = lerpf(_base(cx), q.x, smoothstep(5.0, 13.0, d))
	return q


## Yalnızca kampın görebildiği parçaları kurar.
func build_near(parent: Node3D, mat: Material) -> void:
	var us := PackedFloat32Array()
	var u: float = -120.0
	while u <= 120.0:
		us.append(u)
		u += 0.8 if absf(u + 15.0) < 14.0 else 2.4
	var s0: float = 870.0
	while s0 < 1060.0:
		_chunk(parent, mat, us, s0, 0.8 if s0 < 935.0 else 2.4, 28)
		s0 += 28 * (0.8 if s0 < 935.0 else 2.4)
