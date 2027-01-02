extends "res://scripts/world/opening/oba_set.gd"
## 3. Ozan anlatır: tepede oturan ozan arkadan görünür (sakalı, eli, yüzü görünmez); aşağıda oba, kuzeyde Demir Ordu.


var bard: Folk
var play_pose: Lean
var _strum: float = 1.0                     # 0: kopuz susar
var _kopuz: Node3D
var _beat: float = 1.0


const GRID := 210                           # zemin ağının bir kenarındaki göz sayısı
const SUN := Vector3(-0.47, 0.105, -0.87)   # batan güneş, ozanın omzunun solunda

var _bumps := FastNoiseLite.new()
var _far := FastNoiseLite.new()


func build() -> void:
	_bumps.seed = 7
	_bumps.frequency = 0.018
	_bumps.fractal_octaves = 4
	_bumps.domain_warp_enabled = true
	_bumps.domain_warp_amplitude = 14.0
	_far.seed = 21
	_far.frequency = 0.0021
	_far.fractal_type = FastNoiseLite.FRACTAL_RIDGED
	_far.fractal_octaves = 3
	_far.fractal_gain = 0.32
	_far.domain_warp_enabled = true
	_far.domain_warp_amplitude = 40.0
	camera.far = 1800.0
	sky(Color(0.075, 0.095, 0.150), Color(0.66, 0.40, 0.19), Color(1.0, 0.66, 0.26), SUN, Color(1.0, 0.72, 0.43), 2.3, Color(0.46, 0.50, 0.62), 0.55)
	clouds(Vector3(0.090, 0.082, 0.105), Vector3(1.75, 0.92, 0.34), Vector3(1.35, 0.74, 0.24), Vector3(5.0, 3.6, 1.9), Vector3(0.36, 0.31, 0.34))
	var air: ShaderMaterial = env.sky.sky_material
	air.set_shader_parameter("dogal", 1.0)
	air.set_shader_parameter("firtina", 1.0)
	air.set_shader_parameter("firtina_renk", Vector3(0.016, 0.016, 0.022))
	air.set_shader_parameter("firtina_kenar", Vector2(0.56, 0.82))
	air.set_shader_parameter("pus", Vector3(0.56, 0.35, 0.19))
	air.set_shader_parameter("pus_guc", 0.55)
	fog(Color(0.50, 0.35, 0.23), 0.0008)             # uzaklık ince ince açılır, ovayı örtmez
	env.fog_sky_affect = 0.0                         # kara bulut kara kalsın
	env.fog_sun_scatter = 0.22
	env.fog_aerial_perspective = 0.45
	env.glow_intensity = 0.8
	env.glow_bloom = 0.05
	env.adjustment_enabled = true
	env.adjustment_contrast = 1.10
	env.adjustment_saturation = 1.04
	var fill := DirectionalLight3D.new()             # arkamızdaki göğün serin ışığı: gölgeler kapkara kalmaz
	fill.sky_mode = DirectionalLight3D.SKY_MODE_LIGHT_ONLY
	fill.light_color = Color(0.66, 0.74, 0.95)
	fill.light_energy = 0.52
	fill.light_specular = 0.15
	fill.basis = Basis.looking_at(Vector3(-0.35, -0.60, -1.0))
	add_child(fill)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for j in GRID + 1:
		for i in GRID + 1:
			var u: float = i / float(GRID) * 2.0 - 1.0
			var x: float = 260.0 * u * absf(u)
			var z: float = 14.0 - 330.0 * pow(j / float(GRID), 1.8)
			var wet: float = exp(-pow((z - _stream(x)) / 15.0, 2.0))             # ırmak kıyısı koyu ve yeşil
			st.set_color(Color.WHITE.lerp(Color(0.56, 0.72, 0.52), wet) * _gloom(x, z))
			st.set_uv(Vector2(x, z) * 0.14)
			st.add_vertex(Vector3(x, _height(x, z), z))
	_weave(st, GRID, GRID)
	_mesh(st.commit(), _soil(Color(1.02, 1.06, 0.80), 0.07), Vector3.ZERO)
	_hills()
	_meadow(26000, 9.0, false)
	(_grass.material_override as ShaderMaterial).set_shader_parameter("tint", Vector3(1.10, 1.05, 0.92))
	_sit()
	for i in 7:                                      # yedi boyun obaları
		var a: float = -0.9 + i * 0.27
		for k in 5:
			var p := Vector3(sin(a) * (62.0 + k * 5.0 + i % 3 * 7.0), 0, -cos(a) * (62.0 + k * 6.0))
			p += Vector3(k % 2 * 7.0 + _rng.randf_range(-3.5, 3.5), 0, _rng.randf_range(-4.5, 4.5))
			_yurt(p, _rng.randf_range(2.4, 3.3))                    # her otağın boyu ve kapısı başka yöne
			get_child(-1).rotation.y += _rng.randf_range(-0.7, 0.7)
		var b := Vector3(sin(a + _rng.randf_range(-0.05, 0.05)), 0, -cos(a)) * _rng.randf_range(50.0, 61.0)
		_banner(b + Vector3.UP * _height(b.x, b.z), ["kumas_mavi", "kumas_kirmizi", "kumas_krem", "ipek_yesil", "ipek_al", "ipek_lacivert", "ipek_cimen"][i])
		var pole: Node3D = _hangs[-1].get_parent()
		pole.scale = Vector3.ONE * _rng.randf_range(1.4, 2.0)
		pole.rotation = Vector3(_rng.randf_range(-0.05, 0.05), _rng.randf_range(-0.6, 0.6), _rng.randf_range(-0.06, 0.06))
		smoke(b + Vector3(_rng.randf_range(-6, 6), _height(b.x, b.z) + 2.6, -12.0), 1.3, Color(0.66, 0.58, 0.54, 0.22), 1.6, 14)
		if i % 2 == 0:
			_hearth(Vector3(b.x + _rng.randf_range(3, 5), 0, b.z - 3.0))
	_river()
	_herds()
	_villagers()
	_army()
	_dust()
	_edge_light()
	sound("ruzgar", -16.0)


