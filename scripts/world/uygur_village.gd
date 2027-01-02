extends Node3D
## Uygur köyü (3D yolculuğun ilk örneği): fenerli meydan, su kanalı, pazar ve arenanın kapısı.
## Yerleşim aşağıdaki tablolardadır: x sağa, y kuzeye (kapıya) metre; açı derece. Kuzey = Godot'ta -Z.

signal arena_entered

const Kit := preload("res://scripts/world/world_kit.gd")
const Quality := preload("res://scripts/world/world_quality.gd")
const Mirror := preload("res://scripts/world/water_mirror.gd")
const Walker := preload("res://scripts/world/world_walker.gd")
const Folk := preload("res://scripts/world/folk_body.gd")
const TalkLight := preload("res://scripts/world/talk_light.gd")
const Evening := preload("res://scripts/world/village_evening.gd")
const TalkBox := preload("res://scripts/world/talk_box.gd")
const Horse := preload("res://scripts/world/horse_body.gd")
const Journey := preload("res://scripts/world/journey.gd")
const Life := preload("res://scripts/world/village_life.gd")
const Company := preload("res://scripts/world/village_company.gd")
const Errand := preload("res://scripts/world/move_errand.gd")
const Raid := preload("res://scripts/world/raid_errand.gd")
const MENU := "res://scenes/main/main_menu.tscn"
const WARM := Color(1.0, 0.65, 0.36)

