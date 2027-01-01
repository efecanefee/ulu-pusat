extends "res://scripts/world/opening/baskin.gd"
## Köy baskını filmi: şenlik akşamı, Kayra obanın dışındayken Demir Ordu iner. Söz yoktur; kısa kesmelerle akar.
## Kimse vurulurken görünmez; film Umay'ın düşüp kırılan bıçağı ve toprağa çakılan demir tamga ile biter. Ardından baskin.gd oynar.

const Armor := preload("res://scripts/world/opening/demir_atli.gd")
const Beast := preload("res://scripts/world/beast.gd")
const Archer := preload("res://scripts/world/opening/okcu.gd")

const Blur := preload("res://scripts/world/opening/hareket_izi.gd")

const HILL_W := 960
const HILL_H := 496
const RIDGE := -96.0                         # atlıların belirdiği tepe
const COATS := [Color(0.16, 0.14, 0.14), Color(0.55, 0.42, 0.36), Color(0.26, 0.20, 0.18), Color(0.80, 0.62, 0.52), Color(0.20, 0.17, 0.17), Color(0.42, 0.33, 0.30), Color(0.62, 0.50, 0.44), Color(0.18, 0.15, 0.15), Color(0.34, 0.26, 0.23)]

var _riders: Array = []                     # [at, kol duruşu, silahı, kolun tuttuğu yer (binici ekseninde), silahın yönü]
var _crowd: Array[Folk] = []
var _sheep: Array = []
var _tents: Dictionary = {}                 # yer -> ayaktaki çadır
var _burning: Array[Node3D] = []
var _gate := Node3D.new()                   # ağır çekimdeki iki yanan duvar
var _haze: Array[GPUParticles3D] = []
var _umay: Folk
var _aim: Archer
var _nock := Node3D.new()                   # kirişteki ok
var _torch_fire: MeshInstance3D
var _fleece: Dictionary = {}
var _fill := DirectionalLight3D.new()
var _hill := PackedFloat32Array()
var _sunk: bool = false
var _hill_grass: ShaderMaterial
var _spot := OmniLight3D.new()              # o çekimin ateş ışığı


func build() -> void:
	oba("aksam", 26000)
	_dusk()
	_hillside()
	kumis()
	drum()
	_people()
	_army()
	_fires()
	_knife_and_tamga()
	_knife.visible = false
	_tip.visible = false
	_tamga.visible = false
	_glint.visible = false
	for c: MeshInstance3D in _clods:
		c.visible = false
	_spot.light_color = Color(1.0, 0.50, 0.20)
	_spot.omni_range = 9.0
	_spot.visible = false
	add_child(_spot)
	riding = false
	sound("ruzgar", -12.0)


## Sırtın yüksekliği hazır haritadan gelir (arazi.py): yağmurun oyduğu yarıntılar, akmış yamaç toprağı.
func _height(x: float, z: float) -> float:
	if z > -58.0:
		return super(x, z)
	if _sunk:                                                                # kaba zemin ince yamacın altında kalır
		return super(x, z) - 4.0 * smoothstep(-58.0, -62.0, z)
	if _hill.is_empty():
		var im: Image = (load(Kit.TEX.replace("webp", "png") % "sirt_yukselti") as Texture2D).get_image()
		im.convert(Image.FORMAT_RGB8)
		var b: PackedByteArray = im.get_data()
		_hill.resize(HILL_W * HILL_H)
		for i in _hill.size():
			_hill[i] = (b[i * 3] * 256 + b[i * 3 + 1]) / 65535.0 * 40.0 - 4.0
	var u: float = clampf((x + 240.0) / 480.0 * (HILL_W - 1), 0.0, HILL_W - 1.001)
	var v: float = clampf((z + 300.0) / 248.0 * (HILL_H - 1), 0.0, HILL_H - 1.001)
	var q: int = int(v) * HILL_W + int(u)
	var h: float = lerpf(lerpf(_hill[q], _hill[q + 1], fposmod(u, 1.0)), lerpf(_hill[q + HILL_W], _hill[q + HILL_W + 1], fposmod(u, 1.0)), fposmod(v, 1.0))
	return super(x, z) * 0.35 + h


func _land(south: float) -> void:
	_sunk = true
	super(south)
	_sunk = false
	var st := SurfaceTool.new()                                               # ince yamaç: atların geldiği yerde sık örgü
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var nx: int = 300
	var nz: int = 170
	for j in nz + 1:
		var z: float = -57.0 - 62.0 * (j / float(nz)) - 165.0 * pow(j / float(nz), 4.0)
		for i in nx + 1:
			var u: float = i / float(nx) * 2.0 - 1.0
			var x: float = 62.0 * u + 176.0 * pow(absf(u), 4.0) * signf(u)
			var h: float = _height(x, z)
			var steep: float = Vector2(_height(x + 0.5, z) - h, _height(x, z + 0.5) - h).length() * 2.0
			var k: float = 0.90 + 0.10 * sin(x * 0.19 + 2.0 * sin(z * 0.11))
			st.set_color(Color(k, k, k * 0.82).lerp(Color(1.08, 0.80, 0.62) * 0.80, smoothstep(0.42, 0.85, steep)))      # dik yerde ot tutunmaz, toprak açılır
			st.set_uv(Vector2(x, z) * 0.16)
			st.add_vertex(Vector3(x, h, z))
	for j in nz:
		for i in nx:
			var a: int = j * (nx + 1) + i
			for q: int in [a, a + nx + 1, a + 1, a + 1, a + nx + 1, a + nx + 2]:
				st.add_index(q)
	st.generate_normals()
	st.generate_tangents()
	_mesh(st.commit(), _soil(Color(1.55, 1.62, 1.15), 0.8), Vector3.ZERO)


