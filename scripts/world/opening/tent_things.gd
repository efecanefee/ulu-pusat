extends "res://scripts/world/opening/opening_scene.gd"
## Çadırdaki eşyalar: post, kürk, asılı kilim, sacayaklı kazan, testi, kâse, kalkan, sadak, rulo post, sandık örtüsü.

const DARK_WOOD := Color(0.50, 0.38, 0.31)
const FUR := ["kurk_tel", "kurk_tel_boz"]

var _rng := RandomNumberGenerator.new()


## Profili (yarıçap, yükseklik) eksen çevresinde döndürür; doku çevre boyunca döner.
func _lathe(prof: Array, mat: Material, at: Vector3, parent: Node3D = self, seg: int = 28) -> MeshInstance3D:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var run: float = 0.0
	var v: Array = [0.0]
	for i in range(1, prof.size()):
		run += (prof[i] as Vector2).distance_to(prof[i - 1])
		v.append(run)
	for i in prof.size() - 1:
		for j in seg:
			for q in [[i, j], [i + 1, j], [i, j + 1], [i, j + 1], [i + 1, j], [i + 1, j + 1]]:
				var a: float = q[1] * TAU / seg
				st.set_smooth_group(0)
				st.set_uv(Vector2(float(q[1]) / seg * 2.0, v[q[0]] * 3.0))
				st.add_vertex(Vector3(sin(a) * prof[q[0]].x, prof[q[0]].y, cos(a) * prof[q[0]].x))
	st.generate_normals()
	st.generate_tangents()
	var mi: MeshInstance3D = _mesh(st.commit(), mat, at, false)
	parent.add_child(mi)
	return mi


## Esnek yüzey: f(u, v) -> yer (u, v: 0..1).
func _sheet(f: Callable, nu: int, nv: int, mat: Material, uv: Vector2 = Vector2.ONE, parent: Node3D = self) -> MeshInstance3D:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for j in nv + 1:
		for i in nu + 1:
			var u := Vector2(float(i) / nu, float(j) / nv)
			st.set_uv(u * uv)
			st.add_vertex(f.call(u.x, u.y))
	for j in nv:
		for i in nu:
			var a: int = j * (nu + 1) + i
			for q in [a, a + 1, a + nu + 1, a + 1, a + nu + 2, a + nu + 1]:
				st.add_index(q)
	st.generate_normals()
	st.generate_tangents()
	var m: StandardMaterial3D = mat.duplicate()
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	var mi: MeshInstance3D = _mesh(st.commit(), m, Vector3.ZERO, false)
	parent.add_child(mi)
	return mi


## Tüy tutamları: her kök [yer, yüzey yönü, yatış yönü].
func _hairs(roots: Array, long: float, wide: float, tone: Color, parent: Node3D = self, near: float = 9.0) -> MeshInstance3D:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n: int = 0
	for r: Array in roots:
		var up: Vector3 = r[1]
		var lay: Vector3 = (r[2] + Vector3(_rng.randf_range(-0.4, 0.4), _rng.randf_range(-0.2, 0.2), _rng.randf_range(-0.4, 0.4))).normalized()
		var side: Vector3 = up.cross(lay).normalized()
		var l: float = long * _rng.randf_range(0.6, 1.15)
		var w: float = wide * _rng.randf_range(0.7, 1.3)
		var col: float = float(_rng.randi() % 8)
		for k in 4:
			var q: float = k / 3.0
			var p: Vector3 = r[0] + lay * l * q + up * l * (0.62 * q - 0.55 * q * q)
			for s in [0.0, 1.0]:
				st.set_uv(Vector2((col + 0.03 + 0.94 * s) / 8.0, q))
				st.set_normal((up + side * (s - 0.5) * 0.9).normalized())
				st.set_tangent(Plane(side, 1.0))
				st.add_vertex(p + side * w * (s - 0.5) * (1.0 - 0.5 * q))
		for k in 3:
			for q in [0, 1, 2, 1, 3, 2]:
				st.add_index(n + k * 2 + q)
		n += 8
	var m: Material = Kit.material("kurk_tel").duplicate()
	m.next_pass = null
	m.set_shader_parameter("renk", tone)
	m.set_shader_parameter("esik", 0.42)
	var mi: MeshInstance3D = _mesh(st.commit(), m, Vector3.ZERO, false)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.visibility_range_end = near
	parent.add_child(mi)
	return mi


