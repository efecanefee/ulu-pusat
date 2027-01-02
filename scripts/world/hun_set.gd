extends "res://scripts/world/cadir.gd"
## Hun ordugâhının yapıları: koyu keçe çadır, bey konağı, kule, çit, tekerlekli ev arabası, tunç kazan, ağıl, post gergisi.
## Konak Priskos'un anlattığı gibidir: cilalı tahtadan, kuleli, çevresi süs için ahşap çitli. Çadır, araba ve kazan 5. yüzyıl bozkırındandır.

var felt_tone: Color = Color(0.46, 0.36, 0.28)          # bu çadırın keçe rengi
var _shade: Dictionary = {}


func _stuff(name: String, col: Color, rough: float, bumps: float) -> StandardMaterial3D:
	return super(name, col * felt_tone if name == "kece_ak" else col, rough, bumps)


func _wood(col: Color = Color(0.80, 0.62, 0.48), rough: float = 0.72) -> StandardMaterial3D:
	var key: String = "ahsap%s%s" % [col, rough]
	if not _shade.has(key):
		_shade[key] = _stuff("tahta", col, rough, 1.1)
	return _shade[key]


func _skin(name: String, col: Color, often: float = 1.0) -> StandardMaterial3D:
	var key: String = "%s%s%s" % [name, col, often]
	if not _shade.has(key):
		var m: StandardMaterial3D = _tint(name, col, often)
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
		_shade[key] = m
	return _shade[key]


func _bronze() -> StandardMaterial3D:
	if not _shade.has("tunc"):
		var m: StandardMaterial3D = _tint("demir", Color(0.52, 0.40, 0.25), 1.5)
		m.metallic = 0.85
		m.roughness = 0.46
		_shade["tunc"] = m
	return _shade["tunc"]


func _gilt() -> StandardMaterial3D:
	if not _shade.has("yaldiz"):
		var m: StandardMaterial3D = _tint("altin", Color(0.95, 0.74, 0.50), 2.0)
		m.metallic = 0.9
		m.roughness = 0.34
		_shade["yaldiz"] = m
	return _shade["yaldiz"]


func _garnet() -> StandardMaterial3D:
	if not _shade.has("lal"):
		var m := StandardMaterial3D.new()
		m.albedo_color = Color(0.30, 0.012, 0.018)
		m.roughness = 0.12
		m.metallic_specular = 0.9
		m.emission_enabled = true
		m.emission = Color(0.10, 0.002, 0.004)
		_shade["lal"] = m
	return _shade["lal"]


## Düz tahta: a'dan b'ye, yarı en w, yarı kalınlık k, yüzü out yönüne bakar.
func _plank(a: Vector3, b: Vector3, w: float, k: float, out: Vector3, mat: Material) -> void:
	_beam([a, b], Vector2(w, k), out, mat, 9.0, 8)


## Dönen gövde: profil (yarıçap, yükseklik).
func _turned(prof: Array, at: Vector3, mat: Material, seg: int = 32) -> void:
	var run: Array = [0.0]
	for i in range(1, prof.size()):
		run.append(run[i - 1] + (prof[i] as Vector2).distance_to(prof[i - 1]))
	_cloth(func(u: float, v: float) -> Vector3:
		var i: int = roundi(v * (prof.size() - 1))
		return at + Vector3(sin(u * TAU) * prof[i].x, prof[i].y, cos(u * TAU) * prof[i].x),
		func(u: float, v: float) -> Vector2: return Vector2(u * 3.0, run[roundi(v * (prof.size() - 1))]), seg, prof.size() - 1, mat)


func _ball(at: Vector3, r: Vector3, mat: Material, seg: int = 14) -> void:
	var s := SphereMesh.new()
	s.radius = 1.0
	s.height = 2.0
	s.radial_segments = seg
	s.rings = seg / 2
	_put(s, mat, Transform3D(Basis.from_scale(r), at))


# --- çadır ---

## Duman bacası gibi yükselen boyunlu keçe çadır. tone: keçenin rengi.
func tent(r: float, kind: int, tone: Color) -> void:
	felt_tone = tone
	outside(r, kind)
	var felt: StandardMaterial3D = _stuff("kece_ak", Color(0.86, 0.84, 0.80), 0.97, 0.9)
	var rope: StandardMaterial3D = _skin("deri", Color(0.78, 0.66, 0.52))
	_cloth(func(u: float, v: float) -> Vector3:                 # tündüğü saran boyun: ocak dumanı buradan çıkar
		var a: float = u * TAU
		var rr: float = lerpf(r * 0.34, r * 0.125, pow(v, 0.62)) + 0.012 * sin(a * 9.0 + v * 3.0) * (1.0 - v)
		return _round(a, rr, lerpf(TOP - 0.20, TOP + 0.98, v) + 0.03 * sin(a * 2.0) * v),
		func(u: float, v: float) -> Vector2: return Vector2(u * 3.0, -v * 1.3) * 0.55, 48, 10, felt)
	_hoop(r * 0.140, TOP + 0.90, Vector2(0.022, 0.022), _wood(), 2.0, 24)
	_hoop(r * 0.235, TOP + 0.20, Vector2(0.014, 0.014), rope, 2.0, 32)
	_join()


# --- bey konağı ---

