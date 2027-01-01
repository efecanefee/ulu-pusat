extends "res://scripts/world/pusat_model.gd"
## Kut Arenası'nın ince işleri: davulun halatları, madalyonları ve püskülleri; yerdeki sancağın gönderi ve alemi.


func drum(r: float, rope: Material, gold: Material, iron: Material) -> void:
	for y: float in [-0.30, -1.25]:                       # burgulu halat kuşaklar
		for s in 2:
			var was := Vector3.INF
			for i in 721:
				var a: float = i * TAU / 720.0
				var f: float = a * 150.0 + s * PI
				var far: float = r + 0.055 + (0.14 if y > -1.0 else -0.02) * 0.3 + cos(f) * 0.022
				var p := Vector3(sin(a) * far, y + sin(f) * 0.022, cos(a) * far)
				if was != Vector3.INF:
					_rope(was, p, 0.026, rope)
				was = p
	for i in 48:                                           # zikzak germe ipleri
		var a: float = i * TAU / 48.0
		var b: float = (i + 1) * TAU / 48.0
		var hi: float = -0.30 if i % 2 == 0 else -1.25
		_rope(Vector3(sin(a) * (r + 0.07), hi, cos(a) * (r + 0.07)), Vector3(sin(b) * (r + 0.07), -1.55 - hi, cos(b) * (r + 0.07)), 0.016, rope)
	for i in 24:
		var a: float = i * TAU / 24.0
		var out := Vector3(sin(a), 0, cos(a))
		var at: Vector3 = out * (r + 0.13) + Vector3(0, -0.30, 0)
		_knot(at, 0.055, rope)
		_rope(at, at + Vector3(0, -0.24, 0), 0.010, iron)
		if i % 2 == 0:
			_medal(at + Vector3(0, -0.40, 0) + out * 0.02, out, 0.155, gold, iron)
		else:
			_knot(at + Vector3(0, -0.26, 0), 0.032, gold)
			for j in 16:                                       # püskül
				var c: float = j * TAU / 16.0
				var d := Vector3(cos(c), 0, sin(c)) * 0.030
				_rope(at + Vector3(0, -0.27, 0) + d * 0.4, at + Vector3(0, -0.66 - 0.03 * (j % 3), 0) + d * 1.5, 0.0085, rope)
	_join()


func pole(wood: Material, wrap: Material, gold: Material) -> void:
	var p: Array = []
	for i in 12:
		var k: float = i / 11.0
		p.append([Vector3(lerpf(-1.55, 1.72, k), 0.03 + 0.07 * k + 0.006 * sin(i * 2.3), 0.008 * sin(i * 1.7)), Vector3(0, lerpf(0.032, 0.026, k) * (1.0 + 0.10 * sin(i * 4.1)), 0), Vector3(0, 0, lerpf(0.032, 0.026, k))])
	_loft(p, wood, 2.0, 14)
	for k: float in [-1.30, -0.75, 0.10, 1.12, 1.42]:           # deri sargılar
		var was := Vector3.INF
		for i in 34:
			var a: float = i * TAU / 8.0
			var q := Vector3(k + i * 0.0042, 0.066 + 0.021 * (k + 1.55) * 0.95 + sin(a) * 0.033 - 0.03, cos(a) * 0.033)
			if was != Vector3.INF:
				_wire(was, q, 0.0048, wrap)
			was = q
	var c := Vector3(1.80, 0.105, 0)
	_knot(c, 0.050, gold)
	_wire(c - Vector3(0.10, 0.003, 0), c + Vector3(0.10, 0.003, 0), 0.020, gold)
	_wire(c + Vector3(0.05, 0, 0), c + Vector3(0.16, 0.01, 0), 0.011, gold)
	var horn: Array = []                                     # hilal: uçları ince
	for i in 21:
		var a: float = lerpf(-2.35, 2.35, i / 20.0)
		var fat: float = 0.004 + 0.016 * cos(a * 0.66)
		var d := Vector3(-cos(a), 0, sin(a))
		horn.append([c + Vector3(0.27, 0.012, 0) + d * 0.115, d * fat, Vector3(0, 0.0095, 0)])
	_loft(horn, gold, 2.0, 12)
	_join()


## Uzun at kılı: yere dökülen, uçları incelen tutamlar.
func tail(at: Vector3, mat: Material, seed_: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_ + 3
	for i in 90:
		var a: float = rng.randf() * TAU
		var go: float = rng.randfn(1.15, 0.42) + (PI if i % 9 == 0 else 0.0)
		var d := Vector3(cos(go) * -1.0, 0, sin(go))
		var long: float = rng.randf_range(0.45, 1.05)
		var side: Vector3 = d.cross(Vector3.UP) * rng.randf_range(-0.16, 0.16)
		var from: Vector3 = at + Vector3(rng.randf_range(-0.10, 0.10), 0.045 * sin(a), 0.045 * cos(a))
		var was: Vector3 = from
		var p: Array = []
		var r: float = rng.randf_range(0.009, 0.019)
		for j in 8:
			var k: float = j / 7.0
			var q: Vector3 = from + d * long * k + side * sin(k * 3.6 + a) * k + Vector3(0, 0.07 * sin(minf(k * 2.4, 1.0) * PI) * absf(sin(a)), 0)
			q.y = maxf(lerpf(q.y, 0.012 + 0.02 * absf(sin(a * 3.0)), smoothstep(0.05, 0.45, k)), 0.008)
			var w: float = r * (1.0 - 0.85 * k * k)
			var x: Vector3 = (q - was).normalized().cross(Vector3.UP).normalized() if j > 0 else d.cross(Vector3.UP)
			p.append([q, x * w, Vector3(0, w * 0.7, 0)])
			was = q
		_loft(p, mat, 2.0, 5)
	_join()


func _knot(at: Vector3, r: float, mat: Material) -> void:
	var b := SphereMesh.new()
	b.radius = r
	b.height = r * 2.0
	b.radial_segments = 14
	b.rings = 8
	_put(b, mat, Transform3D(Basis(), at))


func _medal(at: Vector3, out: Vector3, r: float, gold: Material, iron: Material) -> void:
	var x: Vector3 = Vector3.UP.cross(out).normalized()
	var y: Vector3 = out.cross(x)
	var p: Array = []
	for k: Array in [[1.0, -0.05], [1.0, 0.05], [0.90, 0.11], [0.80, 0.05], [0.42, 0.05], [0.34, 0.14], [0.01, 0.17]]:
		p.append([at + out * r * k[1], x * r * k[0], y * r * k[0]])
	_loft(p, gold, 2.0, 28)
	for i in 12:
		var a: float = i * TAU / 12.0
		var d: Vector3 = x * cos(a) + y * sin(a)
		_wire(at + d * r * 0.48 + out * r * 0.06, at + d * r * 0.74 + out * r * 0.06, r * 0.035, iron)


func _rope(a: Vector3, b: Vector3, r: float, mat: Material) -> void:
	var c := CylinderMesh.new()
	c.top_radius = r
	c.bottom_radius = r
	c.height = a.distance_to(b) + r * 0.5
	c.radial_segments = 6
	c.rings = 1
	c.cap_top = false
	c.cap_bottom = false
	var y: Vector3 = (b - a).normalized()
	var x: Vector3 = y.cross(Vector3.BACK if absf(y.z) < 0.9 else Vector3.RIGHT).normalized()
	_put(c, mat, Transform3D(Basis(x, y, x.cross(y)), (a + b) * 0.5))