## Obada yanan ocak: küçük alev ve göğe kalkan kıvılcımlar.
func _hearth(at: Vector3) -> void:
	at.y = _height(at.x, at.z)
	var f := Campfire.new()
	f.position = at
	f.scale = Vector3.ONE * 1.5
	add_child(f)
	f.build(1.6, 9.0, -40.0)
	f.light.shadow_enabled = false
	f.light.set_meta("golge", false)
	var p: GPUParticles3D = smoke(at + Vector3.UP * 1.0, 0.13, Color(3.0, 1.15, 0.28, 0.9), 2.2, 26)
	(p.process_material as ParticleProcessMaterial).emission_sphere_radius = 0.5


## Zemin ağının üçgenleri.
func _weave(st: SurfaceTool, nx: int, nz: int) -> void:
	for j in nz:
		for i in nx:
			var a: int = j * (nx + 1) + i
			for q: int in [a, a + nx + 1, a + 1, a + 1, a + nx + 1, a + nx + 2]:
				st.add_index(q)
	st.generate_normals()
	st.generate_tangents()


## Ovanın ardında kat kat yükselen tepeler; karlı dağların eteğine kadar uzanır.
func _hills() -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	const NX := 300
	const NZ := 96
	for j in NZ + 1:
		var r: float = 250.0 + 1250.0 * pow(j / float(NZ), 1.5)
		for i in NX + 1:
			var a: float = lerpf(-1.45, 1.45, i / float(NX))
			var x: float = sin(a) * r
			var z: float = -cos(a) * r
			var rise: float = smoothstep(300.0, 1350.0, r)
			var ridge: float = clampf(_far.get_noise_2d(x, z) * 0.5 + 0.5, 0.0, 1.0)
			var y: float = -9.9 + 1.5 * smoothstep(300.0, 340.0, r) + 20.0 * smoothstep(310.0, 560.0, r) * pow(ridge, 2.0) + 62.0 * rise * pow(ridge, 1.3)
			st.set_color(Color(1.0, 1.0, 0.92).lerp(Color(0.60, 0.58, 0.66), smoothstep(0.45, 0.85, ridge) * smoothstep(330.0, 600.0, r)) * _gloom(x, z))
			st.set_uv(Vector2(x, z) * 0.14)
			st.add_vertex(Vector3(x, y, z))
	_weave(st, NX, NZ)
	_mesh(st.commit(), _soil(Color(0.86, 0.88, 0.74), 0.0), Vector3.ZERO).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


## Demir Ordu: kara bulutun altında, kuzeydeki sırta yayılmış atlılar ve mızraklılar; ayakları kendi kaldırdıkları tozun içinde.
func _army() -> void:
	var iron: StandardMaterial3D = plain(Color(0.030, 0.026, 0.028), 0.8)
	iron.vertex_color_use_as_albedo = true
	var kinds: Array = [_cavalry(false), _cavalry(true), _spearman(), _pennant()]
	for kind in 4:
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_colors = true
		mm.mesh = kinds[kind]
		mm.instance_count = [150, 110, 620, 24][kind]
		for i in mm.instance_count:
			var rank: int = [i % 4, i % 4, i % 8, i % 3][kind]                  # atlılar önde sıra sıra, mızraklılar arkada
			var x: float = 104.0 + _rng.randfn(0.0, 1.0) * 34.0
			x = clampf(x, 44.0 + _rng.randf() * 16.0, 205.0)
			if kind == 3:
				x = 46.0 + i * 5.6 + _rng.randf_range(-1.8, 1.8)
			var squad: float = floorf(x / 14.0)
			x = squad * 14.0 + fposmod(x, 14.0) * 0.80                          # bölüklerin arası açık
			var z: float = _crest(x) + [9.0 - 4.2 * rank, 9.0 - 4.2 * rank, -9.0 - 2.3 * rank, 6.0 - 9.0 * rank][kind] + 2.5 * sin(squad * 2.3) + _rng.randf_range(-0.7, 0.7)
			var s: float = _rng.randf_range(1.45, 1.65) * (1.45 if kind == 3 else 1.0)
			mm.set_instance_transform(i, Transform3D(Basis(Vector3.UP, 0.50 + _rng.randf_range(-0.25, 0.25) + (PI if kind < 3 else 0.0)).scaled(Vector3.ONE * s), Vector3(x, _ground(x, z) - 0.06, z)))
			mm.set_instance_color(i, Color.WHITE * _rng.randf_range(0.7, 1.5))
		var n := MultiMeshInstance3D.new()
		n.multimesh = mm
		n.material_override = iron
		add_child(n)
	iron.cull_mode = BaseMaterial3D.CULL_DISABLED
	for i in 15:                                                              # ayaklara çöken toz; arkada yükselip buluta karışır
		var x: float = 44.0 + i * 11.5
		var z: float = _crest(x) + (13.0 if i % 2 == 0 else -14.0)
		smoke(Vector3(x, _ground(x, z) + (0.3 if i % 2 == 0 else 3.0), z), 9.0 if i % 2 == 0 else 19.0, Color(0.15, 0.115, 0.095, 0.15) if i % 2 == 0 else Color(0.07, 0.06, 0.06, 0.16), 0.35 if i % 2 == 0 else 1.1, 26)