## Cephesi +Z'ye bakan kalın tahta konak: 12 x 15 m, taş ayak üstünde, dik çatılı, dört oyma direkli sundurma.
func hall() -> void:
	_rng.seed = 91
	var wall: Material = _wood(Color(0.92, 0.66, 0.48), 0.58)
	var dark: Material = _wood(Color(0.50, 0.34, 0.26), 0.66)
	var roof: Material = _wood(Color(0.52, 0.47, 0.43), 0.86)
	var stone: Material = _stone()
	var gold: Material = _gilt()
	const W := 6.0                       # yarı en
	const D := 7.0                       # yarı boy
	const F := 0.95                      # döşeme
	const H := 4.55                      # saçak
	const P := 9.6                       # mahya
	for i in 74:                                              # taş ayak
		var g: float = i / 74.0 * 4.0
		var e: float = fposmod(g, 1.0) * 2.0 - 1.0
		var at: Vector3 = [Vector3(e * (W + 0.2), 0, D + 2.9), Vector3(W + 0.25, 0, e * (D + 1.6) + 1.3), Vector3(-e * (W + 0.2), 0, -D - 0.25), Vector3(-W - 0.25, 0, -e * (D + 1.6) + 1.3)][int(g)]
		for k in 2:
			_ball(at + Vector3(_rng.randf_range(-0.08, 0.08), 0.18 + k * 0.42, _rng.randf_range(-0.08, 0.08)), Vector3(_rng.randf_range(0.30, 0.46), _rng.randf_range(0.20, 0.28), _rng.randf_range(0.24, 0.36)), stone, 12)
	for i in 31:                                              # döşeme: sundurmanın tahtaları
		var x: float = lerpf(-W - 0.2, W + 0.2, i / 30.0)
		_plank(Vector3(x, F, -D), Vector3(x, F, D + 3.0), 0.205, 0.06, Vector3.UP, dark)
	var boards: int = 40
	for s: float in [-1.0, 1.0]:                              # yan duvarlar: dikine cilalı tahta
		for i in boards:
			var z: float = lerpf(-D, D, (i + 0.5) / boards)
			_plank(Vector3(s * (W - _rng.randf() * 0.03), F, z), Vector3(s * (W - 0.02), H + 0.1, z), D / boards * 0.97, 0.055, Vector3.RIGHT * s, wall)
		for z: float in [-D, -D * 0.34, D * 0.34, D]:
			_beam([Vector3(s * (W + 0.05), F - 0.1, z), Vector3(s * (W + 0.05), H + 0.25, z)], Vector2(0.19, 0.19), Vector3.RIGHT * s, dark, 7.0, 12)
		_beam([Vector3(s * (W + 0.08), H + 0.15, -D - 0.5), Vector3(s * (W + 0.08), H + 0.15, D + 3.0)], Vector2(0.15, 0.19), Vector3.RIGHT * s, dark, 7.0, 12)
		_beam([Vector3(s * (W + 0.07), 2.15, -D), Vector3(s * (W + 0.07), 2.15, D)], Vector2(0.10, 0.05), Vector3.RIGHT * s, dark, 7.0, 10)
	for e: float in [-1.0, 1.0]:                              # alın duvarları çatıya kadar
		for i in 36:
			var x: float = lerpf(-W, W, (i + 0.5) / 36.0)
			if e > 0.0 and absf(x) < 1.15:
				_plank(Vector3(x, 4.05, D), Vector3(x, lerpf(P, H, absf(x) / W) - 0.15, D), W / 36.0 * 0.97, 0.055, Vector3.BACK, wall)
				continue
			_plank(Vector3(x, F, e * D), Vector3(x, lerpf(P, H, absf(x) / W) - 0.15, e * D), W / 36.0 * 0.97, 0.055, Vector3.BACK * e, wall)
		_beam([Vector3(-W, H + 0.1, e * (D + 0.06)), Vector3(W, H + 0.1, e * (D + 0.06))], Vector2(0.18, 0.10), Vector3.BACK * e, dark, 7.0, 12)
	_gold_band(Vector3(-W, H + 0.1, D + 0.18), Vector3(W, H + 0.1, D + 0.18), 0.085)
	# çatı: üst üste binen yarma tahtalar
	var up: float = P - H
	var long: float = sqrt(W * W + up * up)
	for s: float in [-1.0, 1.0]:
		var down := Vector3(s * W, -up, 0) / long
		var face := Vector3(s * up, W, 0) / long
		_cloth(func(u: float, v: float) -> Vector3:            # tahtaların altı kapalı: ışık sızmaz
			return Vector3(0, P + 0.10, lerpf(-D - 0.85, D + 3.35, u)) + down * v * (long + 0.9) + face * 0.02,
			func(u: float, v: float) -> Vector2: return Vector2(v * 4.0, u * 9.0), 2, 2, dark)
		for j in 15:
			var t: float = -0.95 + j * (long + 1.05) / 15.0 * 1.0
			for i in 47:
				var z: float = lerpf(-D - 0.9, D + 3.5, (i + 0.5 + (0.5 if j % 2 else 0.0)) / 47.5)
				var from: Vector3 = Vector3(0, P + 0.12, z) + down * maxf(long + 0.0 - t - 0.62, 0.0) + face * (0.05 + _rng.randf() * 0.03)
				var len: float = 0.72 + _rng.randf() * 0.10
				_plank(from, from + down * len + face * 0.055, 0.182 * _rng.randf_range(0.82, 1.0), 0.020, face, roof)
		for z: float in [D + 3.45, D + 3.25, -D - 0.85]:        # saçak tahtası mahyada çaprazlanır, ucu at başı
			_beam([Vector3(s * (W + 1.02), H - 0.72, z), Vector3(s * 3.0, lerpf(P, H, 0.5) + 0.16, z), Vector3(0, P + 0.30, z), Vector3(-s * 0.55, P + 0.86, z)], Vector2(0.19, 0.055), Vector3.BACK, dark, 7.0, 10)
		_horse_head(Vector3(-s * 0.55, P + 0.86, D + 3.45), -s, dark, gold)
	_beam([Vector3(0, P + 0.20, -D - 0.9), Vector3(0, P + 0.20, D + 3.4)], Vector2(0.16, 0.12), Vector3.UP, dark, 4.0, 10)
	# sundurma direkleri
	for x: float in [-5.5, -2.3, 2.3, 5.5]:
		var foot := Vector3(x, F, D + 2.65)
		var high: float = lerpf(P, H, absf(x) / W) - 0.20
		_turned([Vector2(0.34, 0.0), Vector2(0.36, 0.14), Vector2(0.27, 0.22), Vector2(0.29, 0.40), Vector2(0.20, 0.52), Vector2(0.21, 1.50), Vector2(0.27, 1.60), Vector2(0.28, 1.78), Vector2(0.20, 1.90), Vector2(0.19, 2.95), Vector2(0.28, 3.10), Vector2(0.32, 3.34), Vector2(0.32, 3.44), Vector2(0.2, 3.46), Vector2(0.2, high - F)], foot, dark, 20)
		for y: float in [0.46, 1.69, 3.0]:
			_hoop_at(foot + Vector3.UP * y, 0.285 if y > 1.0 else 0.262, gold)
		for a in 4:
			_ball(foot + Vector3(sin(a * PI * 0.5) * 0.285, 1.69, cos(a * PI * 0.5) * 0.285), Vector3.ONE * 0.050, _garnet(), 10)
	_beam([Vector3(-W - 0.4, H - 0.02, D + 2.65), Vector3(W + 0.4, H - 0.02, D + 2.65)], Vector2(0.17, 0.17), Vector3.BACK, dark, 7.0, 12)
	_gold_band(Vector3(-W, H - 0.02, D + 2.84), Vector3(W, H - 0.02, D + 2.84), 0.07)
	# kapı: iki kanat, demir kuşak, yaldız göbek
	for s: float in [-1.0, 1.0]:
		_beam([Vector3(s * 1.30, F, D + 0.10), Vector3(s * 1.30, 4.15, D + 0.10)], Vector2(0.17, 0.14), Vector3.BACK, dark, 7.0, 12)
		for i in 5:
			var x: float = s * (0.13 + i * 0.225)
			_plank(Vector3(x, F + 0.05, D + 0.03), Vector3(x, 3.95, D + 0.03), 0.110, 0.045, Vector3.BACK, _wood(Color(0.62, 0.34, 0.26), 0.55))
		for y: float in [1.45, 2.45, 3.45]:
			_plank(Vector3(s * 0.05, y, D + 0.09), Vector3(s * 1.12, y, D + 0.09), 0.065, 0.014, Vector3.BACK, gold)
			for i in 4:
				_ball(Vector3(s * (0.18 + i * 0.27), y, D + 0.11), Vector3(0.036, 0.036, 0.024), gold, 8)
		_ball(Vector3(s * 0.30, 2.0, D + 0.12), Vector3(0.10, 0.10, 0.05), gold, 14)
		_ball(Vector3(s * 0.30, 2.0, D + 0.16), Vector3(0.05, 0.05, 0.03), _garnet(), 10)
	_beam([Vector3(-1.62, 4.18, D + 0.12), Vector3(1.62, 4.18, D + 0.12)], Vector2(0.17, 0.17), Vector3.BACK, dark, 7.0, 12)
	_gold_band(Vector3(-1.5, 4.18, D + 0.30), Vector3(1.5, 4.18, D + 0.30), 0.06)
	# alında Hun güneşi: yaldız halka, lal taşlı ışınlar
	var sun := Vector3(0, 6.35, D + 0.12)
	_hoop_face(sun, 0.92, gold, 0.07)
	_hoop_face(sun, 0.50, gold, 0.05)
	_ball(sun, Vector3(0.30, 0.30, 0.09), gold, 18)
	_ball(sun + Vector3.BACK * 0.07, Vector3(0.14, 0.14, 0.06), _garnet(), 14)
	for i in 12:
		var a: float = i * TAU / 12.0
		var ray := Vector3(sin(a), cos(a), 0)
		_plank(sun + ray * 0.52, sun + ray * 0.90, 0.045, 0.018, Vector3.BACK, gold)
		_ball(sun + ray * 1.10, Vector3(0.055, 0.055, 0.03), _garnet() if i % 2 else gold, 8)
	# alın oyması: kıvrık dallar, aralarında koşan at başları; pervazda örgü
	for s: float in [-1.0, 1.0]:
		for c: Array in [[1.75, 5.35, 0.46], [2.75, 5.20, 0.36], [3.55, 5.08, 0.26], [1.35, 7.35, 0.30], [0.62, 8.20, 0.22]]:
			_scroll(Vector3(s * c[0], c[1], D + 0.10), c[2], s, gold if c[2] < 0.3 else _wood(Color(0.80, 0.46, 0.28), 0.5))
		_beam([Vector3(s * 1.35, 4.95, D + 0.11), Vector3(s * 2.3, 4.84, D + 0.11), Vector3(s * 4.2, 4.86, D + 0.11), Vector3(s * 5.1, 4.80, D + 0.11)], Vector2(0.045, 0.03), Vector3.BACK, gold, 2.0, 6)
		for k in 2:                                           # kapı pervazında iki kollu örgü
			var p: Array = []
			for i in 33:
				p.append(Vector3(s * 1.30 + 0.085 * sin(i * 0.78 + k * PI), F + 0.15 + i * 0.096, D + 0.245 + 0.018 * cos(i * 0.78 + k * PI)))
			_beam(p, Vector2(0.026, 0.020), Vector3.BACK, gold if k else _wood(Color(0.80, 0.46, 0.28), 0.5), 2.0, 6)
		for i in 2:                                           # cephede iki büyük kalkan
			shield(Vector3(s * (2.95 + i * 1.75), 2.75, D + 0.12), Vector3.BACK, 0.52, [Color(0.50, 0.085, 0.06), Color(0.86, 0.50, 0.17)][(i + int(s > 0.0)) % 2], i + 1)
			for q: float in [-1.0, 1.0]:                      # arkasında çapraz mızraklar
				_spear(Vector3(s * (2.95 + i * 1.75) - q * 0.62, 1.55, D + 0.085), Vector3(q * 0.50, 1.0, 0).normalized(), 2.5)
		for i in 6:                                           # yan duvarlarda kalkan dizisi
			shield(Vector3(s * (W + 0.10), 3.25, lerpf(-5.8, 5.8, i / 5.0)), Vector3.RIGHT * s, 0.42, [Color(0.86, 0.50, 0.17), Color(0.50, 0.085, 0.06), Color(0.30, 0.27, 0.25)][i % 3], i)
		for z: float in [D + 3.48]:                           # saçak tahtasında yaldız benekler
			for i in 9:
				var v: float = (i + 0.7) / 9.5
				_ball(Vector3(s * (W + 0.9) * v, lerpf(P + 0.22, H - 0.62, v), z + 0.06), Vector3(0.055, 0.055, 0.025), _garnet() if i % 2 else gold, 8)
	for s: float in [-1.0, 1.0]:                              # kapı üstünde geyik boynuzu
		_beam([Vector3(0, 4.55, D + 0.30), Vector3(s * 0.35, 4.80, D + 0.42), Vector3(s * 0.72, 5.15, D + 0.40), Vector3(s * 0.80, 5.62, D + 0.30)], Vector2(0.040, 0.036), Vector3.BACK, _skin("kat", Color(0.86, 0.78, 0.64)), 2.0, 8)
		for c: Array in [[0.35, 4.80, 0.30, 5.18], [0.60, 5.02, 0.92, 5.10], [0.76, 5.30, 1.02, 5.50]]:
			_beam([Vector3(s * c[0], c[1], D + 0.41), Vector3(s * c[2], c[3], D + 0.46)], Vector2(0.026, 0.022), Vector3.BACK, _skin("kat", Color(0.86, 0.78, 0.64)), 2.0, 6)
	for x: float in [-4.7, -3.1, 3.1, 4.7]:                   # saçaktan sarkan ensiz sancaklar
		var c: Color = Color(1.25, 0.78, 0.30) if absf(x) > 4.0 else Color(0.80, 0.18, 0.13)
		pennant(Vector3(x, H - 0.20, D + 2.86), Vector3.BACK, 0.52, 1.75, c)
	for i in 6:                                               # merdiven
		_plank(Vector3(-1.9, F - 0.10 - i * 0.16, D + 3.2 + i * 0.30), Vector3(1.9, F - 0.10 - i * 0.16, D + 3.2 + i * 0.30), 0.18, 0.05, Vector3.UP, dark)
	_join()


