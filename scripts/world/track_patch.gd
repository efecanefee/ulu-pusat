extends Node3D
## Yakından okunan iz parçası: nal, teker ve yalın ayak izleri kumun içine gerçekten çukur olarak oyulur (derinlik ay ışığında okunur).
## Önce add_* ile izler eklenir, sonra build. Yerel ölçü: u sağa, v ileri (metre).

const CELL := 0.016
const RAISE := 0.012               # parça zeminden bu kadar yüksek; altındaki zemin trail_ground.dug ile alçalır
const HOOF := 0.088

var wide: float
var long: float
var _nu: int
var _nv: int
var _dep := PackedFloat32Array()   # çukur
var _rim := PackedFloat32Array()   # kenara yığılan kum


func setup(w: float, l: float) -> void:
	wide = w
	long = l
	_nu = int(w / CELL) + 1
	_nv = int(l / CELL) + 1
	_dep.resize(_nu * _nv)
	_rim.resize(_nu * _nv)


## f(u, v) -> [çukur, yığın]; yalnızca (cu, cv) çevresindeki r yarıçapında çalışır.
func _stamp(cu: float, cv: float, r: float, turn: float, f: Callable) -> void:
	var c: float = cos(turn)
	var s: float = sin(turn)
	for j in range(maxi(0, int((cv - r + long * 0.5) / CELL)), mini(_nv, int((cv + r + long * 0.5) / CELL) + 2)):
		for i in range(maxi(0, int((cu - r + wide * 0.5) / CELL)), mini(_nu, int((cu + r + wide * 0.5) / CELL) + 2)):
			var du: float = i * CELL - wide * 0.5 - cu
			var dv: float = j * CELL - long * 0.5 - cv
			var q: Vector2 = f.call(du * c + dv * s, dv * c - du * s)
			var k: int = j * _nu + i
			_dep[k] = maxf(_dep[k], q.x)
			_rim[k] = maxf(_rim[k], q.y)


## Bir atın izi: sol ve sağ ayaklar sırayla basar, arka ayak öndekinin hemen gerisine düşer.
## o: step (yarım adım boyu), deep (derinlik katı), broken (kırık nal), full (içi kum dolmuş), gap (sol-sağ açıklığı), start
func add_horse(u: float, seed_no: int, o: Dictionary = {}) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_no
	var step: float = o.get("step", 0.72)
	var gap: float = o.get("gap", 0.10)
	var v: float = -long * 0.5 + 0.1 + float(o.get("start", 0.0))
	var side: int = 1
	while v < long * 0.5 - 0.1:
		for back: float in [0.0, -0.215]:
			add_hoof(u + side * gap + rng.randf_range(-0.02, 0.02), v + back + rng.randf_range(-0.02, 0.02), rng.randf_range(-0.12, 0.12) + side * -0.08,
				o.get("deep", 1.0), bool(o.get("broken", false)), bool(o.get("full", false)))
		v += step
		side = -side


func add_hoof(u: float, v: float, turn: float, deep: float = 1.0, broken: bool = false, full: bool = false) -> void:
	_stamp(u, v, HOOF * 1.9, turn, func(a: float, b: float) -> Vector2:
		var r: float = sqrt(a * a + b * b * 0.86)
		if full:                                               # rüzgâr doldurmuş: sığ, kenarsız
			return Vector2(0.024 * smoothstep(HOOF * 1.3, HOOF * 0.25, r), 0.0)
		var d: float = 0.020 * smoothstep(HOOF + 0.004, HOOF - 0.012, r)
		var shoe: float = smoothstep(HOOF + 0.004, HOOF - 0.008, r) * smoothstep(HOOF * 0.50, HOOF * 0.64, r)
		if b < -HOOF * 0.45 and absf(a) < HOOF * 0.42:          # nalın arkası açık
			shoe = 0.0
		if broken and a > -HOOF * 0.15 and b > -HOOF * 0.35:    # ön sağ parçası kopmuş
			shoe = 0.0
			d *= 0.25
		return Vector2((d + 0.022 * shoe) * deep, 0.013 * deep * smoothstep(HOOF * 1.75, HOOF * 1.08, r)))


## Araba: iki teker oluğu.
func add_cart(u: float, gauge: float = 1.35) -> void:
	for j in _nv:
		var v: float = j * CELL - long * 0.5
		for s: float in [-0.5, 0.5]:
			var c: float = u + s * gauge + sin(v * 1.3 + s) * 0.03
			for i in range(maxi(0, int((c - 0.12 + wide * 0.5) / CELL)), mini(_nu, int((c + 0.12 + wide * 0.5) / CELL) + 2)):
				var d: float = absf(i * CELL - wide * 0.5 - c)
				var k: int = j * _nu + i
				_dep[k] = maxf(_dep[k], 0.036 * smoothstep(0.045, 0.026, d))
				_rim[k] = maxf(_rim[k], 0.016 * smoothstep(0.11, 0.045, d))