## Kara bulutun yere düşen gölgesi (1: gölge yok).
func _gloom(x: float, z: float) -> float:
	var far: float = maxf(1.0, sqrt(x * x + z * z))
	return 1.0 - 0.66 * smoothstep(110.0, 175.0, far) * smoothstep(0.70, 0.90, (x * 0.57 - z * 0.82) / far)


## Uzun gönderde yana uçuşan, ucu çatal kara sancak ve tepesinde tuğ.
func _pennant() -> Mesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	_limb(st, Vector3.ZERO, Vector3(0, 6.6, 0), 0.055, 0.035, 5)
	_limb(st, Vector3(0, 6.5, 0), Vector3(0.05, 5.95, 0), 0.05, 0.16, 6)
	_limb(st, Vector3(0, 6.6, 0), Vector3(0, 7.0, 0), 0.06, 0.004, 4)
	var at := func(u: float, v: float) -> Vector3:
		var long: float = 2.7 - 0.9 * (1.0 - absf(v * 2.0 - 1.0))                # çatal uç
		return Vector3(u * long, 5.8 - 1.35 * v * (1.0 - 0.25 * u) - 0.35 * u * u, 0.20 * sin(u * 7.0 + v * 1.2) * u)
	var cloth := SurfaceTool.new()
	cloth.begin(Mesh.PRIMITIVE_TRIANGLES)
	for j in 7:
		for i in 10:
			cloth.set_normal(Vector3.BACK)
			cloth.set_uv(Vector2(i / 9.0, j / 6.0))
			cloth.add_vertex(at.call(i / 9.0, j / 6.0))
	for j in 6:
		for i in 9:
			for q: int in [0, 1, 10, 1, 11, 10]:
				cloth.add_index(j * 10 + i + q)
	st.append_from(cloth.commit(), 0, Transform3D.IDENTITY)
	return st.commit()


## Otağların arasında dolaşan, ocak başında duran küçük insanlar.
func _villagers() -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	_limb(st, Vector3.ZERO, Vector3(0, 0.95, 0), 0.27, 0.19)
	_limb(st, Vector3(0, 0.95, 0), Vector3(0, 1.42, 0), 0.19, 0.21)
	for x: float in [-0.22, 0.22]:
		_limb(st, Vector3(x, 1.38, 0), Vector3(x * 1.3, 0.88, -0.10), 0.075, 0.055)
	_ball(st, Vector3(0, 1.60, 0), Vector3(0.11, 0.14, 0.12))
	_limb(st, Vector3(0, 1.64, 0), Vector3(0, 1.84, 0), 0.14, 0.05)
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = st.commit()
	mm.instance_count = 90
	for i in mm.instance_count:
		var a: float = -0.9 + (i % 7) * 0.27 + _rng.randf_range(-0.10, 0.10)
		var p := Vector3(sin(a), 0, -cos(a)) * _rng.randf_range(50.0, 74.0)
		p.y = _ground(p.x, p.z)
		mm.set_instance_transform(i, Transform3D(Basis(Vector3.UP, _rng.randf() * TAU).scaled(Vector3.ONE * _rng.randf_range(0.8, 1.05)), p))
		mm.set_instance_color(i, [Color(0.42, 0.14, 0.10), Color(0.10, 0.13, 0.19), Color(0.50, 0.42, 0.32), Color(0.26, 0.19, 0.14)][_rng.randi() % 4])
	var n := MultiMeshInstance3D.new()
	n.multimesh = mm
	var cloth: StandardMaterial3D = plain(Color.WHITE)
	cloth.vertex_color_use_as_albedo = true
	cloth.vertex_color_is_srgb = true
	n.material_override = cloth
	add_child(n)


## Uzaktan görünen beden parçası: a'dan b'ye incelen yuvarlak kemik.
func _limb(st: SurfaceTool, a: Vector3, b: Vector3, ra: float, rb: float, sides: int = 7) -> void:
	var c := CylinderMesh.new()
	c.bottom_radius = ra
	c.top_radius = rb
	c.height = a.distance_to(b)
	c.radial_segments = sides
	c.rings = 1
	var y: Vector3 = (b - a).normalized()
	var x: Vector3 = y.cross(Vector3.BACK if absf(y.z) < 0.9 else Vector3.RIGHT).normalized()
	st.append_from(c, 0, Transform3D(Basis(x, y, x.cross(y)), (a + b) * 0.5))


func _ball(st: SurfaceTool, at: Vector3, r: Vector3) -> void:
	var s := SphereMesh.new()
	s.radius = 1.0
	s.height = 2.0
	s.radial_segments = 10
	s.rings = 5
	st.append_from(s, 0, Transform3D(Basis().scaled(r), at))


