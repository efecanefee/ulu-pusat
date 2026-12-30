extends RefCounted
## Kervan yolunun haritası. s = yol boyunca ilerleme (metre, Godot'ta -Z yönü); branch: -1 kanyon, 1 kervan yolu, 0 tek yol.
## Yükseklik ve yol çizgisi formülle bulunur: at bunun üstünde gider, zemin ağı da buradan üretilir (çarpışma gerekmez).

const LENGTH := 1260.0
const FORK_A := 400.0             # yolun ayrıldığı yer
const FORK_B := 690.0             # yolların birleştiği yer
const SPREAD := 36.0              # iki yolun merkezden en çok uzaklaşması
const HALF_ROAD := 3.4
const MESH_FROM := -45.0
const MESH_STEP := 1.8

var _n := FastNoiseLite.new()
var _fine := FastNoiseLite.new()
var _dense: float                 # zemin ağında sık sütunların başladığı yer


func _init() -> void:
	_n.seed = 12
	_n.frequency = 0.012
	_n.fractal_octaves = 3
	_fine.seed = 5
	_fine.frequency = 0.09
	_fine.fractal_octaves = 3
	for u: float in _columns():
		if absf(u) < 54.0:
			_dense = u
			break


static func middle(s: float) -> float:
	return (24.0 * sin(s * 0.0085) + 9.0 * sin(s * 0.021 + 1.0) - 7.6) * smoothstep(-20.0, 120.0, s) * (1.0 - smoothstep(LENGTH - 80.0, LENGTH + 25.0, s))


static func bump(s: float) -> float:
	if s <= FORK_A or s >= FORK_B:
		return 0.0
	return SPREAD * pow(sin(PI * (s - FORK_A) / (FORK_B - FORK_A)), 1.4)


static func road_x(s: float, branch: int = 0) -> float:
	return middle(s) + branch * bump(s)


static func slope_x(s: float, branch: int = 0) -> float:
	return (road_x(s + 0.5, branch) - road_x(s - 0.5, branch))


func height(x: float, s: float) -> float:
	return shape(x, s).x


## Dönen değer: x = yükseklik, y = yol payı, z = kaya payı.
func shape(x: float, s: float) -> Vector3:
	var m: float = middle(s)
	var b: float = bump(s)
	var dl: float = absf(x - (m - b))
	var dr: float = absf(x - (m + b))
	var d: float = minf(dl, dr)
	var h: float = 1.8 * sin(s * 0.016) + 1.1 * sin(s * 0.037 + 2.0)
	h += 5.5 * b / SPREAD * smoothstep(4.0, SPREAD, x - m)                     # kervan yolu kumulun sırtından geçer
	var ridge: float = 1.0 - absf(_n.get_noise_2d(x * 1.5 + s * 0.35, s))      # rüzgârın keskinleştirdiği kum sırtları
	h += (ridge * ridge * 13.0 - 6.5) * smoothstep(5.0, 38.0, d)
	h += maxf(0.0, absf(x - m) - 70.0) * 0.16
	var f: float = _fine.get_noise_2d(x, s)
	h += f * 0.35 * smoothstep(2.0, 7.0, d)
	var road: float = 1.0 - smoothstep(1.8, 4.4, d + f * 2.2)
	h -= 0.16 * road
	var env: float = smoothstep(432.0, 476.0, s) * (1.0 - smoothstep(630.0, 672.0, s))
	var rock: float = 0.0
	if env > 0.0:
		var c: float = dl + _fine.get_noise_2d(x * 0.6, s * 0.8 + 90.0) * 3.4 + _n.get_noise_2d(s * 3.0, x) * 2.4
		var up: float = smoothstep(5.2, 12.5, c) * (1.0 - smoothstep(25.0, 36.0, dl)) * smoothstep(4.5, 12.0, dr) * env
		var top: float = 15.0 + 7.0 * _n.get_noise_2d(x * 2.2 + 300.0, s * 2.2)
		var w: float = up * top
		h += lerpf(w, (floorf(w / 3.4) + smoothstep(0.35, 1.0, fposmod(w, 3.4) / 3.4)) * 3.4, 0.75)      # basamaklı kaya katmanları
		rock = smoothstep(0.004, 0.05, up)
	# köyün önü düz
	h = lerpf(h, 0.0, smoothstep(LENGTH - 35.0, LENGTH, s) * (1.0 - smoothstep(26.0, 60.0, absf(x))))
	return Vector3(h, road, rock)


## s ve yoldan yana uzaklıktan dünyadaki yer.
func point(s: float, lat: float, branch: int = 0) -> Vector3:
	var x: float = road_x(s, branch) + lat
	return Vector3(x, height(x, s), -s)


