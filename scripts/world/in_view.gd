extends RefCounted
## Kamera bir kişiyi görüyor mu? Görmediği kişinin doğal hareketi, parmakları ve saçı hesaplanmaz: köy hızlı kalsın.

const MARGIN := 0.30               # görüş kenarından bu kadar dışarısı da sayılır (radyan): kenardan girerken sıçramasın
const NEAR := 3.0                  # bu kadar yakındaki herkes sayılır

static var reach: float = 24.0     # doğal hareketin uzaklığı; kalite ayarı değiştirir (world_quality.gd)
static var _frame: int = -1
static var _cam: Camera3D
static var _from: Vector3
static var _way: Vector3
static var _cos: float


static func sees(n: Node3D, far: float) -> bool:
	if _frame != Engine.get_process_frames() or not is_instance_valid(_cam):
		_frame = Engine.get_process_frames()
		_cam = n.get_viewport().get_camera_3d()
		if _cam == null:
			return true
		var size: Vector2 = n.get_viewport().get_visible_rect().size
		var up: float = tan(deg_to_rad(_cam.fov) * 0.5)
		_from = _cam.global_position
		_way = -_cam.global_basis.z
		_cos = cos(minf(atan(up * Vector2(size.x / maxf(size.y, 1.0), 1.0).length()) + MARGIN, 3.0))
	var d: Vector3 = n.global_position + Vector3.UP - _from
	var l: float = d.length()
	return l < NEAR or l < far and d.dot(_way) > l * _cos