## Oyma sarmal: dışarıdan içeri dolanan dal, ucunda yaldız göz.
func _scroll(at: Vector3, r: float, s: float, mat: Material) -> void:
	var p: Array = []
	for i in 30:
		var a: float = -1.2 + i * 0.36
		p.append(at + Vector3(s * cos(a), sin(a), 0) * r * (1.0 - i / 34.0))
	_beam(p, Vector2(0.045, 0.045) * (0.6 + r), Vector3.BACK, mat, 2.0, 6)
	_ball(at, Vector3(0.075, 0.075, 0.05), _gilt(), 10)


## Boyalı tahta kalkan: kubbeli yüz, tunç göbek ve çember, boyalı dilimler.
func shield(at: Vector3, out: Vector3, r: float, tone: Color, kind: int) -> void:
	var b := Basis.looking_at(-out, Vector3.UP)
	var face := func(u: float, v: float, lift: float) -> Vector3:
		return at + b * Vector3(sin(u * TAU) * r * v, cos(u * TAU) * r * v, 0.11 * (1.0 - v * v) + lift)
	var w := func(u: float, v: float) -> Vector2: return Vector2(sin(u * TAU), cos(u * TAU)) * v * 0.5
	_cloth(func(u: float, v: float) -> Vector3: return face.call(1.0 - u, v, 0.0), w, 28, 5, _skin("tahta", tone * (1.15 if tone.r > 0.6 else 1.6)))
	var second: Color = Color(0.50, 0.36, 0.22) if kind % 2 else Color(0.13, 0.10, 0.085)
	for k in 4 + kind % 3:                                    # dönen dilimler
		var n: float = 4.0 + kind % 3
		_cloth(func(u: float, v: float) -> Vector3: return face.call(1.0 - (k + u * 0.42 + v * 0.16) / n, lerpf(0.26, 0.90, v), 0.006), w, 5, 5, _skin("tahta", second * 1.3))
	var rim: Array = []
	for i in 29:
		rim.append(at + b * Vector3(sin(i * TAU / 28.0), cos(i * TAU / 28.0), 0.0) * r)
	_beam(rim, Vector2(0.024, 0.020), out, _bronze(), 2.0, 6)
	var boss := SphereMesh.new()
	boss.radius = r * 0.21
	boss.height = r * 0.42
	boss.radial_segments = 14
	boss.rings = 7
	_put(boss, _bronze(), Transform3D(b, at + out * 0.10))


func _spear(at: Vector3, go: Vector3, long: float) -> void:
	var out: Vector3 = Vector3.BACK if absf(go.z) < 0.9 else Vector3.RIGHT
	_beam([at, at + go * long], Vector2(0.018, 0.018), out, _wood(Color(0.80, 0.62, 0.48)), 2.0, 7)
	var tip: Vector3 = at + go * long
	var iron: Material = _skin("demir", Color(0.62, 0.60, 0.58))
	_beam([tip - go * 0.05, tip + go * 0.10], Vector2(0.021, 0.021), out, iron, 2.0, 7)
	var side: Vector3 = go.cross(out).normalized()
	for s: float in [-1.0, 1.0]:                              # söğüt yaprağı temren, ortası sırtlı
		_cloth(func(u: float, v: float) -> Vector3:
			return tip + go * (0.06 + v * 0.30) + side * (u - 0.5) * 0.082 * pow(sin(PI * pow(v, 0.62)), 0.8) * s + out * s * 0.012 * (1.0 - absf(u * 2.0 - 1.0)) * (1.0 - v * 0.8),
			func(u: float, v: float) -> Vector2: return Vector2(u * 0.1, v * 0.4), 4, 10, iron)


