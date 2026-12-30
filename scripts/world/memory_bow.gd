extends "res://scripts/world/steppe_props.gd"
## Kayra'nın hatırası: ok yarışından sonra bozkırda gün batımı, Umay yayını gevşetir (hikâyedeki "Bir soru").
## Kamptan uzakta, perde kapalıyken kurulur; kamp `open` ile gösterir, `close` ile kapatıp siler. Kendi kamerası ve ışığı vardır.

const Quality := preload("res://scripts/world/world_quality.gd")
const Folk := preload("res://scripts/world/folk_body.gd")
const Horse := preload("res://scripts/world/horse_body.gd")
const TalkLight := preload("res://scripts/world/talk_light.gd")
const Campfire := preload("res://scripts/world/campfire.gd")
const LINES := [["Umay", "Bir gün seçmen gerekse... beni mi seçersin, doğruyu mu?"], ["Kayra", "İkisi ayrı mı?"], ["Umay", "Şimdilik değil."]]
const PLACE := Vector3(0, 0, 1600)          # kampın görüş alanının çok dışında
const SUN := Vector3(0.375, 0.105, -0.92)   # güneşin yönü: sağda, alçakta
const GRASS := 9000

var on: bool = false
var env: Environment
var sun: DirectionalLight3D
var camera: Camera3D
var umay: Folk
var kayra: Folk
var _pose: Pose
var _bow: Node3D
var _fingers := Node3D.new()              # sağ elin kirişi tuttuğu yer
var _grass: MultiMeshInstance3D
var _horses: Array[Horse] = []
var _banners: Array[Node3D] = []
var _light := TalkLight.new()
var _fill: OmniLight3D
var _wind: AudioStreamPlayer
var _veil: ShaderMaterial
var _level: int = 1
var _who: String = ""
var _line: int = 0
var _t: float = 0.0
var _all: float = 0.0


func _ready() -> void:
	position = PLACE
	_sky_and_light()
	_ground()
	_people()
	_target(Vector3(-2.15, 0, -0.75), 0.80)
	_yurt(Vector3(1.4, 0, -27.0), 3.1)
	_yurt(Vector3(13.5, 0, -23.0), 2.9)
	_banner(Vector3(4.3, 0, -9.5), 4.9)
	_banner(Vector3(5.6, 0, -25.5), 4.2)
	for d in [[-1.6, -17.0, 60.0, Color.WHITE], [2.6, -15.5, 115.0, Color(0.55, 0.47, 0.44)], [4.4, -17.5, 70.0, Color(1.7, 1.65, 1.6)], [8.6, -13.0, -100.0, Color(0.8, 0.7, 0.62)]]:
		_horse(d[0], d[1], d[2], d[3])
	camera = Camera3D.new()
	camera.near = 0.05
	camera.far = 420.0
	camera.environment = env
	camera.attributes = CameraAttributesPractical.new()
	add_child(camera)
	add_child(_light)
	_wind = AudioStreamPlayer.new()
	_wind.stream = Campfire.looped("ruzgar")
	_wind.volume_db = -20.0
	if AudioServer.get_bus_index("SFX") != -1:
		_wind.bus = "SFX"
	add_child(_wind)
	_curtain()
	_shot()
	_run(false)


func apply_quality(level: int, vp: Viewport) -> void:
	_level = level if Quality.advanced() else 0
	Quality.apply(level, env, sun, [], vp)
	env.fog_enabled = true
	env.volumetric_fog_enabled = false           # açık havada ince sis yeter
	env.ssr_enabled = false
	_grass.multimesh.visible_instance_count = [2600, 6500, GRASS][_level]
	for i in _horses.size():
		_horses[i].visible = i < [2, 4, 4][_level]
	_light.look(Color(1.0, 0.70, 0.44), Color(0.78, 0.66, 0.72), Color(1.0, 0.66, 0.34), Vector3(1.9, 0.9, 2.4), level)


## Hatırayı gösterir ya da gizler; gizliyken hiçbir şey işlemez.
func _run(yes: bool) -> void:
	on = yes
	visible = yes
	process_mode = Node.PROCESS_MODE_INHERIT if yes else Node.PROCESS_MODE_DISABLED


