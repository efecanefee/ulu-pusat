extends "res://scripts/world/pusat_model.gd"
## Kırık hatıranın iki kişisi, onaylı resme göre. Yüzleri yoktur.
## armored(): pul pul dizilmiş zırh, kat kat omuzluk, tuğlu miğfer, yırtık pelerin. lady(): sırtı dönük kadın; üç kollu örgüler, gümüş pullar, kat kat pelerin.
## Ayaklar y = 0, yüz +z.

var _iron: StandardMaterial3D
var _steel: StandardMaterial3D
var _skin: StandardMaterial3D        # deri astar
var _black: StandardMaterial3D
var _rng := RandomNumberGenerator.new()
var _plate: ArrayMesh


func _palette() -> void:
	_rng.seed = 5
	_iron = _tint("demir", Color(0.36, 0.36, 0.42), 1.0)
	_iron.roughness = 0.42
	_steel = _tint("demir", Color(0.58, 0.58, 0.66), 1.0)
	_steel.roughness = 0.34
	_gold = _tint("altin", Color(0.46, 0.38, 0.30), 6.0)
	_dark = _tint("altin", Color(0.20, 0.17, 0.15), 6.0)
	_worn = _dark
	_wrap = _tint("deri_koyu", Color(0.8, 0.75, 0.78), 3.0)
	_cord = _tint("deri_koyu", Color(0.5, 0.45, 0.45), 3.0)
	_skin = _tint("deri", Color(0.20, 0.17, 0.17), 2.0)
	_black = StandardMaterial3D.new()
	_black.albedo_color = Color(0.004, 0.004, 0.006)
	_black.roughness = 1.0
	_black.metallic_specular = 0.0


## Tek pul: üstü yuvarlak, ortası kabarık levha. Eni ve boyu 1; yüzü +z.
func _scale_plate() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for j in 5:
		for i in 5:
			var u: float = i / 4.0 * 2.0 - 1.0
			var v: float = j / 4.0
			var w: float = 0.5 * (1.0 - 0.42 * pow(v, 5.0))
			var edge: float = maxf(absf(u), absf(v * 2.0 - 1.0))
			st.set_uv(Vector2(u * 0.05, v * 0.08) + Vector2(_rng.randf(), 0.0) * 0.0)
			st.add_vertex(Vector3(u * w, 0.5 - v + (0.09 * u * u if j == 4 else 0.0), 0.16 * (1.0 - pow(edge, 4.0)) + 0.05 * (1.0 - u * u)))
	for j in 4:
		for i in 4:
			var a: int = j * 5 + i
			for q: int in [a, a + 1, a + 5, a + 1, a + 6, a + 5]:
				st.add_index(q)
	st.generate_normals()
	st.generate_tangents()
	return st.commit()


## Bir yüzeye sıra sıra pul dizer. f(u, v) -> yer; u çevre, v yukarıdan aşağı.
func _scales(f: Callable, rows: int, size: Vector2, u0: float, u1: float, trim: int = 0) -> void:
	if _plate == null:
		_plate = _scale_plate()
	for j in rows:
		var v: float = (j + 0.5) / rows
		var run: float = 0.0
		for i in 24:
			run += (f.call(lerpf(u0, u1, i / 24.0), v) as Vector3).distance_to(f.call(lerpf(u0, u1, (i + 1) / 24.0), v))
		var n: int = maxi(3, roundi(run / (size.x * 0.80)))
		for i in n:
			var u: float = lerpf(u0, u1, (i + 0.5 + 0.5 * (j % 2)) / (n + 0.5))
			var p: Vector3 = f.call(u, v)
			var x: Vector3 = (f.call(u + 0.004, v) as Vector3) - f.call(u - 0.004, v)
			var y: Vector3 = (f.call(u, v - 0.01) as Vector3) - f.call(u, v + 0.01)
			x = x.normalized()
			y = (y - x * y.dot(x)).normalized()
			var z: Vector3 = x.cross(y)
			y = (y.rotated(x, 0.13 + _rng.randf_range(-0.05, 0.05))).rotated(z, _rng.randf_range(-0.05, 0.05))      # alt ucu hafif kalkık durur
			z = x.cross(y).normalized()
			x = y.cross(z)
			var mat: Material = _gold if trim > 0 and j % trim == trim - 1 else (_steel if _rng.randf() < 0.30 else _iron)
			_put(_plate, mat, Transform3D(Basis(x * size.x, y * size.y, z * 0.016), p + z * 0.004))


