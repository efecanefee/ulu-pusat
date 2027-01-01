extends "res://scripts/world/opening/tent_things.gd"
## 1. Kırık hatıra: Kut Arenası'nda zırhlı biri; kara duman içinden çıkar. Yüzler görünmez. Son söz yarıda kesilir.
## Gizli yol açıksa (Künay'lı hâl) kamera zırhlının arkasındadır ve gök kızıldır.

const DRUM := 7.2

const Pusat := preload("res://scripts/world/pusat_model.gd")

var lord: Node3D
var sword: Pusat
var woman: Node3D
var _walk: float = 0.0


func build() -> void:
	var red: bool = d.secret
	sky(Color(0.05, 0.05, 0.13) if not red else Color(0.16, 0.03, 0.03), Color(0.20, 0.18, 0.34) if not red else Color(0.42, 0.10, 0.07), Color(0.34, 0.32, 0.50) if not red else Color(0.70, 0.22, 0.12),
		Vector3(-0.3, 0.55, -0.7), Color(0.55, 0.60, 1.0) if not red else Color(1.0, 0.45, 0.30), 1.5, Color(0.40, 0.40, 0.62), 0.60)
	env.sky.sky_material.set_shader_parameter("dag_boy", 0.0)
	fog(Color(0.20, 0.18, 0.32), 0.010)
	if red:
		clouds(Vector3(0.05, 0.010, 0.012), Vector3(0.55, 0.10, 0.05), Vector3(0.40, 0.08, 0.04), Vector3.ZERO, Vector3(0.10, 0.03, 0.03))
	else:
		clouds(Vector3(0.045, 0.045, 0.085), Vector3(0.30, 0.31, 0.46), Vector3(0.10, 0.11, 0.20), Vector3.ZERO, Vector3(0.10, 0.10, 0.18))
	env.adjustment_enabled = true
	env.adjustment_saturation = 0.65
	var c := CylinderMesh.new()
	c.top_radius = DRUM
	c.bottom_radius = DRUM * 0.93
	c.height = 3.0
	c.radial_segments = 72
	_mesh(c, _mat("deri", Vector3(8, 8, 1), Color(0.85, 0.70, 0.66)), Vector3(0, -1.5, 0))
	_edge()
	_abyss(red)
	for i in 7:                                      # yedi sancak yerde
		var a: float = 0.6 + i * TAU / 7.0
		_fallen(Vector3(sin(a) * (3.7 + 0.7 * (i % 3)), 0.05, cos(a) * (3.6 + 0.6 * (i % 2))), a * 1.7, ["kumas_mavi", "kumas_kirmizi", "kumas_krem", "ipek_yesil", "ipek_al", "ipek_lacivert", "keten_boz"][i])
	var blood: StandardMaterial3D = plain(Color(0.115, 0.010, 0.009), 0.8)
	for i in 16:                                     # derideki kan lekeleri
		var c0 := Vector3(sin(i * 2.4) * (0.8 + i * 0.32), 0.004 + i * 0.0005, cos(i * 2.4) * (0.8 + i * 0.32))
		var big: float = 0.25 + 0.09 * (i % 5)
		_sheet(func(u: float, v: float) -> Vector3:
			var a: float = u * TAU
			var r: float = v * big * (1.0 + 0.30 * sin(a * 3.0 + i) + 0.22 * sin(a * 7.0 + i * 2.0) + 0.14 * sin(a * 13.0))
			return c0 + Vector3(sin(a) * r * 1.5, 0, cos(a) * r), 40, 2, blood).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	lord = figure(Vector3(0, 0, -2.2), Color(0.012, 0.012, 0.016), 1.95, true)
	smoke(Vector3(0, 0.7, -1.9), 2.7, Color(0.012, 0.010, 0.020, 0.50), 1.6, 90, lord)
	lord.scale = Vector3.ONE * 1.32
	woman = figure(Vector3(0.25, 0, 6.0), Color(0.020, 0.018, 0.028), 1.68, false)
	woman.rotation.y = PI
	var hand := Vector3(-0.51, 1.95 * 0.845 - 0.76, 0.28)
	var down := Vector3(-0.24, -0.86, 0.36).normalized()          # namlu dışa ve öne eğik durur, yüzü kameraya döner
	var side: Vector3 = (-down).cross(Vector3.BACK).normalized()
	sword = Pusat.new()
	sword.transform = Transform3D(Basis(side, -down, side.cross(-down)).scaled(Vector3.ONE * 1.25), hand + down * 0.10)
	lord.add_child(sword)
	sword.build()
	sword.shine(1.7)
	var glow := OmniLight3D.new()
	glow.position = Vector3(-0.6, 0.7, 0.5)
	glow.light_color = Color(1.0, 0.70, 0.34)
	glow.light_energy = 1.6
	glow.omni_range = 4.0
	lord.add_child(glow)
	for k: Array in [[Vector3(-2.6, 3.4, -5.0), 5.0], [Vector3(3.4, 3.2, 3.0), 2.6], [Vector3(-3.2, 3.4, 7.0), 2.2]]:     # siluetleri ayıran soğuk kenar ışığı
		var rim := OmniLight3D.new()
		rim.position = k[0]
		rim.light_color = Color(0.62, 0.68, 1.0) if not red else Color(1.0, 0.48, 0.34)
		rim.light_energy = k[1]
		rim.omni_range = 7.5
		add_child(rim)
	sound("ugultu", -14.0)


