extends Node3D
## Pusat'ın 3D modeli, onaylı ruya.png resmine göre: kartal başlı topuz, çapraz deri sargılı kabza, uçları açılan balçak,
## üç dilimli bilezik ve oluklu, sivri namlu. Orta nokta balçaktadır; namlu -y, kabza +y yönündedir, yüzü z'ye bakar.
## build(true): Bilge İnal'ın sandığındaki hâli; paslı, ağzı çentikli, tamgası görünmez.
## build(false, true): Kayra'nın sırtındaki hâli; namlu deri kının içindedir.

const Kit := preload("res://scripts/world/world_kit.gd")

const LONG := 0.80                 # namlunun boyu (m)
const WIDE := 0.066                # balçaktaki eni
const GRIP := 0.165                # kabzanın boyu

var _parts: Dictionary = {}          # malzeme -> SurfaceTool
var _jewel: StandardMaterial3D
var _edge: ShaderMaterial
var _gold: StandardMaterial3D
var _dark: StandardMaterial3D
var _worn: StandardMaterial3D        # altının gölgede kalmış tonu
var _wrap: StandardMaterial3D
var _cord: StandardMaterial3D


func build(rusty: bool = false, sheathed: bool = false) -> void:
	_gold = _tint("altin", Color(0.58, 0.50, 0.42) if not rusty else Color(0.36, 0.24, 0.17), 6.0)
	_dark = _tint("altin", Color(0.22, 0.18, 0.15) if not rusty else Color(0.27, 0.17, 0.125), 6.0)
	_worn = _gold.duplicate()
	_worn.albedo_color = _gold.albedo_color.darkened(0.35) if not rusty else _gold.albedo_color.lightened(0.10)
	_wrap = _tint("deri_koyu", Color(0.95, 0.80, 0.70) if not rusty else Color(0.60, 0.52, 0.46), 3.0)
	_cord = _tint("deri_koyu", Color(0.55, 0.45, 0.38), 3.0)
	if rusty:
		_dark.roughness = 0.9
		_dark.metallic = 0.1
		_gold.roughness = 0.8
		_gold.metallic = 0.35
	_edge = ShaderMaterial.new()
	_edge.shader = preload("res://assets/world/shaders/pusat_namlu.gdshader")
	_edge.set_shader_parameter("pas", 1.0 if rusty else 0.0)
	_edge.set_shader_parameter("kir", load("res://assets/world/tex/demir.webp"))
	_edge.set_shader_parameter("boy", LONG)
	_edge.set_shader_parameter("en", WIDE)
	if sheathed:
		_sheath()
	else:
		_put(_blade(rusty), _edge)
		_collar(rusty)
	_guard()
	_handle()
	_eagle()
	_join()


## 0: sönük çelik, 1: ağızları ve tamgası ışıyor.
func shine(k: float) -> void:
	_edge.set_shader_parameter("isik", k)


func _tint(name: String, col: Color, often: float) -> StandardMaterial3D:
	var m: StandardMaterial3D = Kit.material(name).duplicate()
	m.albedo_color = m.albedo_color * col
	m.uv1_scale = Vector3.ONE * often
	m.metallic = minf(m.metallic, 0.65)
	return m


func _put(mesh: Mesh, mat: Material, at: Transform3D = Transform3D.IDENTITY) -> void:
	if not _parts.has(mat):
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		_parts[mat] = st
	(_parts[mat] as SurfaceTool).append_from(mesh, 0, at)


## Parçaları malzemesine göre birleştirir: yüzlerce parça yerine birkaç çizim.
func _join() -> void:
	for mat: Material in _parts:
		var mi := MeshInstance3D.new()
		mi.mesh = (_parts[mat] as SurfaceTool).commit()
		mi.material_override = mat
		add_child(mi)
	_parts.clear()


func _width(v: float) -> float:
	return lerpf(1.0, 0.74, clampf(v / 0.74, 0.0, 1.0)) * (1.0 - pow(clampf((v - 0.74) / 0.26, 0.0, 1.0), 1.45))