func open() -> void:
	_run(true)
	_t = 0.0
	_all = 0.0
	_who = ""
	_line = 0
	camera.current = true
	_wind.play()
	_veil.set_shader_parameter("kenar", 1.0)
	_shot()


func close() -> void:
	_run(false)
	camera.current = false
	_wind.stop()
	_veil.set_shader_parameter("kenar", 0.0)


## Altın aydınlık: 0 açık, 1 bütünüyle kaplı.
func veil(k: float) -> void:
	_veil.set_shader_parameter("altin", k)
	(_veil.get_meta("yuz") as CanvasItem).visible = k > 0.0 or on


func _curtain() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 3                              # konuşma kutusunun ve kara perdenin altında
	add_child(layer)
	_veil = ShaderMaterial.new()
	_veil.shader = preload("res://assets/world/shaders/ani_perde.gdshader")
	var r := ColorRect.new()
	r.set_anchors_preset(Control.PRESET_FULL_RECT)
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	r.material = _veil
	r.visible = false
	_veil.set_meta("yuz", r)
	layer.add_child(r)


# --- Yer ve ışık ---

func _sky_and_light() -> void:
	env = Environment.new()
	var sky := Sky.new()
	var sm := ShaderMaterial.new()
	sm.shader = preload("res://assets/world/shaders/ani_goku.gdshader")
	sky.sky_material = sm
	sky.radiance_size = Sky.RADIANCE_SIZE_64
	sky.process_mode = Sky.PROCESS_MODE_QUALITY
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.80, 0.66, 0.60)
	env.ambient_light_energy = 0.55
	env.tonemap_mode = Environment.TONE_MAPPER_AGX
	env.tonemap_exposure = 1.15
	env.glow_intensity = 0.7
	env.glow_bloom = 0.06
	env.glow_hdr_threshold = 1.0
	env.fog_light_color = Color(0.95, 0.62, 0.36)
	env.fog_sun_scatter = 0.25
	env.fog_density = 0.0042
	env.fog_sky_affect = 0.0
	env.ssao_radius = 0.8
	env.ssao_intensity = 1.6
	env.adjustment_enabled = true
	env.adjustment_saturation = 1.18
	env.adjustment_contrast = 1.05
	sun = DirectionalLight3D.new()
	sun.basis = Basis.looking_at(-SUN)
	sun.light_color = Color(1.0, 0.72, 0.42)
	sun.light_energy = 2.6
	sun.light_angular_distance = 0.6
	sun.shadow_enabled = true
	sun.shadow_blur = 1.6
	add_child(sun)
	_fill = OmniLight3D.new()                    # güneş arkada: yüzlere gökten dönen yumuşak ışık
	_fill.position = Vector3(-0.6, 2.3, 3.4)
	_fill.light_color = Color(1.0, 0.74, 0.52)
	_fill.light_energy = 2.4
	_fill.omni_range = 7.0
	_fill.light_specular = 0.2
	_fill.light_cull_mask = TalkLight.LAYER
	add_child(_fill)


func _height(x: float, z: float) -> float:
	var r: float = Vector2(x, z).length()
	return smoothstep(26.0, 110.0, r) * (2.2 * sin(x * 0.045 + 1.0) * cos(z * 0.036) + 1.4 * sin(x * 0.021 - z * 0.03) - 1.2) + smoothstep(4.0, 20.0, r) * 0.12 * sin(x * 0.5) * sin(z * 0.41)


func _ground() -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n: int = 72
	for j in n + 1:
		for i in n + 1:                          # yakında sık, uzakta seyrek
			var u: float = i / float(n) * 2.0 - 1.0
			var v: float = j / float(n)
			var x: float = 230.0 * u * absf(u)
			var z: float = 12.0 - 330.0 * v * v
			var k: float = 0.86 + 0.14 * sin(x * 0.19 + 2.0 * sin(z * 0.11)) * sin(z * 0.16)
			st.set_color(Color(k, k * lerpf(1.0, 0.94, k), k * 0.9))
			st.set_uv(Vector2(x, z) * 0.16)
			st.add_vertex(Vector3(x, _height(x, z), z))
	for j in n:
		for i in n:
			var a: int = j * (n + 1) + i
			for q in [a, a + n + 1, a + 1, a + 1, a + n + 1, a + n + 2]:
				st.add_index(q)
	st.generate_normals()
	st.generate_tangents()
	var m: StandardMaterial3D = _mat("toprak", Vector3.ONE, Color(1.05, 1.12, 0.62))
	m.metallic_specular = 0.0                    # alçak güneşte çıplak yerler parlamasın
	m.vertex_color_use_as_albedo = true
	_mesh(st.commit(), m, Vector3.ZERO).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_meadow()