## At (yüzü -z): gövde, boyun, baş, kulak, yele, dizleri kırık bacaklar, kuyruk. graze: otluyor, pace: bir ön ayağı havada.
func _steed(st: SurfaceTool, graze: bool, pace: bool) -> void:
	_ball(st, Vector3(0, 1.26, 0.48), Vector3(0.30, 0.34, 0.40))
	_ball(st, Vector3(0, 1.22, 0.02), Vector3(0.29, 0.31, 0.56))
	_ball(st, Vector3(0, 1.24, -0.44), Vector3(0.27, 0.35, 0.34))
	var poll: Vector3 = Vector3(0, 0.72, -1.22) if graze else Vector3(0, 1.92, -0.98)
	var nose: Vector3 = Vector3(0, 0.22, -1.34) if graze else Vector3(0, 1.58, -1.42)
	_limb(st, Vector3(0, 1.30, -0.50), poll, 0.25, 0.125)
	_limb(st, Vector3(0, 1.50, -0.42), poll + Vector3(0, 0.05, 0.07), 0.12, 0.07)
	_limb(st, poll, nose, 0.125, 0.065)
	for x: float in [-0.06, 0.06]:
		_limb(st, poll + Vector3(x, 0.05, 0.0), poll + Vector3(x * 1.3, 0.21, -0.02), 0.035, 0.004, 4)
	for leg: Array in [[-0.15, -0.50, pace], [0.15, -0.50, false], [-0.15, 0.60, false], [0.15, 0.60, pace]]:
		var hip := Vector3(leg[0], 1.08, leg[1])
		var bend: float = -0.16 if leg[1] < 0.0 else 0.13
		var knee: Vector3 = hip + (Vector3(0, -0.40, -0.34) if leg[2] and leg[1] < 0.0 else Vector3(0, -0.50, bend * 0.5))
		var foot: Vector3 = knee + (Vector3(0, -0.42, 0.16) if leg[2] and leg[1] < 0.0 else Vector3(0, -0.56, 0.02))
		_limb(st, hip, knee, 0.125, 0.060)
		_limb(st, knee, foot, 0.052, 0.040)
		_limb(st, foot, foot + Vector3(0, -0.05, -0.03), 0.055, 0.07)
	_limb(st, Vector3(0, 1.42, 0.82), Vector3(0, 1.10, 1.06), 0.06, 0.10)
	_limb(st, Vector3(0, 1.10, 1.06), Vector3(0, 0.45, 1.08), 0.10, 0.02)


## Zırhlı gövde: etekli kaftan, geniş omuz, sivri tuğlu miğfer. hip: bel yüksekliği.
func _warrior(st: SurfaceTool, hip: float) -> void:
	_limb(st, Vector3(0, hip - 0.10, 0.02), Vector3(0, hip + 0.30, 0.0), 0.25, 0.19)
	_limb(st, Vector3(0, hip + 0.28, 0.0), Vector3(0, hip + 0.56, 0.0), 0.19, 0.24)
	for x: float in [-0.24, 0.24]:
		_ball(st, Vector3(x, hip + 0.53, 0), Vector3(0.12, 0.10, 0.12))
		_limb(st, Vector3(x, hip + 0.52, 0), Vector3(x * 1.25, hip + 0.24, -0.06), 0.085, 0.065)
		_limb(st, Vector3(x * 1.25, hip + 0.24, -0.06), Vector3(x * 1.05, hip + 0.20, -0.32), 0.062, 0.05)
	_ball(st, Vector3(0, hip + 0.78, 0), Vector3(0.115, 0.15, 0.125))
	_limb(st, Vector3(0, hip + 0.66, 0.03), Vector3(0, hip + 0.82, 0.02), 0.17, 0.125)            # enselik
	_limb(st, Vector3(0, hip + 0.84, 0), Vector3(0, hip + 1.06, 0), 0.13, 0.012)
	_limb(st, Vector3(0, hip + 1.05, 0), Vector3(0, hip + 1.16, 0), 0.010, 0.008, 4)
	_limb(st, Vector3(0, hip + 1.15, 0), Vector3(0.02, hip + 0.96, 0.17), 0.030, 0.008, 5)


func _cavalry(pace: bool) -> Mesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	_steed(st, false, pace)
	_warrior(st, 1.62)
	for x: float in [-0.27, 0.27]:
		_limb(st, Vector3(x * 0.7, 1.58, -0.02), Vector3(x * 1.25, 1.20, -0.26), 0.13, 0.085)
		_limb(st, Vector3(x * 1.25, 1.20, -0.26), Vector3(x * 1.2, 0.82, -0.10), 0.08, 0.055)
	_limb(st, Vector3(0.30, 0.95, -0.22), Vector3(0.36, 4.05, -0.42), 0.024, 0.016, 5)             # mızrak
	_limb(st, Vector3(0.36, 4.05, -0.42), Vector3(0.365, 4.40, -0.44), 0.052, 0.002, 4)
	_ball(st, Vector3(-0.36, 1.78, -0.10), Vector3(0.06, 0.30, 0.30))                             # kalkan
	return st.commit()


func _spearman() -> Mesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for x: float in [-0.11, 0.11]:
		_limb(st, Vector3(x, 0.88, 0), Vector3(x * 1.2, 0.46, -0.03), 0.10, 0.07)
		_limb(st, Vector3(x * 1.2, 0.46, -0.03), Vector3(x * 1.3, 0.0, 0.02), 0.07, 0.06)
	_limb(st, Vector3(0, 0.55, 0.01), Vector3(0, 0.95, 0), 0.27, 0.20)
	_warrior(st, 0.92)
	_limb(st, Vector3(0.31, 0.0, -0.34), Vector3(0.33, 3.10, -0.30), 0.022, 0.016, 5)
	_limb(st, Vector3(0.33, 3.10, -0.30), Vector3(0.33, 3.42, -0.30), 0.050, 0.002, 4)
	_ball(st, Vector3(-0.30, 0.95, -0.24), Vector3(0.28, 0.38, 0.06))
	return st.commit()