## Yüzey: f(u, v); iki yüzü de görünür.
func _cloth(f: Callable, nu: int, nv: int, mat: Material, uv: Vector2) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for j in nv + 1:
		for i in nu + 1:
			st.set_uv(Vector2(float(i) / nu, float(j) / nv) * uv)
			st.add_vertex(f.call(float(i) / nu, float(j) / nv))
	for j in nv:
		for i in nu:
			var a: int = j * (nu + 1) + i
			for q: int in [a, a + 1, a + nu + 1, a + 1, a + nu + 2, a + nu + 1]:
				st.add_index(q)
	st.generate_normals()
	st.generate_tangents()
	_put(st.commit(), mat)


func _tube(pts: Array, mat: Material, seg: int = 12) -> void:
	var parts: Array = []
	for i in pts.size():
		var d: Vector3 = ((pts[mini(i + 1, pts.size() - 1)][0] as Vector3) - pts[maxi(i - 1, 0)][0]).normalized()
		var x: Vector3 = d.cross(Vector3.BACK if absf(d.z) < 0.8 else Vector3.RIGHT).normalized()
		parts.append([pts[i][0], x * pts[i][1], x.cross(d) * pts[i][1]])
	_loft(parts, mat, 2.0, seg)


func _ragged(name: String, col: Color, often: float) -> StandardMaterial3D:
	var m: StandardMaterial3D = _tint(name, col, often)
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.metallic = 0.0
	return m


## Gövdenin kesiti: yükseklikte [y, yan, ön].
func _body(a: float, y: float) -> Vector3:
	var k: Array = [[0.42, 0.315, 0.250], [0.72, 0.255, 0.200], [0.98, 0.200, 0.152], [1.10, 0.182, 0.138], [1.30, 0.216, 0.158], [1.47, 0.226, 0.150], [1.58, 0.170, 0.118], [1.64, 0.095, 0.085]]
	var i: int = 0
	while i < k.size() - 2 and y > k[i + 1][0]:
		i += 1
	var t: float = clampf((y - k[i][0]) / (k[i + 1][0] - k[i][0]), 0.0, 1.0)
	return Vector3(sin(a) * lerpf(k[i][1], k[i + 1][1], t), y, cos(a) * lerpf(k[i][2], k[i + 1][2], t))