## Yalın ayakla yürüyen biri.
func add_barefoot(u: float) -> void:
	var v: float = -long * 0.5 + 0.35
	var side: int = 1
	while v < long * 0.5 - 0.15:
		var mir: float = float(side)
		_stamp(u + side * 0.09, v, 0.24, side * -0.12, func(a: float, b: float) -> Vector2:
			a *= mir                                            # x+ dış kenar
			var r: float = minf(Vector2(a, (b + 0.10) * 0.9).length() - 0.042, Vector2(a * 0.95, (b - 0.045) * 0.85).length() - 0.054)
			r = minf(r, maxf(absf(a - 0.018) - 0.026, absf(b + 0.03) - 0.08))
			for t in 5:                                         # parmaklar: baş parmak içte
				r = minf(r, Vector2(a + 0.042 - t * 0.023, b - 0.128 + t * t * 0.0028).length() - (0.021 if t == 0 else 0.013))
			return Vector2(0.026 * smoothstep(0.006, -0.010, r), 0.007 * smoothstep(0.05, 0.004, r)))
		v += 0.52
		side = -side


## ground: trail_ground; at: orta nokta (x, y); turn: v ekseninin kuzeyden sapması (radyan, sağa +).
func build(ground: RefCounted, x: float, y: float, turn: float, mat: Material) -> void:
	var c: float = cos(turn)
	var s: float = sin(turn)
	var n: int = _nu * _nv
	var pos := PackedVector3Array()
	var nrm := PackedVector3Array()
	var col := PackedColorArray()
	pos.resize(n)
	nrm.resize(n)
	col.resize(n)
	for j in _nv:
		var v: float = j * CELL - long * 0.5
		for i in _nu:
			var u: float = i * CELL - wide * 0.5
			var k: int = j * _nu + i
			var wx: float = x + u * c + v * s
			var wy: float = y + v * c - u * s
			var q: Vector3 = ground.shape(wx, wy)
			var edge: float = minf(wide * 0.5 - absf(u), long * 0.5 - absf(v))
			var on: float = smoothstep(0.05, 0.40, edge)
			var d: float = _dep[k]
			var h: float = q.x + lerpf(-0.02, RAISE, smoothstep(0.0, 0.45, edge)) + on * (_rim[k] * (1.0 - minf(1.0, d / 0.012)) - d)
			pos[k] = Vector3(wx, h, -wy)
			col[k] = Color(q.y + on * minf(d / 0.04, 1.0) * 0.35, q.z, 0.0)
	for j in _nv:
		for i in _nu:
			var k: int = j * _nu + i
			var a: Vector3 = pos[j * _nu + mini(i + 1, _nu - 1)] - pos[j * _nu + maxi(i - 1, 0)]
			var b: Vector3 = pos[mini(j + 1, _nv - 1) * _nu + i] - pos[maxi(j - 1, 0) * _nu + i]
			nrm[k] = a.cross(b).normalized()
	var idx := PackedInt32Array()
	idx.resize((_nu - 1) * (_nv - 1) * 6)
	var w: int = 0
	for j in _nv - 1:
		for i in _nu - 1:
			var k: int = j * _nu + i
			for t: int in [k, k + _nu, k + 1, k + 1, k + _nu, k + _nu + 1]:
				idx[w] = t
				w += 1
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
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	_floor(ground, x, y, c, s)
	_dep.clear()
	_rim.clear()


## Ayaklar parçanın içine gömülmesin: izsiz, kaba bir çarpışma yüzeyi.
func _floor(ground: RefCounted, x: float, y: float, c: float, s: float) -> void:
	const N := 14
	var p: Array = []
	for j in N + 1:
		for i in N + 1:
			var u: float = (float(i) / N - 0.5) * wide
			var v: float = (float(j) / N - 0.5) * long
			var wx: float = x + u * c + v * s
			var wy: float = y + v * c - u * s
			var edge: float = minf(wide * 0.5 - absf(u), long * 0.5 - absf(v))
			p.append(Vector3(wx, ground.shape(wx, wy).x + lerpf(-0.02, RAISE - 0.01, smoothstep(0.0, 0.45, edge)), -wy))
	var f := PackedVector3Array()
	for j in N:
		for i in N:
			var k: int = j * (N + 1) + i
			for t: int in [k, k + N + 1, k + 1, k + 1, k + N + 1, k + N + 2]:
				f.append(p[t])
	var sh := ConcavePolygonShape3D.new()
	sh.set_faces(f)
	var cs := CollisionShape3D.new()
	cs.shape = sh
	var b := StaticBody3D.new()
	b.add_child(cs)
	add_child(b)
