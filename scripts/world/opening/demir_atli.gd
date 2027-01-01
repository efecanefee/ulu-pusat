extends "res://scripts/world/opening/zirhli.gd"
## Demir Ordu atlısının parçaları: yüzü örten demir maske ve tuğlu miğfer, pul göğüslük, omuzluk, eğri kılıç, meşale.
## Parçalar kişinin duruşuna göre (ayak y = 0, yüz +z) kurulur; takan sahne kemiğe bağlar.

const HEAD := 1.585                          # miğferin oturduğu yükseklik


## Maske: kaş, burun, elmacık ve kapalı dudak tek levhada dövülmüş; göz yarıkları boş, alnında boynuzlu tamga.
func mask_and_helmet(chief: bool) -> void:
	_palette()
	_rng.seed = 9
	var iron: StandardMaterial3D = _tint("demir", Color(1.05, 1.05, 1.15) if chief else Color(0.30, 0.30, 0.35), 2.0)
	iron.roughness = 0.30 if chief else 0.42
	iron.metallic = 0.45
	iron.cull_mode = BaseMaterial3D.CULL_DISABLED
	var y: float = HEAD
	var g := func(x: float, m: float, s: float) -> float: return exp(-pow((x - m) / s, 2.0))
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var nu: int = 120
	var nv: int = 130
	var hole: Array = []
	for j in nv + 1:
		for i in nu + 1:
			var u: float = float(i) / nu * 2.0 - 1.0
			var v: float = float(j) / nv                      # 0 çene, 1 alın
			var a: float = u * 1.42
			var wide: float = 0.100 * (0.60 + 0.40 * smoothstep(0.0, 0.42, v))
			var p := Vector3(sin(a) * wide, y - 0.085 + v * 0.232, cos(a) * (0.108 + 0.012 * smoothstep(0.0, 0.3, v)) + 0.030)
			var s: float = absf(u)
			var e := Vector2((s - 0.315) / 0.165, (v - 0.625 - 0.055 * (s - 0.315) / 0.165) / 0.034)      # dışa kalkan dar göz yarığı
			var q: float = e.length()
			var r: float = 0.0
			r += 0.027 * g.call(u, 0.0, 0.075 + 0.05 * smoothstep(0.62, 0.40, v)) * smoothstep(0.37, 0.43, v) * smoothstep(0.80, 0.62, v)           # burun
			r += 0.007 * g.call(s, 0.10, 0.05) * g.call(v, 0.425, 0.030)                                                                 # kanatları
			r += 0.013 * g.call(v, 0.735 + 0.05 * s, 0.032) * smoothstep(0.78, 0.55, s) * smoothstep(0.0, 0.06, s)                       # çatık kaş
			r += 0.010 * g.call(s, 0.47, 0.17) * g.call(v, 0.47, 0.085)                                                                 # elmacık
			r -= 0.010 * g.call(s, 0.40, 0.15) * g.call(v, 0.29, 0.085)                                                                 # çökük yanak
			r += 0.009 * smoothstep(0.24, 0.13, s) * (g.call(v, 0.300, 0.018) + 1.1 * g.call(v, 0.252, 0.020))                            # dudaklar
			r -= 0.006 * smoothstep(0.26, 0.20, s) * g.call(v, 0.277, 0.007)
			r += 0.012 * g.call(u, 0.0, 0.22) * g.call(v, 0.115, 0.070)                                                                 # çene
			r -= 0.010 * g.call(q, 1.0, 0.75)
			r += 0.0045 * g.call(q, 1.25, 0.16)                                                                                         # yarığın kıvrık kenarı
			r += 0.0035 * smoothstep(0.94, 0.97, maxf(s, 1.0 - v * 1.6))                                                                  # dış kenar
			r += 0.0008 * _rng.randf()
			p += Vector3(sin(a) * 0.55, 0, cos(a)) * r
			hole.append(q < 1.0)
			st.set_uv(Vector2(u * 0.11, v * 0.23))
			st.add_vertex(p)
	for j in nv:
		for i in nu:
			var a: int = j * (nu + 1) + i
			if hole[a] and hole[a + 1] and hole[a + nu + 1] and hole[a + nu + 2]:
				continue
			for q: int in [a, a + nu + 1, a + 1, a + 1, a + nu + 1, a + nu + 2]:
				st.add_index(q)
	st.generate_normals()
	st.generate_tangents()
	_put(st.commit(), iron)
	_loft([[Vector3(0, y - 0.09, 0.028), Vector3(0.050, 0, 0), Vector3(0, 0, 0.070)], [Vector3(0, y, 0.026), Vector3(0.084, 0, 0), Vector3(0, 0, 0.096)], [Vector3(0, y + 0.12, 0.022), Vector3(0.094, 0, 0), Vector3(0, 0, 0.104)], [Vector3(0, y + 0.17, 0.02), Vector3(0.05, 0, 0), Vector3(0, 0, 0.05)]], _black, 2.0, 20)
	for s: float in [-1.0, 1.0]:                            # yarıkların dibinde sezilen göz
		var eye := SphereMesh.new()
		eye.radius = 0.0125
		eye.height = 0.025
		var glow := StandardMaterial3D.new()
		glow.albedo_color = Color(0.05, 0.035, 0.03)
		glow.roughness = 0.12
		_put(eye, glow, Transform3D(Basis(), Vector3(s * 0.0395, y + 0.061, 0.119)))
	var skull: Array = []                                   # dilimli miğfer
	for k: Array in [[0.100, 1.00], [0.140, 1.02], [0.185, 0.93], [0.225, 0.74], [0.260, 0.48], [0.290, 0.24], [0.325, 0.11], [0.365, 0.07]]:
		skull.append([Vector3(0, y + k[0], 0.016), Vector3(0.120 * k[1], 0, 0), Vector3(0, 0, 0.134 * k[1])])
	_loft(skull, iron, 2.0, 36)
	for i in 8:
		var a: float = (i + 0.5) * TAU / 8.0
		for j in skull.size() - 2:
			_wire(skull[j][0] + skull[j][1] * 1.02 * sin(a) + skull[j][2] * 1.02 * cos(a), skull[j + 1][0] + skull[j + 1][1] * 1.02 * sin(a) + skull[j + 1][2] * 1.02 * cos(a), 0.0042, _gold if chief else _iron)
	_loft([[Vector3(0, y + 0.096, 0.016), Vector3(0.120, 0, 0), Vector3(0, 0, 0.136)], [Vector3(0, y + 0.100, 0.016), Vector3(0.127, 0, 0), Vector3(0, 0, 0.144)], [Vector3(0, y + 0.132, 0.016), Vector3(0.127, 0, 0), Vector3(0, 0, 0.144)], [Vector3(0, y + 0.136, 0.016), Vector3(0.121, 0, 0), Vector3(0, 0, 0.137)]], _gold if chief else _dark, 2.0, 36)
	for i in 24:
		var a: float = i * TAU / 24.0
		var b := SphereMesh.new()
		b.radius = 0.0052
		b.height = 0.0104
		b.radial_segments = 8
		b.rings = 4
		_put(b, _steel, Transform3D(Basis(), Vector3(sin(a) * 0.127, y + 0.116, cos(a) * 0.144 + 0.016)))
	_scales(func(u: float, v: float) -> Vector3: return Vector3(sin(u) * lerpf(0.118, 0.175, v), y + 0.100 - v * 0.235, cos(u) * lerpf(0.130, 0.150, v) + 0.016 - 0.012 * v), 8, Vector2(0.028, 0.046), 1.08, TAU - 1.08)      # ense ve yanak pulları
	if chief:                                               # alnındaki demir tamga: gövde ve iki boynuz
		var c := Vector3(0, y + 0.170, 0.150)
		_wire(c - Vector3(0, 0.026, -0.006), c + Vector3(0, 0.022, -0.006), 0.0052, _gold)
		for s: float in [-1.0, 1.0]:
			var p: Vector3 = c + Vector3(0, 0.016, -0.004)
			for k in 7:
				var q: Vector3 = c + Vector3(s * 0.040 * sin((k + 1) * 0.27), 0.016 + 0.040 * (1.0 - cos((k + 1) * 0.30)), -0.006 - 0.0035 * k)
				_wire(p, q, 0.0048 - 0.0004 * k, _gold)
				p = q
	_wire(Vector3(0, y + 0.35, 0.016), Vector3(0, y + 0.42, 0.016), 0.0065, _gold if chief else _iron)
	var hair: StandardMaterial3D = _tint("deri_koyu", Color(0.50, 0.42, 0.40), 1.0)
	hair.normal_enabled = false
	for i in 90 if chief else 40:                            # kara at kılından tuğ: arkaya dökülür
		var a: float = _rng.randf() * TAU
		var go := Vector3(cos(a) * 0.30, 0, sin(a) * 0.30 - 0.62)
		var long: float = _rng.randf_range(0.20, 0.42) * (1.2 if chief else 0.8)
		var p: Array = []
		for j in 8:
			var k: float = j / 7.0
			p.append([Vector3(0, y + 0.41 + long * (0.85 * k - 1.45 * k * k), 0.016) + go * long * k * 1.05, 0.0050 * (1.0 - 0.8 * k)])
		_tube(p, hair, 5)
	_join()


