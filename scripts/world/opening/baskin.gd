extends "res://scripts/world/opening/oba_set.gd"
## 7. Baskın: önce akin.gd filmi oynar. Sonra at sırtında dönüş yolu, yanan obada dumanın içinden koşu (önüne yanan direkler devrilir)
## ve bıçağın bulunduğu yer. Dövüş ve kaybetme yoktur; sözler oyuncu yerine varınca gelir.

const FROM := 218.0                          # yolun başı (z)
const STOP := 17.0                           # attan indiği yer
const FAST := 9.4
const KNIFE_AT := Vector3(0.02, 0.018, 0.06)  # kırık bıçağın sapı
const KNIFE_YAW := -0.86

## Koşuda devrilen yanan direkler: [dibi, ucunun düştüğü yer, boş kalan yan (otomatik deneme oradan geçer)]
const BEAMS := [[Vector3(1.7, 0, 1.4), Vector3(6.0, 0, 0.4), Vector3(7.4, 0, 0.6)], [Vector3(-4.2, 0, -6.2), Vector3(0.9, 0, -5.4), Vector3(2.5, 0, -5.8)], [Vector3(5.6, 0, -14.6), Vector3(0.4, 0, -14.0), Vector3(-1.3, 0, -14.4)]]
const NEAR := 7.5                            # direk, oyuncu bu kadar yaklaşınca devrilir

var mount: Horse
var _beams: Array = []                       # [mil, dibi, ucu, düşüş süresi (-1 = ayakta)]
var _runner: Horse                           # dumanın içinden önünden geçen at
var x: float = 5.0
var z: float = FROM
var speed: float = 5.0
var riding: bool = true
var _look: float = 0.0
var _kneel: float = -1.0
var _loose: Array = []                       # yanan obadan kaçan atlar: [at, hız]
var _knife := Node3D.new()
var _tip: MeshInstance3D                     # kırık uç
var _tamga: Node3D                          # çakılmış demir tamga
var _clods: Array[MeshInstance3D] = []       # kabaran toprak
var _glint: MeshInstance3D                   # çeliğin parıltısı
var _bow: Lean
var _take: float = -1.0                      # bıçağı avucuna alışı


func build() -> void:
	oba("yanik", 16000, FROM + 10.0)
	kumis()
	range_target()
	drum()
	for a: Array in [[Vector3(4.0, 0, -38.5), 150.0, Color(0.62, 0.50, 0.44)], [Vector3(-6.2, 0, -28.0), 35.0, Color(1.3, 1.2, 1.1)]]:
		horse(a[0], a[1], a[2])                          # sahipsiz kalan atlar
	for a: Array in [[-4.5, 118.0, 8.6, Color(0.7, 0.6, 0.55)], [14.5, 92.0, 7.9, Color.WHITE], [-8.0, 70.0, 9.2, Color(1.4, 1.3, 1.2)]]:
		var h: Horse = horse(Vector3(a[0], 0, a[1]), 0.0, a[3])
		h.visible = false
		_loose.append([h, a[2]])
	mount = horse(Vector3(x, 0, z), 180.0, Color.WHITE, "kayra")
	mount.hoof_db = -8.0
	for i in [4, 5]:                                     # hâlâ yanan iki çadır
		var f := Campfire.new()
		f.position = YURTS[i][0] + Vector3(-0.8, 0.1, 0.9)
		f.scale = Vector3.ONE * 1.7
		add_child(f)
		f.build(1.3, 8.0, -14.0)
	for a: Array in [[Vector3(9.6, 0, -31.5), 2.7], [Vector3(6.2, 0, -43.0), 2.6]]:      # diz çökünce görünen yanık çadırlar
		_ruin(a[0], a[1])
		var g := Campfire.new()
		g.position = a[0] + Vector3(-0.5, 0.1, 0.8)
		g.scale = Vector3.ONE * 1.6
		add_child(g)
		g.build(1.6, 7.0, -22.0)
	for b: Array in BEAMS:
		_beam(b[0], b[1])
	for a: Array in [[Vector3(2, 1.1, 7), 4.5], [Vector3(2, 1.2, -1), 5.5], [Vector3(-2, 1.2, -9), 6.0], [Vector3(2, 1.3, -18), 6.0]]:      # yola çöken duman
		var s: GPUParticles3D = smoke(a[0], a[1], Color(0.34, 0.215, 0.165, 0.62), 0.5, 30)
		s.draw_pass_1.material = puff_material(Color(0.24, 0.07, 0.02))
		var m: ParticleProcessMaterial = s.process_material
		m.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
		m.emission_box_extents = Vector3(7, 0.5, 2.0)
		m.direction = Vector3(1, 0.15, 0)
	_knife_and_tamga()
	sound("ruzgar", -14.0)