## Zeminin çizilen yüzeyi (ağın üçgenleri): iz gibi yere yapışan şeyler buna oturur. [yükseklik, yüzey yönü]
func ground(x: float, s: float) -> Array:
	var r: float = (s - MESH_FROM) / MESH_STEP
	var j: float = floorf(r)
	var t: float = r - j
	var s0: float = MESH_FROM + j * MESH_STEP
	var m0: float = middle(s0)
	var m1: float = middle(s0 + MESH_STEP)
	var u: float = x - lerpf(m0, m1, t)
	var i: float = floorf((u - _dense) / 1.5)
	var f: float = (u - _dense) / 1.5 - i
	if absf(u) > 47.0:                             # uzakta ağ seyrek
		return [height(x, s), Vector3.UP]
	var u0: float = _dense + i * 1.5
	var c := Vector3(m0 + u0 + 1.5, height(m0 + u0 + 1.5, s0), -s0)
	var b := Vector3(m1 + u0, height(m1 + u0, s0 + MESH_STEP), -s0 - MESH_STEP)
	if f + t <= 1.0:
		var a := Vector3(m0 + u0, height(m0 + u0, s0), -s0)
		return [a.y + f * (c.y - a.y) + t * (b.y - a.y), (c - a).cross(b - a).normalized()]
	var d := Vector3(m1 + u0 + 1.5, height(m1 + u0 + 1.5, s0 + MESH_STEP), -s0 - MESH_STEP)
	return [d.y + (1.0 - f) * (b.y - d.y) + (1.0 - t) * (c.y - d.y), (b - d).cross(c - d).normalized()]


## En yakın yolun ortasından yana uzaklık (sağ artı): tekerlek izleri buna göre çizilir.
func across(x: float, s: float) -> float:
	var l: float = x - road_x(s, -1)
	var r: float = x - road_x(s, 1)
	return l if absf(l) < absf(r) else r


static func _columns() -> PackedFloat32Array:
	var us := PackedFloat32Array()
	var u: float = -135.0
	while u <= 135.0:
		us.append(u)
		u += 1.5 if absf(u) < 54.0 else 5.4
	return us


## Zemin ağını parça parça kurar.
func build_ground(parent: Node3D, mat: Material) -> void:
	var us: PackedFloat32Array = _columns()
	var step: float = MESH_STEP
	var chunk: int = 28
	var s0: float = MESH_FROM
	while s0 < LENGTH + 90.0:
		_chunk(parent, mat, us, s0, step, chunk)
		s0 += step * chunk


func _chunk(parent: Node3D, mat: Material, us: PackedFloat32Array, s0: float, step: float, rows: int) -> void:
	var nx: int = us.size()
	var pos := PackedVector3Array()
	var col := PackedColorArray()
	var side := PackedVector2Array()
	for j in range(-1, rows + 2):                  # kenarlardaki birer fazla sıra yalnızca normal hesabı için
		var s: float = s0 + j * step
		var m: float = middle(s)
		for i in nx:
			var x: float = m + us[i]
			var q: Vector3 = shape(x, s)
			pos.append(Vector3(x, q.x, -s))
			col.append(Color(q.y, q.z, 0.0))
			side.append(Vector2(across(x, s), s))
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var c := PackedColorArray()
	var uv := PackedVector2Array()
	var idx := PackedInt32Array()
	for j in range(1, rows + 2):
		for i in nx:
			var k: int = j * nx + i
			var dx: Vector3 = pos[k + (1 if i < nx - 1 else 0)] - pos[k - (1 if i > 0 else 0)]
			var ds: Vector3 = pos[k + nx] - pos[k - nx]
			v.append(pos[k])
			uv.append(side[k])
			var nn: Vector3 = dx.cross(ds).normalized()
			n.append(nn)
			var cc: Color = col[k]
			cc.g *= smoothstep(0.985, 0.88, nn.y)      # kaya yalnızca dik yüzlerde
			c.append(cc)
	for j in rows:
		for i in nx - 1:
			var a: int = j * nx + i
			idx.append_array([a, a + nx, a + 1, a + 1, a + nx, a + nx + 1])
	var arr: Array = []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = v
	arr[Mesh.ARRAY_NORMAL] = n
	arr[Mesh.ARRAY_COLOR] = c
	arr[Mesh.ARRAY_TEX_UV] = uv
	arr[Mesh.ARRAY_INDEX] = idx
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_DOUBLE_SIDED      # kanyon duvarının arkasından ışık sızmasın
	parent.add_child(mi)
