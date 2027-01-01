extends "res://scripts/world/opening/tent_things.gd"
## 1. Kırık hatıra: Kut Arenası'nda zırhlı biri; kara duman içinden çıkar. Yüzler görünmez. Son söz yarıda kesilir.
## Gizli yol açıksa (Künay'lı hâl) kamera zırhlının arkasındadır ve gök kızıldır.

const DRUM := 7.2

const Pusat := preload("res://scripts/world/pusat_model.gd")
const Figure := preload("res://scripts/world/opening/zirhli.gd")
const Trim := preload("res://scripts/world/opening/davul_susu.gd")

var lord: Node3D
var sword: Pusat
var woman: Node3D
var _walk: float = 0.0
var _tiles: Dictionary = {}


func build() -> void:
	var red: bool = d.secret
	sky(Color(0.05, 0.05, 0.13) if not red else Color(0.16, 0.03, 0.03), Color(0.24, 0.21, 0.38) if not red else Color(0.42, 0.10, 0.07), Color(0.58, 0.45, 0.50) if not red else Color(0.70, 0.22, 0.12),
		Vector3(-0.3, 0.55, -0.7), Color(0.55, 0.60, 1.0) if not red else Color(1.0, 0.45, 0.30), 1.5, Color(0.40, 0.40, 0.62), 0.60)
	env.sky.sky_material.set_shader_parameter("dag_boy", 0.0)
	fog(Color(0.20, 0.18, 0.32), 0.010)
	if red:
		clouds(Vector3(0.05, 0.010, 0.012), Vector3(0.55, 0.10, 0.05), Vector3(0.40, 0.08, 0.04), Vector3.ZERO, Vector3(0.10, 0.03, 0.03))
	else:
		clouds(Vector3(0.050, 0.050, 0.105), Vector3(0.46, 0.38, 0.46), Vector3(0.10, 0.11, 0.20), Vector3.ZERO, Vector3(0.10, 0.10, 0.18))
	env.adjustment_enabled = true
	env.adjustment_saturation = 0.65
	_skin()
	_edge()
	_abyss(red)
	for i in 7:                                      # yedi sancak yerde
		var a: float = 0.35 + i * TAU / 7.0
		_fallen(Vector3(sin(a) * (4.6 + 0.6 * (i % 3)), 0.03, cos(a) * (4.3 + 0.6 * (i % 2))), a * 1.7, i)
	lord = Node3D.new()
	lord.position = Vector3(0, 0, -2.2)
	lord.scale = Vector3.ONE * 1.42
	add_child(lord)
	var hand := Vector3(-0.445, 0.93, 0.170)
	var down := Vector3(-0.24, -0.86, 0.36).normalized()          # namlu dışa ve öne eğik durur, yüzü kameraya döner
	var side: Vector3 = (-down).cross(Vector3.BACK).normalized()
	var suit := Figure.new()
	lord.add_child(suit)
	suit.armored(hand, -down)
	_wisps(Vector3(0, 0.75, -0.85), lord)
	woman = Node3D.new()
	woman.position = Vector3(0.25, 0, 6.0)
	woman.rotation.y = PI
	add_child(woman)
	var her := Figure.new()
	woman.add_child(her)
	her.lady()
	sword = Pusat.new()
	sword.transform = Transform3D(Basis(side, -down, side.cross(-down)).scaled(Vector3.ONE * 1.12), hand + down * 0.085)
	lord.add_child(sword)
	sword.build()
	sword.shine(1.7)
	var glow := OmniLight3D.new()
	glow.position = Vector3(-0.75, 0.55, 0.75)
	glow.light_color = Color(1.0, 0.70, 0.34)
	glow.light_energy = 1.5
	glow.omni_range = 4.0
	lord.add_child(glow)
	for k: Array in [[Vector3(-3.4, 3.6, -5.2), 7.0], [Vector3(3.6, 3.4, -5.0), 5.0], [Vector3(3.4, 3.2, 3.0), 2.4], [Vector3(-3.2, 3.4, 7.0), 2.2], [Vector3(-1.5, 2.6, 1.6), 3.2], [Vector3(-1.9, 2.4, 9.0), 2.0]]:     # siluetleri ayıran soğuk kenar ışığı
		var rim := OmniLight3D.new()
		rim.position = k[0]
		rim.light_color = Color(0.62, 0.68, 1.0) if not red else Color(1.0, 0.48, 0.34)
		rim.light_energy = k[1] * 0.8
		rim.omni_range = 7.5
		add_child(rim)
	sound("ugultu", -14.0)