## Yolun kenarında yanan direk; yaklaşınca yolun üstüne devrilir.
func _beam(foot: Vector3, tip: Vector3) -> void:
	var n := Burnt.new()
	n.position = foot
	var along: Vector3 = (tip - foot).normalized()
	n.basis = Basis(along, Vector3.UP, along.cross(Vector3.UP))
	add_child(n)
	var long: float = foot.distance_to(tip)
	var wood := ShaderMaterial.new()
	wood.shader = Burnt.WOOD
	n._wire(Vector3.ZERO, Vector3(0.12, long, 0), 0.12, wood)
	for k in 4:                                           # üstünde kalmış dallar ve çıtalar
		n._wire(Vector3(0.03, long * (0.25 + 0.2 * k), 0), Vector3(0.55 * (1.0 if k % 2 else -1.0), long * (0.38 + 0.2 * k), 0.3 * sin(k * 2.0)), 0.035, wood)
	n._join()
	var l := OmniLight3D.new()
	l.position = Vector3(0.2, long * 0.6, 0)
	l.light_color = Color(1.0, 0.46, 0.18)
	l.light_energy = 2.4
	l.omni_range = 6.5
	n.add_child(l)
	for k in 6:                                           # alevler dik durur, direkle birlikte iner
		var f: MeshInstance3D = n.flame(Vector3.ZERO, Vector2(0.9, 1.25) * (1.25 - 0.12 * k), k * 2.0 + foot.z)
		f.top_level = true
	_beams.append([n, foot, tip, -1.0])


func _fall_beams(dt: float) -> void:
	for b: Array in _beams:
		var n: Burnt = b[0]
		if walker and is_instance_valid(walker) and not walker.locked and b[3] < 0.0 and walker.global_position.z < (b[1] as Vector3).z + NEAR:
			b[3] = 0.0
			sfx("swing_heavy", -4.0, 0.55)
		if b[3] >= 0.0 and b[3] < 9.0:
			b[3] += dt
			if b[3] >= 0.95:                                   # yere çarptı: kıvılcım, toz, geçit kapanır
				b[3] = 9.0
				sfx("knockdown", 2.0, 0.6)
				var mid: Vector3 = ((b[1] as Vector3) + b[2]) * 0.5
				var v: Vector3 = (b[2] as Vector3) - b[1]
				solid_box(Vector3(v.length(), 1.6, 0.5), mid + Vector3.UP * 0.8, atan2(-v.z, v.x))
				_splinters(mid, v)
				for k: Array in [[0.06, Color(4.0, 1.6, 0.4, 1.0), 60, 3.5], [1.6, Color(0.30, 0.18, 0.13, 0.5), 16, 1.2]]:
					var p: GPUParticles3D = smoke(mid + Vector3.UP * 0.25, k[0], k[1], k[3], k[2])
					p.preprocess = 0.0
					p.one_shot = true
					p.explosiveness = 0.9
					p.lifetime = 2.2
					var m: ParticleProcessMaterial = p.process_material
					m.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
					m.emission_box_extents = Vector3(v.length() * 0.45, 0.1, 0.2)
					m.spread = 65.0
		var q: float = clampf(b[3] / 0.95, 0.0, 1.0)
		var bend: float = 0.10 + (PI * 0.5 - 0.13) * q * q
		var along: Vector3 = ((b[2] as Vector3) - b[1]).normalized()
		n.basis = Basis(along, Vector3.UP, along.cross(Vector3.UP)) * Basis(Vector3.BACK, -bend)
		for k in n.flames.size():
			var f: MeshInstance3D = n.flames[k]
			f.global_position = n.global_transform * Vector3(0.05, (b[1] as Vector3).distance_to(b[2]) * (0.18 + 0.155 * k), 0) + Vector3.UP * (f.mesh as QuadMesh).size.y * 0.42