## model, x, y, açı, ölçek, çarpışma
const PLACES := [
	["zemin", 0, 0, 0, 1.0, "mesh"], ["kanal", 0, 0, 0, 1.0, "mesh"], ["kopru", 1.2, -4.0, 0, 1.0, "mesh"], ["daglar", 0, 0, 0, 1.0, ""],
	["kapi", 0.6, 13, 0, 1.0, "mesh"], ["sur", -8.1, 13.6, 0, 1.0, "mesh"], ["sur", -14.1, 13.6, 0, 1.0, "mesh"], ["sur", -20.1, 13.6, 0, 1.0, "mesh"],
	["sur", 9.3, 13.6, 0, 1.0, "mesh"], ["sur", 15.3, 13.6, 0, 1.0, "mesh"], ["sur", 21.3, 13.6, 0, 1.0, "mesh"],
	["kapi", 0.6, -21, 180, 1.0, "mesh"], ["sur", -8.1, -21.6, 180, 1.0, "mesh"], ["sur", -14.1, -21.6, 180, 1.0, "mesh"], ["sur", -20.1, -21.6, 180, 1.0, "mesh"],
	["sur", 9.3, -21.6, 180, 1.0, "mesh"], ["sur", 15.3, -21.6, 180, 1.0, "mesh"], ["sur", 21.3, -21.6, 180, 1.0, "mesh"],
	["ev", -13.2, 9.2, 90, 1.0, "mesh"], ["ev", -14.0, 3.9, 90, 1.12, "mesh"], ["ev", -13.4, -1.6, 90, 1.0, "mesh"], ["ev", -14.2, -7.2, 90, 1.15, "mesh"], ["ev", -13.3, -12.8, 90, 1.0, "mesh"], ["ev", -13.8, -18.0, 90, 1.05, "mesh"],
	["ev", 15.0, 9.0, -90, 1.1, "mesh"], ["ev", 14.4, 3.5, -90, 1.0, "mesh"], ["ev", 15.3, -2.0, -90, 1.15, "mesh"], ["ev", 14.5, -7.6, -90, 1.0, "mesh"], ["ev", 15.1, -13.2, -90, 1.1, "mesh"], ["ev", 14.4, -18.4, -90, 1.0, "mesh"],
	["tezgah_kirmizi", -5.6, 5.6, 58, 1.0, "mesh"], ["tezgah_mavi", -6.4, 0.6, 80, 1.0, "mesh"], ["tezgah_kirmizi", -6.2, -8.4, 96, 1.0, "mesh"],
	["tezgah_mavi", 7.6, 6.0, -60, 1.0, "mesh"], ["tezgah_kirmizi", 8.4, 1.0, -80, 1.0, "mesh"], ["tezgah_mavi", 8.3, -9.0, -98, 1.0, "mesh"],
	["kup", -4.0, 10.2, 20, 1.0, "mesh"], ["kup", -3.35, 10.8, 80, 0.7, "mesh"], ["kup", 5.3, 10.3, 0, 1.0, "mesh"], ["kup", -3.9, 2.6, 40, 0.75, "mesh"], ["kup", 5.6, 3.6, 130, 0.85, "mesh"], ["kup", 9.6, -5.2, 10, 1.0, "mesh"], ["kup", -9.6, -4.4, 60, 0.9, "mesh"], ["kup", -9.0, -3.7, 60, 0.6, "mesh"],
	["hali_kirmizi", -3.4, -0.9, 68, 1.0, ""], ["hali_mavi", 5.9, -1.2, -72, 1.0, ""], ["hali_mavi", -3.4, -7.6, 100, 1.0, ""],
	["kavak", -7.8, 10.4, 10, 1.0, ""], ["kavak", -10.0, 11.0, 200, 0.85, ""], ["kavak", 9.8, 10.8, 90, 1.05, ""], ["kavak", 11.6, 9.8, 300, 0.8, ""],
	["kavak", -9.6, -10.8, 50, 1.1, ""], ["kavak", 11.0, -4.6, 160, 1.0, ""], ["kavak", 10.6, -14.5, 250, 0.95, ""], ["kavak", -8.8, -16.6, 100, 0.9, ""],
]
## Fener direkleri: x, y, açı
const LAMPS := [[-2.2, 3.4, 0], [4.9, 6.6, 180], [4.6, -0.6, 180], [-2.4, -6.4, 0], [4.7, -11.0, 180], [-2.3, -15.0, 0]]
## Kapı, tezgâh ve pencere ışıkları: x, y, yükseklik, güç, menzil
const GLOWS := [
	[0.6, 10.9, 3.7, 1.6, 9.0], [-1.45, 10.6, 4.1, 0.9, 7.0], [2.65, 10.6, 4.1, 0.9, 7.0], [0.6, 11.9, 8.6, 0.8, 8.0], [0.6, 17.5, 3.2, 3.0, 14.0],
	[-5.0, 4.9, 1.7, 0.7, 4.5], [-5.6, -0.2, 1.7, 0.7, 4.5], [-5.4, -9.2, 1.7, 0.7, 4.5], [7.0, 5.1, 1.7, 0.7, 4.5], [7.6, 1.9, 1.7, 0.7, 4.5], [7.5, -8.2, 1.7, 0.7, 4.5],
	[0.6, -18.8, 3.7, 1.2, 9.0], [-10.4, 6.0, 2.2, 0.7, 6.0], [-10.4, -10.0, 2.2, 0.7, 6.0], [11.6, 6.0, 2.2, 0.7, 6.0], [11.6, -10.5, 2.2, 0.7, 6.0],
]
## Halk. clue = Bitig Er hakkında ipucu verir.
const FOLK := [
	{"id": "katip", "name": "Kâtip", "at": [3.6, 9.4], "yaw": 335, "model": "katip", "clue": "Bitig Er ilk vuruşu yapmaz. Bekler.",
		"lines": [["Kâtip", "Adın ne, yolcu? Bitig Er'in karşısına çıkan herkesi bu deftere yazarım."], ["Kayra", "Kayra. Kaçı kazandı?"], ["Kâtip", "Sayfanın o yanı boş. Çünkü hepsi önce saldırdı. O ise yalnızca bekledi."]]},
	{"id": "demirci", "name": "Demirci", "at": [6.2, -8.2], "yaw": 250, "model": "demirci", "idle": "is", "clue": "Bitig Er savunduktan hemen sonra vurur.",
		"lines": [["Demirci", "Bitig Er'in kılıcını ben bilerim. Ağzı hep aynı yerden körelir."], ["Kayra", "Neresinden?"], ["Demirci", "Savunduğu yerden. Darbeyi karşılar, sonra hiç beklemeden döner. Vurduysan orada durma."], ["Demirci", "Seninkinin pası da tuhaf. Silinmek istemiyor gibi."]]},
	{"id": "fenerci", "name": "Fener ustası", "at": [-3.3, -5.2], "yaw": 60, "model": "fenerci", "idle": "uzan",
		"lines": [["Fener ustası", "Her feneri bir yolcu için yakarız. Dönen söndürür."], ["Kayra", "Sönmeyenler?"], ["Fener ustası", "Onları da biz bekleriz."]]},
	{"id": "tuccar", "name": "Tüccar", "at": [-3.9, 5.3], "yaw": 100, "model": "tuccar", "clue": "Tam zamanında savunursan meydan sana puan yazar.",
		"lines": [["Tüccar", "İpek mi, haber mi? Bu akşam haber daha ucuz."], ["Kayra", "Haber."], ["Tüccar", "Bu meydanın töresi başkadır. Kılıcı tam zamanında karşılayan da puan alır. Bitig Er bunu herkesten iyi bilir."]]},
	{"id": "cocuk", "name": "Çocuk", "at": [2.6, -8.0], "yaw": 180, "model": "cocuk", "wander": 2.2,
		"lines": [["Çocuk", "Sen de mi dövüşeceksin? Kılıcın çok eski."], ["Kayra", "Eski olan daha çok şey görmüştür."], ["Çocuk", "O zaman ona sor. Belki kazanmayı biliyordur."]]},
]