## Gergin deri: tek parça boyanmış yüzey; kenarda kasnağın üstünden aşağı döner, ucu yırtıktır.
func _skin() -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var nu: int = 180
	var rings: Array = [0.0, 0.12, 0.25, 0.4, 0.55, 0.7, 0.82, 0.90, 0.95, 0.98, 1.0, 1.012, 1.018, 1.020, 1.021, 1.022]
	for j in rings.size():
		for i in nu + 1:
			var a: float = i * TAU / nu
			var q: float = rings[j]
			var over: float = maxf(0.0, j - 10.0) / 5.0
			var y: float = 0.035 * sin(a * 5.0 + q * 7.0) * q * (1.0 - q) * 2.0 - 0.025 * pow(maxf(0.0, q - 0.93) / 0.07, 2.0) * float(j <= 10)
			if j > 10:
				y = -0.025 - 0.34 * over - over * over * (0.10 * absf(sin(a * 31.0)) + 0.13 * absf(sin(a * 12.0 + 1.0)))
			var far: float = DRUM * q + 0.03 * sin(a * 36.0) * over
			st.set_uv(Vector2(sin(a), cos(a)) * minf(q, 1.0) * (0.499 - 0.03 * over) + Vector2(0.5, 0.5))
			st.add_vertex(Vector3(sin(a) * far, y, cos(a) * far))
	for j in rings.size() - 1:
		for i in nu:
			var a: int = j * (nu + 1) + i
			for q: int in [a, a + nu + 1, a + 1, a + 1, a + nu + 1, a + nu + 2]:
				st.add_index(q)
	st.generate_normals()
	st.generate_tangents()
	var m := ShaderMaterial.new()
	m.shader = preload("res://assets/world/shaders/kut_zemini.gdshader")
	m.set_shader_parameter("doku", load("res://assets/world/tex/kut_derisi.webp"))
	m.set_shader_parameter("kabartma", load("res://assets/world/tex/kut_derisi_n.webp"))
	m.set_shader_parameter("ince", load("res://assets/world/tex/deri_n.webp"))
	m.set_shader_parameter("ton", Vector3(0.62, 0.52, 0.45))
	_mesh(st.commit(), m, Vector3.ZERO)


## Davulun gövdesi: tahta kasnak, halat kuşaklar, çapraz germe ipleri, sarkan boy örtüleri, madalyonlar ve püsküller.
func _edge() -> void:
	var body := CylinderMesh.new()
	body.top_radius = DRUM * 0.995
	body.bottom_radius = DRUM * 0.90
	body.height = 3.2
	body.radial_segments = 96
	body.cap_top = false
	_mesh(body, _mat("ahsap", Vector3(30, 2, 1), Color(0.34, 0.28, 0.27)), Vector3(0, -1.66, 0))
	var rope: StandardMaterial3D = _mat("deri", Vector3.ONE, Color(0.50, 0.40, 0.33))
	var trim := Trim.new()
	add_child(trim)
	trim.drum(DRUM, rope, _mat("altin", Vector3.ONE * 4.0, Color(0.42, 0.34, 0.26)), _mat("demir", Vector3.ONE, Color(0.32, 0.30, 0.34)))
	for i in 24:
		var a: float = (i + 0.5) * TAU / 24.0
		_sheet(func(u: float, v: float) -> Vector3:
			var b: float = a + (u - 0.5) * 0.17
			var r: float = DRUM + 0.09 - 0.20 * v + 0.05 * sin(u * 14.0 + i) * v
			return Vector3(sin(b) * r, -0.20 - v * 1.7, cos(b) * r), 12, 10, _banner_cloth(i % 7), Vector2.ONE)