## Obaların çevresinde otlayan yılkılar.
func _herds() -> void:
	var coat: StandardMaterial3D = plain(Color.WHITE, 0.8)
	coat.vertex_color_use_as_albedo = true
	coat.vertex_color_is_srgb = true
	for kind in 2:
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		_steed(st, kind == 0, kind == 1)
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_colors = true
		mm.mesh = st.commit()
		mm.instance_count = [46, 20][kind]
		for i in mm.instance_count:
			var c: Vector3 = [Vector3(-16, 0, -46), Vector3(14, 0, -44), Vector3(2, 0, -84), Vector3(-52, 0, -88), Vector3(44, 0, -92)][i % 5]
			var p: Vector3 = c + Vector3(_rng.randfn(0.0, 6.0), 0, _rng.randfn(0.0, 4.0))
			p.y = _ground(p.x, p.z) - 0.04
			mm.set_instance_transform(i, Transform3D(Basis(Vector3.UP, _rng.randf() * TAU).scaled(Vector3.ONE * _rng.randf_range(0.86, 1.05)), p))
			mm.set_instance_color(i, [Color(0.20, 0.10, 0.06), Color(0.09, 0.06, 0.05), Color(0.30, 0.17, 0.09), Color(0.42, 0.34, 0.27)][_rng.randi() % 4])
		var n := MultiMeshInstance3D.new()
		n.multimesh = mm
		n.material_override = coat
		add_child(n)


## Ordunun durduğu sırtın çizgisi.
func _crest(x: float) -> float:
	return -186.0 + 9.0 * sin(x * 0.05)


## Zemin ağının gerçekten çizilen yüksekliği (ağ uzakta seyrek olduğu için _height'tan farklıdır).
func _ground(x: float, z: float) -> float:
	var n: float = GRID
	var i: float = (signf(x) * sqrt(absf(x) / 260.0) + 1.0) * 0.5 * n
	var j: float = pow(clampf((14.0 - z) / 330.0, 0.0, 1.0), 1.0 / 1.8) * n
	var at := func(a: float, b: float) -> float:
		var u: float = a / n * 2.0 - 1.0
		return _height(260.0 * u * absf(u), 14.0 - 330.0 * pow(b / n, 1.8))
	var i0: float = floorf(i)
	var j0: float = floorf(j)
	return minf(lerpf(at.call(i0, j0), at.call(i0 + 1, j0), i - i0), lerpf(at.call(i0, j0 + 1), at.call(i0 + 1, j0 + 1), i - i0))


## Rüzgârın önünden uçuşan toz: yakında ince zerreler, arkada yere yakın ince perdeler.
func _dust() -> void:
	for k in 2:
		var p: GPUParticles3D = smoke(Vector3(-2.0, [0.6, -3.5][k], [-3.5, -22.0][k]), [0.028, 5.0][k], [Color(1.0, 0.50, 0.22, 0.45), Color(0.72, 0.40, 0.18, 0.055)][k], 0.5, [90, 22][k])
		var m: ParticleProcessMaterial = p.process_material
		m.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
		m.emission_box_extents = [Vector3(6, 1.6, 4), Vector3(26, 0.8, 10)][k]
		m.direction = Vector3(1, 0.06, 0.15)
		m.spread = 12.0
		m.gravity = Vector3.ZERO
		m.initial_velocity_min = [0.5, 1.2][k]
		m.initial_velocity_max = [1.5, 2.6][k]
		p.visibility_aabb = AABB(Vector3(-40, -6, -20), Vector3(90, 14, 40))


## Batan güneşin ozanın kürkünde ve kalpağında bıraktığı altın kenar; sırtına da çok hafif dolgu.
func _edge_light() -> void:
	for a: Array in [[Vector3(-1.9, 1.9, -1.5), Color(1.0, 0.68, 0.34), 5.0], [Vector3(1.9, 1.5, -1.1), Color(1.0, 0.62, 0.34), 1.6]]:
		var l := SpotLight3D.new()
		l.spot_range = 4.5
		l.spot_angle = 34.0
		l.light_color = a[1]
		l.light_energy = a[2]
		l.light_specular = 0.6
		add_child(l)
		l.look_at_from_position(a[0], Vector3(0, 0.75, 0.05))
	var fill := OmniLight3D.new()
	fill.position = Vector3(-0.9, 1.9, 2.5)
	fill.light_color = Color(0.72, 0.74, 0.88)
	fill.light_energy = 0.50
	fill.omni_range = 3.6
	fill.light_specular = 0.0
	add_child(fill)