## Çatal uçlu, ensiz sancak; kıvrımları donuk.
func pennant(at: Vector3, out: Vector3, wide: float, long: float, tone: Color) -> void:
	var side: Vector3 = Vector3.UP.cross(out).normalized()
	var mat: Material = _skin("keten_krem", tone)
	var f := func(u: float, v: float, lift: float) -> Vector3:
		var end: float = long * (1.0 - 0.20 * (1.0 - absf(u * 2.0 - 1.0)))
		return at + side * (u - 0.5) * wide * (1.0 - 0.06 * v) + Vector3.DOWN * v * end + out * (0.035 * sin(u * 7.0 + v * 2.0) * (0.3 + v) + 0.04 + lift)
	_cloth(func(u: float, v: float) -> Vector3: return f.call(u, v, 0.0), func(u: float, v: float) -> Vector2: return Vector2(u * wide, v * long), 12, 14, mat)
	var trim: Material = _skin("altin_serit", Color(0.95, 0.80, 0.60))
	_cloth(func(u: float, v: float) -> Vector3: return f.call(u, 0.03 + v * 0.06, 0.006), func(u: float, v: float) -> Vector2: return Vector2(u * 2.0, v), 12, 2, trim)
	_cloth(func(u: float, v: float) -> Vector3: return f.call(u, 0.70 + v * 0.05, 0.006), func(u: float, v: float) -> Vector2: return Vector2(u * 2.0, v), 12, 2, trim)


func _stone() -> StandardMaterial3D:
	if not _shade.has("tas"):
		var m := StandardMaterial3D.new()
		m.albedo_texture = load(TEX % "boz_kaya")
		m.normal_enabled = true
		m.normal_texture = load(TEX % "boz_kaya_n")
		m.roughness = 0.95
		m.metallic_specular = 0.2
		_shade["tas"] = m
	return _shade["tas"]


func _gold_band(a: Vector3, b: Vector3, w: float) -> void:
	var side: Vector3 = (b - a).normalized()
	_plank(a, b, w, 0.012, Vector3.BACK, _gilt())
	var n: int = int(a.distance_to(b) / 0.42)
	for i in n:
		_ball(a + side * (i + 0.5) * a.distance_to(b) / n + Vector3.BACK * 0.014, Vector3(w * 0.55, w * 0.55, 0.018), _garnet(), 8)


func _hoop_at(at: Vector3, r: float, mat: Material) -> void:
	var p: Array = []
	for i in 21:
		p.append(at + Vector3(sin(i * TAU / 20.0), 0, cos(i * TAU / 20.0)) * r)
	_beam(p, Vector2(0.030, 0.016), Vector3.UP, mat, 3.0, 6)


func _hoop_face(at: Vector3, r: float, mat: Material, w: float) -> void:
	var p: Array = []
	for i in 41:
		p.append(at + Vector3(sin(i * TAU / 40.0), cos(i * TAU / 40.0), 0) * r)
	_beam(p, Vector2(w, 0.022), Vector3.BACK, mat, 4.0, 8)


## Oyma at başı: boyun kavsi, baş, kulak, yele çentikleri.
func _horse_head(at: Vector3, s: float, wood: Material, gold: Material) -> void:
	_beam([at, at + Vector3(s * 0.20, 0.34, 0), at + Vector3(s * 0.28, 0.66, 0), at + Vector3(s * 0.40, 0.86, 0)], Vector2(0.17, 0.07), Vector3.BACK, wood, 3.0, 10)
	_beam([at + Vector3(s * 0.30, 0.90, 0), at + Vector3(s * 0.58, 0.80, 0), at + Vector3(s * 0.84, 0.58, 0)], Vector2(0.115, 0.07), Vector3.BACK, wood, 3.0, 10)
	_beam([at + Vector3(s * 0.34, 0.92, 0), at + Vector3(s * 0.28, 1.14, 0)], Vector2(0.045, 0.03), Vector3.BACK, wood, 2.0, 6)
	for i in 6:
		_ball(at + Vector3(s * (0.02 + i * 0.045), 0.18 + i * 0.13, 0), Vector3(0.07, 0.05, 0.05), wood, 8)
	_ball(at + Vector3(s * 0.50, 0.84, 0.065), Vector3(0.030, 0.030, 0.02), gold, 8)
	_ball(at + Vector3(s * 0.50, 0.84, -0.065), Vector3(0.030, 0.030, 0.02), gold, 8)


# --- kule ve çit ---

## Dört ayaklı gözcü kulesi, 9 m.
func tower() -> void:
	_rng.seed = 17
	var wood: Material = _wood(Color(0.66, 0.48, 0.38), 0.75)
	var roof: Material = _wood(Color(0.52, 0.47, 0.43), 0.86)
	for x: float in [-1.0, 1.0]:
		for z: float in [-1.0, 1.0]:
			_beam([Vector3(x * 1.55, -0.3, z * 1.55), Vector3(x * 1.15, 6.0, z * 1.15), Vector3(x * 1.15, 8.0, z * 1.15)], Vector2(0.15, 0.15), Vector3(x, 0, z).normalized(), wood, 2.6, 10)
	for k in 3:
		var y: float = 0.5 + k * 1.9
		var r0: float = lerpf(1.55, 1.15, y / 6.0)
		var r1: float = lerpf(1.55, 1.15, (y + 1.8) / 6.0)
		for q in 4:
			var b := Basis(Vector3.UP, q * PI * 0.5)
			_beam([b * Vector3(-r0, y, r0), b * Vector3(r1, y + 1.8, r1)], Vector2(0.065, 0.055), b * Vector3.BACK, wood, 2.0, 8)
			_beam([b * Vector3(-r0 - 0.2, y, r0), b * Vector3(r0 + 0.2, y, r0)], Vector2(0.08, 0.07), b * Vector3.BACK, wood, 2.0, 8)
	for i in 13:
		_plank(Vector3(-1.6 + i * 0.267, 6.05, -1.65), Vector3(-1.6 + i * 0.267, 6.05, 1.65), 0.125, 0.04, Vector3.UP, wood)
	for q in 4:                                               # korkuluk
		var b := Basis(Vector3.UP, q * PI * 0.5)
		for i in 12:
			var x: float = -1.52 + i * 0.277
			_plank(b * Vector3(x, 6.05, 1.6), b * Vector3(x, 7.0 + 0.08 * (i % 2), 1.6), 0.125, 0.03, b * Vector3.BACK, wood)
		_cloth(func(u: float, v: float) -> Vector3:
			return b * Vector3((u - 0.5) * 4.3 * (1.0 - v), 7.95 + v * 1.75, 2.15 * (1.0 - v)),
			func(u: float, v: float) -> Vector2: return Vector2(u, v) * 2.0, 6, 6, roof)
		for j in 6:
			for i in 9 - j:
				var v: float = j / 6.3
				var half: float = 2.2 * (1.0 - v)
				var x: float = lerpf(-half, half, (i + 0.5) / (9 - j))
				var y: float = 7.95 + v * 1.75
				_plank(b * Vector3(x, y + 0.44, half - 0.52), b * Vector3(x, y - 0.02, half + 0.06), half / (9 - j) * 0.96, 0.018, b * Vector3(0, 0.78, 0.62), roof)
	for q in 4:
		var b := Basis(Vector3.UP, q * PI * 0.5)
		pennant(b * Vector3(0, 7.05, 1.68), b * Vector3.BACK, 1.05, 2.5, Color(0.80, 0.18, 0.13) if q % 2 == 0 else Color(1.25, 0.78, 0.30))
		for x: float in [-1.05, 1.05]:
			shield(b * Vector3(x, 6.52, 1.68), b * Vector3.BACK, 0.40, Color(0.86, 0.50, 0.17) if q % 2 == 0 else Color(0.50, 0.085, 0.06), q)
		_beam([b * Vector3(-1.75, 7.08, 1.63), b * Vector3(1.75, 7.08, 1.63)], Vector2(0.07, 0.09), b * Vector3.BACK, wood, 5.0, 8)
		var up := Basis(Vector3.UP, q * PI * 0.5 + PI * 0.25)          # saçak köşelerinde oyma boynuzlar
		_beam([up * Vector3(0, 8.05, 2.75), up * Vector3(0, 8.10, 3.15), up * Vector3(0, 8.35, 3.42), up * Vector3(0, 8.68, 3.42)], Vector2(0.075, 0.075), up * Vector3.RIGHT, wood, 2.0, 8)
		_ball(up * Vector3(0, 8.72, 3.42), Vector3.ONE * 0.085, _gilt(), 10)
	_ball(Vector3(0, 9.75, 0), Vector3(0.14, 0.24, 0.14), _gilt(), 12)
	_join()