## Sırtta ve yamaçta uzaktan da seçilen ot öbekleri ve kayalar.
func _hillside() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 29
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.use_custom_data = true
	mm.mesh = _tuft_mesh()
	mm.instance_count = 15000
	for i in mm.instance_count:
		var x: float = rng.randfn(0.0, 30.0) if i % 3 > 0 else rng.randf_range(-130.0, 130.0)
		var z: float = rng.randf_range(-104.0, -56.0)
		var s: float = rng.randf_range(0.45, 1.05)
		if absf(_height(x + 0.5, z) - _height(x - 0.5, z)) + absf(_height(x, z + 0.5) - _height(x, z - 0.5)) > 0.75:      # dik yarıntıda ot seyrek ve ufak
			s *= 0.35
		var k: float = rng.randf_range(0.70, 1.15)
		mm.set_instance_transform(i, Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(s * 1.4, s, s * 1.4)), Vector3(x, _height(x, z) - 0.04, z)))
		mm.set_instance_color(i, Color(k, k * 0.97, k * 0.92))
		mm.set_instance_custom_data(i, Color([0, 0, 2, 3, 1][rng.randi() % 5], rng.randf(), 0, 0))
	var g := MultiMeshInstance3D.new()
	g.multimesh = mm
	var mat: ShaderMaterial = _grass.material_override.duplicate()
	mat.set_shader_parameter("uzak", Vector2(150.0, 190.0))
	g.material_override = mat
	g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(g)
	_hill_grass = mat
	for i in 26:
		var x: float = rng.randf_range(-70.0, 70.0)
		var z: float = rng.randf_range(-98.0, -66.0)
		if absf(x) < 9.0 or absf(x + 28.0) < 6.0:                            # atların yolu açık
			continue
		var rock: Node3D = (load("res://assets/world/yol/kaya_%d.glb" % (1 + i % 3)) as PackedScene).instantiate()
		rock.position = Vector3(x, _height(x, z) - 0.25, z)
		rock.rotation = Vector3(rng.randf_range(-0.2, 0.2), rng.randf() * TAU, 0)
		rock.scale = Vector3.ONE * rng.randf_range(0.6, 1.7)
		for mi: MeshInstance3D in rock.find_children("*", "MeshInstance3D", true, false):
			mi.material_override = Kit.material("kaya")
		add_child(rock)


func _yurt(at: Vector3, r: float) -> void:
	super(at, r)
	_tents[at] = get_child(-1)


## Güneş kuzeydeki tepenin ardında batar: atlılar gölge olarak belirir.
func _dusk() -> void:
	sky(Color(0.10, 0.15, 0.30), Color(0.80, 0.44, 0.27), Color(1.0, 0.62, 0.26), Vector3(0.10, 0.13, -0.98), Color(1.0, 0.68, 0.38), 2.4, Color(0.62, 0.57, 0.62), 0.78)
	fog(Color(0.74, 0.50, 0.38), 0.0017)
	_grade(0.45)
	_fill.light_color = Color(0.80, 0.76, 0.86)                              # güneş arkadayken bize bakan yüzlere göğün yumuşak ışığı
	_fill.light_energy = 0.42
	_fill.light_specular = 0.25
	_fill.basis = Basis.looking_at(Vector3(0.25, -0.55, -1.0))
	add_child(_fill)
	env.sky.radiance_size = Sky.RADIANCE_SIZE_256                            # demirde göğün yansıması
	env.sky.sky_material.set_shader_parameter("dogal", 1.0)
	env.sky.sky_material.set_shader_parameter("pus", Vector3(0.78, 0.50, 0.34))
	clouds(Vector3(0.42, 0.33, 0.38), Vector3(1.75, 0.98, 0.46), Vector3(1.0, 0.58, 0.22), Vector3(5.0, 3.6, 2.0), Vector3(0.72, 0.62, 0.66))


func _night() -> void:
	sky(Color(0.045, 0.026, 0.030), Color(0.21, 0.085, 0.055), Color(0.70, 0.28, 0.11), Vector3(-0.06, 0.20, -0.85), Color(1.0, 0.66, 0.46), 0.9, Color(0.52, 0.45, 0.44), 0.44)
	fog(Color(0.24, 0.125, 0.085), 0.009)
	_grade(0.25)
	_fill.visible = false
	clouds(Vector3(0.045, 0.022, 0.022), Vector3(0.42, 0.130, 0.070), Vector3(0.45, 0.14, 0.06), Vector3(1.1, 0.24, 0.08), Vector3(0.24, 0.07, 0.06))
	for i in range(1, 6):
		(_tents[YURTS[i][0]] as Node3D).visible = false
	for n: Node3D in _burning:
		n.visible = true
	for p: GPUParticles3D in _haze:
		p.visible = true
	_spot.visible = true
	(_grass.material_override as ShaderMaterial).set_shader_parameter("tint", Vector3.ONE * 0.5)
	_hill_grass.set_shader_parameter("tint", Vector3.ONE * 0.4)


