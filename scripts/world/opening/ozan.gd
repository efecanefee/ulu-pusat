extends "res://scripts/world/opening/oba_set.gd"
## 3. Ozan anlatır: tepede oturan ozan arkadan görünür (sakalı, eli, yüzü görünmez); aşağıda oba, kuzeyde Demir Ordu.


var bard: Folk
var play_pose: Lean
var _strum: float = 1.0                     # 0: kopuz susar
var _kopuz: Node3D
var _beat: float = 1.0


func build() -> void:
	sky(Color(0.055, 0.060, 0.090), Color(0.50, 0.27, 0.13), Color(1.0, 0.56, 0.18), Vector3(-0.80, 0.13, -0.58), Color(1.0, 0.60, 0.28), 1.7, Color(0.46, 0.38, 0.40), 0.36)
	clouds(Vector3(0.050, 0.042, 0.050), Vector3(1.05, 0.46, 0.13), Vector3(1.0, 0.50, 0.16), Vector3(3.2, 2.0, 0.9), Vector3(0.40, 0.30, 0.30))
	fog(Color(0.42, 0.24, 0.13), 0.0030)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n: int = 80
	for j in n + 1:
		for i in n + 1:
			var u: float = i / float(n) * 2.0 - 1.0
			var x: float = 260.0 * u * absf(u)
			var z: float = 14.0 - 330.0 * pow(j / float(n), 1.8)
			st.set_uv(Vector2(x, z) * 0.14)
			st.add_vertex(Vector3(x, _height(x, z), z))
	for j in n:
		for i in n:
			var a: int = j * (n + 1) + i
			for q in [a, a + n + 1, a + 1, a + 1, a + n + 1, a + n + 2]:
				st.add_index(q)
	st.generate_normals()
	st.generate_tangents()
	var soil: StandardMaterial3D = _mat("toprak", Vector3.ONE, Color(1.0, 1.05, 0.62))
	soil.normal_scale = 0.2
	_mesh(st.commit(), soil, Vector3.ZERO)
	_meadow(16000, 9.0, false)
	_sit()
	for i in 7:                                      # yedi boyun obaları
		var a: float = -0.9 + i * 0.27
		for k in 5:
			var p := Vector3(sin(a) * (62.0 + k * 5.0 + i % 3 * 7.0), 0, -cos(a) * (62.0 + k * 6.0))
			_yurt(p + Vector3(k % 2 * 6.0, 0, 0), 2.8)
		var b := Vector3(sin(a) * 56.0, 0, -cos(a) * 56.0)
		_banner(b + Vector3.UP * _height(b.x, b.z), ["kumas_mavi", "kumas_kirmizi", "kumas_krem", "ipek_yesil", "ipek_al", "ipek_lacivert", "ipek_cimen"][i])
		_hangs[-1].get_parent().scale = Vector3.ONE * 1.7
		if i % 2 == 0:
			smoke(b + Vector3(0, _height(b.x, b.z) + 3.0, -10.0), 1.0, Color(0.55, 0.42, 0.34, 0.16), 1.6, 10)
	_river()
	var iron: StandardMaterial3D = plain(Color(0.045, 0.032, 0.032), 0.9)
	iron.disable_fog = true
	iron.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	var mm := MultiMesh.new()                        # Demir Ordu: ufukta kara sıra
	mm.transform_format = MultiMesh.TRANSFORM_3D
	var q := BoxMesh.new()
	q.size = Vector3(0.8, 2.4, 0.8)
	q.material = iron
	mm.mesh = q
	mm.instance_count = 420
	for i in 420:
		var x: float = 45.0 + (i % 60) * 1.9
		var z: float = -205.0 - floorf(i / 60.0) * 4.0
		mm.set_instance_transform(i, Transform3D(Basis(), Vector3(x, _height(x, z) + 1.1, z)))
	var army := MultiMeshInstance3D.new()
	army.multimesh = mm
	add_child(army)
	for i in 6:                                      # ordunun üstündeki kara gök
		_clear(smoke(Vector3(30 + i * 34, 30 + 7 * (i % 3), -236), 50.0, Color(0.115, 0.092, 0.098, 0.28), 2.0, 34))
	sound("ruzgar", -16.0)


## Kara bulut ufuktaki altın pusa karışmasın.
func _clear(p: GPUParticles3D) -> void:
	var m: Material = p.draw_pass_1.surface_get_material(0)
	if p.material_override:
		m = p.material_override
	if m is BaseMaterial3D:
		m.disable_fog = true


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
	shot(Vector3(0.95 - k * 0.25, 1.35 + k * 0.45, 2.70 - k * 0.5), Vector3(1.15 + k * 0.9, 0.62 - k * 0.7, -4.0), 48.0)
	_beat = move_toward(_beat, _strum, dt * 1.5)
	play_pose.right = _kopuz.to_global(Vector3(0.0, 0.52 + 0.05 * sin(t * 0.9) * _beat, 0.01))
	play_pose.left = _kopuz.to_global(Vector3(0.03, 0.02 + 0.035 * sin(t * 5.2) * _beat, -0.10))