func _meadow() -> void:
	var src: Node3D = Kit.make("yol/ot")
	var mesh: Mesh = (src.find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D).mesh
	src.free()
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://assets/world/shaders/ani_ot.gdshader")
	mat.set_shader_parameter("tex", load(Kit.TEX % "ot"))
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = mesh
	mm.instance_count = GRASS
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	for i in GRASS:                              # sıra karışık: düşük kalitede ilk parçası çizilir
		var d: float = 1.0 + 62.0 * pow(rng.randf(), 1.7)
		var a: float = rng.randf_range(-1.0, 1.0)
		var p := Vector3(d * a * 1.05, 0, 3.4 - d)
		var s: float = rng.randf_range(0.30, 0.62) * (1.0 + d * 0.022)
		if minf(Vector2(p.x + 0.72, p.z).length(), Vector2(p.x - 0.85, p.z + 0.35).length()) < 0.55:
			s *= 0.55                                # ayaklarının dibi ezilmiş
		p.y = _height(p.x, p.z) - 0.03
		mm.set_instance_transform(i, Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(s * 1.25, s, s * 1.25)), p))
		var k: float = rng.randf_range(0.75, 1.15)
		mm.set_instance_color(i, Color(k, k * rng.randf_range(0.86, 1.02), k * rng.randf_range(0.7, 1.0)))
	_grass = MultiMeshInstance3D.new()
	_grass.multimesh = mm
	_grass.material_override = mat
	_grass.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_grass)


# --- İnsanlar ve yay ---

func _people() -> void:
	umay = Folk.new()
	add_child(umay)
	umay.build("umay" if ResourceLoader.exists("res://assets/world/insan/umay.glb") else "kadin", "dinle")
	umay.position = Vector3(-0.72, 0, 0)
	umay.rotation.y = deg_to_rad(32)
	kayra = Folk.new()
	add_child(kayra)
	kayra.build("kayra", "dur")
	kayra.position = Vector3(0.85, 0, -0.35)
	kayra.rotation.y = deg_to_rad(-44)
	_unarm(kayra)
	_pose = Pose.new()
	umay.skeleton().add_child(_pose)
	_bow = _make_bow()
	umay.hold(_bow, "wrist_L", _pose.grip(umay.skeleton()))
	umay.hold(_fingers, "wrist_R", Transform3D(Basis(), _pose.fingers(umay.skeleton())))
	umay.look.target = _bow_point()
	kayra.look.target = _face(umay)


func _face(f: Folk) -> Vector3:
	return f.head_point()


func _bow_point() -> Vector3:
	return umay.global_transform * Vector3(0.30, 1.08, 0.95)


## Bu hatırada Pusat daha Kayra'nın değil: sırtındaki kılıcın üçgenleri çıkarılır.
func _unarm(f: Folk) -> void:
	var a := Vector3(-0.273, 1.711, -0.149)
	var d: Vector3 = (Vector3(0.180, 0.973, -0.107) - a).normalized()
	for mi: MeshInstance3D in f.find_children("*", "MeshInstance3D", true, false):
		var out := ArrayMesh.new()
		var mats: Array = []
		for s in mi.mesh.get_surface_count():
			var src: Material = mi.mesh.surface_get_material(s)
			var what: String = src.resource_name.get_slice(".", 0) if src else ""
			if what == "demir":                      # yalnızca kabza siperi
				continue
			var arr: Array = mi.mesh.surface_get_arrays(s)
			if what in ["deri", "altin"]:
				var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
				var idx: PackedInt32Array = arr[Mesh.ARRAY_INDEX]
				var keep := PackedInt32Array()
				for i in range(0, idx.size(), 3):
					var far: float = 0.0
					for q in 3:
						var p: Vector3 = v[idx[i + q]] - a
						far = maxf(far, (p - d * p.dot(d)).length())
					if far > 0.05:
						keep.append_array(idx.slice(i, i + 3))
				arr[Mesh.ARRAY_INDEX] = keep
			out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
			mats.append(mi.get_surface_override_material(s))
		mi.mesh = out
		for s in mats.size():
			mi.set_surface_override_material(s, mats[s])