func _people() -> void:
	for a: Array in [["kadin", Vector3(-2.2, 0, -12.5), 40.0, "konus"], ["nine", Vector3(-1.2, 0, -13.3), -60.0, "dinle"], ["cocuk", Vector3(1.8, 0, -11.6), 200.0, "dur"], ["genc", Vector3(4.1, 0, -14.0), 250.0, "tasi_dur"], ["kervanci", Vector3(-4.2, 0, -16.0), 120.0, "dur"], ["kiz", Vector3(0.6, 0, -16.4), 10.0, "dur"]]:
		_crowd.append(person(a[0], a[1], a[2], "", a[3]))
	_umay = person("umay", Vector3(1.4, 0, -20.0), 180.0, "", "dinle")
	_aim = Archer.new()
	_umay.skeleton().add_child(_aim)
	var bow: Node3D = _make_bow()
	add_child(bow)
	_aim.placed = func(at: Transform3D, drawn: float) -> void:
		bow.global_transform = at
		bow.visible = _umay.visible
		_pull(Vector3(-drawn, 0, 0))
		_nock.position.x = -drawn
	_arrow(_nock, Vector3(0.62, 0, 0), Vector3.LEFT)
	bow.add_child(_nock)
	hand(_umay, "L", "yay")
	hand(_umay, "R", "kanca")
	_umay.visible = false
	for i in 9:
		var b := Beast.new()
		add_child(b)
		b.build("koyun_kara" if i % 4 == 1 else "koyun", Vector3(-1.6 + 1.25 * (i % 4) + 0.4 * sin(i * 2.0), 0, -8.6 - 1.2 * int(i / 4.0)), 1.0)
		b.voice.volume_db = -16.0
		_sheep.append(b)
		_wool(b, i % 4 == 1)


## Koyunun yünü: gövde yüzeyinden çıkan kısa, kıvırcık tutamlar. Aynı renkteki koyunlar tek ağı paylaşır.
func _wool(b: Beast, dark: bool) -> void:
	for mi: MeshInstance3D in b.find_children("*", "MeshInstance3D", true, false):
		if not (mi.mesh and mi.mesh.get_aabb().size.length() > 0.7):          # yalnızca gövde
			continue
		if not _fleece.has(dark):
			var v := PackedVector3Array()
			for s in mi.mesh.get_surface_count():
				var arr: Array = mi.mesh.surface_get_arrays(s)
				for q: int in arr[Mesh.ARRAY_INDEX]:
					v.append(arr[Mesh.ARRAY_VERTEX][q])
			var rng := RandomNumberGenerator.new()
			rng.seed = 4
			var st := SurfaceTool.new()
			st.begin(Mesh.PRIMITIVE_TRIANGLES)
			var sum := PackedFloat32Array()                                  # eşit sıklık için alan toplamı
			var all: float = 0.0
			for k in v.size() / 3:
				all += (v[k * 3 + 1] - v[k * 3]).cross(v[k * 3 + 2] - v[k * 3]).length()
				sum.append(all)
			for k in 5200:
				var q: int = mini(sum.bsearch(rng.randf() * all), sum.size() - 1) * 3
				var a: float = sqrt(rng.randf())
				var c: float = rng.randf() * a
				var at: Vector3 = v[q] * (1.0 - a) + v[q + 1] * (a - c) + v[q + 2] * c
				var up: Vector3 = (v[q + 2] - v[q]).cross(v[q + 1] - v[q]).normalized()
				var lay: Vector3 = (Vector3.DOWN * 0.7 + Vector3(rng.randf_range(-1, 1), rng.randf_range(-1, 1), rng.randf_range(-1, 1))).normalized()
				var side: Vector3 = up.cross(lay).normalized()
				var l: float = rng.randf_range(0.035, 0.070)
				var col: float = float(rng.randi() % 8)
				for j: Array in [[0, 0], [1, 0], [0, 1], [1, 0], [1, 1], [0, 1]]:
					st.set_uv(Vector2((col + 0.04 + 0.92 * j[0]) / 8.0, j[1] * 0.95))
					st.set_normal((up + side * (j[0] - 0.5) * 0.8).normalized())
					st.set_tangent(Plane(side, 1.0))
					st.add_vertex(at - up * 0.006 + side * (j[0] - 0.5) * 0.045 + (up * 0.75 + lay * 0.75) * l * j[1])
			var m := StandardMaterial3D.new()
			m.albedo_texture = load(Kit.TEX % "yun_tutam")
			m.albedo_color = Color(0.13, 0.11, 0.10) if dark else Color(0.94, 0.88, 0.80)
			m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
			m.alpha_scissor_threshold = 0.35
			m.alpha_antialiasing_mode = BaseMaterial3D.ALPHA_ANTIALIASING_ALPHA_TO_COVERAGE
			m.cull_mode = BaseMaterial3D.CULL_DISABLED
			m.roughness = 1.0
			m.metallic_specular = 0.1
			m.backlight_enabled = true                                          # güneş yünün kenarını parlatır
			m.backlight = Color(0.05, 0.04, 0.03) if dark else Color(0.42, 0.34, 0.26)
			_fleece[dark] = [st.commit(), m]
		var f := MeshInstance3D.new()
		f.mesh = _fleece[dark][0]
		f.material_override = _fleece[dark][1]
		mi.add_child(f)