## Çarpan direk parçalanır: köşeli, kenarları kırık odun parçaları sıçrar, yuvarlanır, közlenir.
func _splinters(mid: Vector3, v: Vector3) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = int(mid.z * 10.0)
	var wood := ShaderMaterial.new()
	wood.shader = Burnt.WOOD
	for i in 16:
		var big: float = rng.randf_range(0.05, 0.13)
		var long: float = big * rng.randf_range(1.6, 4.2)
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var n: int = rng.randi_range(4, 6)
		var p: Array = [[], []]
		for e in 2:
			for k in n:
				var a: float = (k + rng.randf_range(-0.25, 0.25)) * TAU / n
				p[e].append(Vector3(cos(a) * big * rng.randf_range(0.55, 1.0), (e - 0.5) * long + rng.randf_range(-0.35, 0.35) * big * 2.0, sin(a) * big * rng.randf_range(0.55, 1.0)))
		for k in n:
			var q: int = (k + 1) % n
			for c: Vector3 in [p[0][k], p[1][k], p[0][q], p[0][q], p[1][k], p[1][q], p[1][k], Vector3.UP * long * 0.4, p[1][q], p[0][q], Vector3.DOWN * long * 0.4, p[0][k]]:
				st.set_uv(Vector2(c.x + c.z, c.y))
				st.add_vertex(c)
		st.generate_normals()
		var b := RigidBody3D.new()
		b.collision_layer = 0                             # Kayra takılmaz, yalnız yere çarpar
		b.mass = 0.5
		b.add_child(_mesh(st.commit(), wood, Vector3.ZERO, false))
		var cs := CollisionShape3D.new()
		var box := BoxShape3D.new()
		box.size = Vector3(big, long, big)
		cs.shape = box
		b.add_child(cs)
		b.position = mid + v * rng.randf_range(-0.45, 0.45) + Vector3.UP * rng.randf_range(0.25, 0.5)
		b.rotation = Vector3(rng.randf(), rng.randf(), rng.randf()) * TAU
		add_child(b)
		b.linear_velocity = Vector3(rng.randf_range(-2.4, 2.4), rng.randf_range(1.5, 4.5), rng.randf_range(-2.0, 2.8))
		b.angular_velocity = Vector3(rng.randf_range(-9, 9), rng.randf_range(-9, 9), rng.randf_range(-9, 9))


## Koşu: direklerin arasından geçilir; hangi yandan geçildiği oyuncuya kalır. Takılıp kalınmaz.
func _dash() -> void:
	var glow := OmniLight3D.new()                         # çevredeki yangının Kayra'ya vuran ışığı
	glow.position = Vector3(-1.1, 2.0, 1.2)
	glow.light_color = Color(1.0, 0.56, 0.30)
	glow.light_energy = 1.1
	glow.omni_range = 4.0
	walker.add_child(glow)
	d.hud.hint("Obaya koş: W A S D + Shift")
	for b: Array in BEAMS:
		goal = (b[2] as Vector3) + Vector3(0, 0, -2.2)
		while walker.global_position.z > (b[2] as Vector3).z - 0.9:
			if walker.global_position.z < 9.0:
				d.hud.hint("")
			await tick
		if b == BEAMS[0]:                                   # dumandan fırlayan başıboş at önünden geçer
			_runner = horse(Vector3(-13.0, 0, -9.6), 90.0, Color(0.55, 0.45, 0.40))
			_runner.speed = 9.0
			_runner.hoof_db = -6.0
	goal = Vector3.INF
	d.hud.hint("")