## grip: kılıcı tutan sağ elin yeri; along: kabzanın yönü.
func armored(grip: Vector3, along: Vector3) -> void:
	_palette()
	var loft: Array = []                                  # içteki koyu kaftan
	for i in 15:
		var y: float = lerpf(0.40, 1.64, i / 14.0)
		var r: Vector3 = _body(PI * 0.5, y)
		loft.append([Vector3(0, y, 0), Vector3(r.x * 0.96, 0, 0), Vector3(0, 0, _body(0.0, y).z * 0.96)])
	_loft(loft, _skin, 2.2, 32)
	for s: float in [-1.0, 1.0]:                            # çizme
		_loft([[Vector3(s * 0.115, 0.52, 0.0), Vector3(0.080, 0, 0), Vector3(0, 0, 0.085)], [Vector3(s * 0.120, 0.30, -0.012), Vector3(0.068, 0, 0), Vector3(0, 0, 0.074)], [Vector3(s * 0.125, 0.12, -0.005), Vector3(0.050, 0, 0), Vector3(0, 0, 0.058)], [Vector3(s * 0.128, 0.05, 0.035), Vector3(0.052, 0, 0), Vector3(0, 0, 0.115)], [Vector3(s * 0.128, 0.0, 0.045), Vector3(0.055, 0, 0), Vector3(0, 0, 0.130)]], _wrap, 2.3)
		_scales(func(u: float, v: float) -> Vector3: return Vector3(s * 0.119 + sin(u) * 0.079, 0.50 - v * 0.34, cos(u) * 0.085 - 0.004), 7, Vector2(0.036, 0.062), -1.5, 1.5)      # dizlik
	_scales(func(u: float, v: float) -> Vector3: return _body(u, 1.50 - v * 0.44) * Vector3(1.03, 1, 1.05), 10, Vector2(0.034, 0.058), 0.0, TAU, 5)       # göğüs
	for side: Array in [[0.10, 1.52], [-1.52, -0.10], [1.62, 3.05], [-3.05, -1.62]]:                                                    # dört parçalı etek
		_scales(func(u: float, v: float) -> Vector3: return _body(u, 1.03 - v * 0.58) * Vector3(1.06 + 0.05 * v, 1, 1.08 + 0.07 * v), 13, Vector2(0.040, 0.064), side[0], side[1], 13)
	var belt: Array = []
	for y: float in [1.000, 1.008, 1.070, 1.078]:
		belt.append([Vector3(0, y, 0), Vector3(0.213 if y > 1.005 and y < 1.075 else 0.202, 0, 0), Vector3(0, 0, 0.168 if y > 1.005 and y < 1.075 else 0.158)])
	_loft(belt, _wrap, 2.1, 36)
	for k: Array in [[0.0, 0.052], [0.52, 0.021], [-0.52, 0.021], [0.95, 0.021], [-0.95, 0.021]]:                         # kuşak tokaları
		_disc(Vector3(sin(k[0]) * 0.214, 1.039, cos(k[0]) * 0.169), Vector3(sin(k[0]), 0, cos(k[0]) * 1.2).normalized(), k[1])
	_disc(Vector3(0, 1.33, 0.176), Vector3(0, 0.12, 1).normalized(), 0.072)                                            # göğüs aynası
	for s: float in [-1.0, 1.0]:                            # kat kat omuzluk
		for k in 4:
			var far: float = 0.215 + k * 0.040
			var high: float = 1.545 - k * 0.056 - k * k * 0.005
			_scales(func(u: float, v: float) -> Vector3: return Vector3(s * (far - 0.055 * (1.0 - v) + 0.030 * v), high + 0.035 * (1.0 - v) - 0.055 * v - 0.030 * absf(sin(u)), sin(u) * (0.155 - k * 0.006) * s * -1.0) if s < 0.0 else Vector3(far - 0.055 * (1.0 - v) + 0.030 * v, high + 0.035 * (1.0 - v) - 0.055 * v - 0.030 * absf(sin(u)), -sin(u) * (0.155 - k * 0.006)), 2, Vector2(0.040, 0.070), -1.35, 1.35, 0)
		_rivets(s)
	var bend := Vector3(-0.37, 1.20, 0.02)
	_arm(Vector3(-0.235, 1.48, 0.0), bend, grip - along * 0.0 + Vector3(0.0, 0.055, -0.045))
	_arm(Vector3(0.235, 1.48, 0.0), Vector3(0.355, 1.19, -0.03), Vector3(0.400, 0.93, 0.085))
	_fist(grip, along, 1.0)
	_fist(Vector3(0.405, 0.860, 0.110), Vector3(0.10, 0.25, 1.0).normalized(), -1.0)
	_helmet(1.66)
	var cloth: StandardMaterial3D = _ragged("kece_kara", Color(0.30, 0.29, 0.36), 2.0)
	_cloth(func(u: float, v: float) -> Vector3:                # pelerin: omuzdan arkaya, iki yana açılır; eteği yırtık
		var a: float = PI + (u - 0.5) * lerpf(3.0, 3.7, v)
		var fold: float = (0.050 * sin(u * 41.0) + 0.030 * sin(u * 73.0 + 1.0)) * smoothstep(0.05, 0.7, v)
		var tear: float = 0.10 * absf(sin(u * 57.0) * sin(u * 23.0 + 2.0)) * smoothstep(0.85, 1.0, v)
		var wide: float = lerpf(0.235, 0.62, pow(v, 1.15)) + fold
		return Vector3(sin(a) * wide, 1.56 - 1.53 * v + tear - 0.05 * sin(a) * sin(a) * (1.0 - v), cos(a) * (lerpf(0.13, 0.60, v * v) + fold) - 0.04), 110, 34, cloth, Vector2(3, 3))
	_join()