## Kayada oturan ozan: kürk pelerin, tüylü kalpak, kopuz. Hep arkadan görünür.
func _sit() -> void:
	var rock: Node3D = Kit.make("yol/kaya_1")
	rock.position = Vector3(-0.15, -0.55, 0.35)
	rock.scale = Vector3(1.5, 0.9, 1.5)
	add_child(rock)
	for k: Array in [[1, Vector3(-1.45, -0.22, 0.55), 0.4, 0.55], [3, Vector3(1.55, -0.12, -0.50), 3.9, 0.13], [1, Vector3(1.25, -0.10, -0.15), 2.1, 0.34], [2, Vector3(2.05, -0.22, -0.95), 1.2, 0.62], [3, Vector3(-2.5, -0.35, -1.2), 1.9, 0.16], [3, Vector3(4.2, -0.95, -3.4), 0.7, 0.24], [1, Vector3(3.5, -0.75, -2.9), 2.7, 0.62]]:
		var r: Node3D = Kit.make("yol/kaya_%d" % k[0])                # tepedeki kayalıklar
		r.position = k[1]
		r.rotation.y = k[2]
		r.scale = Vector3.ONE * k[3]
		add_child(r)
		_dye(r, Color(0.80, 0.80, 0.80))
	_dye(rock, Color(0.50, 0.46, 0.42))
	bard = person("kervanci", Vector3(0, 0.02, 0), 168.0, "", "otur")
	for m: MeshInstance3D in bard.find_children("govde", "MeshInstance3D", true, false):      # koyu kaftan; yenin ağzı ve eteği kızıl
		for i in range(1, 6):
			var cloth: StandardMaterial3D = m.get_active_material(i).duplicate()
			if i == 2:
				cloth.albedo_texture = load(Kit.TEX % "keten_kizil")
			cloth.albedo_color *= [Color.WHITE, Color(0.38, 0.31, 0.27), Color(0.62, 0.44, 0.38), Color(0.5, 0.4, 0.38), Color(0.6, 0.55, 0.5), Color(0.5, 0.42, 0.38)][i]
			m.set_surface_override_material(i, cloth)
	bard.look.target = Vector3(6.0, -3.0, -30.0)
	var sk: Skeleton3D = bard.skeleton()
	var cape := BoneAttachment3D.new()
	cape.bone_name = "spine02"
	sk.add_child(cape)
	var hood := BoneAttachment3D.new()
	hood.bone_name = "head"
	sk.add_child(hood)
	var rest: Vector3 = sk.get_bone_global_rest(sk.find_bone("spine02")).origin
	var neck: float = sk.get_bone_global_rest(sk.find_bone("neck01")).origin.y - rest.y
	var floor_y: float = neck - 0.60                                # bağdaş kurmuş kişide yerin boyuna uzaklığı
	var drape := func(u: float, v: float) -> Vector3:               # sırttan inip arkasında yere yayılan yün pelerin
		var a: float = PI + 0.22 + (u - 0.5) * 2.7
		var s: float = v * 0.86
		var fold: float = sin(u * 31.0 + 1.3 * sin(v * 3.0)) * 0.6 + sin(u * 53.0 + 2.0) * 0.4
		var down: float = minf(s, 0.50)
		var away: float = maxf(0.0, s - 0.46)
		var r: float = 0.205 + 0.10 * down + away * (0.55 + 0.20 * sin(a * 3.0)) + 0.030 * fold * smoothstep(0.05, 0.6, v)
		return Vector3(sin(a) * r * 1.12, maxf(neck - 0.05 - down, floor_y) - away * 0.42 + 0.030 * absf(fold) * smoothstep(0.4, 0.7, v) + 0.01, cos(a) * r * 0.86 + 0.02)
	_sheet(drape, 110, 40, _mat("keten_kizil", Vector3(3, 3, 1), Color(0.50, 0.40, 0.40)), Vector2(2.4, 2.0), cape)
	_sheet(func(u: float, v: float) -> Vector3: return drape.call(u, 0.925 + 0.075 * v) + Vector3.UP * 0.006, 110, 4, _mat("hali_kirmizi", Vector3.ONE, Color(0.85, 0.72, 0.60)), Vector2(7.0, 0.35), cape)      # dokuma kenar
	var mantle := func(u: float, v: float) -> Vector3:              # omuzları örten kürk
		var a: float = PI + (u - 0.5) * 4.3
		var r := Vector2(lerpf(0.085, 0.250, smoothstep(0.0, 0.45, v)) + 0.02 * v, lerpf(0.095, 0.170, smoothstep(0.0, 0.5, v)) + 0.045 * v)
		return Vector3(sin(a) * r.x, neck + 0.055 - 0.335 * pow(v, 1.35) + 0.020 * sin(u * 17.0) * v, cos(a) * r.y + 0.015)
	_fur(mantle, 84, 24, 1.5, 0.46, 0.042, 0.050, Color(0.33, 0.245, 0.17), cape)
	_fur(func(u: float, v: float) -> Vector3:                       # boynu saran yaka
		var a: float = PI + (u - 0.5) * 4.6
		var q: float = v * PI
		return Vector3(sin(a) * (0.100 + 0.034 * sin(q)), neck + 0.080 - 0.075 * v, cos(a) * (0.102 + 0.038 * sin(q)) + 0.01), 48, 8, 0.8, 0.13, 0.030, 0.022, Color(0.36, 0.27, 0.19), cape)
	var skull: float = 0.10
	var cap: StandardMaterial3D = _mat("deri_koyu", Vector3(1.5, 1.5, 1), Color(0.95, 0.74, 0.60)).duplicate()
	cap.roughness = 1.0
	cap.metallic_specular = 0.15
	_lathe([Vector2(0.118, 0.0), Vector2(0.122, 0.05), Vector2(0.105, 0.13), Vector2(0.06, 0.20), Vector2(0.001, 0.235)], cap, Vector3(0, skull - 0.02, 0.02), hood)
	_fur(func(u: float, v: float) -> Vector3:                       # kalpağın kürk kenarı
		var a: float = u * TAU
		var q: float = v * PI
		return Vector3(sin(a) * (0.112 + 0.016 * sin(q)), skull + 0.060 - 0.075 * v, cos(a) * (0.114 + 0.016 * sin(q)) + 0.02), 48, 8, 0.75, 0.12, 0.026, 0.010, Color(0.36, 0.27, 0.19), hood)
	var locks: Array = []                                           # kalpağın altından omzuna dökülen ak saç
	for i in 1100:
		var a: float = PI + _rng.randf_range(-1.25, 1.25)
		var o := Vector3(sin(a), 0, cos(a))
		locks.append([Vector3(o.x * 0.112, skull + 0.01 - _rng.randf() * 0.09, o.z * 0.118 + 0.015), o, Vector3(o.x * 1.0, -3.2, o.z * 1.25)])
	_hairs(locks, 0.27, 0.011, Color(0.98, 0.95, 0.90), hood, 30.0)
	var plume: Array = []
	for i in 26:
		plume.append([Vector3(0, skull + 0.21, 0.02), Vector3(0.2, 0.9, 0.2).normalized(), Vector3(-0.8, 0.6, -0.3)])
	_hairs(plume, 0.26, 0.024, Color(0.30, 0.22, 0.18), hood, 30.0)
	var band := StandardMaterial3D.new()                            # kalpağın dilim dikişleri
	band.albedo_color = Color(0.20, 0.12, 0.07)
	for i in 6:
		var a: float = i * TAU / 6.0
		var at: Array = [Vector2(0.122, 0.03), Vector2(0.106, 0.11), Vector2(0.061, 0.18), Vector2(0.004, 0.216)]
		for k in 3:
			_rod(hood, Vector3(sin(a) * at[k].x, skull + at[k].y, cos(a) * at[k].x + 0.02), Vector3(sin(a) * at[k + 1].x, skull + at[k + 1].y, cos(a) * at[k + 1].x + 0.02), 0.0035, 0.0035, band)
	_make_kopuz()
	hand(bard, "R", "kabza")
	hand(bard, "L", "ince")
	play_pose = pose(bard, Vector3.ZERO, Vector3.ZERO, 0.0, 10.0)
	play_pose.wrap = true
	play_pose.deep = 0.016
	play_pose.elbow_right = Vector3(-0.75, -0.75, -0.15)            # dirsek bükük ve aşağıda
	play_pose.elbow_left = Vector3(0.8, -0.5, -0.5)