## Maske, göğüslük ve silah bir kez kurulur, öteki atlılar aynı ağları paylaşır.
func _army() -> void:
	var kit: Dictionary = {}
	for chief: bool in [true, false]:
		var h := Armor.new()
		h.mask_and_helmet(chief)
		var c := Armor.new()
		c.cuirass(chief)
		kit[chief] = [h, c]
	var sword := Armor.new()
	sword.sabre()
	var brand := Armor.new()
	brand.torch()
	for i in 9:
		var h: Horse = horse(Vector3((i - 4) * 3.0, 0, RIDGE - 14.0), 0.0, COATS[i], "atli")
		h.hoof_db = -100.0
		var sk: Skeleton3D = h.rider.skeleton()
		for k in 2:
			var at := BoneAttachment3D.new()
			at.bone_name = ["head", "spine02"][k]
			sk.add_child(at)
			var part: Node3D = kit[i == 0][k] if i < 2 else _twin(kit[false][k])
			at.add_child(part)
			part.transform = sk.get_bone_global_rest(sk.find_bone(at.bone_name)).affine_inverse() * (Transform3D(Basis.from_scale(Vector3(1.10, 1.0, 1.13)), Vector3(0, -0.055, 0.010)) if k == 0 else Transform3D())
		var arm: Lean = Lean.new()
		arm.left_k = 0.0
		arm.palm = true
		arm.flat = false
		arm.wrap = true
		sk.add_child(arm)
		var item: Node3D = (sword if i == 0 else _twin(sword)) if i != 3 else brand
		add_child(item)
		hand(h.rider, "R", "kabza")
		_riders.append([h, arm, item, Vector3(-0.42, 1.02, 0.20), Vector3(-0.15, 0.85, 0.5)])
	_torch_fire = _flame_of(0.55)
	(_riders[3][2] as Node3D).add_child(_torch_fire)
	_torch_fire.position = Vector3(0, 0.62, 0)
	_line_up()


func _twin(from: Node3D) -> Node3D:
	var n := Node3D.new()
	for mi: MeshInstance3D in from.find_children("*", "MeshInstance3D", false, false) if from.get_child_count() > 0 else []:
		var c := MeshInstance3D.new()
		c.mesh = mi.mesh
		c.material_override = mi.material_override
		n.add_child(c)
	return n


func _flame_of(size: float) -> MeshInstance3D:
	var q := QuadMesh.new()
	q.size = Vector2(size * 0.9, size * 1.3)
	var mi: MeshInstance3D = _mesh(q, Burnt.fire(), Vector3.ZERO, false)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mi


func _fires() -> void:
	for i in range(1, 6):
		var b := Burnt.new()
		b.skeleton(YURTS[i][1], i * 7, [0.0, 0.25, 0.1, 0.45, 0.2][i - 1], 13)
		b.position = YURTS[i][0]
		b.rotation.y = atan2(-YURTS[i][0].x, -18.0 - YURTS[i][0].z)
		b.visible = false
		add_child(b)
		_burning.append(b)
		var l := OmniLight3D.new()
		l.position = Vector3(0, 1.6, 0)
		l.light_color = Color(1.0, 0.45, 0.16)
		l.light_energy = 3.2
		l.omni_range = 11.0
		b.add_child(l)
		var s: GPUParticles3D = smoke(YURTS[i][0] + Vector3.UP * 2.2, 4.2, Color(0.050, 0.042, 0.042, 0.66), 2.6, 30)
		s.draw_pass_1.material = puff_material(Color(0.55, 0.15, 0.035))
		s.visible = false
		_haze.append(s)
		var e: GPUParticles3D = smoke(YURTS[i][0] + Vector3.UP * 1.2, 0.07, Color(1.0, 1.0, 1.0, 1.0), 3.0, 50)
		(e.process_material as ParticleProcessMaterial).emission_sphere_radius = 2.2
		((e.draw_pass_1 as QuadMesh).material as StandardMaterial3D).albedo_color = Color(5.0, 1.5, 0.25)
		((e.draw_pass_1 as QuadMesh).material as StandardMaterial3D).vertex_color_use_as_albedo = true
		e.visible = false
		_haze.append(e)
	for a: Array in [[Vector3(-3, 0.9, -23), 5.0], [Vector3(4, 0.8, -27), 5.5], [Vector3(-5, 1.0, -32), 6.0], [Vector3(3, 0.9, -37), 6.5]]:      # yola çöken duman
		var s: GPUParticles3D = smoke(a[0], a[1], Color(0.32, 0.22, 0.17, 0.42), 0.5, 30)
		s.draw_pass_1.material = puff_material(Color(0.22, 0.07, 0.02))
		var m: ParticleProcessMaterial = s.process_material
		m.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
		m.emission_box_extents = Vector3(7, 0.6, 2.5)
		m.direction = Vector3(1, 0.15, 0)
		s.visible = false
		_haze.append(s)
	add_child(_gate)
	for s: float in [-1.0, 1.0]:                             # önderin iki yanında yanan kafes duvar
		var b := Burnt.new()
		b.skeleton(3.0, 40 + int(s), 0.05, 16)
		b.position = Vector3(s * 4.9, 0, -28.0)
		_gate.add_child(b)
		for k in 5:
			b.flame(Vector3(-s * 2.95 + 0.3 * sin(k * 2.0), 0.0, (k - 2) * 0.9), Vector2(1.3, 2.4), k * 3.0 + s)
	_gate.visible = false


## Sinema rengi: gölgeler soğur, ışıklar sıcak kalır, karşıtlık artar. Uzak yerler gök renginden pus alır.
func _grade(air: float) -> void:
	env.fog_aerial_perspective = air
	env.fog_sun_scatter = 0.08
	env.adjustment_enabled = true
	env.adjustment_contrast = 1.16
	env.adjustment_saturation = 1.06
	var g := Gradient.new()
	g.set_color(0, Color(0.0, 0.004, 0.014))
	g.set_color(1, Color(1.0, 0.985, 0.955))
	g.add_point(0.25, Color(0.228, 0.248, 0.278))
	g.add_point(0.60, Color(0.612, 0.600, 0.585))
	var tex := GradientTexture1D.new()
	tex.gradient = g
	tex.width = 256
	env.adjustment_color_correction = tex