## Kazık çiti: a'dan b'ye, aralıklı kalın direkler ve iki kuşak.
func palisade(a: Vector3, b: Vector3, low: Callable) -> void:
	var wood: Material = _wood(Color(0.72, 0.53, 0.42), 0.75)
	var n: int = int(a.distance_to(b) / 0.235)
	var out: Vector3 = (b - a).normalized().cross(Vector3.UP)
	for i in n + 1:
		var p: Vector3 = a.lerp(b, i / float(n))
		p.y = low.call(p.x, p.z) - 0.25
		var big: bool = i % 12 == 0
		var h: float = 2.55 if big else 2.05 + _rng.randf() * 0.09
		_beam([p, p + Vector3.UP * h, p + Vector3.UP * (h + 0.20)], Vector2(0.15, 0.14) if big else Vector2(0.108, 0.06), out, wood, 3.5, 8)
		if big:
			_ball(p + Vector3.UP * (h + 0.30), Vector3(0.15, 0.17, 0.15), wood, 10)
	for y: float in [0.65, 1.62]:
		var p: Array = []
		for i in 9:
			var q: Vector3 = a.lerp(b, i / 8.0)
			p.append(Vector3(q.x, low.call(q.x, q.z) + y, q.z) + out * 0.10)
		_beam(p, Vector2(0.075, 0.045), out, wood, 4.0, 8)


## Ağıl: eğri büğrü sırık çit. gap: kapının açısı.
func corral(r: float, gap: float, low: Callable) -> void:
	_rng.seed = 33
	var wood: Material = _wood(Color(0.62, 0.52, 0.45), 0.88)
	var tie: Material = _skin("deri", Color(0.75, 0.62, 0.50))
	var n: int = int(r * 2.9)
	var posts: Array = []
	for i in n + 1:
		var a: float = gap + 0.16 + (TAU - 0.32) * i / n
		var p: Vector3 = _round(a, r + _rng.randf_range(-0.12, 0.12), 0.0)
		p.y = low.call(p.x, p.z)
		posts.append(p)
		var lean := Vector3(_rng.randf_range(-0.06, 0.06), 0, _rng.randf_range(-0.06, 0.06))
		_beam([p - Vector3.UP * 0.3, p + lean + Vector3.UP * (1.52 + _rng.randf() * 0.16)], Vector2(0.072, 0.072) * _rng.randf_range(0.85, 1.2), Vector3.RIGHT, wood, 2.0, 8)
	for i in n:
		for k in 3:
			var y: float = 0.48 + k * 0.42
			var o: Vector3 = (posts[i] as Vector3).normalized() * (0.09 if i % 2 else -0.09)
			var go: Vector3 = (posts[i + 1] - posts[i]).normalized()
			_beam([posts[i] + o - go * 0.28 + Vector3.UP * (y + _rng.randf_range(-0.05, 0.05)), (posts[i] + posts[i + 1]) * 0.5 + o + Vector3.UP * (y + _rng.randf_range(-0.05, 0.03)), posts[i + 1] + o + go * 0.28 + Vector3.UP * (y + _rng.randf_range(-0.05, 0.05))], Vector2(0.042, 0.042) * _rng.randf_range(0.8, 1.15), Vector3.UP, wood, 2.0, 7)
			_hoop_small(posts[i] + Vector3.UP * y, 0.095, tie)
	_join()


func _hoop_small(at: Vector3, r: float, mat: Material) -> void:
	var p: Array = []
	for i in 9:
		p.append(at + Vector3(sin(i * TAU / 8.0) * r, 0.03 * sin(i * TAU / 8.0), cos(i * TAU / 8.0) * r))
	_beam(p, Vector2(0.022, 0.012), Vector3.UP, mat, 2.0, 5)


# --- araba ---

## Dört tekerli göç arabası (ok +Z yönünde). hood: keçe örtülü.
func wagon(hood: bool, tone: Color) -> void:
	_rng.seed = 7 + int(hood)
	felt_tone = tone
	var wood: Material = _wood(Color(0.74, 0.56, 0.44), 0.8)
	var dark: Material = _wood(Color(0.50, 0.38, 0.31), 0.8)
	for s: float in [-1.0, 1.0]:
		for e: Array in [[1.25, 0.56], [-1.25, 0.72]]:
			_wheel(Vector3(s * 1.05, e[1], e[0]), e[1], dark)
		_beam([Vector3(s * 0.62, 0.82, -2.05), Vector3(s * 0.62, 0.82, 2.05)], Vector2(0.075, 0.085), Vector3.UP, dark, 6.0, 10)
		for k in 3:
			_plank(Vector3(s * (0.84 + k * 0.05), 1.05 + k * 0.24, -2.0), Vector3(s * (0.84 + k * 0.05), 1.05 + k * 0.24, 2.0), 0.112, 0.024, Vector3.RIGHT * s, wood)
		for z: float in [-1.95, -0.65, 0.65, 1.95]:
			_beam([Vector3(s * 0.86, 0.80, z), Vector3(s * 1.03, 1.78, z)], Vector2(0.045, 0.04), Vector3.RIGHT * s, dark, 5.0, 8)
	for z: float in [1.25, -1.25]:
		_beam([Vector3(-1.2, 0.56 if z > 0.0 else 0.72, z), Vector3(1.2, 0.56 if z > 0.0 else 0.72, z)], Vector2(0.07, 0.07), Vector3.UP, dark, 2.0, 10)
	for i in 9:
		_plank(Vector3(-0.80 + i * 0.20, 0.92, -2.05), Vector3(-0.80 + i * 0.20, 0.92, 2.05), 0.095, 0.025, Vector3.UP, wood)
	for e: float in [-1.0, 1.0]:
		for k in 2:
			_plank(Vector3(-0.88, 1.05 + k * 0.24, e * 2.02), Vector3(0.88, 1.05 + k * 0.24, e * 2.02), 0.112, 0.024, Vector3.BACK * e, wood)
	_beam([Vector3(0, 0.62, 1.2), Vector3(0, 0.50, 2.9), Vector3(0, 0.22, 4.5)], Vector2(0.055, 0.06), Vector3.UP, dark, 2.0, 8)      # ok
	if hood:
		var felt: StandardMaterial3D = _stuff("kece_ak", Color(1.0, 0.98, 0.94), 0.97, 0.9)
		var trim: Material = _skin("kumas_kirmizi", Color(0.66, 0.52, 0.46))
		var arch := func(u: float, v: float, lift: float) -> Vector3:
			var a: float = lerpf(-1.62, 1.62, u)
			var z: float = lerpf(-2.18, 2.18, v)
			var sag: float = 0.05 * (0.5 - 0.5 * cos(v * TAU * 4.0)) + 0.012 * sin(u * 31.0 + v * 9.0)
			return Vector3(sin(a) * (1.13 + lift - sag), 1.62 + cos(a) * (1.18 + lift - sag), z)
		_cloth(func(u: float, v: float) -> Vector3: return arch.call(u, v, 0.0), func(u: float, v: float) -> Vector2: return Vector2(u * 3.8, v * 4.4) * 0.55, 30, 36, felt)
		for v: float in [0.004, 0.25, 0.5, 0.75, 0.996]:
			_cloth(func(u: float, q: float) -> Vector3: return arch.call(u, clampf(v + (q - 0.5) * 0.030, 0.0, 1.0), 0.022), func(u: float, q: float) -> Vector2: return Vector2(u * 4.0, q * 0.15), 30, 2, trim)
		_cloth(func(u: float, v: float) -> Vector3:                # arkayı kapatan perde
			var a: float = lerpf(-1.55, 1.55, u)
			return Vector3(sin(a) * 1.08 * (1.0 - 0.0 * v), lerpf(1.62 + cos(a) * 1.13, 1.30, v), -2.06 + 0.04 * sin(u * 19.0) * v),
			func(u: float, v: float) -> Vector2: return Vector2(u, v) * 1.2, 30, 8, felt)
	_join()