## Yırtık sancak bezi: 4x2 karoluk resimden biri; u yönü bezin ucudur.
func _banner_cloth(i: int) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	var im: Image = (load("res://assets/world/tex/sancak_yirtik.webp") as Texture2D).get_image()
	if im.is_compressed():
		im.decompress()
	var n: int = im.get_width() / 4
	var tile: Image = im.get_region(Rect2i((i % 4) * n, (i / 4) * n, n, n))
	tile.generate_mipmaps()
	if not _tiles.has(i):
		_tiles[i] = ImageTexture.create_from_image(tile)
	m.albedo_texture = _tiles[i]
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	m.alpha_scissor_threshold = 0.45
	m.normal_enabled = true
	m.normal_texture = load("res://assets/world/tex/keten_krem_n.webp")
	m.roughness = 0.9
	m.albedo_color = Color(0.50, 0.46, 0.48)
	return m


## Bulut denizi: altta koyu örtü, üstünde uzaktan yakına dizilmiş kabarık kümeler, aralarından çıkan sarp doruklar.
func _abyss(red: bool) -> void:
	var p := PlaneMesh.new()
	p.size = Vector2(900, 900)
	p.subdivide_width = 60
	p.subdivide_depth = 60
	var m := ShaderMaterial.new()
	m.shader = preload("res://assets/world/shaders/bulut_denizi.gdshader")
	m.set_shader_parameter("koyu", Color(0.13, 0.13, 0.22) if not red else Color(0.14, 0.03, 0.03))
	m.set_shader_parameter("acik", Color(0.36, 0.35, 0.50) if not red else Color(0.46, 0.15, 0.10))
	_mesh(p, m, Vector3(0, -9.0, 0)).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var haze: Color = Color(0.40, 0.37, 0.52) if not red else Color(0.52, 0.17, 0.11)
	var puff := ShaderMaterial.new()
	puff.shader = preload("res://assets/world/shaders/bulut_kume.gdshader")
	puff.set_shader_parameter("doku", load("res://assets/world/tex/bulut_kume.webp"))
	puff.set_shader_parameter("uzak", haze)
	puff.set_shader_parameter("isik", Color(0.80, 0.58, 0.46))
	puff.set_shader_parameter("dip", Color(0.10, 0.105, 0.21) if not red else Color(0.15, 0.03, 0.03))
	puff.set_shader_parameter("govde", Color(0.36, 0.38, 0.62) if not red else Color(0.62, 0.20, 0.13))
	if red:
		puff.set_shader_parameter("isik", Color(1.0, 0.50, 0.24))
	for half: float in [-1.0, 1.0]:
		var spots: Array = []
		for i in 190:
			var far: float = 15.0 + 235.0 * pow((i + _rng.randf()) / 190.0, 1.7)
			var a: float = _rng.randf_range(-1.5, 1.5)
			spots.append([far, Vector3(sin(a) * far, 0, cos(a) * far * half)])
		spots.sort_custom(func(x: Array, y: Array) -> bool: return x[0] > y[0])       # saydamlar uzaktan yakına çizilir
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_custom_data = true
		var q := QuadMesh.new()
		mm.mesh = q
		mm.instance_count = spots.size()
		for i in spots.size():
			var wide: float = 10.0 + spots[i][0] * 0.25 + _rng.randf() * 9.0
			var at: Vector3 = spots[i][1]
			at.y = -7.2 + wide * 0.11 + _rng.randf_range(-0.6, 0.8)
			mm.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3(wide * 1.5, wide * 0.86, 1)), at))
			mm.set_instance_custom_data(i, Color(float(_rng.randi() % 4), _rng.randf(), _rng.randf(), _rng.randf()))
		var mi := MultiMeshInstance3D.new()
		mi.multimesh = mm
		mi.material_override = puff
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.custom_aabb = AABB(Vector3(-300, -20, -300), Vector3(600, 60, 600))
		mi.sorting_offset = -50.0
		add_child(mi)
	var stone := ShaderMaterial.new()
	stone.shader = preload("res://assets/world/shaders/doruk.gdshader")
	stone.set_shader_parameter("doku", load("res://assets/world/tex/kaya.webp"))
	stone.set_shader_parameter("kabartma", load("res://assets/world/tex/kaya_n.webp"))
	stone.set_shader_parameter("sis", haze * 0.72)
	if red:
		stone.set_shader_parameter("ton", Color(0.50, 0.34, 0.32))
	for k: Array in [[-25.0, -44.0, 1.95, 1], [-48.0, -72.0, 1.7, 2], [25.0, -40.0, 1.35, 3], [46.0, -66.0, 2.1, 2], [13.0, -96.0, 1.9, 1], [-13.0, -120.0, 2.2, 3], [84.0, -130.0, 3.0, 1], [-100.0, -140.0, 3.2, 3], [30.0, 40.0, 1.8, 1], [-32.0, 44.0, 2.0, 3], [8.0, 80.0, 2.2, 2]]:
		var rock: Node3D = (load("res://assets/world/yol/doruk_%d.glb" % k[3]) as PackedScene).instantiate()
		rock.position = Vector3(k[0], -10.0, k[1])
		rock.rotation.y = k[0] * 0.7
		rock.scale = Vector3.ONE * (k[2] as float)
		for mi: MeshInstance3D in rock.find_children("*", "MeshInstance3D", true, false):
			mi.material_override = stone
		add_child(rock)