## Namlu: iki yüzlü, altı köşeli kesit; ortası düz ve oluklu, ağızları ince.
func _blade(rusty: bool) -> ArrayMesh:
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rows: int = 90
	var cut: Array = []                                  # paslı ağızdaki çentikler
	for j in rows + 1:
		cut.append([rng.randf_range(0.0, 0.10) if rusty and rng.randf() < 0.35 else 0.0, rng.randf_range(0.0, 0.10) if rusty and rng.randf() < 0.35 else 0.0])
	var us: Array = [0.0, 0.14, 0.36, 0.5, 0.64, 0.86, 1.0]
	var deep: Array = [0.0, 0.0034, 0.0042, 0.0030, 0.0042, 0.0034, 0.0]
	for side: float in [1.0, -1.0]:
		var base: int = 0 if side > 0.0 else (rows + 1) * us.size()
		for j in rows + 1:
			var v: float = float(j) / rows
			var w: float = maxf(_width(v), 0.004)
			for i in us.size():
				var x: float = (us[i] - 0.5) * WIDE * w
				if i == 0:
					x *= 1.0 - cut[j][0]
				elif i == us.size() - 1:
					x *= 1.0 - cut[j][1]
				st.set_color(Color(w, 0, 0))
				st.set_uv(Vector2(us[i], v))
				st.add_vertex(Vector3(x, -v * LONG, side * deep[i] * minf(1.0, w * 1.3) * (1.0 - 0.35 * v)))
		for j in rows:
			for i in us.size() - 1:
				var a: int = base + j * us.size() + i
				var n: int = us.size()
				for q: int in ([a, a + 1, a + n, a + 1, a + n + 1, a + n] if side > 0.0 else [a, a + n, a + 1, a + 1, a + n, a + n + 1]):
					st.add_index(q)
	st.generate_normals()
	st.generate_tangents()
	return st.commit()


## Kesitleri birbirine bağlayan gövde. part = [orta, birinci yarı eksen, ikinci yarı eksen]; power 2 = oval, büyüdükçe köşeli.
func _loft(parts: Array, mat: Material, power: float = 2.0, seg: int = 20) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var run: float = 0.0
	for j in parts.size():
		if j > 0:
			run += (parts[j][0] as Vector3).distance_to(parts[j - 1][0])
		for i in seg + 1:
			var a: float = i * TAU / seg
			var c: float = signf(cos(a)) * pow(absf(cos(a)), 2.0 / power)
			var s: float = signf(sin(a)) * pow(absf(sin(a)), 2.0 / power)
			st.set_uv(Vector2(float(i) / seg * 0.16, run))
			st.add_vertex(parts[j][0] + parts[j][1] * c + parts[j][2] * s)
	var turn: Vector3 = (parts[0][1] as Vector3).cross(parts[0][2])
	var out: bool = turn.dot(parts[1][0] - parts[0][0]) > 0.0
	for j in parts.size() - 1:
		for i in seg:
			var a: int = j * (seg + 1) + i
			var b: int = a + seg + 1
			for q: int in ([a, b, a + 1, a + 1, b, b + 1] if out else [a, a + 1, b, a + 1, b + 1, b]):
				st.add_index(q)
	for end: int in [0, parts.size() - 1]:               # uçlar kapalı
		var first: int = end * (seg + 1)
		var flip: bool = (end == 0) == out
		for i in range(1, seg - 1):
			for q: int in ([first, first + i, first + i + 1] if flip else [first, first + i + 1, first + i]):
				st.add_index(q)
	st.generate_normals()
	st.generate_tangents()
	_put(st.commit(), mat)


