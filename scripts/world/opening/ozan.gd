extends "res://scripts/world/opening/oba_set.gd"
## 3. Ozan anlatır: tepede oturan ozan arkadan görünür (sakalı, eli, yüzü görünmez); aşağıda oba, kuzeyde Demir Ordu.


var bard: Folk
var play_pose: Lean
var _strum: float = 1.0                     # 0: kopuz susar
var _kopuz: Node3D
var _beat: float = 1.0


func build() -> void:
	sky(Color(0.055, 0.060, 0.090), Color(0.50, 0.27, 0.13), Color(1.0, 0.60, 0.20), Vector3(-0.80, 0.13, -0.58), Color(1.0, 0.60, 0.28), 1.7, Color(0.46, 0.38, 0.40), 0.36)
	clouds(Vector3(0.050, 0.042, 0.050), Vector3(1.45, 0.66, 0.19), Vector3(1.25, 0.66, 0.20), Vector3(3.2, 2.0, 0.9), Vector3(0.40, 0.30, 0.30))
	var air: ShaderMaterial = env.sky.sky_material
	air.set_shader_parameter("dogal", 1.0)
	air.set_shader_parameter("firtina", 0.94)
	air.set_shader_parameter("pus", Vector3(0.74, 0.37, 0.14))
	fog(Color(0.66, 0.36, 0.15), 0.0052)             # ufkun sıcak pusu
	env.fog_sun_scatter = 0.25
	env.fog_height = -6.5                            # vadiye çöken ince sis
	env.fog_height_density = 0.045
	env.glow_intensity = 0.85
	env.glow_bloom = 0.08
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n: int = 80
	for j in n + 1:
		for i in n + 1:
			var u: float = i / float(n) * 2.0 - 1.0
			var x: float = 260.0 * u * absf(u)
			var z: float = 14.0 - 330.0 * pow(j / float(n), 1.8)
			st.set_color(Color.WHITE)
			st.set_uv(Vector2(x, z) * 0.14)
			st.add_vertex(Vector3(x, _height(x, z), z))
	for j in n:
		for i in n:
			var a: int = j * (n + 1) + i
			for q in [a, a + n + 1, a + 1, a + 1, a + n + 1, a + n + 2]:
				st.add_index(q)
	st.generate_normals()
	st.generate_tangents()
	_mesh(st.commit(), _soil(Color(1.0, 1.04, 0.70), 0.07), Vector3.ZERO)
	_meadow(26000, 9.0, false)
	_sit()
	for i in 7:                                      # yedi boyun obaları
		var a: float = -0.9 + i * 0.27
		for k in 5:
			var p := Vector3(sin(a) * (62.0 + k * 5.0 + i % 3 * 7.0), 0, -cos(a) * (62.0 + k * 6.0))
			p += Vector3(k % 2 * 7.0 + _rng.randf_range(-3.5, 3.5), 0, _rng.randf_range(-4.5, 4.5))
			_yurt(p, _rng.randf_range(2.2, 3.3))                    # her otağın boyu ve kapısı başka yöne
			get_child(-1).rotation.y += _rng.randf_range(-0.7, 0.7)
		var b := Vector3(sin(a + _rng.randf_range(-0.05, 0.05)), 0, -cos(a)) * _rng.randf_range(50.0, 61.0)
		_banner(b + Vector3.UP * _height(b.x, b.z), ["kumas_mavi", "kumas_kirmizi", "kumas_krem", "ipek_yesil", "ipek_al", "ipek_lacivert", "ipek_cimen"][i])
		var pole: Node3D = _hangs[-1].get_parent()
		pole.scale = Vector3.ONE * _rng.randf_range(1.4, 2.0)
		pole.rotation = Vector3(_rng.randf_range(-0.05, 0.05), _rng.randf_range(-0.6, 0.6), _rng.randf_range(-0.06, 0.06))
		smoke(b + Vector3(_rng.randf_range(-6, 6), _height(b.x, b.z) + 2.6, -12.0), 1.1, Color(0.62, 0.45, 0.34, 0.13), 1.5, 12)
		if i % 2 == 0:
			_hearth(Vector3(b.x + _rng.randf_range(3, 5), 0, b.z - 3.0))
	_river()
	_herds()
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