## Davulun kenarı: halat kuşak ve sarkan boy örtüleri.
func _edge() -> void:
	var rope: StandardMaterial3D = _mat("deri_koyu")
	for y: float in [-0.10, -0.42]:
		var ring := TorusMesh.new()
		ring.inner_radius = DRUM - 0.02
		ring.outer_radius = DRUM + 0.14
		ring.rings = 72
		_mesh(ring, rope, Vector3(0, y, 0))
	for i in 24:
		var a: float = i * TAU / 24.0
		var cloth: StandardMaterial3D = _mat(["kumas_mavi", "kumas_kirmizi", "kece_kara"][i % 3], Vector3.ONE, Color(0.42, 0.40, 0.46))
		_sheet(func(u: float, v: float) -> Vector3:
			var b: float = a + (u - 0.5) * 0.20
			var r: float = DRUM + 0.10 + 0.05 * sin(u * 14.0 + i) * v
			return Vector3(sin(b) * r, -0.12 - v * (1.5 + 0.3 * sin(u * 9.0 + i * 2.0)), cos(b) * r), 10, 6, cloth)


## Bulut denizi ve içinden çıkan kayalar.
func _abyss(red: bool) -> void:
	var p := PlaneMesh.new()
	p.size = Vector2(520, 520)
	p.subdivide_width = 90
	p.subdivide_depth = 90
	var m := ShaderMaterial.new()
	m.shader = preload("res://assets/world/shaders/bulut_denizi.gdshader")
	if red:
		m.set_shader_parameter("koyu", Color(0.16, 0.03, 0.03))
		m.set_shader_parameter("acik", Color(0.60, 0.22, 0.14))
	_mesh(p, m, Vector3(0, -5.5, 0)).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for k: Array in [[-25.0, -38.0, 17.0, 5.0], [-33.0, -52.0, 13.0, 4.0], [24.0, -46.0, 15.0, 5.0], [38.0, -40.0, 11.0, 4.0], [12.0, -70.0, 12.0, 6.0], [-10.0, -78.0, 14.0, 5.0], [30.0, 25.0, 12.0, 4.5], [-28.0, 30.0, 14.0, 5.0]]:
		var kind: int = absi(int(k[0])) % 3
		var rock: Node3D = Kit.make("yol/kaya_%d" % (kind + 1))
		var own: Vector2 = [Vector2(2.1, 1.16), Vector2(1.0, 0.61), Vector2(5.3, 4.9)][kind]      # modelin eni ve boyu
		rock.position = Vector3(k[0], -9.0, k[1])
		rock.rotation.y = k[0]
		rock.scale = Vector3(k[3] * 2.2 / own.x, k[2] * 1.2 / own.y, k[3] * 2.2 / own.x)
		add_child(rock)