## Umay'ın kırık bıçağı ve toprağa çakılmış demir tamga.
func _knife_and_tamga() -> void:
	add_child(_knife)
	_knife.position = KNIFE + KNIFE_AT
	_knife.rotation.y = KNIFE_YAW
	var steel: StandardMaterial3D = Kit.material("celik").duplicate()
	steel.roughness = 0.22
	steel.cull_mode = BaseMaterial3D.CULL_DISABLED
	steel.emission_enabled = true                        # karanlıkta da çelik olduğu seçilsin
	steel.emission = Color(0.30, 0.20, 0.16)
	steel.emission_energy_multiplier = 0.35
	var brass: StandardMaterial3D = _mat("altin", Vector3.ONE, Color(0.75, 0.62, 0.5))
	# Yüzün çizgisi: [sırttan uzaklık, sırt x, ağız x]; sap +z yönünde, kırık uç -z yönünde
	_knife.add_child(_mesh(_blade([[0.0, -0.016, 0.017], [0.06, -0.016, 0.020], [0.12, -0.015, 0.021], [0.150, -0.014, 0.012], [0.163, -0.012, 0.016], [0.176, -0.010, -0.004]]), steel, Vector3.ZERO, false))
	_rod(_knife, Vector3(0, 0, 0.012), Vector3(0, 0, 0.125), 0.0125, 0.0150, _mat("deri_kizil"))
	for i in 5:                                           # sapın sargısı
		_rod(_knife, Vector3(0, 0, 0.024 + i * 0.021), Vector3(0, 0, 0.030 + i * 0.021), 0.0155, 0.0155, _mat("deri_kizil", Vector3.ONE, Color(0.55, 0.45, 0.42)))
	_rod(_knife, Vector3(-0.034, 0, 0.004), Vector3(0.036, 0, 0.004), 0.008, 0.008, brass)
	_rod(_knife, Vector3(0, 0, 0.124), Vector3(0, 0, 0.144), 0.0175, 0.0125, brass)
	var tip: MeshInstance3D = _mesh(_blade([[0.0, -0.006, 0.016], [0.014, -0.015, 0.018], [0.05, -0.014, 0.019], [0.09, -0.011, 0.013], [0.125, -0.004, 0.002]]), steel, KNIFE + Vector3(0.25, 0.012, -0.10))
	tip.rotation = Vector3(0.0, -1.35, 0.10)
	_tip = tip
	_glint = _mesh(QuadMesh.new(), ShaderMaterial.new(), KNIFE + Vector3(0.10, 0.03, -0.01))
	_glint.material_override.shader = preload("res://assets/world/shaders/parilti.gdshader")
	_glint.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_glint.custom_aabb = AABB(Vector3.ONE * -1.5, Vector3.ONE * 3.0)

	var iron: StandardMaterial3D = _mat("demir", Vector3.ONE, Color(0.42, 0.35, 0.33))
	var at := Node3D.new()                                # boynuzlu demir tamga; çakılırken biraz yatmış
	_tamga = at
	at.position = KNIFE + Vector3(0.62, 0, -0.30)
	at.rotation = Vector3(0.07, 0.25, -0.09)
	add_child(at)
	_rod(at, Vector3.DOWN * 0.15, Vector3(0.01, 0.62, 0), 0.020, 0.026, iron)
	_rod(at, Vector3(-0.13, 0.40, 0), Vector3(0.14, 0.40, 0), 0.018, 0.018, iron)
	for s: float in [-1.0, 1.0]:
		var p := Vector3(0.01, 0.60, 0)
		for k in 9:
			var q := Vector3(0.01 + s * 0.17 * sin((k + 1) * 0.233), 0.60 + 0.20 * (1.0 - cos((k + 1) * 0.256)), 0)
			_rod(at, p, q, 0.022 - k * 0.0016, 0.0204 - k * 0.0016, iron)
			p = q
	# Çakılınca yarılıp kabaran toprak: demir yere bağlı görünür
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var soil: StandardMaterial3D = _mat("toprak", Vector3.ONE * 2.0, Color(0.50, 0.38, 0.32))
	for i in 44:
		var g: float = i * 2.4
		var far: float = 0.03 + 0.15 * sqrt(i / 44.0)
		var clod := SphereMesh.new()
		clod.radius = rng.randf_range(0.014, 0.036) * (1.25 - far * 2.6)
		clod.height = clod.radius * 1.5
		clod.radial_segments = 5              # köşeli kesek
		clod.rings = 2
		var mi: MeshInstance3D = _mesh(clod, soil, at.position + Vector3(sin(g) * far, 0.018 - far * 0.09, cos(g) * far))
		mi.rotation = Vector3(rng.randf() * 3.0, rng.randf() * 3.0, 0.0)
		_clods.append(mi)
		mi.scale = Vector3(rng.randf_range(0.8, 1.5), rng.randf_range(0.6, 1.0), 1.0)