## Yere serili koyun ya da kurt postu.
func pelt(at: Vector3, size: Vector2, yaw: float, tone: Color, long: float = 0.075) -> void:
	var n := Node3D.new()
	n.position = at
	n.rotation.y = yaw
	add_child(n)
	var edge := func(a: float) -> float: return 0.80 + 0.13 * cos(a * 4.0) + 0.05 * sin(a * 3.0 + 1.0)
	var bump := func(x: float, z: float) -> float: return 0.018 + 0.012 * sin(x * 9.0 + 1.0) * cos(z * 7.0)
	_sheet(func(u: float, v: float) -> Vector3:
		var a: float = u * TAU
		var r: float = v * edge.call(a)
		var p := Vector2(cos(a) * size.x * r, sin(a) * size.y * r) * 0.5
		return Vector3(p.x, bump.call(p.x, p.y) * (1.0 - v * v), p.y), 28, 6, _mat("kurk", Vector3.ONE, tone * 1.1), Vector2(3, 1), n)
	var roots: Array = []
	for i in int(size.x * size.y * 1500.0):
		var a: float = _rng.randf() * TAU
		var r: float = sqrt(_rng.randf()) * edge.call(a)
		var p := Vector2(cos(a) * size.x * r, sin(a) * size.y * r) * 0.5
		roots.append([Vector3(p.x, bump.call(p.x, p.y) * (1.0 - r * r), p.y), Vector3.UP, Vector3(p.x, 0, p.y).normalized() * 0.7 + Vector3(0.6, 0, 0.2)])
	_hairs(roots, long, 0.026, tone, n)


## Sarılıp bağlanmış post.
func fur_roll(at: Vector3, length: float, r: float, yaw: float, tone: Color) -> void:
	var n := Node3D.new()
	n.position = at + Vector3.UP * r
	n.rotation = Vector3(0, yaw, 0)
	add_child(n)
	var hide: StandardMaterial3D = _mat("deri", Vector3(1, 1, 1), Color(0.75, 0.6, 0.48))
	_sheet(func(u: float, v: float) -> Vector3:             # ucu sarmal görünür
		var a: float = u * TAU * 2.6
		var q: float = r * (0.30 + 0.70 * u)
		return Vector3((v - 0.5) * length, sin(a) * q, cos(a) * q), 60, 6, hide, Vector2(6, 2), n)
	var roots: Array = []
	for i in int(length * r * 9500.0):
		var a: float = _rng.randf() * TAU
		var o := Vector3(0, sin(a), cos(a))
		roots.append([Vector3(_rng.randf_range(-0.5, 0.5) * length, 0, 0) + o * r * 0.97, o, Vector3(0.25, -0.2, 0) + o.cross(Vector3.RIGHT)])
	_hairs(roots, 0.065, 0.024, tone, n)
	for x in [-0.28, 0.28]:
		var c := TorusMesh.new()
		c.inner_radius = r + 0.004
		c.outer_radius = r + 0.022
		var mi: MeshInstance3D = _mesh(c, _mat("deri_kizil"), Vector3(x * length, 0, 0), false)
		mi.rotation.z = PI * 0.5
		n.add_child(mi)


## Duvara asılı kürk: tüyler aşağı iner.
func hung_fur(at: Vector3, out: Vector3, size: Vector2, tone: Color) -> void:
	var side: Vector3 = Vector3.UP.cross(out).normalized()
	var shape := func(u: float, v: float) -> Vector3:
		var w: float = size.x * (0.35 + 0.65 * sin(PI * clampf(v * 0.8 + 0.12, 0.0, 1.0)))
		return at + side * (u - 0.5) * w - Vector3.UP * v * size.y + out * (0.03 + 0.035 * sin(u * PI) + 0.012 * sin(v * 9.0))
	_sheet(shape, 8, 10, _mat("kurk", Vector3.ONE, tone), Vector2(1, 2))
	var roots: Array = []
	for i in int(size.x * size.y * 2600.0):
		var u: float = _rng.randf()
		roots.append([shape.call(u, _rng.randf_range(0.0, 0.96)), (out + side * (u - 0.5) * 1.6).normalized(), Vector3.DOWN])
	_hairs(roots, 0.11, 0.024, tone)