## Parçanın bütün dokularını yalnızca bu sahnede koyultur.
func _dye(n: Node3D, k: Color) -> void:
	for m: MeshInstance3D in n.find_children("*", "MeshInstance3D", true, false):
		for i in m.mesh.get_surface_count():
			if m.get_active_material(i) is StandardMaterial3D:
				var own: StandardMaterial3D = m.get_active_material(i).duplicate()
				own.albedo_color *= k
				m.set_surface_override_material(i, own)


## Kopuz: oyma armut gövde, açık renk göğüs, perdeli sap, kıvrık başlık, burgular, üç tel ve püskül.
func _make_kopuz() -> void:
	_kopuz = Node3D.new()
	add_child(_kopuz)
	var dark: StandardMaterial3D = _mat("ahsap", Vector3(1, 2, 1), Color(0.62, 0.36, 0.22))
	var pale: StandardMaterial3D = _mat("ahsap", Vector3(2, 2, 1), Color(1.30, 0.98, 0.62))
	var black: StandardMaterial3D = _mat("ahsap", Vector3(1, 3, 1), Color(0.34, 0.22, 0.16))
	dark.roughness = 0.45
	var shape: Array = [Vector2(0.001, -0.225), Vector2(0.060, -0.205), Vector2(0.108, -0.150), Vector2(0.126, -0.075), Vector2(0.112, 0.010), Vector2(0.072, 0.085), Vector2(0.036, 0.140), Vector2(0.020, 0.190)]
	var bowl: MeshInstance3D = _lathe(shape, dark, Vector3.ZERO, _kopuz, 40)
	bowl.scale.z = 0.62
	var face := func(u: float, v: float) -> Vector3:                  # göğüs tahtası
		var k: float = v * (shape.size() - 1.001)
		var e: Vector2 = (shape[int(k)] as Vector2).lerp(shape[int(k) + 1], fposmod(k, 1.0))
		return Vector3((u * 2.0 - 1.0) * e.x * 1.03, e.y, -0.070 * sqrt(maxf(0.0, e.x / 0.126)) - 0.010 * (1.0 - pow(u * 2.0 - 1.0, 2.0)))
	_sheet(face, 12, 30, pale, Vector2(0.5, 1.0), _kopuz)
	for side: float in [-1.0, 1.0]:                                   # gövdenin kemik kenar şeridi
		for i in 14:
			_rod(_kopuz, face.call(0.5 + 0.5 * side, i / 14.0), face.call(0.5 + 0.5 * side, (i + 1) / 14.0), 0.0032, 0.0032, _mat("keten_krem"))
	_rod(_kopuz, Vector3(0, 0.14, -0.030), Vector3(0, 0.66, -0.012), 0.0165, 0.0135, dark)
	for i in 9:                                                       # perdeler
		var y: float = 0.20 + 0.45 * (1.0 - pow(0.86, i)) / (1.0 - pow(0.86, 9))
		_rod(_kopuz, Vector3(0, y, -0.026), Vector3(0, y + 0.004, -0.026), 0.0182, 0.0182, _mat("keten_krem"))
	var curl: Array = [Vector3(0, 0.66, -0.012), Vector3(0, 0.72, 0.002), Vector3(0, 0.775, 0.022), Vector3(0, 0.815, 0.016), Vector3(0, 0.828, -0.012), Vector3(0, 0.806, -0.030)]      # at başı gibi kıvrık başlık
	for i in curl.size() - 1:
		_rod(_kopuz, curl[i], curl[i + 1], [0.021, 0.024, 0.023, 0.020, 0.015][i], [0.024, 0.023, 0.020, 0.015, 0.009][i], black)
	for i in 3:                                                       # burgular
		var y: float = 0.69 + 0.030 * i
		var d2: float = 1.0 if i % 2 == 0 else -1.0
		_rod(_kopuz, Vector3(-0.022 * d2, y, 0.005), Vector3(0.052 * d2, y, 0.005), 0.0045, 0.0060, black)
		_rod(_kopuz, Vector3(0.050 * d2, y, 0.005), Vector3(0.064 * d2, y, 0.005), 0.0110, 0.0080, _mat("keten_krem"))
	_rod(_kopuz, Vector3(-0.030, -0.120, -0.084), Vector3(0.030, -0.120, -0.084), 0.005, 0.005, black)      # eşik
	for x: float in [-0.008, 0.0, 0.008]:
		_rod(_kopuz, Vector3(x * 1.6, -0.19, -0.066), Vector3(x * 1.6, -0.12, -0.090), 0.0010, 0.0010, _mat("keten_krem"))
		_rod(_kopuz, Vector3(x * 1.6, -0.12, -0.090), Vector3(x, 0.68, -0.030), 0.0010, 0.0010, _mat("keten_krem"))
	_kopuz.position = Vector3(0.27, 0.34, -0.25)
	_kopuz.rotation = Vector3(0.16, -0.30, -0.98)
	var hang := Node3D.new()                                          # başlıktan sarkan püskül
	add_child(hang)
	hang.position = _kopuz.to_global(Vector3(0, 0.80, 0.0))
	tassel(hang, Vector3.ZERO, 0.17, _mat("kumas_kirmizi"), _mat("altin"))