func _wire(a: Vector3, b: Vector3, r: float, mat: Material) -> void:
	var c := CylinderMesh.new()
	c.top_radius = r
	c.bottom_radius = r
	c.height = a.distance_to(b) + r
	c.radial_segments = 8
	c.rings = 1
	var y: Vector3 = (b - a).normalized()
	var x: Vector3 = y.cross(Vector3.BACK if absf(y.z) < 0.9 else Vector3.RIGHT).normalized()
	_put(c, mat, Transform3D(Basis(x, y, x.cross(y)), (a + b) * 0.5))


func _ring(y: float, r: Vector2, high: float, mat: Material) -> void:
	var p: Array = []
	for k: Array in [[-0.5, 0.90], [-0.32, 1.0], [0.32, 1.0], [0.5, 0.90]]:
		p.append([Vector3(0, y + high * k[0], 0), Vector3(r.x * k[1], 0, 0), Vector3(0, 0, r.y * k[1])])
	_loft(p, mat, 2.4, 24)


## Ağı üç yönde ayrı oranda ezer; yüzey yönleri de doğru kalır.
func _squeeze(src: Mesh, by: Vector3) -> ArrayMesh:
	var arr: Array = src.surface_get_arrays(0)
	var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	var n: PackedVector3Array = arr[Mesh.ARRAY_NORMAL]
	for i in v.size():
		v[i] *= by
		n[i] = (n[i] / by).normalized()
	arr[Mesh.ARRAY_VERTEX] = v
	arr[Mesh.ARRAY_NORMAL] = n
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	return m


## Bileziğin üç dilimi: yanlar kısa, orta dilim sivri uçlu; kenarları kabarık, içi oymalı.
func _collar(rusty: bool) -> void:
	for face: float in [1.0, -1.0]:
		for s: float in [-1.0, 0.0, 1.0]:
			var half: float = 0.0128 if s == 0.0 else 0.0098
			var x: float = s * 0.0232
			var low: float = -0.060 if s == 0.0 else -0.050
			var z: float = 0.0066 if s == 0.0 else 0.0054
			_loft([[Vector3(x, -0.006, face * z * 0.5), Vector3(half, 0, 0), Vector3(0, 0, z * 0.5)], [Vector3(x, low, face * z * 0.5), Vector3(half, 0, 0), Vector3(0, 0, z * 0.5)], [Vector3(x, low - (0.026 if s == 0.0 else 0.004), face * z * 0.42), Vector3(half * (0.06 if s == 0.0 else 0.9), 0, 0), Vector3(0, 0, z * 0.35)]], _dark, 7.0)
			var f: float = face * (z + 0.0004)
			var rim: Array = [Vector3(x - half, -0.008, f), Vector3(x - half, low, f), Vector3(x, low - 0.025, f * 0.86) if s == 0.0 else Vector3(x, low - 0.004, f), Vector3(x + half, low, f), Vector3(x + half, -0.008, f)]
			for i in rim.size() - 1:
				_wire(rim[i], rim[i + 1], 0.0013, _gold)
			if rusty and s == 0.0:                            # pasın altında silik tamga
				_faint_mark(f)
				continue
			for i in 4:                                       # balık sırtı oyma
				var y: float = -0.016 - i * 0.0105
				_wire(Vector3(x - half * 0.72, y, f * 0.97), Vector3(x, y - 0.006, f * 0.97), 0.0007, _gold)
				_wire(Vector3(x, y - 0.006, f * 0.97), Vector3(x + half * 0.72, y, f * 0.97), 0.0007, _gold)