var env: Environment
var life: Life
var company: Company                    # Serhan ve Efehan
var errand: Errand                      # keşif görevi: Yan Kayış
var raid: Raid                          # Serhan'ın önerdiği sığınak baskını
var moon: DirectionalLight3D
var lamps: Array = []
var mirror: Mirror
var player: Walker
var talk: TalkBox
var evening: Evening
var talk_light := TalkLight.new()
var folk: Array = []
var clues: Dictionary = {}
var _near: Dictionary = {}
var _speaking: Dictionary = {}
var _at_gate: bool = false
var _leaving: bool = false
var _parting: bool = false             # arenaya girmeden önceki vedalaşma
var _t: float = 0.0


static func at(x: float, y: float, h: float = 0.0) -> Vector3:
	return Vector3(x, h, -y)


func _ready() -> void:
	_sky_and_light()
	for p in PLACES:
		var n: Node3D = Kit.make(p[0], p[5])
		n.position = at(p[1], p[2])
		n.rotation.y = deg_to_rad(p[3])
		n.scale = Vector3.ONE * float(p[4])
		add_child(n)
		if p[0] == "kavak":
			_post(n.position, 0.22, 4.0)
		elif p[0] == "daglar":
			for mi: MeshInstance3D in n.find_children("*", "MeshInstance3D", true, false):
				mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_water()
	_lights()
	_city()
	_bounds()
	_bridge_ramp()
	_dust()
	_people()
	life = Life.new()
	add_child(life)
	life.build()
	for sp in life.solids():
		_post(sp[0], sp[1], 1.8)
	life.smith = folk.filter(func(f: Dictionary) -> bool: return f["def"]["id"] == "demirci")[0]["body"]
	player = Walker.new()
	player.position = at(-1.6, -17.2, 0.15)
	add_child(player)
	player.face(Vector3(0, 0, -1))
	company = Company.new()
	add_child(company)
	company.build(self)
	add_child(talk_light)
	talk = TalkBox.new()
	add_child(talk)
	talk.finished.connect(_talk_done)
	if Journey.helped:
		clues["kervanci"] = true            # yolda yardım edilen kervancının ipucu
	talk.clues(clues.size(), clue_total())
	_tied_horse()
	errand = Errand.new()
	add_child(errand)
	errand.build(self)
	raid = Raid.new()
	add_child(raid)
	raid.build(self)
	evening = Evening.new()
	add_child(evening)
	evening.build(self)
	if errand.restore():                    # 2D talimden dönüldü
		talk.clues(clues.size(), clue_total())
	else:
		talk.toast("Uygur köyü. Halkla konuş, Bitig Er hakkında ipucu topla. Sonra kuzey kapısından arenaya gir.")
	var probe := ReflectionProbe.new()          # ekran yansıması kapalıyken suyun göreceği hazır görüntü
	probe.position = at(1.2, -2.0, 1.4)
	probe.size = Vector3(40, 16, 48)
	probe.origin_offset = Vector3(0, 0.2, 0)
	probe.box_projection = true
	probe.ambient_mode = ReflectionProbe.AMBIENT_DISABLED
	probe.cull_mask = 0xFFFFF & ~Mirror.HIDDEN_LAYER
	add_child(probe)
	apply_quality()
	if DisplayServer.get_name() != "headless":
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	if get_node_or_null("/root/Sfx"):
		get_node("/root/Sfx").call("play_music", "hikaye")