## Demir Ordu: kuzeydeki sırtta, toprağa basan atlılar ve mızraklılar; aralarında kara tuğlar. Aralıkları ve boyları düzensizdir.
func _army() -> void:
	var iron: StandardMaterial3D = plain(Color(0.050, 0.030, 0.026), 0.9)
	iron.disable_fog = true                           # sisli ufkun önünde kara gölge kalsın
	iron.vertex_color_use_as_albedo = true
	var kinds: Array = [_cavalry(false), _cavalry(true), _spearman()]
	for kind in 3:
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_colors = true
		mm.mesh = kinds[kind]
		mm.instance_count = [90, 70, 300][kind]
		for i in mm.instance_count:
			var rank: int = i % 3 if kind < 2 else i % 5                        # atlılar önde sıra sıra, mızraklılar arkada
			var x: float = 102.0 + _rng.randfn(0.0, 1.0) * 31.0                 # ortada sık, kenarlarda seyrek
			x = maxf(x, 52.0 + _rng.randf() * 14.0)
			x = snappedf(x, 2.3 if kind < 2 else 1.25) + _rng.randf_range(-0.35, 0.35)
			x += 2.0 * signf(sin(x * 0.42))                                     # bölükler arasında boşluk
			var z: float = _crest(x) + (4.5 - 4.0 * rank if kind < 2 else -7.0 - 2.2 * rank) + _rng.randf_range(-0.7, 0.7)
			var s: float = _rng.randf_range(0.97, 1.14)
			mm.set_instance_transform(i, Transform3D(Basis(Vector3.UP, 0.55 + _rng.randf_range(-0.3, 0.3)).scaled(Vector3.ONE * s), Vector3(x, _ground(x, z) - 0.08, z)))
			mm.set_instance_color(i, Color.WHITE * (1.0 + 0.9 * rank + (1.4 if kind == 2 else 0.0)) + Color(0.5, 0.15, 0.0) * rank)
		var n := MultiMeshInstance3D.new()
		n.multimesh = mm
		n.material_override = iron
		n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(n)
	var cloth := iron.duplicate() as StandardMaterial3D
	cloth.cull_mode = BaseMaterial3D.CULL_DISABLED
	for i in 11:                                                              # kara tuğlar
		var x: float = 48.0 + i * 10.5 + _rng.randf_range(-3.5, 3.5)
		var z: float = _crest(x) + _rng.randf_range(-3.0, 5.0)
		_banner(Vector3(x, _ground(x, z) - 0.1, z), "kumas_mavi")
		var pole: Node3D = _hangs[-1].get_parent()
		pole.scale = Vector3.ONE * _rng.randf_range(1.5, 2.3)
		pole.rotation = Vector3(0, _rng.randf_range(-0.5, 0.5), _rng.randf_range(-0.07, 0.07))
		_rod(pole, Vector3.ZERO, Vector3(0, 4.6, 0), 0.13, 0.10, iron)          # uzaktan da görünen direk
		for mi: MeshInstance3D in pole.find_children("*", "MeshInstance3D", true, false):
			mi.material_override = cloth if mi.mesh is QuadMesh else iron
	for i in 5:                                                               # atların kaldırdığı toz
		var x: float = 58.0 + i * 24.0
		smoke(Vector3(x, _ground(x, _crest(x)) + 0.8, _crest(x) + 8.0), 15.0, Color(0.50, 0.28, 0.14, 0.10), 0.7, 16)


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
	var n: float = 80.0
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
	for a: Array in [[Vector3(-1.9, 1.9, -1.5), Color(1.0, 0.56, 0.20), 7.0], [Vector3(1.9, 1.5, -1.1), Color(1.0, 0.50, 0.22), 2.6]]:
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
	fill.light_color = Color(0.95, 0.62, 0.42)
	fill.light_energy = 0.55
	fill.omni_range = 3.6
	fill.light_specular = 0.0
	add_child(fill)