## Uzun tüylü kürk: at(u, v) yüzeyi üstünde iç içe kabuklar. wide, tall: yüzeyin metre ölçüsü (tüy sıklığı için).
func _fur(at: Callable, nu: int, nv: int, wide: float, tall: float, long: float, lay: float, tone: Color, parent: Node3D) -> void:
	const SHELLS := 22
	var p := PackedVector3Array()
	var n := PackedVector3Array()
	for j in nv + 1:
		for i in nu + 1:
			var u: float = i / float(nu)
			var v: float = j / float(nv)
			var here: Vector3 = at.call(u, v)
			var du: Vector3 = at.call(u + 0.01, v) - at.call(u - 0.01, v)
			var dv: Vector3 = at.call(u, minf(1.0, v + 0.01)) - at.call(u, maxf(0.0, v - 0.01))
			var out: Vector3 = du.cross(dv).normalized()
			if out.dot(Vector3(here.x, 0.0, here.z)) < 0.0:
				out = -out
			p.append(here)
			n.append(out)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for k in SHELLS:
		for i in p.size():
			var u: float = (i % (nu + 1)) / float(nu)
			var v: float = float(i / (nu + 1)) / nv
			st.set_color(Color(1.0 - k / float(SHELLS), 0.85 + 0.3 * smoothstep(0.6, 1.0, v), 1.0))
			st.set_uv(Vector2(u * wide, v * tall))
			st.set_normal(n[i])
			st.add_vertex(p[i])
		for j in nv:
			for i in nu:
				var a: int = k * p.size() + j * (nu + 1) + i
				for q: int in [a, a + 1, a + nu + 1, a + 1, a + nu + 2, a + nu + 1]:
					st.add_index(q)
	var m := ShaderMaterial.new()
	m.shader = load("res://assets/world/shaders/kurk_kabuk.gdshader")
	m.set_shader_parameter("doku", load(Kit.TEX % "kurk_kabuk"))
	m.set_shader_parameter("uc", tone)
	m.set_shader_parameter("boy", long)
	m.set_shader_parameter("yat", lay)
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = m
	parent.add_child(mi)


## Irmağın kıvrıla kıvrıla giden çizgisi.
func _stream(x: float) -> float:
	return -112.0 + 20.0 * sin(x * 0.024 + 0.6) + 8.0 * sin(x * 0.061 + 1.0) - 0.10 * x + 0.012 * pow(maxf(0.0, x - 130.0), 2.0)


## Vadiden geçen ırmak; batan güneşin göğünü yansıtır.
func _river() -> void:
	var m: StandardMaterial3D = plain(Color(0.60, 0.56, 0.52), 0.10)
	m.metallic = 0.85
	_sheet(func(u: float, v: float) -> Vector3:
		var x: float = lerpf(-255.0, 255.0, u)
		return Vector3(x, -9.95, _stream(x) + (v - 0.5) * 30.0), 240, 2, m).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func _height(x: float, z: float) -> float:
	var near: float = x * x + z * z
	var hill: float = 9.0 * exp(-near / 420.0)
	hill += 9.5 * exp(-pow((z + 188.0 - 9.0 * sin(x * 0.05)) / 24.0, 2.0)) * smoothstep(20.0, 62.0, x)      # Demir Ordu'nun sırtı
	var d2: float = absf(z - _stream(x))
	var bump: float = _bumps.get_noise_2d(x, z) * 3.4 * smoothstep(500.0, 2600.0, near) * smoothstep(12.0, 40.0, d2)
	return hill - 9.0 + bump + smoothstep(50.0, 200.0, absf(x)) * 3.0 * sin(x * 0.04) * cos(z * 0.03) * smoothstep(10.0, 60.0, d2) - 2.0 * exp(-pow(d2 / 9.5, 2.0))


func play() -> void:
	music("hikaye")
	d.hud.fade(0.0, 2.0)
	for i in steps.size():
		if i == steps.size() - 1:                         # "Ozan burada kopuzunu bir an susturur."
			_strum = 0.0
		await tell(i)
		await wait(0.35)
	await fade(1.0, 1.2)


func live(dt: float) -> void:
	super(dt)
	var k: float = smoothstep(0.0, 34.0, t)
	shot(Vector3(1.00 - k * 0.35, 1.25 + k * 0.60, 2.50 - k * 0.45), Vector3(0.95 + k * 1.35, 0.66 - k * 0.20, -4.0), 48.0)      # yavaşça yaklaşır ve orduya döner
	_beat = move_toward(_beat, _strum, dt * 1.5)
	play_pose.right = _kopuz.to_global(Vector3(0.0, 0.37 + 0.045 * sin(t * 0.9) * _beat, -0.022))
	play_pose.rod_right = _kopuz.global_basis.y
	play_pose.left = _kopuz.to_global(Vector3(0.03, -0.02 + 0.035 * sin(t * 5.2) * _beat, -0.13))