## Filme özel ağır ayarlar: dolaylı ışık, güneş huzmeli hava, hareket izi, yumuşak arka plan.
func quality(level: int) -> void:
	super(level)
	if not Quality.advanced() or level == 0:
		return
	RenderingServer.camera_attributes_set_dof_blur_quality(RenderingServer.DOF_BLUR_QUALITY_HIGH if level == 2 else RenderingServer.DOF_BLUR_QUALITY_MEDIUM, true)
	RenderingServer.camera_attributes_set_dof_blur_bokeh_shape(RenderingServer.DOF_BOKEH_CIRCLE)
	env.ssao_intensity = 2.2
	if camera.compositor == null:
		var c := Compositor.new()
		c.compositor_effects = [Blur.new()] as Array[CompositorEffect]
		camera.compositor = c


## Odak: near..far metre arası keskin (0 = kapalı).
func _focus(near: float, far: float, soft: float = 0.06) -> void:
	var a: CameraAttributesPractical = camera.attributes
	a.dof_blur_near_enabled = near > 0.0
	a.dof_blur_near_distance = near
	a.dof_blur_near_transition = near * 0.6
	a.dof_blur_far_enabled = far > 0.0
	a.dof_blur_far_distance = far
	a.dof_blur_far_transition = far * 1.2
	a.dof_blur_amount = soft


## Tepedeki sıra.
func _line_up() -> void:
	for i in _riders.size():
		var h: Horse = _riders[i][0]
		h.position = Vector3([0.0, 5.2, -4.6, 9.4, -9.8, 14.6, -15.4, 20.5, -21.0][i], 0, RIDGE - 13.0 - 1.2 * (i % 3) - 0.35 * absf(i - 4))
		h.rotation.y = 0.0
		_stand(h)


func _stand(h: Horse) -> void:
	h.position.y = _height(h.position.x, h.position.z)


## Atı ileri sürer (yüzünün baktığı yöne).
func _go(h: Horse, v: float) -> void:
	h.speed = v
	h.position += h.global_basis.z.normalized() * v * delta
	_stand(h)


## Silah eli ve silah, binicinin gövdesiyle birlikte gider.
func _arms() -> void:
	for a: Array in _riders:
		var h: Horse = a[0]
		(a[2] as Node3D).visible = h.visible
		if not h.visible:
			continue
		var b: Transform3D = h.rider.global_transform
		var at: Vector3 = b * (a[3] as Vector3)
		var dir: Vector3 = (b.basis * (a[4] as Vector3)).normalized()
		var arm: Lean = a[1]
		arm.right = at
		arm.rod_right = dir
		var x: Vector3 = (-b.basis.z.normalized() - dir * (-b.basis.z.normalized()).dot(dir)).normalized()
		(a[2] as Node3D).global_transform = Transform3D(Basis(x, dir, x.cross(dir)), at)


func _only(who: Array) -> void:
	for i in _riders.size():
		(_riders[i][0] as Horse).visible = i in who


## Bir çekim: sec saniye boyunca her karede each(geçen, 0..1).
func _cut(sec: float, each: Callable) -> void:
	var t0: float = t
	while t - t0 < sec:
		each.call(t - t0, (t - t0) / sec)
		_arms()
		await tick


func _shake(s: float, k: float) -> Vector3:
	return Vector3(sin(s * 31.0) + 0.6 * sin(s * 47.0), sin(s * 37.0 + 1.0) + 0.5 * sin(s * 59.0), 0) * k


## Kamera hiçbir çekimde toprağın altına giremez.
func shot(from: Vector3, to: Vector3, fov: float = 46.0) -> void:
	from.y = maxf(from.y, _height(from.x, from.z) + 0.28)
	super(from, to, fov)


func _flee(f: Folk, to: Vector3, v: float) -> void:
	var w: Vector3 = (to - f.position) * Vector3(1, 0, 1)
	f.speed = v
	if w.length() > 0.2:
		f.position += w.normalized() * v * delta
		f.rotation.y = lerp_angle(f.rotation.y, atan2(w.x, w.z), 1.0 - exp(-7.0 * delta))


func _process(dt: float) -> void:
	for b: Beast in _sheep:
		if b.visible:
			b.live(dt, Vector3(0, 0, 90), false)
	super(dt)


func play() -> void:
	music("hikaye")
	d.hud.fade(0.0, 1.2)
	await _calm()
	music("")
	await _ridge()
	music("savas")
	await _charge()
	await _inside()
	await fade(1.0, 0.12)
	_night()
	d.hud.fade(0.0, 0.25)
	await _smoke_and_bow()
	await _leader()
	await _sign()


func _calm() -> void:                                   # 1. sakin oba, koyunlar, akşam güneşi
	await _cut(4.8, func(s: float, k: float) -> void:
		shot(Vector3(2.6 - 1.0 * k, 1.15 + 0.10 * k, -2.6 - 0.9 * k), Vector3(0.0, 1.15, -18.0), 44.0)
		_flee(_crowd[3], Vector3(-4.0, 0, -14.6), 1.1)
		_flee(_crowd[2], Vector3(3.4, 0, -6.0), 2.9 if s > 0.6 else 0.0))