## Kın: namlunun biçimini izleyen deri kılıf; ağzı, iki bileziği ve ucu tunç, ortasında dikiş.
func _sheath() -> void:
	var half: Callable = func(v: float) -> Vector2: return Vector2(WIDE * 0.5 * lerpf(1.0, 0.74, clampf(v / 0.9, 0.0, 1.0)) + 0.005, lerpf(0.0125, 0.0095, v))
	var p: Array = []
	for i in 15:
		var v: float = i / 14.0 * 0.96
		var r: Vector2 = half.call(v)
		p.append([Vector3(0, -0.010 - v * LONG, 0), Vector3(r.x, 0, 0), Vector3(0, 0, r.y)])
	_loft(p, _wrap, 2.6, 24)
	for k: Array in [[0.0, 0.055, _gold], [0.060, 0.008, _dark], [0.255, 0.030, _gold], [0.560, 0.022, _gold], [0.840, 0.008, _dark]]:      # ağızlık ve bilezikler
		var a: Vector2 = half.call(k[0]) + Vector2(0.0022, 0.0022)
		var b: Vector2 = half.call(k[0] + k[1] / LONG) + Vector2(0.0022, 0.0022)
		var top: float = -0.009 - k[0] * LONG
		_loft([[Vector3(0, top, 0), Vector3(a.x * 0.97, 0, 0), Vector3(0, 0, a.y * 0.92)], [Vector3(0, top - 0.002, 0), Vector3(a.x, 0, 0), Vector3(0, 0, a.y)], [Vector3(0, top - k[1] + 0.002, 0), Vector3(b.x, 0, 0), Vector3(0, 0, b.y)], [Vector3(0, top - k[1], 0), Vector3(b.x * 0.97, 0, 0), Vector3(0, 0, b.y * 0.92)]], k[2], 2.6, 24)
	var tip: Array = []                                      # uç demiri: sivrilerek kapanır
	for k: Array in [[0.865, 1.0], [0.93, 0.98], [0.975, 0.80], [1.005, 0.46], [1.022, 0.16]]:
		var r: Vector2 = (half.call(minf(k[0], 1.0)) + Vector2(0.0022, 0.0022)) * k[1]
		tip.append([Vector3(0, -0.010 - k[0] * LONG, 0), Vector3(r.x, 0, 0), Vector3(0, 0, maxf(r.y, 0.003))])
	_loft(tip, _gold, 2.6, 24)
	for face: float in [1.0, -1.0]:
		var z: float = face * 0.0146
		for i in 3:                                            # ağızlıkta balık sırtı oyma
			var y: float = -0.020 - i * 0.012
			_wire(Vector3(-0.024, y, z * 0.95), Vector3(0, y - 0.010, z), 0.0010, _dark)
			_wire(Vector3(0, y - 0.010, z), Vector3(0.024, y, z * 0.95), 0.0010, _dark)
		for i in 44:                                           # orta dikiş
			var v: float = 0.085 + i * 0.0172
			if (v > 0.245 and v < 0.300) or (v > 0.550 and v < 0.595) or v > 0.83:
				continue
			var d: float = face * (half.call(v) as Vector2).y
			_wire(Vector3(-0.0035, -0.010 - v * LONG, d), Vector3(0.0035, -0.014 - v * LONG, d), 0.0010, _cord)
		for v: float in [0.274, 0.574]:                        # bileziklerin taşı
			var gem := SphereMesh.new()
			gem.radius = 0.0045
			gem.height = 0.009
			_put(gem, _ember(), Transform3D(Basis(), Vector3(0, -0.010 - v * LONG, face * ((half.call(v) as Vector2).y + 0.0015))))


func _faint_mark(z: float) -> void:
	var c := Vector3(0, -0.037, z * 0.97)
	_wire(c + Vector3(0, 0.022, 0), c + Vector3(0, -0.022, 0), 0.0010, _worn)
	for k: Array in [[0.0165, 1.0, 0.0080], [-0.0130, -1.0, 0.0068]]:      # üstte yukarı, altta aşağı açılan yay
		for i in 8:
			var a: float = PI * i / 8.0
			var b: float = PI * (i + 1) / 8.0
			_wire(c + Vector3(cos(a) * k[2], k[0] - sin(a) * k[2] * k[1], 0), c + Vector3(cos(b) * k[2], k[0] - sin(b) * k[2] * k[1], 0), 0.0010, _worn)


