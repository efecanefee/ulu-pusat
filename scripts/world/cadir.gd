extends "res://scripts/world/pusat_model.gd"
## Ayrıntılı keçe çadır: dışarıdan (outside) ve içeriden (inside); bir de bekçinin sandığının ahşabı ve demirleri.

const TEX := "res://assets/world/tex/%s.webp"
const TALL := 1.60                          # dış duvar
const TOP := 2.93                           # dış tepe

var _rng := RandomNumberGenerator.new()


## Dokulu malzeme: kece_ak ya da tahta.
func _stuff(name: String, col: Color, rough: float, bumps: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_texture = load(TEX % name)
	m.albedo_color = col
	m.normal_enabled = true
	m.normal_texture = load(TEX % (name + "_n"))
	m.normal_scale = bumps
	m.roughness = rough
	m.metallic_specular = 0.25
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	return m


## Kumaş: f(u, v) -> yer, w(u, v) -> doku yeri.
func _cloth(f: Callable, w: Callable, nu: int, nv: int, mat: Material) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for j in nv + 1:
		for i in nu + 1:
			var u: float = float(i) / nu
			var v: float = float(j) / nv
			st.set_uv(w.call(u, v))
			st.add_vertex(f.call(u, v))
	for j in nv:
		for i in nu:
			var a: int = j * (nu + 1) + i
			for q: int in [a, a + nu + 1, a + 1, a + 1, a + nu + 1, a + nu + 2]:
				st.add_index(q)
	st.generate_normals()
	st.generate_tangents()
	_put(st.commit(), mat)


## Yol boyunca giden ağaç ya da ip. size: yarı en ve yarı kalınlık; out: kalınlığın baktığı yön; power: 2 yuvarlak, 8 köşeli.
func _beam(pts: Array, size: Vector2, out: Vector3, mat: Material, power: float = 2.0, seg: int = 8, often: float = 0.9) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var run: float = _rng.randf() * 3.0                     # her parçada damar başka
	var off: float = _rng.randf()
	var around: float = maxf(0.05, (size.x + size.y) * 4.0 * often)
	var row: Array = []
	for a in seg:                                            # kesit
		var g: float = (a + 0.5) * TAU / seg
		var k: float = pow(pow(absf(cos(g)), power) + pow(absf(sin(g)), power), -1.0 / power)
		row.append(Vector2(cos(g), sin(g)) * k)
	for i in pts.size():
		var go: Vector3 = ((pts[mini(i + 1, pts.size() - 1)] as Vector3) - (pts[maxi(i - 1, 0)] as Vector3)).normalized()
		var side: Vector3 = go.cross(out).normalized()
		var deep: Vector3 = side.cross(go)
		if i > 0:
			run += (pts[i] as Vector3).distance_to(pts[i - 1])
		for a in seg + 1:
			var q: Vector2 = row[a % seg]
			st.set_uv(Vector2(off + around * a / seg, run * often))
			st.set_normal((side * signf(q.x) * pow(absf(q.x), power - 1.0) / size.x + deep * signf(q.y) * pow(absf(q.y), power - 1.0) / size.y).normalized())
			st.add_vertex((pts[i] as Vector3) + side * q.x * size.x + deep * q.y * size.y)
	for i in pts.size() - 1:
		for a in seg:
			var b: int = i * (seg + 1) + a
			for q: int in [b, b + 1, b + seg + 1, b + 1, b + seg + 2, b + seg + 1]:
				st.add_index(q)
	var n: int = pts.size() * (seg + 1)
	for end: int in [0, pts.size() - 1]:                     # uçların kapağı
		for a in seg:
			st.set_uv(Vector2(off, run) + (row[a] as Vector2) * 0.03)
			var go: Vector3 = ((pts[1] as Vector3) - (pts[0] as Vector3)).normalized() if end == 0 else ((pts[end] as Vector3) - (pts[end - 1] as Vector3)).normalized()
			var side: Vector3 = go.cross(out).normalized()
			st.set_normal(go * (-1.0 if end == 0 else 1.0))
			st.add_vertex((pts[end] as Vector3) + side * (row[a] as Vector2).x * size.x + side.cross(go) * (row[a] as Vector2).y * size.y)
		for a in range(1, seg - 1):
			for q: int in ([n, n + a + 1, n + a] if end == 0 else [n, n + a, n + a + 1]):
				st.add_index(q)
		n += seg
	st.generate_tangents()
	_put(st.commit(), mat)


func _round(a: float, r: float, y: float) -> Vector3:
	return Vector3(sin(a) * r, y, cos(a) * r)


## Halka boyunca ip ya da ağaç.
func _hoop(r: float, y: float, size: Vector2, mat: Material, power: float = 2.0, n: int = 48, sag: float = 0.0, seg: int = 6) -> void:
	for half in 4:
		var p: Array = []
		for i in n / 4 + 1:
			var a: float = (half + i * 4.0 / n) * TAU / 4.0
			p.append(_round(a, r, y + sag * sin(a * 5.0 + y * 9.0)))
		_beam(p, size, Vector3.UP, mat, power, seg)


# --- dış ---

## Çatının yüzeyi: t 0 saçak, 1 tepe. Uyluklar keçeyi kaldırır, araları çöker.
func _roof(a: float, t: float, r: float, lift: float = 0.0, slack: float = 1.0) -> Vector3:
	var flat: float = lerpf(r * 1.045, r * 0.165, t)
	var y: float = TALL + 0.02 + (TOP - TALL) * (1.24 * t - 0.24 * t * t)
	var sag: float = 0.045 * sin(PI * clampf(t * 1.05, 0.0, 1.0)) * (0.5 - 0.5 * cos(a * 26.0)) * slack + 0.014 * sin(a * 7.0 + t * 5.0)
	return _round(a, flat + lift * 0.5, y - sag + lift)


## Kapı +Z yönünde. Yarıçap 3 için kurulur; çağıran enine ölçekler.
func outside(r: float, kind: int) -> void:
	_rng.seed = 40 + kind
	var felt: StandardMaterial3D = _stuff("kece_ak", [Color(1.02, 0.98, 0.92), Color(0.93, 0.86, 0.77), Color(1.0, 0.94, 0.84)][kind % 3], 0.97, 0.8)
	var old: StandardMaterial3D = _stuff("kece_ak", Color(0.60, 0.52, 0.44), 0.98, 1.0)
	var wood: StandardMaterial3D = _stuff("tahta", Color(0.95, 0.80, 0.68), 0.82, 1.0)
	var rope: StandardMaterial3D = _tint("deri", Color(0.78, 0.66, 0.52), 1.0)
	var trim: StandardMaterial3D = _tint(["kumas_kirmizi", "kumas_mavi", "kumas_kirmizi"][kind % 3], Color(0.80, 0.72, 0.68), 1.0)
	trim.cull_mode = BaseMaterial3D.CULL_DISABLED
	var ropes: Array = [0.50, 1.12]
	for k in 4:                                              # üst üste binen duvar keçeleri
		var from: float = 0.17 + k * (TAU - 0.34) / 4.0
		var wide: float = (TAU - 0.34) / 4.0 + (0.16 if k < 3 else 0.0)
		var push: float = _rng.randf() * 9.0
		_cloth(func(u: float, v: float) -> Vector3:
			var a: float = from + u * wide
			var y: float = lerpf(0.02 + 0.02 * sin(a * 9.0 + push), TALL + 0.03, v)
			var rr: float = r + 0.012 + 0.035 * u + 0.014 * sin(a * 23.0 + push) * (1.0 - v) + 0.010 * sin(a * 9.0 + v * 4.0)
			for h: float in ropes:                              # ip keçeyi sıkar
				rr -= 0.030 * exp(-pow((y - h) / 0.07, 2.0))
			return _round(a, rr, y),
			func(u: float, v: float) -> Vector2: return Vector2((from + u * wide) * r + push, -v * TALL) * 0.55, 36, 14, felt)
		_cloth(func(u: float, v: float) -> Vector3:              # üstteki keçenin dikişli kenarı
			var y: float = lerpf(0.03, TALL, v)
			return _round(from + wide - u * 0.022, r + 0.052 + 0.006 * sin(u * PI), y),
			func(u: float, v: float) -> Vector2: return Vector2(u * 0.1, v * 2.0), 2, 10, trim)
	_cloth(func(u: float, v: float) -> Vector3:                 # yere yakın eski keçe etek
		var a: float = 0.17 + u * (TAU - 0.34)
		return _round(a, r + 0.060 + 0.035 * (1.0 - v) + 0.012 * sin(a * 31.0), lerpf(-0.08, 0.27 + 0.02 * sin(a * 13.0), v)),
		func(u: float, v: float) -> Vector2: return Vector2(u * TAU * r, -v * 0.35) * 0.55, 140, 3, old)
	for h: float in ropes:
		_hoop(r + 0.040, h, Vector2(0.016, 0.016), rope, 2.0, 64, 0.018)
		_hoop(r + 0.040, h + 0.045, Vector2(0.013, 0.013), rope, 2.0, 64, 0.022)
	for k in 2:                                              # çatının iki büyük keçesi; önden arkaya biner
		var from: float = -0.10 + k * PI
		_cloth(func(u: float, v: float) -> Vector3:
			var a: float = from + u * (PI + 0.20)
			var p: Vector3 = _roof(a, v, r, 0.012 + 0.020 * (u if k == 0 else 1.0 - u))
			if v < 0.001:
				p.y -= 0.05 + 0.018 * sin(a * 17.0)
			return p,
			func(u: float, v: float) -> Vector2: return Vector2((from + u * PI) * r * 0.62, -v * 3.0) * 0.55, 110, 12, felt)
		for e: float in [0.0, PI + 0.20]:                      # kenar biyesi
			_cloth(func(u: float, v: float) -> Vector3:
				var t: float = v
				return _roof(from + e + (u - 0.5) * 0.10 / lerpf(r, r * 0.3, t), t, r, 0.040),
				func(u: float, v: float) -> Vector2: return Vector2(u * 0.1, v * 3.0), 2, 12, trim)
	var band: StandardMaterial3D = _tint("altin_serit", Color(0.75, 0.62, 0.55), 1.0)
	band.metallic = 0.0
	band.cull_mode = BaseMaterial3D.CULL_DISABLED
	_cloth(func(u: float, v: float) -> Vector3:                 # saçaktan sarkan nakışlı kuşak
		var a: float = u * TAU
		return _round(a, r + 0.070 + 0.010 * sin(a * 37.0) * v, TALL + 0.01 - v * (0.27 + 0.010 * sin(a * 19.0))),
		func(u: float, v: float) -> Vector2: return Vector2(u * 22.0, v), 148, 3, band)
	for i in 11:                                             # çatıyı baklava gibi saran ipler
		for s: float in [-1.0, 1.0]:
			var p: Array = []
			for j in 17:
				var t: float = j / 16.0
				p.append(_roof(i * TAU / 11.0 + s * 0.62 * t, t * 0.97, r, 0.040, 0.25))
			_beam(p, Vector2(0.012, 0.012), Vector3.UP, rope, 2.0, 5)
			if i % 2 == 0 and s > 0.0:                          # saçaktan aşağı bağ
				var a: float = i * TAU / 11.0
				if absf(wrapf(a, -PI, PI)) > 0.25:
					_beam([_roof(a, 0.0, r, 0.045), _round(a + 0.02, r + 0.09, 1.1), _round(a + 0.03, r + 0.13, 0.30), _round(a + 0.03, r + 0.42, -0.02)], Vector2(0.011, 0.011), _round(a, 1.0, 0.0), rope, 2.0, 5)
					_beam([_round(a + 0.03, r + 0.46, 0.16), _round(a + 0.03, r + 0.40, -0.12)], Vector2(0.022, 0.022), Vector3.RIGHT, wood, 2.0, 6)
	_crown(r * 0.175, TOP + 0.09, wood)
	_cloth(func(u: float, v: float) -> Vector3:                 # yarı açık tündük örtüsü
		var x: float = (u - 0.5) * 2.0
		var z: float = lerpf(-1.55, 0.05, v)
		var q := Vector2(x * 1.25, z) * r * 0.20
		var d: float = q.length() / (r * 0.20)
		return Vector3(q.x, TOP + 0.31 - 0.21 * d * d + 0.012 * sin(x * 7.0), q.y),
		func(u: float, v: float) -> Vector2: return Vector2(u, v) * 0.7, 14, 10, felt)
	for s: float in [-1.0, 1.0]:
		var p: Array = [Vector3(s * 1.2 * r * 0.20, TOP - 0.06, 0.0)]
		for j in 7:
			p.append(_roof(s * (1.55 - 0.05 * j), 0.92 - j * 0.15, r, 0.045, 0.2))
		_beam(p, Vector2(0.011, 0.011), Vector3.UP, rope, 2.0, 5)
	_door(r + 0.03, 0.47, 1.48, wood)
	var rug: StandardMaterial3D = _tint("hali_kirmizi", Color(0.95, 0.85, 0.78), 1.0)
	rug.cull_mode = BaseMaterial3D.CULL_DISABLED
	_cloth(func(u: float, v: float) -> Vector3:                 # kapı kilimi: katlı, alt ucu hafif savruk
		var x: float = (u - 0.5) * 0.94
		return Vector3(x, 1.46 - v * 1.40, r + 0.035 + 0.018 * sin(u * 15.0) * v + 0.05 * v * v),
		func(u: float, v: float) -> Vector2: return Vector2(u, v), 24, 14, rug)
	var roll: Array = [Vector3(-0.52, 1.50, r + 0.12), Vector3(0.0, 1.475, r + 0.13), Vector3(0.52, 1.50, r + 0.12)]
	_beam(roll, Vector2(0.065, 0.065), Vector3.UP, old, 2.0, 12)
	for x: float in [-0.3, 0.3]:
		_ring_at(Vector3(x, 1.485, r + 0.125), 0.071, trim)
	_join()
	for c: MeshInstance3D in get_children():                # keçenin gölgesini içteki sade kabuk düşürür: duvarda benek olmaz
		if c.material_override in [felt, old, trim, band, rug]:
			c.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var hull := CylinderMesh.new()
	hull.bottom_radius = r - 0.10
	hull.top_radius = r - 0.10
	hull.height = TALL
	hull.radial_segments = 40
	hull.rings = 1
	_put(hull, felt, Transform3D(Basis.IDENTITY, Vector3.UP * TALL * 0.5))
	hull.bottom_radius = r - 0.02
	hull.top_radius = r * 0.16
	hull.height = TOP - TALL
	_put(hull, felt, Transform3D(Basis.IDENTITY, Vector3.UP * ((TALL + TOP) * 0.5 - 0.02)))
	_join()
	(get_child(-1) as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY


func _ring_at(at: Vector3, r: float, mat: Material) -> void:
	var t := TorusMesh.new()
	t.inner_radius = r - 0.012
	t.outer_radius = r + 0.006
	t.rings = 12
	t.ring_segments = 6
	_put(t, mat, Transform3D(Basis(Vector3.BACK, PI * 0.5), at))


## Söveler, oymalı lento ve eşik. half: açıklığın yarısı.
func _door(z: float, half: float, tall: float, wood: Material) -> void:
	for s: float in [-1.0, 1.0]:
		_beam([Vector3(s * (half + 0.055), -0.05, z), Vector3(s * (half + 0.055), tall + 0.05, z)], Vector2(0.058, 0.062), Vector3.BACK, wood, 9.0, 12)
		_beam([Vector3(s * (half + 0.060), 0.10, z + 0.060), Vector3(s * (half + 0.060), tall, z + 0.060)], Vector2(0.022, 0.014), Vector3.BACK, wood, 3.0, 8)
	_beam([Vector3(-half - 0.20, tall + 0.055, z), Vector3(half + 0.20, tall + 0.055, z)], Vector2(0.062, 0.075), Vector3.BACK, wood, 9.0, 12)
	_beam([Vector3(-half - 0.13, tall + 0.135, z), Vector3(half + 0.13, tall + 0.135, z)], Vector2(0.026, 0.055), Vector3.BACK, wood, 5.0, 12)
	_beam([Vector3(-half - 0.12, 0.03, z), Vector3(half + 0.12, 0.03, z)], Vector2(0.050, 0.075), Vector3.BACK, wood, 6.0, 12)
	for s: float in [-1.0, 1.0]:                             # lentonun koç boynuzu oyması
		for m: float in [-1.0, 1.0]:
			var p: Array = []
			for i in 13:
				var q: float = i / 12.0
				var g: float = q * 4.6
				p.append(Vector3(s * half * 0.5 + m * (0.030 + (0.050 - 0.032 * q) * (1.0 - cos(g)) * 0.5 + 0.035 * sin(g) * (1.0 - q * 0.6)), tall + 0.055 + 0.030 * cos(g) * (1.0 - q * 0.5), z + 0.076))
			_beam(p, Vector2(0.006, 0.006), Vector3.BACK, wood, 2.0, 5)


## Tündük: kalın çember, iç çember ve kubbe gibi kabaran çıtalar.
func _crown(r: float, y: float, wood: Material) -> void:
	_hoop(r, y, Vector2(0.040, 0.050), wood, 5.0, 40, 0.0, 10)
	_hoop(r * 0.93, y + 0.055, Vector2(0.020, 0.022), wood, 3.0, 40, 0.0, 8)
	for turn: float in [0.0, PI * 0.5]:
		for k: float in [-1.0, 0.0, 1.0]:
			var p: Array = []
			var half: float = sqrt(1.0 - pow(k * 0.22, 2.0)) * r * 0.97
			for i in 9:
				var x: float = (i / 4.0 - 1.0) * half
				p.append((Vector3(x, y + 0.03 + 0.15 * r * (1.0 - pow(x / half, 2.0)) * 1.6, k * 0.22 * r)).rotated(Vector3.UP, turn))
			_beam(p, Vector2(0.015, 0.011), Vector3.UP, wood, 4.0, 8)


# --- iç ---

## Duvar yarıçapı, duvar ve tepe yüksekliği, tündük yarıçapı, kapının yarı açısı.
func inside(r: float, tall: float, top: float, hole: float, door: float, cloth: Color, tree: Color) -> void:
	_rng.seed = 7
	var felt: StandardMaterial3D = _stuff("kece_ak", cloth, 0.97, 0.9)
	var wood: StandardMaterial3D = _stuff("tahta", tree, 0.72, 1.0)
	var cord: StandardMaterial3D = _tint("deri", tree * 1.15, 1.0)
	var paint: StandardMaterial3D = _tint("kumas_kirmizi", tree * 0.95, 1.0)
	_cloth(func(u: float, v: float) -> Vector3:                 # duvar keçesi: kafesin gözlerinden hafif kabarır
		var a: float = door + u * (TAU - 2.0 * door)
		var net: float = sin(a * 30.0 + v * 9.0) * sin(a * 30.0 - v * 9.0)
		return _round(a, r + 0.010 - 0.020 * net + 0.012 * sin(a * 5.0 + v * 3.0), v * (tall + 0.06)),
		func(u: float, v: float) -> Vector2: return Vector2(u * TAU * r, -v * tall) * 0.50, 220, 14, felt)
	_cloth(func(u: float, v: float) -> Vector3:                 # çatı keçesi: uylukların arasında sarkar
		var a: float = u * TAU
		var sag: float = 0.050 * (0.5 - 0.5 * cos(a * 28.0)) * sin(PI * clampf(v + 0.06, 0.0, 1.0)) + 0.016 * sin(a * 11.0 + v * 9.0)
		return _round(a, lerpf(r + 0.02, hole, v), lerpf(tall + 0.05, top + 0.03, v) - sag),
		func(u: float, v: float) -> Vector2: return Vector2(u * TAU * r * 0.62, -v * 3.1) * 0.50, 168, 14, felt)
	_cloth(func(u: float, v: float) -> Vector3:                 # kapının üstünde kalan duvar parçası
		return _round(-door + u * 2.0 * door, r + 0.01, lerpf(minf(1.74, tall), tall + 0.06, v)),
		func(u: float, v: float) -> Vector2: return Vector2(u, v) * 0.5, 8, 1, felt)
	var n: int = 56                                          # kafes: iki kat yassı çıta, kesişmede sırım düğüm
	var lean: float = 0.34
	var high: float = tall - 0.06
	for i in n:
		var a0: float = i * TAU / n
		for s: float in [-1.0, 1.0]:
			var p: Array = []
			for k in 7:
				var f: float = k / 6.0
				var a: float = a0 + s * lean * f
				if absf(wrapf(a, -PI, PI)) > door + 0.045:
					p.append(_round(a, r - 0.045 - 0.012 * s, 0.03 + f * high))
				elif p.size() > 1:
					break
				else:
					p.clear()
			if p.size() > 1:
				_beam(p, Vector2(0.0175, 0.0065), -_round(a0 + s * lean * 0.5, 1.0, 0.0), wood, 4.0, 8)
		for k in 7:
			var f: float = k * TAU / n / (2.0 * lean)
			var a: float = a0 + lean * f
			if f > 1.0 or absf(wrapf(a, -PI, PI)) < door + 0.06:
				continue
			var knot := SphereMesh.new()
			knot.radius = 0.011
			knot.height = 0.016
			knot.radial_segments = 7
			knot.rings = 3
			_put(knot, cord, Transform3D(Basis.IDENTITY, _round(a, r - 0.066, 0.03 + f * high)))
	for i in 28:                                             # uyluklar: dipte bükük, tepede inceltilmiş
		var a: float = i * TAU / 28.0
		var p: Array = [_round(a, r - 0.085, tall - 0.20), _round(a, r - 0.088, tall - 0.08), _round(a, r - 0.13, tall + 0.03), _round(a, r - 0.25, tall + 0.095)]
		for k in range(1, 5):
			p.append((p[3] as Vector3).lerp(_round(a, hole - 0.02, top - 0.015), k / 4.0))
		if absf(wrapf(a, -PI, PI)) < door + 0.02:
			p = p.slice(2)
		_beam(p, Vector2(0.023, 0.026), _round(a + PI * 0.5, 1.0, 0.0), wood, 2.6, 8)
		var up: Vector3 = (_round(a, hole, top) - _round(a, r - 0.25, tall + 0.095)).normalized()
		for q: Array in [[0.10, 0.10], [0.24, 0.025], [0.29, 0.025], [2.28, 0.12], [2.45, 0.025]]:      # boyalı halkalar
			var at: Vector3 = _round(a, r - 0.25, tall + 0.095) + up * q[0]
			_beam([at, at + up * q[1]], Vector2(0.0245, 0.0275), _round(a + PI * 0.5, 1.0, 0.0), paint, 2.6, 8)
		if absf(wrapf(a, -PI, PI)) > door + 0.05:                # kafese bağ
			for q: float in [-0.155, -0.143, -0.131]:
				_beam([_round(a - 0.012, r - 0.055, tall + q), _round(a, r - 0.118, tall + q + 0.006), _round(a + 0.012, r - 0.055, tall + q)], Vector2(0.005, 0.005), Vector3.UP, cord, 2.0, 5)
	_crown(hole, top, wood)
	_door(r - 0.05, sin(door) * r - 0.03, 1.66, wood)
	_join()


# --- sandık ---

## Gövde: beş yatık tahta, köşe dikmeleri, dövme demir kuşaklar, kilit aynası.
func chest_body(tree: Color, steel: Color) -> void:
	_rng.seed = 21
	var wood: StandardMaterial3D = _stuff("tahta", tree, 0.62, 1.2)
	var iron: StandardMaterial3D = _tint("demir", steel, 2.0)
	for face: Array in [[0.0, 0.315, 1.19], [PI, 0.315, 1.19], [PI * 0.5, 0.595, 0.60], [-PI * 0.5, 0.595, 0.60]]:
		var turn := Basis(Vector3.UP, face[0])
		for k in 4:
			var y: float = 0.082 + k * 0.145
			_beam([turn * Vector3(-face[2] * 0.5, y, face[1] - 0.02), turn * Vector3(face[2] * 0.5, y, face[1] - 0.02)], Vector2(0.0705, 0.022 + 0.002 * (k % 2)), turn * Vector3.BACK, wood, 10.0, 16, 1.1)
	for x: float in [-0.60, 0.60]:
		for z: float in [-0.305, 0.305]:
			_beam([Vector3(x, -0.02, z), Vector3(x, 0.585, z)], Vector2(0.032, 0.032), Vector3.BACK, wood, 7.0, 12)
	for x: float in [-0.36, -0.01, 0.34]:
		_strap([Vector3(x, 0.02, 0.322), Vector3(x, 0.575, 0.322)], Vector3.BACK, iron, 6)
	for x: float in [-0.585, 0.585]:
		for y: float in [0.055, 0.525]:                         # köşebentler
			_strap([Vector3(x - signf(x) * 0.14, y, 0.341), Vector3(x + signf(x) * 0.052, y, 0.341)], Vector3.BACK, iron, 2)
			_strap([Vector3(signf(x) * 0.638, y, 0.335), Vector3(signf(x) * 0.638, y, 0.16)], Vector3(signf(x), 0, 0), iron, 2)
	_beam([Vector3(-0.625, 0.583, 0.322), Vector3(0.625, 0.583, 0.322)], Vector2(0.012, 0.022), Vector3.BACK, iron, 5.0, 10)
	# kilit aynası: kabaralı levha, anahtar deliği
	_beam([Vector3(-0.185, 0.385, 0.322), Vector3(-0.185, 0.555, 0.322)], Vector2(0.072, 0.008), Vector3.BACK, iron, 6.0, 16)
	_beam([Vector3(-0.185, 0.42, 0.328), Vector3(-0.185, 0.64, 0.330)], Vector2(0.021, 0.009), Vector3.BACK, iron, 5.0, 10)
	var dark := StandardMaterial3D.new()
	dark.albedo_color = Color(0.008, 0.007, 0.006)
	_beam([Vector3(-0.140, 0.43, 0.3285), Vector3(-0.140, 0.465, 0.3285)], Vector2(0.006, 0.003), Vector3.BACK, dark, 2.0, 8)
	for x: float in [-0.245, -0.125]:
		for y: float in [0.40, 0.54]:
			_stud(Vector3(x, y, 0.331), Vector3.BACK, iron)
	for x: float in [-0.655, 0.655]:                         # yan kulplar
		var p: Array = []
		for i in 13:
			var g: float = PI + i * PI / 12.0
			p.append(Vector3(x, 0.34 + sin(g) * 0.085, cos(g) * 0.095))
		_beam(p, Vector2(0.011, 0.011), Vector3.RIGHT, iron, 2.0, 8)
		for z: float in [-0.095, 0.095]:
			_stud(Vector3(x - signf(x) * 0.012, 0.345, z), Vector3(signf(x), 0, 0), iron, 0.022)
	_join()


## Bombeli kapak: kavisli çıtalar; menteşe kenarı başlangıç noktası.
func chest_lid(tree: Color, steel: Color) -> void:
	_rng.seed = 33
	var wood: StandardMaterial3D = _stuff("tahta", tree, 0.62, 1.2)
	var iron: StandardMaterial3D = _tint("demir", steel, 2.0)
	var arc := func(q: float, grow: float) -> Vector3:
		var g: float = PI * q
		return Vector3(0, sin(g) * (0.155 + grow) + 0.018, 0.32 - cos(g) * (0.315 + grow))
	for k in 9:
		var c: Vector3 = arc.call((k + 0.5) / 9.0, 0.0)
		var out: Vector3 = (c - Vector3(0, -0.10, 0.32)).normalized()
		var half: float = (arc.call((k + 1) / 9.0, 0.0) as Vector3).distance_to(arc.call(k / 9.0, 0.0)) * 0.49
		_beam([c - Vector3(0.615, 0, 0), c + Vector3(0.615, 0, 0)], Vector2(half, 0.013), out, wood, 8.0, 14, 1.1)
	for x: float in [-0.60, 0.60]:                           # yan yüzler
		_cloth(func(u: float, v: float) -> Vector3:
			var p: Vector3 = arc.call(u, 0.0)
			return Vector3(x, lerpf(0.004, p.y, v), p.z),
			func(u: float, v: float) -> Vector2: return Vector2(v * 0.2, u * 0.6), 16, 2, wood)
	for x: float in [-0.60, -0.36, -0.01, 0.34, 0.60]:
		var p: Array = []
		for i in 15:
			p.append((arc.call(i / 14.0, 0.014) as Vector3) + Vector3(x, 0, 0))
		for i in 14:
			var mid: Vector3 = ((p[i] as Vector3) + (p[i + 1] as Vector3)) * 0.5
			_beam([p[i], p[i + 1]], Vector2(0.022, 0.004), (mid - Vector3(x, -0.10, 0.32)).normalized(), iron, 5.0, 8)
	_join()


func _strap(ends: Array, out: Vector3, iron: Material, studs: int) -> void:
	_beam(ends, Vector2(0.023, 0.0055), out, iron, 5.0, 10)
	for i in studs:
		_stud((ends[0] as Vector3).lerp(ends[1], (i + 0.5) / studs) + out * 0.005, out, iron)


func _stud(at: Vector3, out: Vector3, iron: Material, r: float = 0.0105) -> void:
	var s := SphereMesh.new()
	s.radius = r
	s.height = r * 1.5
	s.radial_segments = 10
	s.rings = 5
	_put(s, iron, Transform3D(Basis(Quaternion(Vector3.UP, out)), at))