## Bıçak yüzü: sırtı kalın, ağzı ince. line = [uzaklık, sırt x, ağız x] sırası, -z yönüne uzar.
func _blade(line: Array) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(-1)
	for i in line.size() - 1:
		var a: Array = line[i]
		var b: Array = line[i + 1]
		for up: float in [1.0, -1.0]:
			var s0 := Vector3(a[1], 0.0035 * up, -a[0])
			var s1 := Vector3(b[1], 0.0035 * up, -b[0])
			var e0 := Vector3(a[2], 0.0, -a[0])
			var e1 := Vector3(b[2], 0.0, -b[0])
			for v: Vector3 in ([s0, s1, e1, s0, e1, e0] if up > 0.0 else [s0, e1, s1, s0, e0, e1]):
				st.set_uv(Vector2(v.x, v.z) * 8.0)
				st.add_vertex(v)
		var t0 := Vector3(a[1], 0.0035, -a[0])
		var t1 := Vector3(b[1], 0.0035, -b[0])
		var down := Vector3(0, -0.007, 0)
		for v: Vector3 in [t0, t0 + down, t1, t1, t0 + down, t1 + down]:
			st.set_uv(Vector2(v.y, v.z) * 8.0)
			st.add_vertex(v)
	st.generate_normals()
	st.generate_tangents()
	return st.commit()


func play() -> void:
	music("hikaye_huzunlu")
	d.hud.fade(0.0, 1.4)
	await tell(0)
	d.hud.hint("At sür: W A S D")
	while z > STOP:
		if z < FROM - 40.0:
			d.hud.hint("")
		await tick
	d.hud.hint("")
	await fade(1.0, 0.5)                                 # iniş kararmada geçer
	riding = false
	mount.speed = 0.0
	mount.rider.get_parent().visible = false
	mount.position = Vector3(5.0, 0, STOP + 1.0)
	walk_from(Vector3(3.6, 0, STOP - 0.6), 0.0)
	walker.camera.current = true
	await wait(0.2)
	d.hud.fade(0.0, 0.8)
	await tell(1)
	await _dash()
	await tell(2, false)                                 # "Umay yoktu."
	await reach(KNIFE, 1.5, "Yerdeki parıltıya yaklaş")
	walker.locked = true
	d.hud.fade(1.0, 0.45)
	await wait(0.5)
	walker.global_position = KNIFE + Vector3(-0.42, 0, 0.62)
	walker.face(Vector3(0.45, 0, -1))
	walker.body.idle = "otur"                            # diz çökme hareketi 3. adımda gelecek
	walker.body.look.target = KNIFE + Vector3(0, 0.0, 0)
	var me: Vector3 = walker.global_position
	_bow = pose(walker.body, me + Vector3(-0.22, 0.24, -0.22), me + Vector3(0.16, 0.30, -0.20), 0.0, 20.0)
	mount.rider.get_parent().visible = true
	mount.rider.visible = false                          # at arkasında bekler
	mount.position = KNIFE + Vector3(-1.75, 0, -2.3)
	mount.rotation.y = deg_to_rad(65.0)
	for k: Array in [[Vector3(0.22, 0.03, 0.72), Vector2(0.62, 0.24), 0.5], [Vector3(0.52, 0.03, 0.90), Vector2(0.40, 0.12), 0.6]]:
		pelt(KNIFE + k[0], k[1], k[2], Color(1.15, 0.42, 0.14))   # tilki postu
	var ember := OmniLight3D.new()                       # yanan çadırların vurduğu ışık
	ember.position = KNIFE + Vector3(2.6, 1.3, 0.6)
	ember.light_color = Color(1.0, 0.46, 0.22)
	ember.light_energy = 2.6
	ember.omni_range = 6.0
	add_child(ember)
	_kneel = 0.0
	d.hud.fade(0.0, 0.7)
	for i in range(3, steps.size() - 1):
		if i == steps.size() - 2:                        # "Kayra bıçağı avucuna aldı."
			_take = 0.0
			hand(walker.body, "R", "acik")
		await tell(i)
	await wait(1.4)
	await tell(steps.size() - 1)                          # son cümle tek başına durur
	await wait(1.0)
	await fade(1.0, 1.8)