func _wheel(at: Vector3, r: float, wood: Material) -> void:
	var p: Array = []
	for i in 29:
		p.append(at + Vector3(0, cos(i * TAU / 28.0), sin(i * TAU / 28.0)) * (r - 0.05))
	_beam(p, Vector2(0.042, 0.050), Vector3.RIGHT, wood, 5.0, 8)
	var q: Array = p.map(func(v: Vector3) -> Vector3: return at + (v - at) * (r / (r - 0.05)))
	_beam(q, Vector2(0.040, 0.007), Vector3.RIGHT, _skin("demir", Color(0.55, 0.48, 0.44)), 4.0, 6)
	for i in 10:
		var d := Vector3(0, cos(i * TAU / 10.0 + 0.2), sin(i * TAU / 10.0 + 0.2))
		_beam([at + d * 0.08, at + d * (r - 0.07)], Vector2(0.026, 0.032), Vector3.RIGHT, wood, 2.5, 7)
	_beam([at - Vector3(0.14, 0, 0), at + Vector3(0.14, 0, 0)], Vector2(0.11, 0.11), Vector3.UP, wood, 2.0, 14)


# --- kazan ve ufak işler ---

## Hun tunç kazanı: uzun çan gövde, ayak, dikdörtgen kulplar ve mantar başlıklar. 1,7 m.
func great_cauldron() -> void:
	var m: Material = _bronze()
	_turned([Vector2(0.34, 0.0), Vector2(0.36, 0.04), Vector2(0.22, 0.14), Vector2(0.13, 0.30), Vector2(0.15, 0.40), Vector2(0.34, 0.50), Vector2(0.47, 0.66), Vector2(0.52, 0.92), Vector2(0.53, 1.24), Vector2(0.55, 1.40), Vector2(0.58, 1.44), Vector2(0.58, 1.50), Vector2(0.53, 1.50), Vector2(0.50, 1.38), Vector2(0.48, 1.20)], Vector3.ZERO, m, 40)
	for y: float in [0.94, 1.22, 1.33]:
		_hoop(0.535 if y > 1.0 else 0.520, y, Vector2(0.014, 0.014), m, 2.0, 40)
	for i in 8:
		var a: float = i * TAU / 8.0 + 0.39
		_beam([_round(a, 0.475, 0.66), _round(a, 0.530, 0.92), _round(a, 0.545, 1.22)], Vector2(0.014, 0.012), _round(a, 1, 0), m, 2.0, 6)
		_beam([_round(a - 0.11, 0.540, 1.18), _round(a, 0.548, 1.07), _round(a + 0.11, 0.540, 1.18)], Vector2(0.010, 0.010), _round(a, 1, 0), m, 2.0, 6)
	for s: float in [-1.0, 1.0]:
		var o := Vector3(s * 0.55, 1.46, 0)
		_beam([o + Vector3(0, 0, -0.19), o + Vector3(0, 0.42, -0.19), o + Vector3(0, 0.42, 0.19), o + Vector3(0, 0, 0.19)], Vector2(0.045, 0.024), Vector3.RIGHT, m, 5.0, 8)
		for z: float in [-0.21, 0.0, 0.21]:
			_beam([o + Vector3(0, 0.42, z), o + Vector3(0, 0.55, z)], Vector2(0.026, 0.022), Vector3.RIGHT, m, 3.0, 8)
			_ball(o + Vector3(0, 0.575, z), Vector3(0.030, 0.042, 0.085), m, 12)
		for z: float in [-0.30, 0.30]:
			_ball(o + Vector3(0, 0.06, z), Vector3(0.028, 0.055, 0.055), m, 10)
	_cloth(func(u: float, v: float) -> Vector3: return _round(u * TAU, 0.50 * v, 1.36), func(u: float, v: float) -> Vector2: return Vector2(u, v), 24, 2, _skin("toprak", Color(0.42, 0.30, 0.20)))
	_join()


## Post gergisi: dört sırık, iplerle gerilmiş deri.
func hide_frame(tone: Color) -> void:
	_rng.seed = int(tone.r * 900.0)
	var wood: Material = _wood(Color(0.66, 0.55, 0.46), 0.88)
	var skin: StandardMaterial3D = _stuff("kece_ak", Color(1.0, 1.0, 1.0), 0.8, 0.5)
	skin.albedo_color = tone
	skin.backlight_enabled = true                             # gerili deriden güneş geçer
	skin.backlight = tone * 0.7
	var rope: Material = _skin("deri", Color(1.5, 1.35, 1.1))
	var tilt := func(x: float, y: float, z: float = 0.0) -> Vector3: return Vector3(x, y * 0.97, -0.22 * y + z)
	for s: float in [-1.0, 1.0]:
		_beam([tilt.call(s * 0.92, -0.1), tilt.call(s * 0.88, 2.15)], Vector2(0.040, 0.040), Vector3.BACK, wood, 2.0, 8)
		_beam([tilt.call(s * 0.86, 1.95), Vector3(s * 0.80, -0.05, -1.15)], Vector2(0.032, 0.032), Vector3.RIGHT, wood, 2.0, 7)
	for y: float in [0.28, 2.02]:
		_beam([tilt.call(-1.08, y, 0.05), tilt.call(1.08, y, 0.05)], Vector2(0.035, 0.035), Vector3.BACK, wood, 2.0, 8)
	var edge := func(a: float) -> Vector2:                     # dört bacaklı post biçimi
		var k: float = 1.0 + 0.16 * cos(a * 4.0 + PI) + 0.05 * sin(a * 7.0)
		return Vector2(sin(a) * 0.60 * k, 1.15 + cos(a) * 0.66 * k)
	_cloth(func(u: float, v: float) -> Vector3:
		var e: Vector2 = edge.call(u * TAU)
		var q: Vector2 = Vector2(0, 1.15).lerp(e, v)
		return tilt.call(q.x, q.y, 0.03 - 0.05 * (1.0 - v * v)),
		func(u: float, v: float) -> Vector2: return Vector2(sin(u * TAU), cos(u * TAU)) * v * 0.6, 40, 8, skin)
	for i in 18:
		var a: float = i * TAU / 18.0
		var e: Vector2 = edge.call(a)
		var k: float = minf(0.88 / maxf(absf(e.x), 0.01), (0.87 / maxf(absf(e.y - 1.15), 0.01)))
		_beam([tilt.call(e.x, e.y, 0.03), tilt.call(e.x * k, 1.15 + (e.y - 1.15) * k, 0.02)], Vector2(0.006, 0.006), Vector3.BACK, rope, 2.0, 5)
	_join()