## Yere düşmüş sancak: gönder, buruşuk bez, at kılı tuğ.
func _fallen(at: Vector3, yaw: float, cloth: String) -> void:
	var n := Node3D.new()
	n.position = at
	n.rotation.y = yaw
	add_child(n)
	_rod(n, Vector3(-1.5, 0.0, 0), Vector3(1.6, 0.10, 0), 0.045, 0.032, _mat("ahsap"))
	_sheet(func(u: float, v: float) -> Vector3: return Vector3(0.1 + u * 1.25 + 0.06 * sin(v * 8.0), 0.03 + 0.055 * absf(sin(u * 8.0 + v * 5.0)) + 0.04 * sin(v * 11.0) * sin(u * 4.0), v * 0.95 + 0.07 * sin(u * 10.0)), 18, 14, _mat(cloth, Vector3.ONE, Color(0.55, 0.50, 0.55)), Vector2.ONE, n)
	var roots: Array = []
	for i in 260:
		var a: float = _rng.randf() * TAU
		roots.append([Vector3(1.45 + _rng.randf() * 0.22, 0.10 + 0.05 * sin(a), 0.05 * cos(a)), Vector3(0, sin(a) * 0.6 + 0.5, cos(a)).normalized(), Vector3(0.8, -0.1, 0.5)])
	_hairs(roots, 0.42, 0.03, Color(0.06, 0.055, 0.07), n, 40.0)
	_rod(n, Vector3(1.6, 0.10, 0), Vector3(1.86, 0.13, 0), 0.030, 0.004, _mat("demir"))


## Yüzü olmayan pelerinli gövde: kıvrımlı pelerin; zırhlı olanda miğfer, omuzluk ve kılıç tutan kol, kadında örgülü saç.
func figure(at: Vector3, col: Color, h: float, armored: bool) -> Node3D:
	var n := Node3D.new()
	n.position = at
	add_child(n)
	var cloak: StandardMaterial3D = _mat("kece_kara" if armored else "kumas_mavi", Vector3.ONE, Color(0.42, 0.42, 0.50) if armored else Color(0.13, 0.13, 0.20))
	var top: float = h * 0.845
	_sheet(func(u: float, v: float) -> Vector3:                 # etek yere yayılır, arkada sürünür
		var a: float = u * TAU
		var fold: float = (0.045 * sin(a * 9.0) + 0.025 * sin(a * 16.0 + 1.3)) * smoothstep(0.15, 1.0, v)
		var wide: float = lerpf(0.07, 0.235 if armored else 0.195, smoothstep(0.0, 0.11, v)) + 0.30 * v * v
		var deep: float = lerpf(0.06, 0.150, smoothstep(0.0, 0.13, v)) + 0.24 * v * v
		var back: float = -maxf(0.0, -cos(a)) * 0.34 * v * v * v
		return Vector3(sin(a) * (wide + fold), top * (1.0 - v) + 0.012 + 0.02 * sin(a * 5.0) * (1.0 - v) * v, cos(a) * (deep + fold) + back), 72, 26, cloak, Vector2(3, 2), n)
	var dark: StandardMaterial3D = plain(col, 0.7)
	_lathe([Vector2(0.066, -0.08), Vector2(0.060, 0.04), Vector2(0.080, 0.07), Vector2(0.098, 0.13), Vector2(0.095, 0.20), Vector2(0.066, 0.26), Vector2(0.001, 0.285)], dark, Vector3(0, top, 0), n)
	if armored:
		var iron: StandardMaterial3D = _mat("demir", Vector3.ONE, Color(0.24, 0.24, 0.30))
		_lathe([Vector2(0.122, 0.11), Vector2(0.126, 0.15), Vector2(0.118, 0.21), Vector2(0.080, 0.29), Vector2(0.028, 0.36), Vector2(0.012, 0.44), Vector2(0.001, 0.46)], iron, Vector3(0, top, 0), n)
		_lathe([Vector2(0.175, -0.06), Vector2(0.135, 0.03), Vector2(0.121, 0.13)], _mat("pul_demir", Vector3(3, 3, 1), Color(0.26, 0.26, 0.32)), Vector3(0, top, 0), n)       # örme enselik
		var tuft: Array = []
		for i in 90:
			var a: float = _rng.randf() * TAU
			tuft.append([Vector3(0, top + 0.45, 0), Vector3(sin(a) * 0.5, 1, cos(a) * 0.5).normalized(), Vector3(0.7, 0.5, -0.4)])
		_hairs(tuft, 0.34, 0.03, Color(0.05, 0.045, 0.06), n, 60.0)
		for s: float in [-1.0, 1.0]:
			for k in 3:                                       # kat kat omuzluk
				var pad := SphereMesh.new()
				pad.radius = 0.135 - k * 0.012
				pad.height = 0.15
				var mi: MeshInstance3D = _mesh(pad, iron, Vector3(s * (0.225 + k * 0.035), top - 0.075 - k * 0.055, 0), false)
				mi.rotation.z = -s * 0.55
				n.add_child(mi)
		_rod(n, Vector3(-0.27, top - 0.14, 0.02), Vector3(-0.40, top - 0.46, 0.10), 0.062, 0.050, iron)
		_rod(n, Vector3(-0.40, top - 0.46, 0.10), Vector3(-0.50, top - 0.72, 0.26), 0.052, 0.038, iron)
		_lathe([Vector2(0.001, -0.05), Vector2(0.045, -0.02), Vector2(0.045, 0.03), Vector2(0.001, 0.05)], iron, Vector3(-0.51, top - 0.76, 0.28), n, 10)
	else:
		var hair: StandardMaterial3D = plain(Color(0.016, 0.013, 0.014), 0.42)
		_sheet(func(u: float, v: float) -> Vector3:             # sırta dökülen saç
			var a: float = PI + (u - 0.5) * lerpf(3.9, 1.5, smoothstep(0.0, 0.35, v))
			var r: float = lerpf(0.02, 0.118, smoothstep(0.0, 0.14, v)) + 0.10 * smoothstep(0.30, 0.75, v)
			var wave: float = 0.012 * sin(u * 46.0 + v * 6.0)
			return Vector3(sin(a) * (r + wave), top + 0.292 - 0.86 * v + 0.03 * sin(u * 30.0) * v, cos(a) * (r + wave) - 0.02), 60, 26, hair, Vector2.ONE, n)
		var silver: StandardMaterial3D = _mat("gumus")
		for k in 5:                                           # örgüler ve gümüş takılar
			var x: float = (k - 2) * 0.062
			for j in 13:
				var knot := SphereMesh.new()
				knot.radius = 0.017
				knot.height = 0.050
				knot.radial_segments = 8
				knot.rings = 4
				var deep: float = -0.150 - 0.075 * smoothstep(0.0, 7.0, j)
				n.add_child(_mesh(knot, hair if j % 5 != 4 else silver, Vector3(x * (1.0 + j * 0.03) + 0.004 * (j % 2 * 2 - 1), top + 0.10 - j * 0.050, deep), false))
	return n