## Kayada oturan ozan: kürk pelerin, tüylü kalpak, kopuz. Hep arkadan görünür.
func _sit() -> void:
	var rock: Node3D = Kit.make("yol/kaya_1")
	rock.position = Vector3(-0.15, -0.55, 0.35)
	rock.scale = Vector3(1.5, 0.9, 1.5)
	add_child(rock)
	bard = person("kervanci", Vector3(0, 0.02, 0), 168.0, "", "otur")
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
	var wrap := func(u: float, v: float) -> Vector3:                # omuzlardan yere inen kürk
		var a: float = PI + (u - 0.5) * 3.7
		var r := Vector2(lerpf(0.10, 0.27, smoothstep(0.0, 0.22, v)) + 0.16 * v, lerpf(0.10, 0.20, smoothstep(0.0, 0.25, v)) + 0.18 * v)
		return Vector3(sin(a) * r.x, neck + 0.05 - 0.86 * v, cos(a) * r.y + 0.02)
	_sheet(wrap, 26, 14, _mat("kurk_koyu", Vector3(2, 2, 1), Color(0.8, 0.62, 0.48)), Vector2(2, 2), cape)
	_fur(wrap, 72, 36, 2.1, 0.9, 0.058, 0.060, Color(0.50, 0.38, 0.28), cape)
	_fur(func(u: float, v: float) -> Vector3:                       # boynu saran kalın yaka
		var a: float = PI + (u - 0.5) * 4.6
		var q: float = v * PI
		return Vector3(sin(a) * (0.115 + 0.040 * sin(q)), neck + 0.085 - 0.085 * v, cos(a) * (0.115 + 0.045 * sin(q)) + 0.01), 48, 8, 0.9, 0.14, 0.046, 0.030, Color(0.60, 0.47, 0.35), cape)
	var skull: float = 0.10
	_lathe([Vector2(0.118, 0.0), Vector2(0.122, 0.05), Vector2(0.105, 0.13), Vector2(0.06, 0.20), Vector2(0.001, 0.235)], _mat("kece_kara", Vector3.ONE, Color(0.9, 0.62, 0.5)), Vector3(0, skull - 0.02, 0.02), hood)
	_fur(func(u: float, v: float) -> Vector3:                       # kalpağın kürk kenarı
		var a: float = u * TAU
		var q: float = v * PI
		return Vector3(sin(a) * (0.112 + 0.016 * sin(q)), skull + 0.060 - 0.075 * v, cos(a) * (0.114 + 0.016 * sin(q)) + 0.02), 48, 8, 0.75, 0.12, 0.034, 0.014, Color(0.56, 0.43, 0.32), hood)
	var plume: Array = []
	for i in 26:
		plume.append([Vector3(0, skull + 0.21, 0.02), Vector3(0.2, 0.9, 0.2).normalized(), Vector3(-0.8, 0.6, -0.3)])
	_hairs(plume, 0.26, 0.024, Color(0.30, 0.22, 0.18), hood, 30.0)
	_kopuz = Node3D.new()                                          # kopuz: armut gövde, uzun sap, üç tel
	add_child(_kopuz)
	var body: MeshInstance3D = _lathe([Vector2(0.001, -0.20), Vector2(0.075, -0.17), Vector2(0.115, -0.08), Vector2(0.105, 0.02), Vector2(0.055, 0.12), Vector2(0.022, 0.18)], _mat("ahsap", Vector3(1, 2, 1), Color(0.85, 0.52, 0.32)), Vector3.ZERO, _kopuz)
	body.scale.z = 0.6
	_rod(_kopuz, Vector3(0, 0.14, 0), Vector3(0, 0.74, 0), 0.017, 0.014, _mat("ahsap", Vector3(1, 3, 1), Color(0.6, 0.38, 0.26)))
	_rod(_kopuz, Vector3(0, 0.74, 0), Vector3(0, 0.86, 0.05), 0.024, 0.016, _mat("ahsap", Vector3(1, 3, 1), Color(0.5, 0.32, 0.24)))
	for x: float in [-0.008, 0.0, 0.008]:
		_rod(_kopuz, Vector3(x, -0.13, -0.068), Vector3(x, 0.76, -0.020), 0.0012, 0.0012, _mat("keten_krem"))
	_kopuz.position = Vector3(0.10, 0.50, -0.34)
	_kopuz.rotation = Vector3(0.10, 0, -1.02)
	hand(bard, "R", "kavra")
	hand(bard, "L", "ince")
	play_pose = pose(bard, Vector3.ZERO, Vector3.ZERO, 0.0, 8.0)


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


## Vadiden geçen ırmak.
func _river() -> void:
	var m: StandardMaterial3D = plain(Color(0.42, 0.34, 0.30), 0.12)
	m.metallic = 0.6
	_sheet(func(u: float, v: float) -> Vector3:
		var x: float = lerpf(-190.0, 190.0, u)
		var z: float = -118.0 + 16.0 * sin(x * 0.028) + 6.0 * sin(x * 0.07 + 1.0) + (v - 0.5) * (11.0 + 4.0 * sin(x * 0.05))
		return Vector3(x, _height(x, z) + 0.30, z), 120, 2, m).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func _height(x: float, z: float) -> float:
	var hill: float = 9.0 * exp(-(x * x + z * z) / 420.0)
	hill += 5.5 * exp(-pow((z + 188.0 - 9.0 * sin(x * 0.05)) / 20.0, 2.0)) * smoothstep(20.0, 62.0, x)      # Demir Ordu'nun sırtı
	return hill - 9.0 + smoothstep(50.0, 200.0, absf(x)) * 3.0 * sin(x * 0.04) * cos(z * 0.03)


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
	shot(Vector3(1.10 - k * 0.45, 1.35 + k * 0.50, 2.95 - k * 0.85), Vector3(0.95 + k * 1.35, 0.62 - k * 0.62, -4.0), 48.0)      # yavaşça yaklaşır ve orduya döner
	_beat = move_toward(_beat, _strum, dt * 1.5)
	play_pose.right = _kopuz.to_global(Vector3(0.0, 0.52 + 0.05 * sin(t * 0.9) * _beat, 0.01))
	play_pose.left = _kopuz.to_global(Vector3(0.03, 0.02 + 0.035 * sin(t * 5.2) * _beat, -0.10))
