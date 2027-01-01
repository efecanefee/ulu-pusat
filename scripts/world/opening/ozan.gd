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
	var rider: Mesh = _figure([[Vector3(0.50, 0.62, 1.55), Vector3(0, 1.25, 0)], [Vector3(0.28, 0.85, 0.34), Vector3(0, 1.72, -0.88)], [Vector3(0.24, 0.30, 0.62), Vector3(0, 2.08, -1.12)],
		[Vector3(0.14, 1.0, 0.16), Vector3(0.16, 0.5, 0.62)], [Vector3(0.14, 1.0, 0.16), Vector3(-0.16, 0.5, 0.50)], [Vector3(0.14, 1.0, 0.16), Vector3(0.16, 0.5, -0.60)], [Vector3(0.14, 1.0, 0.16), Vector3(-0.16, 0.5, -0.50)],
		[Vector3(0.58, 0.85, 0.36), Vector3(0, 1.98, 0.08)], [Vector3(0.28, 0.44, 0.30), Vector3(0, 2.58, 0.06)], [Vector3(0.05, 3.3, 0.05), Vector3(0.42, 2.3, -0.05)]])
	var foot: Mesh = _figure([[Vector3(0.42, 0.95, 0.30), Vector3(0, 0.48, 0)], [Vector3(0.62, 0.72, 0.36), Vector3(0, 1.28, 0)], [Vector3(0.26, 0.42, 0.28), Vector3(0, 1.84, 0)], [Vector3(0.05, 2.9, 0.05), Vector3(0.40, 1.45, 0)]])
	for kind in 2:
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = [rider, foot][kind]
		mm.instance_count = [190, 330][kind]
		for i in mm.instance_count:
			var x: float = 102.0 + _rng.randfn(0.0, 1.0) * 31.0                 # ortada sık, kenarlarda seyrek
			x = maxf(x, 52.0 + _rng.randf() * 14.0)
			x += 3.0 * sin(x * 0.55)                                          # bölük bölük
			var z: float = _crest(x) + _rng.randf_range(-7.0, 9.0)
			var s: float = _rng.randf_range(0.95, 1.25)
			mm.set_instance_transform(i, Transform3D(Basis(Vector3.UP, _rng.randf_range(-0.9, 0.9)).scaled(Vector3.ONE * s), Vector3(x, _ground(x, z) - 0.08, z)))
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


func _figure(parts: Array) -> Mesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for p: Array in parts:
		var b := BoxMesh.new()
		b.size = p[0]
		st.append_from(b, 0, Transform3D(Basis(), p[1]))
	return st.commit()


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
	var roots: Array = []
	var wrap := func(u: float, v: float) -> Vector3:                # omuzlardan yere inen kürk
		var a: float = PI + (u - 0.5) * 3.7
		var r := Vector2(lerpf(0.10, 0.27, smoothstep(0.0, 0.22, v)) + 0.16 * v, lerpf(0.10, 0.20, smoothstep(0.0, 0.25, v)) + 0.18 * v)
		return Vector3(sin(a) * r.x, neck + 0.05 - 0.86 * v, cos(a) * r.y + 0.02)
	_sheet(wrap, 26, 14, _mat("kurk_koyu", Vector3(2, 2, 1), Color(0.8, 0.62, 0.48)), Vector2(2, 2), cape)
	for i in 3600:
		var u: float = _rng.randf()
		var v: float = _rng.randf()
		var p: Vector3 = wrap.call(u, v)
		roots.append([p, Vector3(p.x, 0.05, p.z).normalized(), Vector3(0, -1, 0)])
	_hairs(roots, 0.12, 0.030, Color(0.62, 0.46, 0.34), cape, 30.0)
	var skull: float = 0.10
	_lathe([Vector2(0.118, 0.0), Vector2(0.122, 0.05), Vector2(0.105, 0.13), Vector2(0.06, 0.20), Vector2(0.001, 0.235)], _mat("kece_kara", Vector3.ONE, Color(0.9, 0.62, 0.5)), Vector3(0, skull - 0.02, 0.02), hood)
	var brim: Array = []
	for i in 900:
		var a: float = _rng.randf() * TAU
		var o := Vector3(sin(a), _rng.randf_range(-0.25, 0.5), cos(a)).normalized()
		brim.append([Vector3(o.x * 0.118, skull - 0.01 + _rng.randf() * 0.07, o.z * 0.122 + 0.02), o, Vector3(0, -0.5, 0) + o * 0.3])
	_hairs(brim, 0.060, 0.020, Color(0.78, 0.60, 0.44), hood, 30.0)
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


## Vadiden geçen ırmak.
func _river() -> void:
	var m: StandardMaterial3D = plain(Color(0.42, 0.34, 0.30), 0.12)
	m.metallic = 0.6
	_sheet(func(u: float, v: float) -> Vector3:
		var x: float = lerpf(-190.0, 190.0, u)
		var z: float = -118.0 + 16.0 * sin(x * 0.028) + 6.0 * sin(x * 0.07 + 1.0) + (v - 0.5) * 7.0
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