func _ridge() -> void:                                  # 2. tepede birer birer beliren atlılar
	sfx("ugultu", -6.0, 0.7)
	await _cut(5.0, func(s: float, k: float) -> void:
		shot(Vector3(1.0, 1.9, -14.0), Vector3(0.6, _height(0, RIDGE) + 1.6, RIDGE), 9.0 - 0.8 * k)
		for i in _riders.size():
			var h: Horse = _riders[i][0]
			var late: float = 0.16 * i
			_go(h, 3.6 if s > late and h.position.z < RIDGE - 2.2 - 0.8 * (i % 3) else 0.0)
			_riders[i][3] = Vector3(-0.44, 0.95, 0.16)
			_riders[i][4] = Vector3(-0.10, 0.9, 0.3))
	sfx("charge_full", -4.0, 0.7)


func _charge() -> void:
	for i in 9:                                         # 3. yere yakın nallar ve toz
		var h: Horse = _riders[i][0]
		h.position = Vector3([-27.3, -29.4, -25.6, -31.0, -27.8, -24.2, -30.0, -26.4, -32.0][i], 0, -62.0 - [0.0, 3.5, 5.0, 7.5, 10.5, 12.0, 15.0, 17.0, 20.0][i])
		h.hoof_db = -10.0 if i < 4 else -100.0
		_riders[i][3] = Vector3(-0.50, 1.10, 0.05)
		_riders[i][4] = Vector3(-0.5, 0.75, -0.15)
	var dust: GPUParticles3D = smoke(Vector3(-28.0, 0.3, -50.0), 2.2, Color(0.70, 0.44, 0.27, 0.30), 0.9, 40)
	(dust.process_material as ParticleProcessMaterial).emission_sphere_radius = 3.5
	await _cut(2.3, func(s: float, _k: float) -> void:
		shot(Vector3(-26.4, 0.42, -46.0) + _shake(s, 0.012), Vector3(-28.2, 1.05, -56.0), 40.0)
		for a: Array in _riders:
			_go(a[0], 10.5))
	for i in 9:                                         # 4. önderin ardından obaya iniş
		(_riders[i][0] as Horse).position = Vector3([0.6, 3.4, -3.0, 5.8, -5.6, 8.8, -8.4, 2.0, -1.6][i], 0, -88.0 - [0.0, 3.0, 4.0, 6.5, 7.5, 11.0, 12.0, 16.0, 19.0][i])
	await _cut(3.0, func(s: float, _k: float) -> void:
		for a: Array in _riders:
			_go(a[0], 10.0)
		_riders[0][3] = Vector3(-0.40, lerpf(1.1, 1.72, smoothstep(0.5, 1.2, s)), 0.10)
		_riders[0][4] = Vector3(-0.15, 0.8, lerpf(-0.2, 0.75, smoothstep(0.5, 1.4, s)))
		var h: Vector3 = (_riders[0][0] as Horse).position
		var eye: Vector3 = h + Vector3(1.3, 0, -6.6)            # kamera yamacı izler, hep toprağın üstünde kalır
		eye.y = maxf(h.y, _height(eye.x, eye.z)) + 2.7
		shot(eye + _shake(s, 0.016), Vector3(h.x - 0.6, lerpf(h.y, _height(h.x, h.z + 14.0), 0.6) + 1.7, h.z + 14.0), 50.0))
	await _mask(2.0, Vector3(0.62, 0.04, 2.6), 10.0)          # 5. demir maske


## Önderin maskesine yakın plan; at v hızıyla koşar.
func _mask(sec: float, from: Vector3, v: float) -> void:
	_only([0, 1, 2] if v > 3.0 else [0])
	_focus(0.0, 3.6, 0.14)
	var rim := SpotLight3D.new()                         # demirin kabartmasını yandan yalayan ışık
	rim.light_color = Color(1.0, 0.66, 0.40)
	rim.light_energy = 5.0
	rim.spot_range = 4.0
	rim.spot_angle = 24.0
	add_child(rim)
	await _cut(sec, func(s: float, k: float) -> void:
		for i in 3:
			_go(_riders[i][0], v)
		var h: Horse = _riders[0][0]
		h.rider.look.target = h.global_position + h.global_basis * Vector3(0.1, 2.2, 9.0)
		var head: Vector3 = h.rider.head_point()
		rim.look_at_from_position(head + h.global_basis * Vector3(-1.5 * signf(from.x), 0.35, 1.3), head)
		shot(head + h.global_basis * (from * (1.0 - 0.10 * k)) + _shake(s, 0.002 * v * 0.2), head + Vector3(0, 0.03, 0), 15.0))
	rim.queue_free()
	_focus(0.0, 0.0)