## Zırhlıdan taşan kara duman: ortada yoğun karanlık, çevresinde kıvrılan dumanlar.
func _wisps(at: Vector3, parent: Node3D) -> void:
	smoke(at + Vector3(0, 0, -0.25), 1.25, Color(0.016, 0.014, 0.026, 0.42), 0.8, 44, parent)
	for k: Array in [[1.7, 1.2, 40, 0.90], [2.7, 0.8, 24, 0.75]]:
		var p: GPUParticles3D = smoke(at + Vector3(0, 0.1, 0.05), k[0], Color(0.012, 0.010, 0.020, k[3]), k[1], k[2], parent)
		var mat: StandardMaterial3D = (p.draw_pass_1 as QuadMesh).material
		mat.albedo_texture = load("res://assets/world/tex/duman_kivrim.webp")
		mat.particles_anim_h_frames = 2
		mat.particles_anim_v_frames = 2
		mat.particles_anim_loop = false
		var pm: ParticleProcessMaterial = p.process_material
		pm.anim_offset_min = 0.0
		pm.anim_offset_max = 1.0
		pm.angular_velocity_min = -14.0
		pm.angular_velocity_max = 14.0
		pm.spread = 55.0
		pm.emission_sphere_radius = 0.50
		pm.gravity = Vector3(0.10, 0.05, -0.10)          # duman arkaya savrulur, zırhı örtmez


## Yere düşmüş sancak: sargılı gönder, yırtık tamgalı bez, uzun at kılı tuğ, hilalli alem.
func _fallen(at: Vector3, yaw: float, who: int) -> void:
	var n := Node3D.new()
	n.position = at
	n.rotation.y = yaw
	add_child(n)
	var trim := Trim.new()
	n.add_child(trim)
	trim.pole(_mat("ahsap", Vector3(1, 4, 1), Color(0.42, 0.34, 0.32)), _mat("deri_koyu"), _mat("altin", Vector3.ONE * 4.0, Color(0.60, 0.50, 0.38)))
	_sheet(func(u: float, v: float) -> Vector3: return Vector3(0.10 + v * 0.95 + 0.05 * sin(u * 8.0), lerpf(0.060, 0.012, smoothstep(0.0, 0.12, u)) + (0.055 * absf(sin(u * 7.0 + v * 4.0)) + 0.035 * sin(v * 11.0) * sin(u * 5.0) + 0.02 * sin(u * 23.0 + v * 9.0)) * smoothstep(0.0, 0.15, u), u * 1.25 + 0.06 * sin(v * 10.0) * u), 34, 26, _banner_cloth(who), Vector2.ONE, n)
	trim.tail(Vector3(1.55, 0.09, 0), _horsehair(), who)


func _horsehair() -> StandardMaterial3D:
	var m: StandardMaterial3D = plain(Color(0.020, 0.017, 0.020), 0.75)
	m.metallic_specular = 0.25
	return m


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