func apply_quality(level: int = -1) -> void:
	var st: Node = get_node_or_null("/root/Settings")
	if level < 0:
		level = int(st.graphics) if st else Quality.DEFAULT
	Quality.apply(level, env, moon, lamps, get_viewport())
	env.ssr_enabled = false                    # suyun yansımasını ayna kamerası çiziyor
	mirror.apply_quality(level)
	talk_light.look(Color(1.0, 0.72, 0.48), Color(0.66, 0.70, 0.95), Color(0.60, 0.74, 1.0), Vector3(0.7, 0.55, 1.0), level)
	env.tonemap_exposure = 1.9 if level == 2 else 1.4       # Yüksek'te gölgeler koyulaşır: yüzler seçilsin


func clue_total() -> int:
	return FOLK.filter(func(f: Dictionary) -> bool: return f.has("clue")).size() + int(Journey.helped) + int(clues.has("tugcu"))


func _sky_and_light() -> void:
	env = Environment.new()
	var sky := Sky.new()
	var sm := ShaderMaterial.new()
	sm.shader = preload("res://assets/world/shaders/gece_goku.gdshader")
	sky.sky_material = sm
	sky.radiance_size = Sky.RADIANCE_SIZE_64
	sky.process_mode = Sky.PROCESS_MODE_QUALITY
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.36, 0.40, 0.68)
	env.ambient_light_energy = 0.42
	env.tonemap_mode = Environment.TONE_MAPPER_AGX
	env.tonemap_exposure = 1.25
	env.glow_intensity = 0.55
	env.glow_bloom = 0.04
	env.glow_hdr_threshold = 1.1
	env.fog_light_color = Color(0.30, 0.24, 0.34)
	env.fog_density = 0.006
	env.fog_sky_affect = 0.15
	env.fog_height = 0.9
	env.fog_height_density = 0.045
	env.volumetric_fog_density = 0.006
	env.volumetric_fog_albedo = Color(0.86, 0.82, 0.88)
	env.volumetric_fog_emission = Color(0.10, 0.09, 0.17)
	env.volumetric_fog_emission_energy = 0.15
	env.volumetric_fog_anisotropy = 0.35
	env.volumetric_fog_length = 70.0
	env.volumetric_fog_sky_affect = 0.25
	env.ssao_radius = 1.2
	env.ssao_intensity = 2.2
	env.ssil_intensity = 0.8
	env.adjustment_enabled = true
	env.adjustment_saturation = 1.08
	env.adjustment_contrast = 1.04
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	var mist := FogVolume.new()                 # yere ve suya çöken alçak sis (hacimli sis açıkken görünür)
	mist.size = Vector3(60, 3.2, 70)
	mist.position = at(0, -3, 0.9)
	var fm := FogMaterial.new()
	fm.density = 0.012
	fm.albedo = Color(0.85, 0.82, 0.92)
	fm.height_falloff = 1.1
	fm.edge_fade = 0.2
	mist.material = fm
	add_child(mist)
	moon = DirectionalLight3D.new()
	moon.rotation_degrees = Vector3(-38, 148, 0)
	moon.light_color = Color(0.55, 0.66, 1.0)
	moon.light_energy = 0.42
	moon.light_angular_distance = 0.6
	moon.light_volumetric_fog_energy = 0.8
	moon.shadow_enabled = true
	moon.shadow_blur = 1.4
	add_child(moon)


func _omni(pos: Vector3, energy: float, reach: float, shadow: bool) -> OmniLight3D:
	var l := OmniLight3D.new()
	l.position = pos
	l.light_color = WARM
	l.light_energy = energy
	l.omni_range = reach
	l.omni_attenuation = 1.25
	l.light_size = 0.12
	l.light_volumetric_fog_energy = 1.3
	l.distance_fade_enabled = true
	l.distance_fade_begin = 48.0
	l.distance_fade_length = 6.0               # gölge de bu mesafede söner
	l.distance_fade_shadow = 8.0               # köyde kartı en çok fener gölgeleri yoruyor: yalnız yakındakiler gölge yapar
	l.shadow_bias = 0.06
	l.set_meta("golge", shadow)
	l.set_meta("guc", energy)
	add_child(l)
	lamps.append(l)
	return l