## Pul göğüslük, kat kat omuzluk ve deri kuşaklar.
func cuirass(chief: bool) -> void:
	_palette()
	_rng.seed = 21
	_scales(func(u: float, v: float) -> Vector3: return _body(u, 1.475 - v * 0.44) * Vector3(1.04, 1, 1.12) + Vector3(0, 0, 0.012), 10, Vector2(0.036, 0.060), 0.0, TAU, 5 if chief else 0)
	_scales(func(u: float, v: float) -> Vector3: return _body(u, 1.02 - v * 0.20) * Vector3(1.08 + 0.10 * v, 1, 1.14 + 0.10 * v) + Vector3(0, 0, 0.010), 5, Vector2(0.040, 0.064), 0.0, TAU)
	_ring(1.035, Vector2(0.222, 0.190), 0.055, _wrap)
	_disc(Vector3(0, 1.035, 0.192), Vector3(0, 0, 1), 0.042)
	if chief:
		_disc(Vector3(0, 1.31, 0.200), Vector3(0, 0.12, 1).normalized(), 0.066)
	for s: float in [-1.0, 1.0]:
		for k in 3:
			var far: float = 0.215 + k * 0.040
			var high: float = 1.505 - k * 0.056 - k * k * 0.006
			_scales(func(u: float, v: float) -> Vector3: return Vector3(s * (far - 0.055 * (1.0 - v) + 0.030 * v), high + 0.035 * (1.0 - v) - 0.055 * v - 0.030 * absf(sin(u)), -s * sin(u) * (0.150 - k * 0.006)), 2, Vector2(0.040, 0.070), -1.35, 1.35)
	_join()