## Balçak: ortası kalkan gibi kabarık, kolları hafif aşağı kavisli, uçları balta ağzı gibi açılır.
func _guard() -> void:
	var p: Array = []
	for i in 33:
		var u: float = (i - 16) / 16.0
		var a: float = absf(u)
		var high: float = 0.0095 + 0.0075 * exp(-pow(a / 0.24, 2.0)) + 0.0085 * pow(a, 7.0)
		var thick: float = 0.0088 + 0.0062 * exp(-pow(a / 0.30, 2.0)) + 0.0016 * pow(a, 8.0)
		if i == 0 or i == 32:
			high *= 0.82
			thick *= 0.75
		p.append([Vector3(u * 0.094, 0.006 - 0.010 * a * a + 0.006 * pow(a, 6.0), 0), Vector3(0, high, 0), Vector3(0, 0, thick)])
	_loft(p, _gold, 3.2, 24)
	for face: float in [1.0, -1.0]:
		for k: Array in [[0.0, 0.0078, 0.0148], [0.021, 0.0050, 0.0122], [-0.021, 0.0050, 0.0122]]:      # baklava kabartmalar
			var c := Vector3(k[0], 0.006, face * k[2])
			var q: Array = [c + Vector3(-k[1], 0, 0), c + Vector3(0, k[1], 0), c + Vector3(k[1], 0, 0), c + Vector3(0, -k[1], 0)]
			for i in 4:
				_wire(q[i], q[(i + 1) % 4], 0.0011, _gold)
			var gem := SphereMesh.new()
			gem.radius = k[1] * 0.52
			gem.height = k[1] * 0.9
			_put(gem, _dark if k[0] != 0.0 else _ember(), Transform3D(Basis(), c - Vector3(0, 0, face * 0.001)))
		for s: float in [-1.0, 1.0]:                          # kollardaki kıvrımlar
			for i in 5:
				var x: float = s * (0.036 + i * 0.0088)
				var z: float = face * (0.0101 - i * 0.0002)
				_wire(Vector3(x, 0.0095 - i * 0.0011, z), Vector3(x + s * 0.0058, -0.0005 - i * 0.0011, z), 0.0008, _dark)


func _ember() -> StandardMaterial3D:
	if _jewel == null:
		_jewel = StandardMaterial3D.new()
		_jewel.albedo_color = Color(0.20, 0.035, 0.02)
		_jewel.roughness = 0.18
	return _jewel


## Kabza: ortası şişkin ağaç, üstünde çapraz dolanan deri şeritler, iki ucunda bilezik.
func _handle() -> void:
	var fat: Callable = func(k: float) -> Vector2: return Vector2(0.0150, 0.0118) * (1.0 + 0.14 * sin(k * PI) - 0.10 * k)
	var p: Array = []
	for i in 15:
		var k: float = i / 14.0
		var r: Vector2 = fat.call(k)
		p.append([Vector3(0, 0.014 + GRIP * k, 0), Vector3(r.x, 0, 0), Vector3(0, 0, r.y)])
	_loft(p, _wrap)
	for dir: float in [1.0, -1.0]:
		for lane in 2:
			var was := Vector3.INF
			for i in 73:
				var k: float = i / 72.0
				var a: float = dir * k * TAU * 2.5 + lane * PI
				var r: Vector2 = fat.call(k)
				var q := Vector3(cos(a) * r.x, 0.022 + (GRIP - 0.016) * k, sin(a) * r.y)
				if was != Vector3.INF:
					_wire(was, q, 0.0017, _cord)
				was = q
	_ring(0.020, Vector2(0.0185, 0.0150), 0.007, _gold)
	_ring(0.028, Vector2(0.0170, 0.0136), 0.004, _dark)
	_ring(0.014 + GRIP - 0.010, Vector2(0.0160, 0.0130), 0.004, _dark)
	_ring(0.014 + GRIP - 0.002, Vector2(0.0178, 0.0145), 0.007, _gold)