func _lights() -> void:
	for p in LAMPS:
		var n: Node3D = Kit.make("fener_diregi")
		n.position = at(p[0], p[1])
		n.rotation.y = deg_to_rad(p[2])
		add_child(n)
		for mi: MeshInstance3D in n.find_children("*", "MeshInstance3D", true, false):
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF   # ışık fenerin içinde: kendi kağıdı gölge yapmasın
		_post(n.position, 0.25, 3.5)
		_omni(at(p[0] + (0.85 if p[2] == 0 else -0.85), p[1], 2.8), 2.4, 10.0, true)
	for g in GLOWS:
		_omni(at(g[0], g[1], g[2]), g[3], g[4], false)


func _water() -> void:
	var mi := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(4.4, 18.8)
	mi.mesh = pm
	mi.position = at(1.2, -3.0, -0.22)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var m := ShaderMaterial.new()
	m.shader = preload("res://assets/world/shaders/su.gdshader")
	mi.material_override = m
	add_child(mi)
	mirror = Mirror.new()
	add_child(mirror)
	mirror.build(mi, env)


## Surların ardındaki şehir: aynı ev modeli, ışıklı pencerelerle yamaca dizilir.
func _city() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 21
	for i in 44:
		var a: float = rng.randf_range(0.0, TAU)
		var r: float = rng.randf_range(31.0, 58.0)
		var x: float = sin(a) * r
		var y: float = cos(a) * r - 4.0
		var out: float = maxf(maxf(y - 21.0, -25.0 - y), absf(x) - 24.0)
		if out < 4.0:
			continue
		var n: Node3D = Kit.make("ev")
		n.position = at(x, y, minf(out * 0.34, 16.0) - 0.7)
		n.scale = Vector3(1, rng.randf_range(1.0, 1.5), 1) * rng.randf_range(1.0, 1.5)
		n.look_at_from_position(n.position, Vector3(0, n.position.y, 4), Vector3.UP, true)
		add_child(n)


func _post(pos: Vector3, radius: float, height: float) -> void:
	var c := CylinderShape3D.new()
	c.radius = radius
	c.height = height
	_solid(c, pos + Vector3(0, height * 0.5, 0))


func _solid(shape: Shape3D, pos: Vector3) -> void:
	var b := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	cs.shape = shape
	b.position = pos
	b.add_child(cs)
	add_child(b)


## Görünmez sınırlar: evlerin arasından ve kapıların ötesine çıkılmaz. Kanala düşülmez.
func _bounds() -> void:
	for d in [[-12.2, -4.0, 0.4, 40.0], [13.4, -4.0, 0.4, 40.0], [0.6, 15.6, 8.0, 0.4], [0.6, -20.6, 8.0, 0.4]]:
		var bx := BoxShape3D.new()
		bx.size = Vector3(d[2], 8, d[3])
		_solid(bx, at(d[0], d[1], 4.0))
	for seg in [[-12.3, -5.0], [-3.0, 6.4]]:         # köprünün iki yanı
		for s: float in [-1.0, 1.0]:
			var len_y: float = seg[1] - seg[0]
			var steps: int = int(ceilf(len_y / 1.2))
			for i in steps:
				var y: float = seg[0] + (i + 0.5) * len_y / steps
				var bx := BoxShape3D.new()
				bx.size = Vector3(0.3, 1.6, len_y / steps + 0.1)
				_solid(bx, at(1.2 + 0.5 * sin(y * 0.25) + s * 1.62, y, 0.8))
	for y: float in [-12.3, 6.4]:
		var bx := BoxShape3D.new()
		bx.size = Vector3(3.6, 1.6, 0.3)
		_solid(bx, at(1.2 + 0.5 * sin(y * 0.25), y, 0.8))


## Köprünün üstüne görünmez, pürüzsüz bir yay koyar: tahta kenarları basamak olup oyuncuyu durdurmasın.
func _bridge_ramp() -> void:
	var pts := PackedVector3Array()
	for z: float in [-0.95, 0.95]:
		pts.append(Vector3(-3.1, -0.05, z))
		pts.append(Vector3(3.1, -0.05, z))
		for i in 9:
			var t: float = i / 8.0
			pts.append(Vector3(-2.5 + 5.0 * t, 0.34 * sin(PI * t) + 0.245, z))
	var c := ConvexPolygonShape3D.new()
	c.points = pts
	_solid(c, at(1.2, -4.0))