func _rivets(s: float) -> void:
	_tube([[Vector3(s * 0.10, 1.57, 0.115), 0.013], [Vector3(s * 0.165, 1.575, 0.05), 0.014], [Vector3(s * 0.175, 1.575, -0.05), 0.014], [Vector3(s * 0.11, 1.57, -0.12), 0.013]], _wrap)
	_disc(Vector3(s * 0.120, 1.548, 0.135), Vector3(s * 0.3, 0.25, 1).normalized(), 0.026)


## Kabartma halkalı yuvarlak levha.
func _disc(at: Vector3, out: Vector3, r: float) -> void:
	var x: Vector3 = Vector3.UP.cross(out).normalized()
	var y: Vector3 = out.cross(x)
	var p: Array = []
	for k: Array in [[1.0, -0.10], [1.0, 0.10], [0.90, 0.20], [0.78, 0.12], [0.52, 0.12], [0.42, 0.26], [0.16, 0.34], [0.01, 0.35]]:
		p.append([at + out * r * k[1], x * r * k[0], y * r * k[0]])
	_loft(p, _gold, 2.0, 24)
	for i in 10:
		var a: float = i * TAU / 10.0
		var c: Vector3 = at + (x * cos(a) + y * sin(a)) * r * 0.65 + out * r * 0.13
		_wire(c - (x * cos(a) + y * sin(a)) * r * 0.08, c + (x * cos(a) + y * sin(a)) * r * 0.08, r * 0.05, _dark)


func _arm(a: Vector3, b: Vector3, c: Vector3) -> void:
	_tube([[a, 0.078], [a.lerp(b, 0.5), 0.070], [b, 0.056], [b.lerp(c, 0.3), 0.058], [c, 0.040]], _skin, 16)
	for k: Array in [[a.lerp(b, 0.30), b, 0.078, 5], [b.lerp(c, 0.10), b.lerp(c, 0.95), 0.060, 6]]:
		var d: Vector3 = ((k[1] as Vector3) - k[0]).normalized()
		var x: Vector3 = d.cross(Vector3.BACK).normalized()
		var z: Vector3 = x.cross(d)
		_scales(func(u: float, v: float) -> Vector3: return (k[0] as Vector3).lerp(k[1], v) + (x * -cos(u) + z * sin(u)) * (k[2] as float) * (1.0 - 0.22 * v), k[3], Vector2(0.034, 0.064), 0.0, TAU)


## Zırh eldivenli, bir çubuğu saran yumruk.
func _fist(at: Vector3, along: Vector3, side: float) -> void:
	var out: Vector3 = along.cross(Vector3.UP if absf(along.y) < 0.7 else Vector3.RIGHT).normalized()
	var fwd: Vector3 = along.cross(out)
	for i in 4:
		var c: Vector3 = at + along * (0.030 - i * 0.021)
		var pts: Array = []
		for j in 8:
			var a: float = -0.6 + j * 0.68
			pts.append([c + (out * cos(a) * side + fwd * sin(a)) * 0.0285, 0.0118 - 0.0004 * j])
		_tube(pts, _iron, 8)
	_tube([[at + along * 0.050 - out * side * 0.030, 0.012], [at + along * 0.055 + fwd * 0.030, 0.013], [at + along * 0.045 + out * side * 0.026 + fwd * 0.012, 0.010]], _iron, 8)
	_tube([[at - out * side * 0.022 - fwd * 0.030 + along * 0.030, 0.026], [at - out * side * 0.022 - fwd * 0.030 - along * 0.035, 0.026]], _skin, 10)