## Kartal başı: boyun tüyleriyle bilezikten çıkar, gagası +x'e kıvrılır, ense tüyleri arkada sivrilir.
func _eagle() -> void:
	var o := Vector3(0, 0.014 + GRIP, 0)
	var line: Array = [[0.000, 0.000, 0.0140, 0.0118], [0.000, 0.010, 0.0142, 0.0116], [-0.001, 0.021, 0.0168, 0.0126], [0.000, 0.033, 0.0200, 0.0146], [0.004, 0.044, 0.0195, 0.0152]]
	var p: Array = []
	for k: Array in line:                                     # boyun ve baş: yukarı
		p.append([o + Vector3(k[0], k[1], 0), Vector3(k[2], 0, 0), Vector3(0, 0, k[3])])
	for k: Array in [[0.0060, 0.0525, 0.0160, 0.0130], [0.0070, 0.0590, 0.0095, 0.0080], [0.0072, 0.0610, 0.0020, 0.0020]]:      # tepesi kapanır
		p.append([o + Vector3(k[0], k[1], 0), Vector3(k[2], 0, 0), Vector3(0, 0, k[3])])
	_loft(p, _gold, 2.0, 24)
	var beak: Array = []
	for k: Array in [[0.014, 0.0430, 0.0, 0.0118, 0.0112], [0.024, 0.0425, -0.10, 0.0100, 0.0088], [0.031, 0.0405, -0.35, 0.0080, 0.0066], [0.0375, 0.0365, -0.75, 0.0060, 0.0046], [0.0412, 0.0305, -1.15, 0.0040, 0.0030], [0.0420, 0.0240, -1.45, 0.0010, 0.0009]]:
		beak.append([o + Vector3(k[0], k[1], 0), Vector3(-sin(k[2]), cos(k[2]), 0) * k[3], Vector3(0, 0, k[4])])
	_loft(beak, _gold, 2.3)
	var back: Array = []
	for k: Array in [[-0.006, 0.0440, 0.0140, 0.0125], [-0.018, 0.0360, 0.0115, 0.0100], [-0.028, 0.0240, 0.0072, 0.0070], [-0.034, 0.0120, 0.0012, 0.0015]]:
		back.append([o + Vector3(k[0], k[1], 0), Vector3(0.35, 0.94, 0) * k[2], Vector3(0, 0, k[3])])
	_loft(back, _gold, 2.0)
	for face: float in [1.0, -1.0]:
		_wire(o + Vector3(0.005, 0.0535, face * 0.0125), o + Vector3(0.0225, 0.0485, face * 0.0095), 0.0015, _gold)        # kaş
		_wire(o + Vector3(0.020, 0.0370, face * 0.0092), o + Vector3(0.0340, 0.0345, face * 0.0052), 0.0010, _dark)        # gaga yarığı
		var eye := SphereMesh.new()
		eye.radius = 0.0026
		eye.height = 0.0052
		_put(eye, _ember(), Transform3D(Basis(), o + Vector3(0.0145, 0.0468, face * 0.0125)))
	var feather := SphereMesh.new()                          # üst üste binen boyun ve ense tüyleri
	feather.radius = 0.5
	feather.height = 1.0
	feather.radial_segments = 10
	feather.rings = 6
	var thin: ArrayMesh = _squeeze(feather, Vector3(0.0092, 0.0150, 0.0042))
	for row in 4:
		var h: float = 0.031 - row * 0.0078
		var r := Vector2(0.0192 - row * 0.0016, 0.0142 - row * 0.0009)
		for i in 13:
			var a: float = (i + 0.5 * (row % 2)) * TAU / 13.0
			if cos(a) > 0.80 and row < 2:
				continue                                          # gaganın altı düz kalır
			var out := Vector3(cos(a), 0, sin(a) * 1.3).normalized()
			var basis_ := Basis(Vector3.UP.cross(out), (Vector3.UP + out * -0.22).normalized(), out)
			_put(thin, _gold if (i + row) % 2 else _worn, Transform3D(basis_.orthonormalized(), o + Vector3(cos(a) * r.x - 0.0015, h, sin(a) * r.y)))