## Fener ışığında uçuşan toz.
func _dust() -> void:
	var p := GPUParticles3D.new()
	p.amount = 260
	p.lifetime = 9.0
	p.preprocess = 9.0
	p.visibility_aabb = AABB(Vector3(-14, -1, -16), Vector3(28, 9, 36))
	p.position = at(0, -4, 2.2)
	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	pm.emission_box_extents = Vector3(12, 2.4, 16)
	pm.gravity = Vector3.ZERO
	pm.initial_velocity_min = 0.05
	pm.initial_velocity_max = 0.22
	pm.spread = 180.0
	pm.turbulence_enabled = true
	pm.turbulence_noise_strength = 0.35
	p.process_material = pm
	var q := QuadMesh.new()
	q.size = Vector2(0.02, 0.02)
	var m := StandardMaterial3D.new()
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	m.albedo_color = Color(1.0, 0.85, 0.6, 0.5)
	m.albedo_texture = Kit.soft_dot()
	q.material = m
	p.draw_pass_1 = q
	add_child(p)


func _people() -> void:
	for def: Dictionary in FOLK:
		var f: Dictionary = def.duplicate()          # görev sözleri değiştirebilsin
		var root := Node3D.new()
		root.position = at(f["at"][0], f["at"][1])
		root.rotation.y = deg_to_rad(float(f["yaw"]))
		add_child(root)
		var b := Folk.new()
		root.add_child(b)
		b.build(f["model"], f.get("idle", "dur"))
		_tools(f["id"], root, b)
		if not f.has("wander"):
			_post(root.position, 0.32, 1.8)
		folk.append({"def": f, "root": root, "body": b, "home": root.position, "goal": root.position, "wait": 1.0, "turn": root.rotation.y})


## Ustaların işi: demircinin önünde örs ve elinde çekiç, fener ustasının ellerinde yanan bir fener.
func _tools(id: String, root: Node3D, b: Folk) -> void:
	if id == "demirci":
		var anvil: Node3D = Kit.make("ors")
		anvil.position = Vector3(-0.04, 0.0, 0.62)
		anvil.scale = Vector3.ONE * 1.3
		root.add_child(anvil)
		_post(root.position + Vector3(0, 0, 0.62).rotated(Vector3.UP, root.rotation.y), 0.3, 1.2)
		var y := Vector3(0.305, -0.705, 0.675).normalized()          # sap: vuruş anında örse uzanır
		var x: Vector3 = y.cross(Vector3(0.3, 0.7, 0.7)).normalized()
		b.hold(Kit.make("cekic"), "wrist_R", Transform3D(Basis(x, y, x.cross(y)), Vector3(-0.045, -0.04, 0.062)))
	elif id == "fenerci":
		var lamp := MeshInstance3D.new()
		var sm := SphereMesh.new()
		sm.radius = 0.14
		sm.height = 0.31
		lamp.mesh = sm
		lamp.material_override = Kit.material("fener")
		lamp.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		lamp.position = Vector3(0, 1.70, 0.24)       # yüzünü kapatmasın
		root.add_child(lamp)
		_omni(root.position + Vector3(0, 1.62, 0.42).rotated(Vector3.UP, root.rotation.y), 0.8, 4.5, false)


## Kapının yanında bekleyen, Kayra'nın bindiği at.
func _tied_horse() -> void:
	var h := Horse.new()
	add_child(h)
	h.build()
	h.position = at(-5.4, -17.6)
	h.rotation.y = deg_to_rad(155)
	var box := BoxShape3D.new()
	box.size = Vector3(1.9, 1.9, 1.9)
	_solid(box, h.position + Vector3(0, 0.95, 0))


## Yükleme ekranının perde kalkmadan baktığı yerler: meydan, pazar ve halkın yakını (saç ve kumaş yalnızca yakında çizilir).
func warm_views() -> Array:
	var out: Array = []
	for v: Array in [[-2.0, -6.6, 1.5, 3.0], [-2.0, -6.6, -6.0, 9.0], [-1.8, 1.0, 8.0, 1.0], [0.6, 8.0, 0.6, -10.0], [4.0, -6.0, 8.0, -14.0]]:
		out.append([at(v[0], v[1], 1.6), at(v[2], v[3], 1.2)])
	for f: Dictionary in folk:
		var p: Vector3 = f["root"].global_position
		out.append([p + f["root"].global_basis.z * 1.7 + Vector3.UP * 1.6, p + Vector3.UP * 1.35])
	return out