## Dilimli sivri miğfer; yüz yeri karanlıktır.
func _helmet(y: float) -> void:
	_loft([[Vector3(0, y - 0.06, 0), Vector3(0.070, 0, 0), Vector3(0, 0, 0.075)], [Vector3(0, y + 0.06, 0.004), Vector3(0.092, 0, 0), Vector3(0, 0, 0.102)], [Vector3(0, y + 0.16, 0.004), Vector3(0.100, 0, 0), Vector3(0, 0, 0.112)], [Vector3(0, y + 0.20, 0), Vector3(0.05, 0, 0), Vector3(0, 0, 0.05)]], _black, 2.0, 20)
	var dome: Array = []
	for k: Array in [[0.130, 1.00], [0.170, 0.99], [0.215, 0.88], [0.255, 0.68], [0.290, 0.42], [0.318, 0.20], [0.345, 0.10], [0.375, 0.08]]:
		dome.append([Vector3(0, y + k[0], 0), Vector3(0.116 * k[1], 0, 0), Vector3(0, 0, 0.130 * k[1])])
	_loft(dome, _steel, 2.0, 32)
	for i in 8:                                             # dilim kirişleri
		var a: float = (i + 0.5) * TAU / 8.0
		for j in dome.size() - 2:
			_wire(dome[j][0] + dome[j][1] * 1.02 * sin(a) + dome[j][2] * 1.02 * cos(a), dome[j + 1][0] + dome[j + 1][1] * 1.02 * sin(a) + dome[j + 1][2] * 1.02 * cos(a), 0.0042, _gold)
	_ring(y + 0.137, Vector2(0.121, 0.135), 0.030, _gold)
	for i in 22:
		var a: float = i * TAU / 22.0
		var b := SphereMesh.new()
		b.radius = 0.0055
		b.height = 0.011
		b.radial_segments = 8
		b.rings = 4
		_put(b, _steel, Transform3D(Basis(), Vector3(sin(a) * 0.1215, y + 0.137, cos(a) * 0.1355)))
	_wire(Vector3(0, y + 0.130, 0.136), Vector3(0, y + 0.050, 0.128), 0.0075, _steel)              # burunluk
	_scales(func(u: float, v: float) -> Vector3: return Vector3(sin(u) * lerpf(0.114, 0.165, v), y + 0.125 - v * 0.215, cos(u) * lerpf(0.126, 0.150, v)), 8, Vector2(0.028, 0.046), 0.80, TAU - 0.80)      # yanak ve ense pulları
	var ball := SphereMesh.new()
	ball.radius = 0.017
	ball.height = 0.034
	_put(ball, _gold, Transform3D(Basis(), Vector3(0, y + 0.385, 0)))
	_wire(Vector3(0, y + 0.39, 0), Vector3(0, y + 0.44, 0), 0.006, _gold)
	for i in 46:                                            # miğferin at kılı sorgucu: yükselir, arkaya ve yana dökülür
		var a: float = _rng.randf() * TAU
		var go := Vector3(cos(a) * 0.5 + 0.35, 0, sin(a) * 0.5 - 0.35)
		var long: float = _rng.randf_range(0.16, 0.34)
		var p: Array = []
		for j in 7:
			var k: float = j / 6.0
			p.append([Vector3(0, y + 0.42 + long * (0.95 * k - 1.25 * k * k), 0) + go * long * k * 1.05, 0.0058 * (1.0 - 0.8 * k)])
		_tube(p, _black, 5)


## Üç kollu saç örgüsü.
func _braid(pts: Array, r: float, mat: Material) -> void:
	var curve := Curve3D.new()
	for p: Vector3 in pts:
		curve.add_point(p)
	for i in range(1, pts.size() - 1):
		var d: Vector3 = ((pts[i + 1] as Vector3) - pts[i - 1]) * 0.17
		curve.set_point_in(i, -d)
		curve.set_point_out(i, d)
	var long: float = curve.get_baked_length()
	var n: int = ceili(long / (r * 0.75))
	for s in 3:
		var tube: Array = []
		for i in n + 1:
			var k: float = float(i) / n
			var c: Vector3 = curve.sample_baked(long * k)
			var d: Vector3 = (curve.sample_baked(minf(long, long * k + 0.01)) - curve.sample_baked(maxf(0.0, long * k - 0.01))).normalized()
			var z: Vector3 = (Vector3(c.x, 0, c.z).normalized() + Vector3(0, 0, -0.2)).normalized()
			z = (z - d * z.dot(d)).normalized()
			var x: Vector3 = d.cross(z)
			var f: float = long * k / (r * 5.2) * TAU + s * TAU / 3.0
			var fat: float = r * (1.0 - 0.35 * k)
			tube.append([c + x * sin(f) * fat * 0.62 + z * sin(f * 2.0) * fat * 0.34, fat * 0.60])
		_tube(tube, mat, 8)