## Tuğ: direk, çapraz kol, rüzgârda sallanan bez ve at kılı.
func _banner(at: Vector3, h: float) -> void:
	var n := Node3D.new()
	n.position = at + Vector3.UP * _height(at.x, at.z)
	add_child(n)
	var wood: StandardMaterial3D = _mat("ahsap", Vector3(1, 3, 1), Color(0.7, 0.62, 0.58))
	_rod(n, Vector3.ZERO, Vector3(0, h, 0), 0.055, 0.035, wood)
	_rod(n, Vector3(-0.42, h - 0.35, 0), Vector3(0.42, h - 0.35, 0), 0.022, 0.022, wood)
	_rod(n, Vector3(0, h, 0), Vector3(0, h + 0.34, 0), 0.055, 0.002, _mat("demir"))
	_rod(n, Vector3(0, h - 0.26, 0), Vector3(0, h - 0.02, 0), 0.10, 0.03, _mat("yun_kara"))
	var hang := Node3D.new()
	hang.position = Vector3(0, h - 0.36, 0)
	n.add_child(hang)
	_banners.append(hang)
	hang.add_child(_strip(-0.16, 0.44, 1.25, 0.0, _mat("kumas_kirmizi", Vector3(1, 1, 1), Color(0.8, 0.62, 0.55))))
	for d in [[-0.38, 0.07, 1.7, 1.0], [0.18, 0.08, 1.9, 2.1], [0.33, 0.07, 1.5, 3.4]]:
		hang.add_child(_strip(d[0], d[1], d[2], d[3], _mat("bag")))


## Rüzgârda hafif savrulmuş bez şerit.
func _strip(x: float, w: float, l: float, ph: float, mat: StandardMaterial3D) -> MeshInstance3D:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 13:
		var t: float = i / 12.0
		var o := Vector3(x + 0.35 * t * t * l, -l * t * (1.0 - 0.10 * t), 0.10 * t * sin(t * 7.0 + ph))
		for s in 2:
			st.set_uv(Vector2(s, t))
			st.add_vertex(o + Vector3(w * s * (1.0 - 0.25 * t), 0.02 * s * sin(t * 5.0), 0.03 * s * sin(t * 9.0 + ph)))
	for i in 12:
		for q in [i * 2, i * 2 + 1, i * 2 + 2, i * 2 + 1, i * 2 + 3, i * 2 + 2]:
			st.add_index(q)
	st.generate_normals()
	st.generate_tangents()
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	return _mesh(st.commit(), mat, Vector3.ZERO, false)


func _horse(x: float, z: float, yaw: float, coat: Color) -> void:
	var h := Horse.new()
	add_child(h)
	h.build("", coat)
	h.position = Vector3(x, _height(x, z), z)
	h.rotation.y = deg_to_rad(yaw)
	h.player.seek(randf() * h.player.current_animation_length, true)
	var g := Graze.new()
	g.phase = randf() * 20.0
	h.find_children("*", "Skeleton3D", true, false)[0].add_child(g)
	_horses.append(h)


# --- Akış ve kamera ---

## who: konuşan ("" = kimse); kamp her karede bildirir.
func speak(who: String) -> void:
	if who == _who:
		return
	_who = who
	_t = 0.0
	if who != "":
		_line += 1


func _process(delta: float) -> void:
	_t += delta
	_all += delta
	_pose.time = _all
	umay.talking = _who == "Umay"
	kayra.talking = _who == "Kayra"
	kayra.look.target = _face(umay)
	# Umay soruyu Kayra'ya bakmadan sorar; cevabı duyunca döner, sonunda gözünü yine kaçırır
	umay.look.target = _bow_point() if _line < 2 or (_line >= 3 and _t > 2.2) else _face(kayra)
	for i in _banners.size():
		_banners[i].rotation = Vector3(0.05 * sin(_all * 1.7 + i), 0, 0.06 * sin(_all * 1.1 + i * 2.0) + 0.04)
	_nock()
	_shot()