func _inside() -> void:
	_only([])
	var run: Array = [Vector3(-1.5, 0, 6.0), Vector3(3.5, 0, 7.0), Vector3(0.6, 0, 6.5), Vector3(5.0, 0, 5.0), Vector3(-5.0, 0, 5.0), Vector3(1.8, 0, 7.0)]
	_crowd[3].walk = "yuru"
	_crowd[3].idle = "dur"
	for f: Folk in _crowd:
		f.look.target = Vector3(0, 6.0, -80.0)
	sfx("hit_heavy", -8.0, 0.5)
	await _cut(1.9, func(s: float, k: float) -> void:                        # 6. başlar kuzeye döner, koşu başlar
		shot(Vector3(0.3, 1.35, -8.4), Vector3(-0.4, 1.35, -14.0), 40.0 - 4.0 * k)
		for i in _crowd.size():
			if s > 0.75 + 0.07 * i:
				_crowd[i].look.target = Vector3.INF
				_flee(_crowd[i], run[i], 3.6))
	_only([0, 1, 2, 4, 5, 6, 7])
	for i in 9:
		(_riders[i][0] as Horse).position = Vector3([0.2, 3.0, -2.8, 9.0, 6.0, -5.6, 1.8, -1.6, 8.0][i], 0, -34.0 - [0.0, 2.5, 4.0, 0.0, 7.0, 8.0, 11.0, 13.0, 15.0][i])
	smoke(Vector3(0, 0.4, -26.0), 3.0, Color(0.66, 0.40, 0.24, 0.32), 1.0, 40)
	await _cut(2.6, func(s: float, _k: float) -> void:                       # 7. çadırların arasından dalarlar
		shot(Vector3(1.15, 0.55, -13.0) + _shake(s, 0.016), Vector3(0.0, 1.55, -26.0), 46.0)
		for i in _riders.size():
			_riders[i][3] = Vector3(-0.42, 1.60, 0.15)
			_riders[i][4] = Vector3(-0.25, 0.85, 0.35)
			_go(_riders[i][0], 9.5)
		for i in _crowd.size():
			_flee(_crowd[i], run[i] + Vector3(0, 0, 12), 3.6))
	_only([3])                                                              # 8. meşale çadırın tepesine
	var h: Horse = _riders[3][0]
	var tent: Vector3 = YURTS[2][0]
	h.position = Vector3(6.3, 0, -16.0)
	h.rotation.y = 0.12
	var brand: Node3D = _riders[3][2]
	var fly: Array = [Vector3.ZERO]
	var caught: Array[MeshInstance3D] = []
	for i in 6:
		var f: MeshInstance3D = _flame_of(1.9)
		add_child(f)
		f.position = tent + Vector3(-1.7 + 0.45 * sin(i * 2.2), 2.35 + 0.16 * (i % 3), -0.9 + 0.5 * i)
		f.set_instance_shader_parameter("sira", float(i) * 2.0)
		f.visible = false
		caught.append(f)
	_spot.position = tent + Vector3(-3.0, 3.2, 0.4)
	_spot.light_energy = 0.0
	_spot.visible = true
	await _cut(2.5, func(s: float, _k: float) -> void:
		shot(Vector3(3.2, 1.25, -1.2), Vector3(8.6, 2.0, -7.6), 50.0)
		_go(h, 7.0)
		_riders[3][3] = Vector3(-0.30 + 0.1 * s, 1.35 + 0.5 * smoothstep(0.1, 0.7, s), -0.15 + 0.6 * smoothstep(0.55, 0.85, s))
		_riders[3][4] = Vector3(0.1, 1.0, -0.4 + 1.4 * smoothstep(0.5, 0.85, s))
		if s < 0.85:
			fly[0] = h.rider.global_transform * (_riders[3][3] as Vector3)
			return
		var q: float = clampf((s - 0.85) / 0.55, 0.0, 1.0)
		_riders[3][2] = Node3D.new() if _riders[3][2] == brand else _riders[3][2]
		brand.global_position = (fly[0] as Vector3).lerp(tent + Vector3(-1.5, 2.5, 0.2), q) + Vector3.UP * 1.4 * sin(PI * q)
		brand.global_basis = Basis(Vector3(0.3, 0.2, 1.0).normalized(), q * 9.0)
		for i in caught.size():
			var g: float = clampf((s - 1.38 - 0.07 * i) / 0.5, 0.0, 1.0)
			caught[i].visible = g > 0.0
			caught[i].scale = Vector3.ONE * maxf(0.05, g)
		_spot.light_energy = 7.0 * smoothstep(1.35, 2.0, s))
	for f: MeshInstance3D in caught:
		f.queue_free()
	brand.visible = false


func _smoke_and_bow() -> void:
	sound("ates", -4.0)
	_only([1, 2, 5])
	for i in 3:
		var h: Horse = _riders[[1, 2, 5][i]][0]
		h.position = Vector3([-10.0, 12.0, -17.0][i], 0, [-20.0, -24.0, -28.0][i])
		h.rotation.y = [PI * 0.5, -PI * 0.5, PI * 0.5][i]
	for i in _crowd.size():
		_crowd[i].position = Vector3(-4.0 + 2.1 * i, 0, -21.0 - 1.6 * (i % 3))
		_crowd[i].look.target = Vector3.INF
	_spot.position = Vector3(0, 1.5, -38.0)
	_spot.light_energy = 9.0
	_spot.omni_range = 16.0
	await _cut(3.8, func(s: float, _k: float) -> void:                       # 9. dumanın içinden kılıçlı atlılar, kaçan insanlar
		shot(Vector3(0.6 - 0.2 * s, 1.25, -9.5) + _shake(s, 0.006), Vector3(0.0, 1.7, -28.0), 34.0)
		for i: int in [1, 2, 5]:
			_riders[i][3] = Vector3(-0.50, 1.55 + 0.1 * sin(s * 5.0 + i), 0.30)
			_riders[i][4] = Vector3(-0.35, 0.75 - 0.5 * smoothstep(1.2, 2.0, s), 0.65)
			_go(_riders[i][0], 7.8)
		for i in _crowd.size():
			_flee(_crowd[i], _crowd[i].position + Vector3(0.9 * sin(i * 2.0), 0, 3.0), 3.5))
	for f: Folk in _crowd:
		f.visible = false
	_only([])
	for b: Beast in _sheep:
		b.visible = false
	_umay.visible = true                                                     # 10. Umay yayını gerer
	_umay.position = Vector3(1.4, 0, -20.0)
	var to: Vector3 = Vector3(-0.6, 2.2, -34.0)
	_aim.aim = (to - _umay.position - Vector3(0, 1.45, 0)).normalized()
	_umay.rotation.y = Archer.stance(_aim.aim)
	_spot.position = Vector3(2.1, 1.9, -23.6)
	_spot.light_energy = 3.4
	_spot.omni_range = 7.0
	if _umay.face:
		_umay.face.mood("cat", 0.9)
	_focus(0.0, 3.4, 0.11)
	await _cut(3.0, func(s: float, k: float) -> void:
		_aim.pull = smoothstep(0.1, 1.6, s) if s < 2.25 else 0.0
		_aim.gone = smoothstep(2.25, 2.40, s)
		if s >= 2.25 and _nock.visible:
			_nock.visible = false
			hand(_umay, "R", "acik")
			sfx("ok", -2.0)
		shot(Vector3(2.62 - 0.10 * k, 1.50, -22.75), Vector3(1.30, 1.46, -20.50), 22.0 - 2.0 * k))
	_umay.visible = false
	_focus(0.0, 0.0)