func play() -> void:
	music("kut")
	sfx("ani", -2.0)
	var talk: Array = of_kind("dialogue")
	var show: Callable = func() -> void: await painting("kirik_hatira_kunay.png" if d.secret else "kirik_hatira.jpg", 2.6, Vector2(0.5, 0.5), 1.0, true)
	show.call()
	await wait(3.4)
	for i in talk[0]:
		await tell(i)
	await say(talk[0], talk.size() - 1)
	# Son söz yarıda kesilir: oyuncu basmadan görüntü birden kararır.
	var last: Dictionary = steps[talk[-1]]
	d.talk.start([[last["speaker"], last["text"]]])
	await wait(0.5 + str(last["text"]).length() / 48.0)
	d.talk.active = false
	d.talk._panel.visible = false
	d.hud.black(1.0)
	sfx("hit_2", -10.0, 0.5)
	await wait(0.8)


func live(dt: float) -> void:
	_walk = minf(_walk + dt, 26.0)
	woman.position = Vector3(0.25 + 0.012 * sin(_walk * 3.2), 0.010 * absf(sin(_walk * 3.2)), 6.0 - _walk * 0.16)
	woman.rotation.z = 0.012 * sin(_walk * 3.2)
	if d.secret:
		shot(Vector3(0.9, 2.0, -5.6 + _walk * 0.03), Vector3(0.15, 1.35, 2.0), 42.0)
	else:
		shot(Vector3(0.15, 3.35 - _walk * 0.030, 12.0 - _walk * 0.14), Vector3(0.0, 1.05, -1.6), 36.0)