## Duvara asılı kilim: kat kat düşer. arc: çadır duvarındaki açı.
func hung_rug(angle: float, radius: float, wide: float, top: float, tall: float, mat: Material, uv: Vector2 = Vector2.ONE) -> void:
	_sheet(func(u: float, v: float) -> Vector3:
		var fold: float = 0.022 * sin(u * 19.0 + v * 1.5) * (0.35 + 0.65 * v) + 0.012 * sin(u * 43.0) * v
		var a: float = angle + (u - 0.5) * wide / radius
		var r: float = radius - 0.05 - fold
		return Vector3(sin(a) * r, top - v * tall - 0.03 * sin(u * PI * 3.0) * (1.0 - v), cos(a) * r), 48, 10, mat, uv)


## Püskül: ip, düğüm ve saçak.
func tassel(parent: Node3D, at: Vector3, long: float, mat: Material, tip: Material) -> void:
	_rod(parent, at, at - Vector3.UP * long * 0.45, 0.006, 0.006, tip)
	for k in 3:
		var s := SphereMesh.new()
		s.radius = 0.014 - k * 0.001
		s.height = s.radius * 1.7
		parent.add_child(_mesh(s, [mat, tip][k % 2], at - Vector3.UP * long * (0.15 + 0.15 * k), false))
	for k in 9:
		var a: float = k * TAU / 9.0
		var o := Vector3(sin(a), 0, cos(a))
		_rod(parent, at - Vector3.UP * long * 0.46 + o * 0.006, at - Vector3.UP * long * _rng.randf_range(0.9, 1.0) + o * 0.024, 0.006, 0.003, [mat, tip][k % 2])


## Ocağın üstünde sacayak ve kazan.
func cauldron(at: Vector3) -> void:
	var wood: StandardMaterial3D = _mat("ahsap", Vector3(1, 3, 1), Color(0.62, 0.47, 0.36))
	var iron: StandardMaterial3D = _mat("demir", Vector3.ONE, Color(0.34, 0.31, 0.30))
	var top: Vector3 = at + Vector3(0.0, 1.14, 0)
	for a: float in [0.65, 2.75, 4.85]:
		var o := Vector3(sin(a), 0, cos(a))
		_rod(self, at + o * 0.62, top - o * 0.05 + Vector3.UP * 0.05, 0.026, 0.020, wood).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for k in 5:
		var c := TorusMesh.new()
		c.inner_radius = 0.012
		c.outer_radius = 0.020
		c.rings = 10
		c.ring_segments = 6
		var mi: MeshInstance3D = _mesh(c, iron, top - Vector3.UP * (0.04 + k * 0.034), true)
		mi.rotation = Vector3(PI * 0.5, (k % 2) * PI * 0.5, 0)
	var lip: float = 0.80
	_lathe([Vector2(0.001, 0.0), Vector2(0.10, 0.008), Vector2(0.165, 0.05), Vector2(0.185, 0.12), Vector2(0.172, 0.185), Vector2(0.186, 0.20), Vector2(0.178, 0.206), Vector2(0.160, 0.19), Vector2(0.165, 0.12), Vector2(0.001, 0.10)], iron, at + Vector3.UP * (lip - 0.20)).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF   # alttan gelen ışıkta tavanı karartmasın
	for k in 10:                                  # kulp
		var a: float = k * PI / 10.0
		var b: float = (k + 1) * PI / 10.0
		_rod(self, at + Vector3(cos(a) * 0.178, lip + sin(a) * 0.17, 0), at + Vector3(cos(b) * 0.178, lip + sin(b) * 0.17, 0), 0.007, 0.007, iron)