## Eyer sehpası: yatay sırıkta yan yana ahşap kaşlı eyerler ve sarkan örtüler.
func saddles(n: int) -> void:
	_rng.seed = 5
	var wood: Material = _wood(Color(0.62, 0.50, 0.42), 0.85)
	var half: float = n * 0.46
	for s: float in [-1.0, 1.0]:
		_beam([Vector3(s * half, -0.1, 0.32), Vector3(s * half, 1.08, 0)], Vector2(0.045, 0.045), Vector3.RIGHT, wood, 2.0, 8)
		_beam([Vector3(s * half, -0.1, -0.32), Vector3(s * half, 1.08, 0)], Vector2(0.045, 0.045), Vector3.RIGHT, wood, 2.0, 8)
	_beam([Vector3(-half - 0.25, 1.02, 0), Vector3(half + 0.25, 1.02, 0)], Vector2(0.055, 0.055), Vector3.UP, wood, 2.0, 10)
	for i in n:
		var x: float = -half + 0.46 + i * 0.92
		var cloth: Material = _skin(["hali_kirmizi", "kece_kara", "hali_mavi"][i % 3], Color(0.9, 0.78, 0.66))
		_cloth(func(u: float, v: float) -> Vector3:                # eyer örtüsü
			var a: float = (v - 0.5) * 2.0
			return Vector3(x + (u - 0.5) * 0.66, 1.10 - pow(absf(a), 1.5) * 0.62, a * 0.30 + 0.02 * sin(u * 14.0) * absf(a)),
			func(u: float, v: float) -> Vector2: return Vector2(u, v), 12, 16, cloth)
		_cloth(func(u: float, v: float) -> Vector3:                # deri oturak
			var a: float = (v - 0.5) * 2.0
			return Vector3(x + (u - 0.5) * 0.46, 1.155 - pow(absf(a), 1.6) * 0.34 + 0.06 * pow(absf(u - 0.5) * 2.0, 3.0), a * 0.22),
			func(u: float, v: float) -> Vector2: return Vector2(u, v), 12, 14, _skin("deri", Color(0.95, 0.80, 0.70)))
		for e: float in [-1.0, 1.0]:                               # yüksek kaşlar: yaldız levhalı
			var p: Array = []
			for k in 9:
				var g: float = lerpf(-1.25, 1.25, k / 8.0)
				p.append(Vector3(x + e * 0.235, 1.12 + cos(g) * 0.235, sin(g) * 0.20))
			_beam(p, Vector2(0.055, 0.018), Vector3.RIGHT * e, wood, 4.0, 8)
			_beam(p.map(func(q: Vector3) -> Vector3: return q + Vector3(e * 0.020, 0.0, 0.0)), Vector2(0.030, 0.006), Vector3.RIGHT * e, _gilt(), 4.0, 6)
	_join()


## Kuru ot yığını.
func haycock(r: float) -> void:
	_rng.seed = int(r * 100.0)
	var hay: Material = _skin("saz", Color(0.60, 0.66, 0.74))
	var stalk: Material = _skin("saz", Color(1.18, 1.30, 1.45))
	_cloth(func(u: float, v: float) -> Vector3:
		var a: float = u * TAU
		return _round(a, r * cos(v * 1.45) * (1.0 + 0.06 * sin(a * 5.0) + 0.03 * sin(a * 13.0 + v * 9.0)), r * 1.25 * sin(v * 1.5) - 0.05),
		func(u: float, v: float) -> Vector2: return Vector2(u, v), 30, 10, hay)
	for i in int(3000 * r):                                    # yüzeyden taşan saplar
		var a: float = _rng.randf() * TAU
		var v: float = pow(_rng.randf(), 0.8)
		var at: Vector3 = _round(a, r * cos(v * 1.45), r * 1.25 * sin(v * 1.5) - 0.05)
		var out: Vector3 = (at.normalized() + Vector3.DOWN * 0.9 + Vector3(_rng.randf_range(-1, 1), _rng.randf_range(-0.7, 0.7), _rng.randf_range(-1, 1)) * 0.8).normalized()
		_beam([at - out * 0.05, at + out * _rng.randf_range(0.14, 0.34) + at.normalized() * 0.05], Vector2(0.006, 0.006), at.normalized(), stalk if _rng.randf() < 0.7 else hay, 2.0, 3)
	_join()


# --- meydan ---

## Dört direkli keçe gölgelik; önü uzun direklerle kalkık, saçağı dilimli.
func shade(tone: Color, seed_no: int) -> void:
	_rng.seed = 51 + seed_no
	var wood: Material = _wood(Color(0.66, 0.52, 0.42), 0.85)
	var rope: Material = _skin("deri", Color(1.3, 1.15, 0.95))
	var cloth: Material = _skin("keten_krem", tone * 1.5)
	var top := func(u: float, v: float) -> Vector3:
		var sag: float = 0.22 * sin(u * PI) * sin(v * PI) + 0.05 * sin(u * 9.0) * sin(v * 5.0)
		return Vector3((u - 0.5) * 4.1, lerpf(2.55, 1.95, v) - sag + 0.10 * absf(u - 0.5), lerpf(1.45, -1.45, v))
	_cloth(top, func(u: float, v: float) -> Vector2: return Vector2(u * 2.6, v * 1.9), 24, 16, cloth)
	_cloth(func(u: float, v: float) -> Vector3:               # dilimli saçak
		var e: Vector3 = top.call(u, 0.0)
		return e + Vector3(0, -v * (0.20 + 0.10 * absf(sin(u * PI * 9.0))), 0.02 + 0.03 * sin(u * 40.0) * v), func(u: float, v: float) -> Vector2: return Vector2(u * 4.0, v * 0.3), 72, 3, _skin("keten_krem", Color(0.95, 0.80, 0.56) if seed_no == 0 else Color(0.62, 0.12, 0.09)))
	for s: float in [-1.0, 1.0]:
		for z: float in [1.45, -1.45]:
			var h: float = 2.62 if z > 0.0 else 2.02
			_beam([Vector3(s * 2.0, -0.2, z), Vector3(s * 2.0, h + 0.1, z)], Vector2(0.050, 0.050), Vector3.BACK, wood, 2.0, 8)
			_beam([Vector3(s * 2.0, h, z), Vector3(s * 2.75, 0.0, z * 1.45)], Vector2(0.010, 0.010), Vector3.UP, rope, 2.0, 5)
			_beam([Vector3(s * 2.75, -0.1, z * 1.45), Vector3(s * 2.82, 0.22, z * 1.48)], Vector2(0.025, 0.025), Vector3.BACK, wood, 2.0, 6)
	_beam([Vector3(-1.95, 1.80, -1.38), Vector3(1.95, 1.80, -1.38)], Vector2(0.035, 0.035), Vector3.UP, wood, 2.0, 8)
	for i in 6:                                               # arkada asılı postlar ve kumaşlar
		var x: float = -1.6 + i * 0.64
		var col: Color = [Color(0.72, 0.46, 0.28), Color(0.60, 0.12, 0.09), Color(0.46, 0.34, 0.24), Color(0.90, 0.56, 0.22), Color(0.80, 0.72, 0.58), Color(0.40, 0.22, 0.16)][(i + seed_no * 2) % 6]
		var long: float = _rng.randf_range(0.75, 1.25)
		_cloth(func(u: float, v: float) -> Vector3: return Vector3(x + (u - 0.5) * 0.54, 1.82 - v * long, -1.36 + 0.03 * sin(u * 8.0 + i) * (0.3 + v)), func(u: float, v: float) -> Vector2: return Vector2(u * 0.6, v * long), 8, 8, _skin("keten_krem" if i % 2 else "deri", col * 1.4))
	for i in 5:                                               # serginin önünde tunç kaplar
		_turned([Vector2(0.05, 0), Vector2(0.10, 0.02), Vector2(0.14, 0.09), Vector2(0.13, 0.17), Vector2(0.10, 0.20), Vector2(0.12, 0.23)].map(func(p: Vector2) -> Vector2: return p * _rng.randf_range(0.8, 1.1)), Vector3(-0.9 + i * 0.42, 0.04, 0.45 + 0.1 * (i % 2)), _bronze() if i % 2 else _skin("comlek", Color(0.75, 0.55, 0.44)), 20)
	_join()