## Sağ el kirişin yanındaysa kiriş ele gelir; bırakınca düzelir.
func _nock() -> void:
	var p: Vector3 = _bow.global_transform.affine_inverse() * _fingers.global_position
	var held: bool = absf(p.y) < 0.30 and absf(p.z) < 0.14 and p.x < -BRACE + 0.02 and p.x > -0.62
	_pull(p if held else Vector3(-BRACE, 0, 0))


func _shot() -> void:
	var slow: float = minf(_t, 14.0)
	_light.off()
	var at: CameraAttributesPractical = camera.attributes
	at.dof_blur_far_enabled = _who != "" and _level > 0
	match _who:
		"Umay":
			_close(umay, 0.52, slow, 1.0)
		"Kayra":
			_close(kayra, -0.50, slow, 1.0)
		_:                                       # tablo gibi geniş çekim: ağır ağır yaklaşır
			_frame(Vector3(0.06 - slow * 0.02, 1.48, 3.15 - slow * 0.07), Vector3(0.08, 1.30, 0.0), 46.0)


## yaw: kameranın yönü (0 = güneye bakan yüz); arkada hep dağlar ve gün batımı kalır.
func _close(f: Folk, yaw: float, slow: float, key: float) -> void:
	var head: Vector3 = f.head_point() - Vector3(0, 0.02, 0)
	var out: Vector3 = Vector3.BACK.rotated(Vector3.UP, yaw)
	camera.look_at_from_position(head + out * (1.45 - slow * 0.012) + Vector3(0, 0.02, 0), head + Vector3(0, -0.15, 0))
	camera.fov = 38.0
	var at: CameraAttributesPractical = camera.attributes
	at.dof_blur_far_distance = 2.6
	at.dof_blur_far_transition = 9.0
	at.dof_blur_amount = 0.045
	_light.aim(_light.to_local(head), _light.to_local(camera.global_position), key)
	_light.snap()


func _frame(from: Vector3, to: Vector3, fov: float) -> void:
	camera.look_at_from_position(global_transform * from, global_transform * to)
	camera.fov = fov


## Umay'ın elleri: sol el yayı tutar, sağ el kirişi yavaşça bırakır.
class Pose extends "res://scripts/world/arm_reach.gd":
	var time: float = 0.0

	func _process_modification_with_delta(_delta: float) -> void:
		var sk: Skeleton3D = get_skeleton()
		if sk == null:
			return
		var draw: float = 1.0 - smoothstep(1.0, 7.0, time)
		var br: float = 0.006 * sin(time * 1.6)
		_reach(sk, "L", Vector3(0.25, 0.92 + br, 0.40), Vector3(0.5, -0.6, -0.5), Vector3(0.30, 0.92, 0.26))
		# sağ el kirişin ortasında: önce gergin, sonra kirişle birlikte geri gelir
		var string: Vector3 = sk.get_bone_global_pose(sk.find_bone("wrist_L")) * (grip(sk) * Vector3(-BRACE - 0.02 - 0.11 * draw, 0.03, 0.0))
		var elbow: Vector3 = sk.get_bone_global_pose(sk.find_bone("lowerarm01_R")).origin
		for i in 3:
			_reach(sk, "R", string - (string - elbow).normalized() * 0.115, Vector3(-0.7, -0.45, -0.35), Vector3(0.2, 0.9, 0.35))
			elbow = sk.get_bone_global_pose(sk.find_bone("lowerarm01_R")).origin


## Otlayan at: boynu yere iner, arada bir başını oynatır.
class Graze extends SkeletonModifier3D:
	const BONES := {"neck_001": 34.0, "neck_002": 22.0, "neck_003": 16.0, "neck_004": 10.0, "spine_006": 16.0}
	var phase: float = 0.0

	func _process_modification_with_delta(delta: float) -> void:
		var sk: Skeleton3D = get_skeleton()
		if sk == null:
			return
		phase += delta
		for n: String in BONES:
			var b: int = sk.find_bone(n)
			var g: Transform3D = sk.get_bone_global_pose(b)
			g.basis = Basis(Vector3.RIGHT, deg_to_rad(BONES[n] * (0.97 + 0.05 * sin(phase * 0.9)))) * g.basis
			sk.set_bone_global_pose(b, g)