func jug(at: Vector3, k: float = 1.0) -> void:
	_lathe([Vector2(0.001, 0), Vector2(0.062, 0.0), Vector2(0.088, 0.05), Vector2(0.096, 0.10), Vector2(0.080, 0.155), Vector2(0.042, 0.19), Vector2(0.036, 0.215), Vector2(0.050, 0.245), Vector2(0.044, 0.247), Vector2(0.030, 0.215), Vector2(0.001, 0.20)].map(func(p: Vector2) -> Vector2: return p * k), _mat("comlek", Vector3.ONE, Color(0.62, 0.45, 0.36)), at)


func bowl(at: Vector3, r: float = 0.13) -> void:
	_lathe([Vector2(0.001, 0.004), Vector2(0.45, 0.0), Vector2(0.8, 0.22), Vector2(1.0, 0.55), Vector2(1.0, 0.60), Vector2(0.93, 0.58), Vector2(0.72, 0.26), Vector2(0.001, 0.12)].map(func(p: Vector2) -> Vector2: return p * r), _mat("ahsap", Vector3(2, 2, 1), Color(0.50, 0.36, 0.28)), at)


## Yuvarlak kalkan: deri yüz, demir çember ve göbek.
func shield(at: Vector3, out: Vector3, r: float) -> void:
	var n := Node3D.new()
	add_child(n)
	n.look_at_from_position(at, at - out, Vector3.UP)
	n.rotate_object_local(Vector3.RIGHT, -PI * 0.5)
	var hide: StandardMaterial3D = _mat("deri", Vector3(1, 1, 1), Color(0.52, 0.40, 0.32))
	var iron: StandardMaterial3D = _mat("demir", Vector3.ONE, Color(0.62, 0.50, 0.38))
	_lathe([Vector2(0.001, 0.075), Vector2(0.4, 0.062), Vector2(0.8, 0.03), Vector2(1.0, 0.0)].map(func(p: Vector2) -> Vector2: return Vector2(p.x * r, p.y)), hide, Vector3.ZERO, n)
	_lathe([Vector2(r - 0.028, 0.004), Vector2(r - 0.02, 0.020), Vector2(r + 0.004, 0.012), Vector2(r + 0.006, -0.006)], iron, Vector3.ZERO, n)
	_lathe([Vector2(0.001, 0.125), Vector2(0.030, 0.118), Vector2(0.050, 0.095), Vector2(0.056, 0.074), Vector2(0.078, 0.068)], iron, Vector3.ZERO, n)
	for k in 12:
		var a: float = k * TAU / 12.0
		var s := SphereMesh.new()
		s.radius = 0.011
		s.height = 0.016
		n.add_child(_mesh(s, iron, Vector3(sin(a) * r * 0.72, 0.043, cos(a) * r * 0.72), false))


## Duvarda asılı sadak ve oklar.
func quiver(at: Vector3, out: Vector3) -> void:
	var hide: StandardMaterial3D = _mat("deri_kizil", Vector3(1, 1, 1), Color(0.62, 0.48, 0.42))
	var tilt: Vector3 = (Vector3.UP + Vector3.UP.cross(out) * 0.16).normalized()
	_rod(self, at, at + tilt * 0.52, 0.055, 0.075, hide)
	for k in 7:
		var o: Vector3 = Vector3.UP.cross(out) * _rng.randf_range(-0.045, 0.045) + out * _rng.randf_range(-0.03, 0.03)
		var top: Vector3 = at + tilt * _rng.randf_range(0.70, 0.78) + o * 1.2
		_rod(self, at + tilt * 0.3 + o, top, 0.004, 0.004, _mat("ahsap"))
		for s in [0.0, 1.05, 2.1]:
			var f: Vector3 = out.rotated(tilt, s) * 0.013
			_rod(self, top - tilt * 0.10 + f, top - tilt * 0.015 + f, 0.007, 0.003, _mat("kumas_krem"))


## Duvarın üstünü dolanan dokuma kuşak.
func wall_band(radius: float, y: float, tall: float, mat: Material, gap: float = 0.24) -> void:
	_sheet(func(u: float, v: float) -> Vector3:
		var a: float = gap + u * (TAU - 2.0 * gap)
		return Vector3(sin(a) * radius, y - v * tall - 0.012 * absf(sin(u * 88.0)), cos(a) * radius), 120, 1, mat, Vector2(22, 1))