## Silahlık: iki çatal üstünde mızraklar, önüne dayalı kalkanlar, yan direkte sadak.
func arms_rack() -> void:
	_rng.seed = 61
	var wood: Material = _wood(Color(0.60, 0.46, 0.38), 0.85)
	for s: float in [-1.0, 1.0]:
		_beam([Vector3(s * 1.05, -0.1, 0.25), Vector3(s * 0.98, 1.35, -0.05)], Vector2(0.045, 0.045), Vector3.BACK, wood, 2.0, 8)
		_beam([Vector3(s * 1.05, -0.1, -0.40), Vector3(s * 0.98, 1.35, 0.05)], Vector2(0.045, 0.045), Vector3.BACK, wood, 2.0, 8)
	_beam([Vector3(-1.25, 1.22, 0), Vector3(1.25, 1.22, 0)], Vector2(0.045, 0.045), Vector3.UP, wood, 2.0, 8)
	for i in 8:
		var x: float = -0.88 + i * 0.25
		_spear(Vector3(x, 0.0, 0.42), Vector3(_rng.randf_range(-0.04, 0.04), 1.0, -0.30).normalized(), 2.15 + _rng.randf() * 0.25)
	var tones: Array = [Color(0.50, 0.085, 0.06), Color(0.86, 0.50, 0.17), Color(0.30, 0.27, 0.25)]
	for i in 3:
		shield(Vector3(-0.78 + i * 0.78, 0.40, 0.66), Vector3(0, 0.30, 1.0).normalized(), 0.40, tones[i], i + 2)
	_join()


## Et ve ot kurutulan sırık.
func meat_rack() -> void:
	_rng.seed = 71
	var wood: Material = _wood(Color(0.62, 0.50, 0.42), 0.88)
	for s: float in [-1.0, 1.0]:
		for z: float in [-1.0, 1.0]:
			_beam([Vector3(s * 1.25, -0.1, z * 0.55), Vector3(s * 1.18, 1.95, -z * 0.06)], Vector2(0.034, 0.034), Vector3.BACK, wood, 2.0, 8)
	for y: float in [1.80, 1.20]:
		for z: float in ([0.0] if y > 1.5 else [-0.24, 0.24]):
			_beam([Vector3(-1.42, y, z), Vector3(1.42, y, z)], Vector2(0.026, 0.026), Vector3.UP, wood, 2.0, 8)
			for i in 13:
				var x: float = -1.12 + i * 0.187 + _rng.randf_range(-0.03, 0.03)
				var long: float = _rng.randf_range(0.28, 0.52)
				var w: float = _rng.randf_range(0.05, 0.10)
				_cloth(func(u: float, v: float) -> Vector3: return Vector3(x + (u - 0.5) * w * (1.0 + 0.3 * sin(v * 5.0 + i)) + 0.02 * sin(v * 4.0 + i), y + 0.02 - v * long, z + 0.03 * sin(u * PI) + 0.02 * sin(v * 6.0 + i)), func(u: float, v: float) -> Vector2: return Vector2(u, v) * 0.5, 4, 7, _skin("deri_kizil", Color(0.62, 0.34, 0.28)))
	_join()


## Yer sofrası: alçak tahta, çanaklar, tunç ibrik, yufka.
func low_table() -> void:
	_rng.seed = 81
	var wood: Material = _wood(Color(0.78, 0.52, 0.38), 0.6)
	for i in 5:
		_plank(Vector3(-0.85, 0.34, -0.36 + i * 0.18), Vector3(0.85, 0.34, -0.36 + i * 0.18), 0.086, 0.022, Vector3.UP, wood)
	for x: float in [-0.68, 0.68]:
		for z: float in [-0.30, 0.30]:
			_turned([Vector2(0.045, 0.0), Vector2(0.030, 0.08), Vector2(0.050, 0.16), Vector2(0.030, 0.24), Vector2(0.045, 0.33)], Vector3(x, 0.0, z), wood, 12)
	for i in 7:
		var k: float = _rng.randf_range(0.8, 1.15)
		_turned([Vector2(0.04, 0.0), Vector2(0.085, 0.02), Vector2(0.11, 0.065), Vector2(0.10, 0.065), Vector2(0.07, 0.03), Vector2(0.001, 0.025)].map(func(p: Vector2) -> Vector2: return p * k), Vector3(-0.70 + i * 0.23, 0.363, 0.20 * (1 if i % 2 else -1)), _bronze() if i % 3 == 0 else wood, 18)
	_turned([Vector2(0.06, 0.0), Vector2(0.10, 0.05), Vector2(0.11, 0.12), Vector2(0.05, 0.22), Vector2(0.04, 0.28), Vector2(0.06, 0.31)], Vector3(0.1, 0.363, 0.0), _bronze(), 20)
	for i in 4:
		_ball(Vector3(-0.35, 0.375 + i * 0.018, 0.02), Vector3(0.15, 0.012, 0.15), _skin("keten_krem", Color(0.85, 0.66, 0.42)), 16)
	_join()


## Demirci ocağı: taş halka içinde kor, körük ve alet kütüğü.
func forge() -> void:
	_rng.seed = 95
	for k in 3:
		for i in 9:
			var a: float = (i + 0.5 * (k % 2)) * TAU / 9.0
			_ball(Vector3(sin(a) * 0.52, 0.12 + k * 0.20, cos(a) * 0.52), Vector3(_rng.randf_range(0.18, 0.23), 0.13, _rng.randf_range(0.14, 0.18)), _stone(), 10)
	_ball(Vector3(0, 0.45, 0), Vector3(0.46, 0.14, 0.46), _skin("kumas_kara", Color(0.3, 0.27, 0.26)), 14)
	var wood: Material = _wood(Color(0.60, 0.46, 0.38), 0.85)
	for s: float in [-1.0, 1.0]:                              # körük
		_beam([Vector3(-0.55, 0.50, s * 0.07), Vector3(-0.95, 0.52 + s * 0.05, 0), Vector3(-1.45, 0.55 + s * 0.16, 0)], Vector2(0.20, 0.018), Vector3.UP, wood, 2.4, 10)
	_beam([Vector3(-0.72, 0.51, 0), Vector3(-1.05, 0.54, 0), Vector3(-1.38, 0.55, 0)], Vector2(0.17, 0.13), Vector3.UP, _skin("deri", Color(0.62, 0.48, 0.38)), 2.2, 12)
	_beam([Vector3(-0.40, 0.48, 0), Vector3(-0.75, 0.51, 0)], Vector2(0.03, 0.03), Vector3.UP, _skin("demir", Color(0.5, 0.47, 0.45)), 2.0, 8)
	_turned([Vector2(0.20, 0.0), Vector2(0.19, 0.5), Vector2(0.17, 0.5), Vector2(0.001, 0.5)], Vector3(0.95, 0, 0.35), wood, 16)
	for i in 4:
		_beam([Vector3(0.84 + i * 0.07, 0.50, 0.35), Vector3(0.80 + i * 0.10, 0.92, 0.35 + 0.05 * i)], Vector2(0.014, 0.010), Vector3.BACK, _skin("demir", Color(0.6, 0.56, 0.54)), 2.0, 6)
	_join()


## Ateş çanağı: üç ayak üstünde tunç kâse.
func brazier() -> void:
	for i in 3:
		var a: float = i * TAU / 3.0
		_beam([_round(a, 0.42, 0.0), _round(a, 0.26, 0.45), _round(a, 0.34, 0.92)], Vector2(0.024, 0.024), _round(a, 1, 0), _bronze(), 2.0, 7)
	_turned([Vector2(0.05, 0.78), Vector2(0.24, 0.82), Vector2(0.38, 0.96), Vector2(0.42, 1.08), Vector2(0.39, 1.08), Vector2(0.30, 0.95), Vector2(0.001, 0.92)], Vector3.ZERO, _bronze(), 26)
	_join()
