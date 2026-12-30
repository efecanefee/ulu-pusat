extends RefCounted
## Kara Tamgalı kampının kanyonu: düz kum taban, çevresinde basamaklı kaya duvarları. x sağa, y kuzeye metre.

const SOUTH := -42.0
const NORTH := 21.0

var _n := FastNoiseLite.new()
var _fine := FastNoiseLite.new()


func _init() -> void:
	_n.seed = 31
	_n.frequency = 0.03
	_fine.seed = 9
	_fine.frequency = 0.09
	_fine.fractal_octaves = 3


## Tabanın yarı eni: girişte dar, kampta geniş.
static func half(y: float) -> float:
	return lerpf(6.5, 13.5, smoothstep(-31.0, -13.0, y))


## Dönen değer: x = yükseklik, y = yol payı, z = kaya payı.
func shape(x: float, y: float) -> Vector3:
	var out: float = maxf(absf(x - 2.0 * sin(y * 0.09)) - half(y), maxf(y - NORTH, SOUTH - y))
	out = minf(out, maxf(maxf(absf(y + 13.0) - 2.0, x + 8.0), -23.0 - x))          # batıdaki dar geçit (hideout.gd SIDE)
	out += _fine.get_noise_2d(x * 0.8, y * 0.8) * 2.6 + _n.get_noise_2d(y * 1.6, x * 1.6) * 1.6
	var w: float = smoothstep(0.0, 6.5, out) * (13.0 + 7.0 * _n.get_noise_2d(x + 300.0, y))
	var h: float = lerpf(w, (floorf(w / 3.0) + smoothstep(0.35, 1.0, fposmod(w, 3.0) / 3.0)) * 3.0, 0.75)
	h += _fine.get_noise_2d(x, y) * 0.05
	var path: float = 1.0 - smoothstep(1.2, 3.6, absf(x - 2.0 * sin(y * 0.09)) + _fine.get_noise_2d(x * 2.0, y * 2.0) * 1.6)
	return Vector3(h, path * (1.0 - smoothstep(6.0, 14.0, y)), smoothstep(0.004, 0.05, w / 13.0))


## Yalnızca çizilen ve çarpışan yüzeyde açılan çukur (iz parçaları bunun içine oturur).
func dug(_x: float, _y: float) -> float:
	return 0.0


func build(parent: Node3D, mat: Material) -> void:
	const STEP := 0.8
	const NX := 86
	const NY := 108
	var x0: float = -34.0
	var y0: float = -56.0
	var pos := PackedVector3Array()
	var col := PackedColorArray()
	for j in NY:
		for i in NX:
			var x: float = x0 + i * STEP
			var y: float = y0 + j * STEP
			var q: Vector3 = shape(x, y)
			pos.append(Vector3(x, q.x - dug(x, y), -y))
			col.append(Color(q.y, q.z, 0.0))
	var nrm := PackedVector3Array()
	var idx := PackedInt32Array()
	for j in NY:
		for i in NX:
			var k: int = j * NX + i
			var dx: Vector3 = pos[j * NX + mini(i + 1, NX - 1)] - pos[j * NX + maxi(i - 1, 0)]
			var dy: Vector3 = pos[mini(j + 1, NY - 1) * NX + i] - pos[maxi(j - 1, 0) * NX + i]
			var nn: Vector3 = dx.cross(dy).normalized()
			nrm.append(nn)
			col[k].g *= smoothstep(0.985, 0.88, nn.y)
			if i < NX - 1 and j < NY - 1:
				idx.append_array([k, k + NX, k + 1, k + 1, k + NX, k + NX + 1])
	var arr: Array = []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = pos
	arr[Mesh.ARRAY_NORMAL] = nrm
	arr[Mesh.ARRAY_COLOR] = col
	arr[Mesh.ARRAY_INDEX] = idx
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_DOUBLE_SIDED
	parent.add_child(mi)
	mi.create_trimesh_collision()