## Eli bıçağa uzanır, kavrar, göğsünün önüne kaldırır.
func _lift_knife(dt: float) -> void:
	_take += dt
	var me: Vector3 = walker.global_position
	var low: Vector3 = KNIFE + KNIFE_AT + Vector3(0.05, 0.02, 0.05)
	if _take < 1.0:
		_bow.right = (me + Vector3(0.16, 0.30, -0.20)).lerp(low, smoothstep(0.0, 1.0, _take))
		return
	if not _bow.palm:
		_bow.palm = true
		var gleam := OmniLight3D.new()                     # yanan çadırların bıçakta çakan ışığı
		gleam.position = Vector3(0.22, 0.10, 0.20)
		gleam.light_color = Color(1.0, 0.55, 0.28)
		gleam.light_energy = 0.9
		gleam.omni_range = 0.75
		_knife.add_child(gleam)
		hand(walker.body, "R", "kavra")
	var k: float = smoothstep(1.25, 2.9, _take)
	_glint.visible = false
	_bow.right = low.lerp(me + Vector3(0.44, 0.60, -0.30), k)
	_bow.bend = lerpf(20.0, 11.0, k)
	_bow.rod_right = Vector3(-0.35, 0.75, -0.45) if k > 0.0 else Vector3.ZERO
	_knife.global_position = _bow.right
	_knife.quaternion = Quaternion(Vector3.UP, KNIFE_YAW).slerp(Quaternion(Basis.looking_at(Vector3(-0.35, 0.75, -0.45))), k)
	walker.body.look.target = _bow.right


func _process(dt: float) -> void:
	_fall_beams(dt)
	if _runner:
		_runner.position.x += _runner.speed * dt
		_runner.visible = _runner.position.x < 26.0
	for a: Array in _loose:                                # oyuncu yaklaşınca karşıdan koşup geçerler
		var h: Horse = a[0]
		if riding and z < h.position.z + 75.0 and h.position.z < FROM + 10.0:
			h.visible = true
			h.speed = a[1]
			h.position.z += a[1] * dt
			h.position.y = _height(h.position.x, h.position.z)
		elif not riding or h.position.z > z + 30.0:
			h.visible = false
	if riding:
		var w: Vector2 = Vector2.ZERO
		if Input.is_physical_key_pressed(KEY_A) or Input.is_physical_key_pressed(KEY_LEFT): w.x -= 1.0
		if Input.is_physical_key_pressed(KEY_D) or Input.is_physical_key_pressed(KEY_RIGHT): w.x += 1.0
		if Input.is_physical_key_pressed(KEY_W) or Input.is_physical_key_pressed(KEY_UP): w.y += 1.0
		if Input.is_physical_key_pressed(KEY_S) or Input.is_physical_key_pressed(KEY_DOWN): w.y -= 1.0
		w += Vector2(Input.get_joy_axis(0, JOY_AXIS_LEFT_X), -Input.get_joy_axis(0, JOY_AXIS_LEFT_Y))
		w = w.limit_length(1.0)
		var near: float = smoothstep(STOP, STOP + 26.0, z)      # obaya yaklaşırken at yavaşlar
		speed = move_toward(speed, clampf(7.4 + 2.0 * w.y, 4.5, FAST) * lerpf(0.45, 1.0, near), dt * 3.0)
		x = clampf(x + w.x * dt * 3.2, 1.8, 11.0)
		z -= speed * dt
		mount.speed = speed
		mount.position = Vector3(x, _height(x, z), z)
		mount.rotation.y = PI - w.x * 0.18
		_look = lerpf(_look, w.x * 0.10, 1.0 - exp(-3.0 * dt))
		shot(mount.position + Vector3(0.7, 2.55, 5.4), mount.position + Vector3(-_look * 6.0, 1.7, -6.0), 58.0)
	elif _kneel >= 0.0:
		_kneel += dt
		if _take >= 0.0:
			_lift_knife(dt)
		light.off()
		var out: float = smoothstep(2.6, 5.6, _kneel)          # önce bıçak ve tamga yakından, sonra geniş
		shot((KNIFE + Vector3(0.42, 0.62, 1.20)).lerp(KNIFE + Vector3(0.0, 1.0, 2.75 - minf(_kneel, 14.0) * 0.03), out), (KNIFE + Vector3(0.34, 0.16, -0.2)).lerp(KNIFE + Vector3(0.80, 0.34, -1.0), out), 48.0)
	super(dt)