func _process(delta: float) -> void:
	_t += delta
	for i in lamps.size():
		var l: OmniLight3D = lamps[i]
		l.light_energy = float(l.get_meta("guc")) * (1.0 + 0.05 * sin(_t * 7.3 + i * 2.1) + 0.04 * sin(_t * 12.7 + i * 5.3))
	for f: Dictionary in folk:
		if f != company.serhan and f != company.aziz and not errand.busy(f) and not company.staged and not evening.escorting(f):
			_live(f, delta)
	company.live(delta)
	life.live(delta, player.global_position, player.body.speed > 2.6, talk.active or _leaving or evening.busy())
	_frame_talk()
	_look_around()


var _turn_to: String = ""                 # yakın planda kim var
var _side: float = 0.0                    # kamera konuşmanın hep aynı yanında kalır
var _unseen: Array = []                   # konuşma boyunca kameranın önünden çekilenler

## Köyde konuşma: kamera sözü söyleyene geçer. Önünden geçenler konuşma bitene kadar görünmez.
func _frame_talk() -> void:
	if _speaking.is_empty() or not talk.active:
		return
	var who: String = talk.speaker()
	var mine: bool = who == "Kayra"
	var you: Node3D = _speaking["body"] if mine else _body_of(who)
	var head: Vector3 = (player.body if mine else you).head_point()
	var others: Array = []
	if not raid.busy():
		others.append_array(life.people)
	for f: Dictionary in folk:
		if f["body"] != you:
			others.append(f["root"])
	if who != _turn_to:
		if _turn_to == "" or not mine:                 # önce karşıdakine göre yan seçilir
			var at: Array = others.map(func(n: Node3D) -> Vector3: return n.global_position)
			_side = player.close_view(you.head_point(), player.body.head_point(), _side, at, you.skeleton().has_meta("dolu_R"))
		if mine:
			player.close_view(head, you.head_point(), -_side)
		_turn_to = who
		player.body.talking = mine
		player.body.listening = not mine
		_speaking["body"].talking = you == _speaking["body"] and not mine
		_speaking["body"].listening = not _speaking["body"].talking
		talk_light.aim(head, player.talk_eye())
	for n: Node3D in others:
		if n.visible and player.blocks(n.global_position, head, player.talk_eye()):
			n.visible = false
			_unseen.append(n)


## Bu konuşmada adı geçen kişi yakındaysa o, değilse konuşulan kişi.
func _body_of(who: String) -> Node3D:
	if raid._ring.has(who):
		return raid._ring[who]
	for f: Dictionary in folk:
		if f["def"]["name"] == who and f["root"].global_position.distance_to(player.global_position) < 5.0:
			return f["body"]
	return _speaking["body"]


func _end_frame() -> void:
	player.close_end()
	_side = 0.0
	player.body.talking = false
	_speaking["body"].listening = false
	for n: Node3D in _unseen:
		if is_instance_valid(n):
			n.visible = true
	_unseen.clear()



func _live(f: Dictionary, delta: float) -> void:
	var root: Node3D = f["root"]
	var to_player: Vector3 = player.global_position - root.global_position
	var want: float = f["turn"]
	f["body"].speed = 0.0
	f["body"].look.target = player.global_position + Vector3(0, 1.55, 0) if to_player.length() < 6.0 else Vector3.INF
	if _speaking == f or (to_player.length() < 2.6 and not f["def"].has("wander")):
		want = atan2(to_player.x, to_player.z)
	elif f["def"].has("wander") and not talk.active:
		var d: Vector3 = f["goal"] - root.position
		d.y = 0.0
		if d.length() < 0.15:
			f["wait"] -= delta
			if f["wait"] < 0.0:
				f["wait"] = randf_range(0.4, 2.2)
				var a: float = randf() * TAU
				f["goal"] = f["home"] + Vector3(cos(a), 0, sin(a)) * randf_range(0.6, float(f["def"]["wander"])) * Vector3(0.35, 0, 1.0)
		else:
			root.position += d.normalized() * minf(1.9 * delta, d.length())
			f["body"].speed = 1.9
			want = atan2(d.x, d.z)
			f["turn"] = want
	root.rotation.y = lerp_angle(root.rotation.y, want, 1.0 - exp(-7.0 * delta))