func lady() -> void:
	_palette()
	var hair: StandardMaterial3D = _tint("deri_koyu", Color(0.26, 0.21, 0.20), 1.0)
	hair.roughness = 0.62
	hair.metallic_specular = 0.35
	hair.normal_enabled = false
	var robe: StandardMaterial3D = _ragged("keten_koyu", Color(0.30, 0.38, 0.72), 1.0)
	var cape: StandardMaterial3D = _ragged("kece_kara", Color(0.36, 0.33, 0.38), 1.0)
	var silver: StandardMaterial3D = _tint("gumus", Color(0.85, 0.85, 0.95), 4.0)
	var top: float = 1.42
	_cloth(func(u: float, v: float) -> Vector3:                # kaftan
		var a: float = u * TAU
		var fold: float = (0.030 * sin(a * 11.0) + 0.018 * sin(a * 19.0 + 1.3)) * smoothstep(0.30, 1.0, v)
		var w: float = lerpf(0.16, 0.19, smoothstep(0.0, 0.15, v)) - 0.045 * exp(-pow((v - 0.32) / 0.12, 2.0)) + 0.26 * pow(maxf(0.0, v - 0.35), 1.3)
		return Vector3(sin(a) * (w + fold), top * (1.0 - v), cos(a) * (w * 0.78 + fold) - 0.16 * maxf(0.0, -cos(a)) * v * v * v), 96, 30, robe, Vector2(5, 4))
	for layer in 3:                                         # kat kat, uçları yırtık omuz örtüsü
		var drop: float = [1.30, 0.62, 0.30][layer]
		_cloth(func(u: float, v: float) -> Vector3:
			var a: float = PI + (u - 0.5) * 4.3
			var fold: float = (0.034 * sin(u * 33.0 + layer * 2.0) + 0.020 * sin(u * 61.0)) * smoothstep(0.1, 0.8, v)
			var tear: float = (0.09 * absf(sin(u * 47.0 + layer)) + 0.06 * absf(sin(u * 19.0))) * smoothstep(0.80, 1.0, v) * drop
			var wide: float = lerpf(0.085, 0.225 + 0.016 * (3 - layer), smoothstep(0.0, 0.16 / drop, v)) + 0.17 * v * v * drop + fold
			return Vector3(sin(a) * wide, top + 0.05 - 0.05 * smoothstep(0.0, 0.2, v) - v * drop + tear, cos(a) * (wide * 0.80) - 0.10 * v * v * drop), 100, 24, cape if layer != 1 else robe, Vector2(4, 3 * drop))
	for s: float in [-1.0, 1.0]:                            # kollar
		_tube([[Vector3(s * 0.19, top - 0.05, 0.0), 0.062], [Vector3(s * 0.265, top - 0.28, -0.01), 0.056], [Vector3(s * 0.300, top - 0.46, 0.03), 0.062], [Vector3(s * 0.315, top - 0.56, 0.06), 0.070]], robe, 14)
		_ring_at(Vector3(s * 0.313, top - 0.545, 0.055), 0.071)
		_tube([[Vector3(s * 0.315, top - 0.55, 0.06), 0.026], [Vector3(s * 0.318, top - 0.63, 0.075), 0.030], [Vector3(s * 0.312, top - 0.70, 0.085), 0.017]], _black, 10)
	var head := Vector3(0, top + 0.17, 0.01)
	_loft([[head + Vector3(0, -0.17, -0.01), Vector3(0.052, 0, 0), Vector3(0, 0, 0.055)], [head + Vector3(0, -0.08, 0), Vector3(0.075, 0, 0), Vector3(0, 0, 0.088)], [head + Vector3(0, 0.02, 0), Vector3(0.092, 0, 0), Vector3(0, 0, 0.108)], [head + Vector3(0, 0.08, 0), Vector3(0.082, 0, 0), Vector3(0, 0, 0.096)], [head + Vector3(0, 0.125, 0), Vector3(0.045, 0, 0), Vector3(0, 0, 0.05)], [head + Vector3(0, 0.137, 0), Vector3(0.004, 0, 0), Vector3(0, 0, 0.004)]], hair, 2.0, 28)
	for i in 64:                                            # tepeden taranmış saç tutamları
		var a: float = PI + (i / 63.0 - 0.5) * 4.4
		var pts: Array = []
		for j in 9:
			var b: float = j / 8.0
			var e: float = lerpf(1.45, -0.95, b)
			var p: Vector3 = head + Vector3(sin(a) * cos(e) * 0.096, sin(e) * 0.136 - 0.01, cos(a) * cos(e) * 0.112)
			pts.append([p + Vector3(_rng.randf_range(-1, 1), 0, _rng.randf_range(-1, 1)) * 0.003, 0.0075 * (0.5 + 0.5 * sin(PI * minf(b + 0.15, 1.0)))])
		_tube(pts, hair, 6)
	_loft([[head + Vector3(0, -0.10, 0.040), Vector3(0.050, 0, 0), Vector3(0, 0, 0.052)], [head + Vector3(0, -0.03, 0.040), Vector3(0.078, 0, 0), Vector3(0, 0, 0.078)], [head + Vector3(0, 0.05, 0.035), Vector3(0.076, 0, 0), Vector3(0, 0, 0.080)]], _black, 2.0, 20)      # yüzü gölgede kalır
	for i in 30:                                            # gümüş alın bağı
		var a: float = i * TAU / 30.0
		var b := SphereMesh.new()
		b.radius = 0.0075
		b.height = 0.015
		b.radial_segments = 8
		b.rings = 4
		_put(b, silver, Transform3D(Basis(), head + Vector3(sin(a) * 0.102, 0.045, cos(a) * 0.120)))
	for k in 7:                                             # sırta inen yedi örgü
		var x: float = (k - 3) / 3.0
		var a: float = PI + x * 1.25
		var from: Vector3 = head + Vector3(sin(a) * 0.085, -0.06, cos(a) * 0.095)
		var low: float = 0.78 - 0.16 * absf(x) + 0.05 * sin(k * 2.1)
		var pts: Array = [from, Vector3(-x * -0.095 * -1.0, top + 0.02, -0.175), Vector3(-x * 0.125, top - low * 0.45, -0.265), Vector3(-x * 0.145 + 0.012 * sin(k * 3.0), top - low * 0.75, -0.285), Vector3(-x * 0.150, top - low, -0.290)]
		pts[1].x = -x * 0.100
		_braid(pts, 0.0175 if k != 3 else 0.024, hair)
		for m: float in [0.42, 0.72, 1.0]:                      # örgüye dizilmiş pullar
			var c: Vector3 = (pts[2] as Vector3).lerp(pts[4], (m - 0.45) / 0.55) if m > 0.45 else (pts[1] as Vector3).lerp(pts[2], m / 0.45)
			_coin(c + Vector3(0, 0, -0.022), 0.017 if m < 1.0 else 0.022, silver)
	_join()


func _ring_at(at: Vector3, r: float) -> void:
	_loft([[at + Vector3(0, 0.02, 0), Vector3(r, 0, 0), Vector3(0, 0, r)], [at, Vector3(r * 1.06, 0, 0), Vector3(0, 0, r * 1.06)], [at - Vector3(0, 0.02, 0), Vector3(r * 1.02, 0, 0), Vector3(0, 0, r * 1.02)]], _dark, 2.0, 18)


func _coin(at: Vector3, r: float, mat: Material) -> void:
	_loft([[at + Vector3(0, 0, 0.002), Vector3(r, 0, 0), Vector3(0, r, 0)], [at - Vector3(0, 0, 0.002), Vector3(r, 0, 0), Vector3(0, r, 0)], [at - Vector3(0, 0, 0.004), Vector3(r * 0.7, 0, 0), Vector3(0, r * 0.7, 0)]], mat, 2.0, 14)