func _leader() -> void:                                 # 11. yanan kafeslerin arasından ağır ağır gelen önder
	_gate.visible = true
	_haze[-3].visible = false                            # önderin önündeki duman çekilir
	_haze[-4].visible = false
	_only([0, 1, 2])
	for i in 3:
		var h: Horse = _riders[i][0]
		h.position = Vector3([0.0, 1.5, -1.6][i], 0, [-33.0, -37.0, -38.5][i])
		h.rotation.y = 0.0
		h.hoof_db = -8.0 if i == 0 else -100.0
		_riders[i][3] = Vector3(-0.44, 0.86, 0.14)
		_riders[i][4] = Vector3(-0.30, -0.55, 0.75)
	_spot.position = Vector3(0, 2.6, -25.0)
	_spot.light_energy = 3.0
	_spot.omni_range = 8.0
	await _cut(4.8, func(s: float, k: float) -> void:
		shot(Vector3(0.25, 0.80, -15.5), Vector3(0.0, 1.62, -30.0), 27.0 - 3.0 * k)
		for i in 3:
			_go(_riders[i][0], 1.35))
	_spot.position = (_riders[0][0] as Horse).position + Vector3(-1.5, 2.2, 1.6)
	_spot.light_energy = 2.6
	await _mask(2.2, Vector3(-0.5, 0.02, 2.5), 0.0)
	_gate.visible = false


func _sign() -> void:                                   # 12. bıçak düşer, kırılır; demir tamga toprağa çakılır
	_only([])
	_knife.visible = true
	_focus(0.0, 2.2, 0.08)
	_spot.position = KNIFE + Vector3(1.6, 1.1, 0.8)
	_spot.light_energy = 2.4
	_spot.omni_range = 5.0
	var lie: Transform3D = _knife.transform
	var tip: Transform3D = _tip.transform
	var iron: Transform3D = _tamga.transform
	var did: Array = [false, false]
	var dirt: GPUParticles3D = smoke(_tamga.position + Vector3.UP * 0.05, 0.5, Color(0.42, 0.25, 0.16, 0.5), 0.7, 14)
	dirt.emitting = false
	dirt.preprocess = 0.0
	dirt.one_shot = true
	dirt.explosiveness = 0.95
	dirt.lifetime = 1.4
	await _cut(3.6, func(s: float, k: float) -> void:
		var q: float = clampf(s / 0.42, 0.0, 1.0)
		_knife.position = lie.origin + Vector3(-0.10, 1.15, 0.05) * (1.0 - q * q) + Vector3.UP * 0.07 * absf(sin(PI * clampf((s - 0.42) / 0.22, 0.0, 1.0)))
		_knife.basis = lie.basis * Basis(Vector3(0.4, 0.2, 1.0).normalized(), 7.0 * (1.0 - q))
		if s > 0.42:
			if not did[0]:
				did[0] = true
				_tip.visible = true
				sfx("guard_break", -6.0, 1.5)
			var w: float = clampf((s - 0.42) / 0.30, 0.0, 1.0)
			_tip.transform = tip
			_tip.position = lie.origin.lerp(tip.origin, w) + Vector3.UP * 0.16 * sin(PI * w)
			_tip.rotate_y(8.0 * (1.0 - w))
		if s > 1.55:
			var w: float = clampf((s - 1.55) / 0.13, 0.0, 1.0)
			_tamga.visible = true
			_tamga.transform = iron
			_tamga.position += iron.basis.y * 1.3 * (1.0 - w)
			if w >= 1.0 and not did[1]:
				did[1] = true
				for c: MeshInstance3D in _clods:
					c.visible = true
				dirt.emitting = true
				sfx("knockdown", 0.0, 0.7)
				music("")
		var jolt: float = 0.02 * exp(-9.0 * maxf(0.0, s - 1.68)) if s > 1.68 else 0.0
		shot(KNIFE + Vector3(0.30, 0.46 + 0.04 * k, 1.25) + _shake(s, jolt), KNIFE + Vector3(0.32, 0.17, -0.15), 42.0))
	await fade(1.0, 0.5)
	await wait(0.5)