## Eğri kılıç: kabzanın ortası sıfırda, namlu +y yönünde, sırtı +x yanına kıvrılır.
func sabre() -> void:
	_palette()
	var steel: StandardMaterial3D = _tint("demir", Color(0.95, 0.95, 1.0), 2.0)
	steel.roughness = 0.20
	steel.metallic = 0.85
	var p: Array = []
	for i in 22:
		var k: float = i / 21.0
		var w: float = 0.0185 * (1.0 - 0.25 * k) * (1.0 if k < 0.86 else maxf(0.05, (1.0 - k) / 0.14))
		p.append([Vector3(0.20 * k * k, 0.075 + 0.80 * k, 0), Vector3(w, -w * 0.45 * k, 0), Vector3(0, 0, 0.0035 * (1.0 - 0.5 * k))])
	_loft(p, steel, 1.5, 12)
	_loft([[Vector3(-0.006, -0.085, 0), Vector3(0.0165, 0, 0), Vector3(0, 0, 0.013)], [Vector3(0, -0.02, 0), Vector3(0.0145, 0, 0), Vector3(0, 0, 0.0115)], [Vector3(0, 0.062, 0), Vector3(0.0160, 0, 0), Vector3(0, 0, 0.013)]], _wrap, 2.2, 16)
	_wire(Vector3(-0.060, 0.064, 0), Vector3(0.060, 0.070, 0), 0.0075, _gold)
	for s: float in [-1.0, 1.0]:
		var b := SphereMesh.new()
		b.radius = 0.0115
		b.height = 0.023
		_put(b, _gold, Transform3D(Basis(), Vector3(s * 0.062, 0.067 + s * 0.003, 0)))
	_loft([[Vector3(-0.008, -0.108, 0), Vector3(0.012, 0, 0), Vector3(0, 0, 0.011)], [Vector3(-0.007, -0.098, 0), Vector3(0.021, 0, 0), Vector3(0, 0, 0.017)], [Vector3(-0.006, -0.084, 0), Vector3(0.018, 0, 0), Vector3(0, 0, 0.014)]], _gold, 2.0, 16)
	_join()


## Meşale: tutulan yer sıfırda; ucu yağlı bez sarılı, +y.
func torch() -> void:
	_palette()
	_tube([[Vector3(0, -0.22, 0), 0.015], [Vector3(0, 0.34, 0), 0.019]], _skin, 10)
	for i in 9:
		_tube([[Vector3(0, 0.30 + i * 0.016, 0), 0.030 + 0.006 * sin(i * 0.4)], [Vector3(0.003, 0.318 + i * 0.016, 0), 0.029 + 0.006 * sin(i * 0.4)]], _black, 10)
	_join()