func _look_around() -> void:
	if talk.active or _leaving or errand.page or evening.busy():
		return
	if evening.near_table():
		_near = {}
		_at_gate = false
		talk.hint("E: Sofraya otur")
		return
	_near = {}
	var best: float = INF
	var face := -Vector3(sin(player.yaw), 0.0, cos(player.yaw))
	for f: Dictionary in folk:                 # yanında iki kişi varsa baktığın kişi seçilir: yürüyen biri sözü kapmasın
		var to: Vector3 = (f["root"].global_position - player.global_position) * Vector3(1, 0, 1)
		var d: float = f["root"].global_position.distance_to(player.global_position)
		var score: float = d + (1.0 - to.normalized().dot(face)) * 1.1
		if d < 2.1 and score < best:
			best = score
			_near = f
	var g: Vector3 = player.global_position - at(0.6, 13.0)
	var there: bool = absf(g.x) < 1.6 and absf(g.z) < 2.6
	if there and company.settled(_near) and not raid.waiting():       # söyleyeceğini söyledi: kapıya geçilsin
		_near = {}
	_at_gate = _near.is_empty() and there
	if not _near.is_empty():
		talk.hint(tr("E: %s ile konuş") % tr(_near["def"]["name"]))
	elif _at_gate:
		talk.hint("E: Arenaya gir")
	else:
		talk.hint("")


## E tuşu: konuş, konuşmayı ilerlet ya da arenaya gir.
func use() -> void:
	if _leaving:
		return
	if errand.page:
		errand.close_page()
	elif talk.active:
		talk.advance()
	elif evening.busy() or evening.sit():
		return
	elif not _near.is_empty():
		if not raid.pick_lines(_near) and not company.pick_lines(_near):        # uzun sözü bitti: baş üstünde kısa bir söz söyler
			return
		errand.pick_lines(_near)
		_begin(_near)
	elif _at_gate:
		company.come_to_gate()
		if not evening.at_gate():
			part()


## Serhan'ın vedası; bitince arenaya girilir.
func part() -> void:
	_parting = true
	_begin(company.serhan)


func _begin(f: Dictionary) -> void:
	_speaking = f
	_speaking["body"].talking = true
	player.locked = true
	player.body.listening = true
	player.face(_speaking["root"].global_position - player.global_position)
	_turn_to = ""
	talk.start(_speaking["def"]["lines"])
	_frame_talk()


func _talk_done() -> void:
	if evening.busy() and _speaking.is_empty():            # sofra
		evening.spoke()
		return
	player.locked = false
	var d: Dictionary = _speaking["def"]
	_speaking["body"].talking = false
	player.body.listening = false
	_end_frame()
	talk_light.off()
	_speaking = {}
	if _parting:
		_leaving = true
		arena_entered.emit()
		_leave()
		return
	if evening.busy():
		evening.spoke()
		return
	if not raid.busy():
		company.spoke(d)
	var fresh: bool = d.has("clue") and not clues.has(d["id"])
	if fresh:
		clues[d["id"]] = true
		talk.clues(clues.size(), clue_total())
	if not raid.spoke(d) and not errand.spoke(d) and fresh:
		talk.toast(d["clue"])


## Deneme sürümünde kapı ana menüye döner; destana bağlanınca Uygur turnuvasını açacak.
func _leave() -> void:
	get_tree().change_scene_to_file(MENU)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_echo() or not event.is_pressed():
		return
	if event is InputEventKey and event.physical_keycode == KEY_ESCAPE or event is InputEventJoypadButton and event.button_index == JOY_BUTTON_START:
		get_viewport().set_input_as_handled()
		if errand.page:                          # defter sayfası açıkken Esc yalnızca sayfayı kapatır
			errand.close_page()
		elif not _leaving and talk.leaving():
			_leaving = true
			_leave()
	elif event is InputEventKey and event.physical_keycode in [KEY_E, KEY_ENTER] or event is InputEventJoypadButton and event.button_index == JOY_BUTTON_A:
		get_viewport().set_input_as_handled()
		use()
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if talk.active:
			talk.advance()
		elif DisplayServer.get_name() != "headless":
			Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _exit_tree() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	Quality.restore(get_viewport())
	Kit.clear()
