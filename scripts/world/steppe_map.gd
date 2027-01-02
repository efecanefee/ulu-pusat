extends "res://scripts/world/steppe_props.gd"
## Canlı bozkır haritası: yenilen boyun obasından sıradaki boya yolculuk. Atlılar yolda gider, güneş ve ay döner,
## hava değişir, geceleyin ateş yakılır. Ülke küçük bir maket gibidir; yerler data/harita/yollar.json'dan gelir.
## Akışı road_trip.gd yönetir: half 0 = yola çıkış ve kamp, half 1 = sabah ve varış.
## Tuşlar: Boşluk basılı = hızlı · Enter = varışta devam · Esc = geç

const RoadTrip := preload("res://scripts/progression/road_trip.gd")
const Campaign := preload("res://scripts/progression/campaign.gd")
const Horse := preload("res://scripts/world/horse_body.gd")
const Folk := preload("res://scripts/world/folk_body.gd")
const Campfire := preload("res://scripts/world/campfire.gd")
const Quality := preload("res://scripts/world/world_quality.gd")
const Hud := preload("res://scripts/world/steppe_map_hud.gd")

const DIR := "res://assets/world/harita/"
const WATER_Y := -0.55
const CRANE := 4.6                 # yüksekten obaya iniş (sn)
const DAY_TIME := 7.0              # bir günün ekranda sürdüğü süre (sn)
const CAMP_TIME := 4.2
const DAWN := 1.4
const ARRIVE := 4.0
const STOP_BEFORE := 12.0          # atlılar boyun merkezine bu kadar kala durur
const START_AFTER := 7.5
const SCALE := 0.72               # atlıların, çadırların ve şehrin ülkeye göre boyu
## Mevsimin ot rengi (renk resminin çarpanı) ve kar.
const GRASS := [Color(0.68, 1.0, 0.58), Color(0.72, 0.98, 0.60), Color(1.10, 1.02, 0.82), Color(1.18, 1.0, 0.76), Color(1.16, 0.90, 0.66), Color(1.0, 0.82, 0.66), Color(0.92, 0.84, 0.76)]
const SNOW := [0.0, 0.0, 0.0, 0.0, 0.0, 0.18, 0.62]
const COMPANION_COAT := Color(0.34, 0.29, 0.27)

var env: Environment
var sun: DirectionalLight3D
var camera: Camera3D
var hud: Hud
var horses: Array[Horse] = []
var fire: Campfire
var t: float = 0.0                 # bölümün başından beri geçen süre
var clock: float = 0.0             # yola çıkıştan beri gün; 0.5 = ilk günün öğlesi
var along: float = 0.0             # yolda gidilen uzaklık
var phase: String = ""
var done: bool = false
var total_days: int = 7
var hurry: float = 1.0

var _heights: Image
var _curve := Curve3D.new()
var _long: float = 1.0
var _from_s: float = 0.0
var _clock_s: float = 0.0          # saatin işlemeye başladığı yer
var _half_s: float = 0.0
var _to_s: float = 0.0
var _ground: ShaderMaterial
var _water_mat: ShaderMaterial
var _road_mat: ShaderMaterial
var _cloud_mat: ShaderMaterial
var _dome: ShaderMaterial
var _rain: GPUParticles3D
var _sand: GPUParticles3D
var _dust: GPUParticles3D
var _camp: Node3D
var _camp_lamps: Array[OmniLight3D] = []
var _clouds: Array[MeshInstance3D] = []
var _wind: AudioStreamPlayer
var _trees: MultiMesh
var _lantern: OmniLight3D
var _cam_at: Vector3
var _cam_to: Vector3
var _wet: float = 0.0
var _dry: float = 0.0
var _speed: float = 0.0


func _ready() -> void:
	get_tree().paused = false
	Engine.time_scale = 1.0
	RenderingServer.set_default_clear_color(Color.BLACK)     # sahne değişirken gri kare çakmasın
	if RoadTrip.from_id == "":                  # sahne tek başına açıldı: örnek yol
		RoadTrip.from_id = "pecenek"
		RoadTrip.to_id = "uygur"
		RoadTrip.t = 1
	total_days = RoadTrip.days(RoadTrip.from_id, RoadTrip.to_id)
	_heights = (load(DIR + "yukseklik.res") as Image).duplicate()
	_heights.convert(Image.FORMAT_RF)
	_route()
	_light()
	_land()
	_sites()
	_party()
	_weather()
	_air()
	camera = Camera3D.new()
	camera.fov = 46.0
	camera.near = 0.3
	camera.far = 420.0
	add_child(camera)
	camera.current = true
	hud = Hud.new()
	add_child(hud)
	hud.build(self)
	_grade()
	_enter("inis" if RoadTrip.half == 0 else "safak")
	var sfx: Node = get_node_or_null("/root/Sfx")
	if sfx:
		sfx.play_music("bozkir")
	_step(0.0)


func _grade() -> void:
	var s: Node = get_node_or_null("/root/Settings")
	var q: int = int(s.get("graphics")) if s and s.get("graphics") != null else Quality.DEFAULT
	Quality.apply(q, env, sun, _camp_lamps, get_viewport())
	# Gölge: bu ufak ölçekte temas gölgesi kumlanıyor; onun yerine süzgeç yükseltilir, kenarlar SMAA ile yumuşar.
	ProjectSettings.set_setting(Quality.CONTACT_KEY + "enabled", false)
	if Quality.advanced() and q > 0:
		RenderingServer.directional_soft_shadow_filter_set_quality(RenderingServer.SHADOW_QUALITY_SOFT_ULTRA if q == 2 else RenderingServer.SHADOW_QUALITY_SOFT_HIGH)
		get_viewport().screen_space_aa = Viewport.SCREEN_SPACE_AA_SMAA
	env.volumetric_fog_enabled = false           # bu ölçekte mesafe sisi yeter
	env.ssil_enabled = false
	env.fog_enabled = true
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS if q == 2 else DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	sun.directional_shadow_max_distance = [80.0, 110.0, 150.0][clampi(q, 0, 2)]


# ------------------------------------------------------------------ kurulum

func _height(x: float, z: float) -> float:
	var u: float = clampf((x + 130.0) * 2.0, 0.0, 519.99)
	var v: float = clampf((z + 90.0) * 2.0, 0.0, 359.99)
	var i: int = int(u)
	var j: int = int(v)
	u -= i
	v -= j
	return lerpf(lerpf(_heights.get_pixel(i, j).r, _heights.get_pixel(i + 1, j).r, u), lerpf(_heights.get_pixel(i, j + 1).r, _heights.get_pixel(i + 1, j + 1).r, u), v)


func _on(x: float, z: float) -> Vector3:
	return Vector3(x, _height(x, z), z)


func _route() -> void:
	var line: PackedVector2Array = RoadTrip.road(RoadTrip.from_id, RoadTrip.to_id)
	_curve.bake_interval = 0.4
	for i in line.size():
		var p: Vector2 = line[i]
		var d: Vector2 = (line[mini(i + 1, line.size() - 1)] - line[maxi(i - 1, 0)]) / 6.0
		_curve.add_point(Vector3(p.x, 0, p.y), Vector3(-d.x, 0, -d.y), Vector3(d.x, 0, d.y))
	_long = _curve.get_baked_length()
	_from_s = START_AFTER
	_clock_s = _from_s
	_to_s = _long - STOP_BEFORE
	_half_s = lerpf(_from_s, _to_s, RoadTrip.HALF)


## Yolun s uzaklığındaki nokta; side: sağa kayma.
func road_at(s: float, side: float = 0.0) -> Vector3:
	var p: Vector3 = _curve.sample_baked(clampf(s, 0.0, _long))
	if side != 0.0:
		p += road_dir(s).cross(Vector3.UP) * side
	return _on(p.x, p.z)


func road_dir(s: float, reach: float = 1.0) -> Vector3:
	var d: Vector3 = _curve.sample_baked(clampf(s + reach, 0.0, _long)) - _curve.sample_baked(clampf(s - reach, 0.0, _long))
	d.y = 0.0
	return d.normalized() if d.length() > 0.001 else Vector3.FORWARD


func _light() -> void:
	env = Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.reflected_light_source = Environment.REFLECTION_SOURCE_DISABLED
	env.tonemap_mode = Environment.TONE_MAPPER_AGX
	env.tonemap_exposure = 1.15
	env.glow_enabled = true
	env.glow_intensity = 0.5
	env.glow_bloom = 0.04
	env.ssao_radius = 1.6
	env.ssao_intensity = 1.8
	env.fog_mode = Environment.FOG_MODE_DEPTH
	env.fog_depth_begin = 45.0
	env.fog_depth_end = 260.0
	env.fog_depth_curve = 1.3
	env.adjustment_enabled = true
	env.adjustment_contrast = 1.06
	env.adjustment_saturation = 1.14
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	sun = DirectionalLight3D.new()
	sun.shadow_enabled = true
	sun.shadow_blur = 1.0
	sun.shadow_normal_bias = 2.0
	add_child(sun)


func _tex(name: String) -> Texture2D:
	return load("res://assets/world/tex/%s.webp" % name)


func _land() -> void:
	_ground = ShaderMaterial.new()
	_ground.shader = load("res://assets/world/shaders/harita_zemin.gdshader")
	for n in ["renk", "kabartma", "karisim"]:
		_ground.set_shader_parameter(n, load(DIR + n + ".webp"))
	for n in ["ot", "kum", "kaya"]:
		_ground.set_shader_parameter(n, _tex(n))
	var se: int = RoadTrip.season()
	var g: Color = GRASS[se]
	_ground.set_shader_parameter("mevsim", Vector3(g.r, g.g, g.b))
	_ground.set_shader_parameter("kar", SNOW[se])
	for j in 3:
		for i in 4:
			var mi := MeshInstance3D.new()
			mi.mesh = load(DIR + "arazi_%d_%d.res" % [i, j])
			mi.material_override = _ground
			add_child(mi)
	var w := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(246, 168)
	w.mesh = pm
	w.position.y = WATER_Y
	_water_mat = ShaderMaterial.new()
	_water_mat.shader = load("res://assets/world/shaders/harita_su.gdshader")
	_water_mat.set_shader_parameter("yukseklik", ImageTexture.create_from_image(load(DIR + "yukseklik.res") as Image))
	w.material_override = _water_mat
	w.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(w)
	var woods := MultiMeshInstance3D.new()
	var mm: MultiMesh = load(DIR + "agaclar.res").duplicate()
	mm.mesh = _pine(SNOW[se])
	woods.multimesh = mm
	_trees = mm
	var bark := StandardMaterial3D.new()
	bark.vertex_color_use_as_albedo = true
	bark.vertex_color_is_srgb = true
	bark.roughness = 1.0
	bark.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
	woods.material_override = bark
	add_child(woods)
	_ribbon()
	_tufts(g)


## Çam: gövde ve üst üste dört etek; renk köşelerde.
func _pine(snow: float) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var green := Color(0.25, 0.35, 0.18)
	for k in 5:
		var y0: float = 0.22 + k * 0.28
		var r: float = 0.44 - k * 0.078
		var tip: float = y0 + 0.52 - k * 0.03
		for i in 10:                                  # etek ucu dişli: bir uzun, bir kısa dal
			var a: float = TAU * i / 10.0 + k * 0.5
			var b: float = TAU * (i + 1) / 10.0 + k * 0.5
			var pa := Vector3(cos(a), 0, sin(a)) * r * (1.0 if i % 2 == 0 else 0.58) + Vector3.UP * (y0 + 0.10 * (i % 2))
			var pb := Vector3(cos(b), 0, sin(b)) * r * (0.58 if i % 2 == 0 else 1.0) + Vector3.UP * (y0 + 0.10 * ((i + 1) % 2))
			var n: Vector3 = (Vector3(cos((a + b) * 0.5), 0.55, sin((a + b) * 0.5))).normalized()
			for v: Array in [[Vector3(0, tip, 0), green.darkened(0.12).lightened(0.05 * k).lerp(Color(0.88, 0.92, 0.97), snow)], [pb, green.lightened(0.10)], [pa, green.lightened(0.10)]]:
				st.set_normal(n)
				st.set_color(v[1])
				st.add_vertex(v[0])
	for i in 5:
		var a: float = TAU * i / 5.0
		var b: float = TAU * (i + 1) / 5.0
		for v: Vector3 in [Vector3(cos(a) * 0.05, 0.4, sin(a) * 0.05), Vector3(cos(b) * 0.05, 0.4, sin(b) * 0.05), Vector3(cos(a) * 0.075, 0, sin(a) * 0.075), Vector3(cos(b) * 0.05, 0.4, sin(b) * 0.05), Vector3(cos(b) * 0.075, 0, sin(b) * 0.075), Vector3(cos(a) * 0.075, 0, sin(a) * 0.075)]:
			st.set_normal(Vector3(cos(a), 0, sin(a)))
			st.set_color(Color(0.22, 0.15, 0.10))
			st.add_vertex(v)
	return st.commit()


## Yolun zemine yapışık şeridi.
func _ribbon() -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n: int = int(_long / 0.4)
	for i in n + 1:
		var s: float = _long * i / n
		for k in 5:
			var side: float = (k / 4.0 - 0.5) * 0.9
			st.set_uv(Vector2(s, k / 4.0))
			st.add_vertex(road_at(s, side) + Vector3.UP * 0.09)
	for i in n:
		for k in 4:
			var a: int = i * 5 + k
			for q: int in [a, a + 1, a + 5, a + 1, a + 6, a + 5]:
				st.add_index(q)
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	_road_mat = ShaderMaterial.new()
	_road_mat.shader = load("res://assets/world/shaders/harita_yol.gdshader")
	mi.material_override = _road_mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)


## Yolun iki yanında ot öbekleri ve taşlar: rengini altındaki zeminden alır.
func _tufts(season: Color) -> void:
	var tint: Image = (load(DIR + "renk.webp") as Texture2D).get_image()
	var mix: Image = (load(DIR + "karisim.webp") as Texture2D).get_image()
	for im: Image in [tint, mix]:
		if im.is_compressed():
			im.decompress()
	var rng := RandomNumberGenerator.new()
	rng.seed = 12
	var grass: Array = []
	var stones: Array = []
	for i in 26000:
		var s: float = rng.randf_range(0.0, _long)
		var side: float = rng.randf_range(0.55, 5.0) if i % 3 > 0 else rng.randf_range(4.0, 13.0)
		var p: Vector3 = road_at(s, side if rng.randf() < 0.5 else -side)
		if p.y < WATER_Y + 0.12:
			continue
		var uv := Vector2(p.x / 260.0 + 0.5, p.z / 180.0 + 0.5)
		var m: Color = mix.get_pixelv(Vector2i(uv * Vector2(mix.get_size() - Vector2i.ONE)))
		var c: Color = tint.get_pixelv(Vector2i(uv * Vector2(tint.get_size() - Vector2i.ONE)))
		if i % 130 == 0:
			stones.append([p, rng.randf_range(0.06, 0.20), Color(0.42, 0.38, 0.33).lerp(c, 0.35)])
		elif rng.randf() > m.r * 0.93 + m.g * 0.8 and sin(p.x * 0.9) + sin(p.z * 1.1 + p.x * 0.4) > rng.randf_range(-2.0, 1.2):
			c = Color(c.r * season.r, c.g * season.g, c.b * season.b)
			grass.append([p, rng.randf_range(0.42, 0.95), Color(c.r * 1.28, c.g * 1.28, c.b * 1.1).lightened(rng.randf_range(0.0, 0.10))])
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 9:                                       # dokuz yaprak, dışa yatık
		var a: float = i * 2.4
		var out := Vector3(cos(a), 0, sin(a))
		var wide: Vector3 = out.cross(Vector3.UP) * 0.011
		var foot: Vector3 = out * 0.02 * (i % 4)
		var tip: Vector3 = foot + out * (0.05 + 0.014 * (i % 4)) + Vector3.UP * (0.15 + 0.022 * (i % 5))
		for v: Array in [[foot - wide, 0.82], [tip, 1.15], [foot + wide, 0.82]]:
			st.set_normal(Vector3.UP)
			st.set_color(Color(v[1], v[1], v[1]))
			st.add_vertex(v[0])
	_scatter(st.commit(), grass, rng, false)
	var rock := SphereMesh.new()
	rock.radial_segments = 6
	rock.rings = 3
	rock.radius = 1.0
	rock.height = 1.3
	_scatter(rock, stones, rng, true)


func _scatter(mesh: Mesh, items: Array, rng: RandomNumberGenerator, shade: bool) -> void:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = mesh
	mm.instance_count = items.size()
	for i in items.size():
		var e: Array = items[i]
		mm.set_instance_transform(i, Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * e[1]), e[0]))
		mm.set_instance_color(i, e[2])
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.vertex_color_is_srgb = true
	m.roughness = 1.0
	m.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if shade else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)


# ------------------------------------------------------------------ boyların yerleri

## Yalnız yolun iki ucu ayrıntılı kurulur; ötekiler uzaktan görünecek kadar sade.
func _sites() -> void:
	for id: String in RoadTrip._data()["yerler"]:
		var c: Vector2 = RoadTrip.place(id)
		var near: bool = id in [RoadTrip.from_id, RoadTrip.to_id]
		match id:
			"uygur":
				_town(c, near)
			"kut":
				_drum(c)
			_:
				_camp_ring(id, c, near)


func _camp_ring(id: String, c: Vector2, near: bool) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(id)
	var n: int = 9 if near else 4
	for i in n:
		var a: float = TAU * i / n + rng.randf_range(-0.15, 0.15)
		var r: float = rng.randf_range(3.6, 6.2)
		var at := Vector3(c.x + sin(a) * r, 0, c.y + cos(a) * r)
		if near and _off_road(at) < 2.0 or _height(at.x, at.z) < WATER_Y + 0.5:
			continue
		_yurt(at, rng.randf_range(1.35, 1.8))
		get_child(-1).rotation.y = atan2(c.x - at.x, c.y - at.z)
		get_child(-1).scale = Vector3.ONE * 0.95 * SCALE
	if id == "kipcak":
		for i in 6:
			var b: Node3D = Kit.make("yol/balbal")
			b.position = _on(c.x + sin(i * 1.05) * 10.0, c.y + cos(i * 1.05) * 10.0)
			b.rotation.y = i
			b.scale = Vector3.ONE * 1.6
			add_child(b)
	if near:
		var f := Campfire.new()
		add_child(f)
		f.build(3.0, 9.0, -30.0)
		f.position = _on(c.x, c.y)
		f.light.shadow_enabled = false


func _off_road(p: Vector3) -> float:
	var q: Vector3 = _curve.get_closest_point(Vector3(p.x, 0, p.z))
	return Vector2(q.x - p.x, q.z - p.z).length()


## Turfan: surla çevrili kerpiç şehir, kavaklar ve fenerler. Kapı gelen yola bakar.
func _town(c: Vector2, near: bool) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	var root := Node3D.new()
	root.position = _on(c.x, c.y)
	add_child(root)
	var inn: Vector3 = -road_dir(_to_s + 4.0, 3.0) if RoadTrip.to_id == "uygur" else (road_dir(4.0, 3.0) if RoadTrip.from_id == "uygur" else Vector3.BACK)
	root.rotation.y = atan2(inn.x, inn.z)
	root.scale = Vector3.ONE * SCALE
	const R := 11.0
	var gate: Node3D = Kit.make("kapi")
	gate.position = Vector3(0, -0.1, R)
	gate.scale = Vector3.ONE * 0.62
	root.add_child(gate)
	var n: int = 16
	for i in range(1, n):
		var a: float = TAU * i / n
		var w: Node3D = Kit.make("sur")
		w.position = Vector3(sin(a) * R, -0.2, cos(a) * R)
		w.rotation.y = a
		w.scale = Vector3(0.74, 0.62, 0.74)
		root.add_child(w)
	for i in (60 if near else 14):
		var a: float = rng.randf_range(0.0, TAU)
		var r: float = sqrt(rng.randf()) * 9.0
		if r < 1.8 or absf(sin(a) * r) < 1.3 and cos(a) > 0.0:
			continue
		var h: Node3D = Kit.make("ev")
		h.position = Vector3(sin(a) * r, 0.0, cos(a) * r)
		h.rotation.y = snappedf(a, PI * 0.5) + rng.randf_range(-0.12, 0.12)
		h.scale = Vector3(1, rng.randf_range(0.9, 1.6), 1) * rng.randf_range(0.5, 0.66)
		root.add_child(h)
	for i in 30:
		var a: float = rng.randf_range(0.0, TAU)
		var r: float = rng.randf_range(12.8, 17.5) if i < 22 else rng.randf_range(2.5, 8.0)
		var p := Vector3(sin(a) * r, 0, cos(a) * r)
		var world: Vector3 = root.transform * p
		if absf(p.x) < 2.6 and p.z > 0.0:
			continue
		var tree: Node3D = Kit.make("kavak")
		tree.position = p
		tree.position.y = (_height(world.x, world.z) - root.position.y) / SCALE
		tree.rotation.y = a * 3.0
		tree.scale = Vector3.ONE * rng.randf_range(0.34, 0.56)
		root.add_child(tree)
	if near:
		for p: Vector3 in [Vector3(-2.2, 2.0, R + 1.6), Vector3(2.2, 2.0, R + 1.6), Vector3(0, 2.6, 2.0), Vector3(-5, 2.6, -3.0), Vector3(5, 2.6, -2.0)]:
			var l := OmniLight3D.new()
			l.light_color = Color(1.0, 0.62, 0.30)
			l.light_energy = 0.0
			l.omni_range = 7.5
			l.position = p
			l.set_meta("fener", 2.6)
			root.add_child(l)
			_camp_lamps.append(l)


## Kut Arenası: kuzey dağlarında dev kam davulu, üstünde kara duman.
func _drum(c: Vector2) -> void:
	var d := CylinderMesh.new()
	d.top_radius = 6.0
	d.bottom_radius = 6.6
	d.height = 1.6
	d.radial_segments = 40
	_mesh(d, _mat("deri_kizil", Vector3(8, 1, 1), Color(0.7, 0.5, 0.45)), _on(c.x, c.y) + Vector3.UP * 0.6)
	var top := CylinderMesh.new()
	top.top_radius = 5.7
	top.bottom_radius = 5.7
	top.height = 0.1
	top.radial_segments = 40
	_mesh(top, _mat("kece", Vector3(3, 3, 1), Color(0.9, 0.8, 0.66)), _on(c.x, c.y) + Vector3.UP * 1.42)


# ------------------------------------------------------------------ yolcular ve kamp

func _party() -> void:
	var riders: Array = [["kayra", Color.WHITE]]
	if RoadTrip.t >= 1:                          # Serhan ilk turnuvadan sonra yola katılır
		riders.append(["kervanbasi", COMPANION_COAT])
	for r: Array in riders:
		var h := Horse.new()
		add_child(h)
		h.build(r[0], r[1])
		h.scale = Vector3.ONE * SCALE
		h.hoof_db = -15.0
		horses.append(h)
	_lantern = OmniLight3D.new()                 # gece yolunda Serhan'ın feneri
	_lantern.light_color = Color(1.0, 0.66, 0.34)
	_lantern.omni_range = 5.5
	_lantern.omni_attenuation = 1.3
	add_child(_lantern)
	_camp = Node3D.new()
	add_child(_camp)
	var at: Vector3 = _camp_place()
	_fell(at, 3.4)
	_fell(at + Vector3(0.8, 0, 4.5), 2.6)       # kameranın durduğu yer
	_camp.position = at
	fire = Campfire.new()
	_camp.add_child(fire)
	fire.build(3.4, 12.0, -10.0)
	var seats: Array = [["kayra", -0.75], ["kervanbasi", 0.95]]
	for i in riders.size():
		var f := Folk.new()
		_camp.add_child(f)
		f.build(seats[i][0], "otur")
		var a: float = seats[i][1]
		var p := Vector3(sin(a) * 1.55, 0, cos(a) * 1.55)
		f.position = Vector3(p.x, _height(at.x + p.x, at.z + p.z) - at.y, p.z)
		f.rotation.y = atan2(-p.x, -p.z)
		var g := Horse.new()
		_camp.add_child(g)
		g.build("", riders[i][1])
		var q := Vector3(-2.6 + i * 1.9, 0, -3.4 - i * 0.5)
		g.position = Vector3(q.x, _height(at.x + q.x, at.z + q.z) - at.y, q.z)
		g.rotation.y = 1.2 + i * 0.5
	_camp.visible = false


## Kamp için yola yakın en düz yer; kameranın geleceği güney yanı da hesaba katılır.
func _camp_place() -> Vector3:
	var best := road_at(_half_s, 4.0)
	var least: float = INF
	for i in 21:
		for side: float in [-6.0, -4.8, -3.6, 3.6, 4.8, 6.0]:
			var c: Vector3 = road_at(_half_s + (i - 10) * 0.6, side)
			if c.y < WATER_Y + 0.5:
				continue
			var bump: float = absf(i - 10) * 0.03
			for k in 12:
				var a: float = TAU * k / 12.0
				bump += absf(_height(c.x + sin(a) * 2.6, c.z + cos(a) * 2.6) - c.y)
			for z: float in [4.0, 5.5, 7.0]:
				bump += maxf(0.0, _height(c.x + 1.0, c.z + z) - c.y) * 3.0
			if bump < least:
				least = bump
				best = c
	return best


## Verilen yerin ağaçlarını kaldırır.
func _fell(at: Vector3, reach: float) -> void:
	for i in _trees.instance_count:
		var x: Transform3D = _trees.get_instance_transform(i)
		if Vector2(x.origin.x - at.x, x.origin.z - at.z).length() < reach:
			_trees.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ONE * 0.001), x.origin))


func _puff(size: float, tint: Color) -> QuadMesh:
	var q := QuadMesh.new()
	q.size = Vector2.ONE * size
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	m.vertex_color_use_as_albedo = true
	m.albedo_color = tint
	m.albedo_texture = Kit.soft_dot()
	q.material = m
	return q


func _weather() -> void:
	_rain = GPUParticles3D.new()
	_rain.amount = 2600
	_rain.lifetime = 0.9
	_rain.visibility_aabb = AABB(Vector3(-30, -24, -30), Vector3(60, 40, 60))
	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	pm.emission_box_extents = Vector3(20, 1, 20)
	pm.direction = Vector3(0.16, -1, 0.05)
	pm.spread = 2.0
	pm.initial_velocity_min = 22.0
	pm.initial_velocity_max = 27.0
	pm.gravity = Vector3.ZERO
	pm.particle_flag_align_y = true
	_rain.process_material = pm
	var drop := QuadMesh.new()
	drop.size = Vector2(0.012, 0.55)
	var dm := StandardMaterial3D.new()
	dm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	dm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	dm.albedo_color = Color(0.80, 0.86, 0.94, 0.34)
	dm.billboard_mode = BaseMaterial3D.BILLBOARD_FIXED_Y
	dm.billboard_keep_scale = true
	dm.distance_fade_mode = BaseMaterial3D.DISTANCE_FADE_PIXEL_ALPHA      # merceğe yapışan damla görünmesin
	dm.distance_fade_min_distance = 2.5
	dm.distance_fade_max_distance = 8.0
	drop.material = dm
	_rain.draw_pass_1 = drop
	_rain.emitting = false
	add_child(_rain)
	_sand = _blow(260, 3.2, 4.2, Color(0.86, 0.66, 0.42, 0.13), Vector3(18, 2.5, 18), Vector3(-1, 0.04, 0.15), 11.0)
	_dust = _blow(90, 1.6, 0.8, Color(0.78, 0.68, 0.52, 0.085), Vector3(0.5, 0.05, 1.2), Vector3(0, 0.35, 0), 0.5)
	_dust.local_coords = false


func _blow(count: int, life: float, size: float, tint: Color, box: Vector3, dir: Vector3, speed: float) -> GPUParticles3D:
	var p := GPUParticles3D.new()
	p.amount = count
	p.lifetime = life
	p.visibility_aabb = AABB(Vector3(-40, -8, -40), Vector3(80, 24, 80))
	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	pm.emission_box_extents = box
	pm.direction = dir
	pm.spread = 12.0
	pm.initial_velocity_min = speed * 0.7
	pm.initial_velocity_max = speed * 1.3
	pm.gravity = Vector3.ZERO
	pm.scale_min = 0.6
	pm.scale_max = 1.5
	var g := Gradient.new()
	g.offsets = PackedFloat32Array([0.0, 0.25, 0.7, 1.0])
	g.colors = PackedColorArray([Color(1, 1, 1, 0), Color.WHITE, Color(1, 1, 1, 0.7), Color(1, 1, 1, 0)])
	var gt := GradientTexture1D.new()
	gt.gradient = g
	pm.color_ramp = gt
	p.process_material = pm
	p.draw_pass_1 = _puff(size, tint)
	p.emitting = false
	add_child(p)
	return p


func _air() -> void:
	_dome = ShaderMaterial.new()                   # gök kubbesi: ufuk sis rengiyle birleşir
	var sh := Shader.new()
	sh.code = "shader_type spatial;\nrender_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;\nuniform vec3 ufuk; uniform vec3 tepe;\nvarying float y;\nvoid vertex() { y = normalize(VERTEX).y; }\nvoid fragment() { ALBEDO = mix(ufuk, tepe, smoothstep(0.02, 0.55, y)); }"
	_dome.shader = sh
	var s := SphereMesh.new()
	s.radius = 380.0
	s.height = 760.0
	var d := MeshInstance3D.new()
	d.mesh = s
	d.material_override = _dome
	d.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(d)
	_cloud_mat = ShaderMaterial.new()
	_cloud_mat.shader = load("res://assets/world/shaders/harita_bulut.gdshader")
	var rng := RandomNumberGenerator.new()
	rng.seed = 31
	var mid: Vector3 = (road_at(0.0) + road_at(_long)) * 0.5
	for i in 13:
		var mi := MeshInstance3D.new()
		var q := QuadMesh.new()
		q.size = Vector2(rng.randf_range(20.0, 34.0), rng.randf_range(7.0, 12.0))
		mi.mesh = q
		mi.material_override = _cloud_mat
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.position = mid + Vector3(rng.randf_range(-75, 75), rng.randf_range(23.0, 30.0), rng.randf_range(-70, 55))
		add_child(mi)
		mi.set_instance_shader_parameter("sira", rng.randf() * 9.0)
		_clouds.append(mi)
	_wind = AudioStreamPlayer.new()
	var w: AudioStreamWAV = load("res://assets/audio/sfx/ruzgar.wav").duplicate()
	w.loop_mode = AudioStreamWAV.LOOP_FORWARD
	w.loop_end = int(w.get_length() * w.mix_rate)
	_wind.stream = w
	_wind.volume_db = -24.0
	if AudioServer.get_bus_index("SFX") != -1:
		_wind.bus = "SFX"
	add_child(_wind)
	_wind.play()


# ------------------------------------------------------------------ akış

func _enter(p: String) -> void:
	phase = p
	t = 0.0
	match p:
		"inis":
			along = _from_s
			clock = 0.30
		"safak":
			along = _half_s
			clock = floorf(_half_clock()) + 1.24
			_camp.visible = false


## Yolun s uzaklığında saat kaç (gün).
func _clock_at(s: float) -> float:
	if s <= _half_s and RoadTrip.half == 0:
		return lerpf(0.32, _half_clock(), clampf((s - _clock_s) / (_half_s - _clock_s), 0.0, 1.0))
	return lerpf(floorf(_half_clock()) + 1.28, float(total_days) - 1.0 + 0.69, clampf((s - _half_s) / (_to_s - _half_s), 0.0, 1.0))


## Kamp akşamı: yolun ortasındaki günün güneş batımı.
func _half_clock() -> float:
	return floorf(total_days * RoadTrip.HALF) + 0.80


## Gece çabuk geçsin: saat gece biraz daha hızlı akar.
func _pace(c: float) -> float:
	var f: float = fposmod(c, 1.0)
	if f > 0.68 and f < 0.84 or f > 0.16 and f < 0.32:
		return 0.6                               # gün doğumu ve batımı ağır ağır
	return 1.6 if f <= 0.16 or f >= 0.84 else 1.0


func day() -> int:
	return int(floorf(clock)) + 1


## Yolculuğun başından beri kaçıncı gün: ekranda yazan sayı.
func trip_day() -> int:
	return RoadTrip.first_day() + int(maxf(clock - 0.3, 0.0) * RoadTrip.STRETCH)


func _process(delta: float) -> void:
	if done:
		return
	hurry = 3.0 if Input.is_physical_key_pressed(KEY_SPACE) and phase != "varis" and not Campaign.input_blocked() else 1.0
	_step(delta * hurry)


func _step(dt: float) -> void:
	t += dt
	match phase:
		"inis":
			clock = 0.30 + 0.02 * minf(t / CRANE, 1.0)
			_speed = 3.4 * smoothstep(CRANE - 1.2, CRANE, t)
			along += _speed * dt
			if t >= CRANE:
				_clock_s = along
				_enter("yol")
		"yol":
			var end: float = _half_s if RoadTrip.half == 0 else _to_s
			var a: float = _clock_at(along)
			var span: float = (_half_s - _from_s) / (_half_clock() - 0.32) if RoadTrip.half == 0 else (_to_s - _half_s) / (total_days - 0.31 - floorf(_half_clock()) - 1.28)
			var want: float = span / DAY_TIME * _pace(a) * 1.25
			_speed = lerpf(_speed, minf(want, maxf((end - along) * 1.6, 0.35)), 1.0 - exp(-4.0 * dt))
			along = minf(along + _speed * dt, end)
			clock = maxf(clock, _clock_at(along))
			if along >= end - 0.05:
				if RoadTrip.half == 0:
					hud.dip(func() -> void: _enter("kamp"))
					phase = "bekle"
				else:
					_enter("varis")
		"kamp":
			_speed = 0.0
			clock = lerpf(_half_clock() + 0.05, _half_clock() + 0.16, minf(t / CAMP_TIME, 1.0))
			if t >= CAMP_TIME:
				phase = "bekle"
				hud.dip(_half_over)
		"safak":
			clock = floorf(_half_clock()) + lerpf(1.24, 1.28, minf(t / DAWN, 1.0))
			if t >= DAWN:
				_enter("yol")
		"varis":
			_speed = lerpf(_speed, 0.0, 1.0 - exp(-3.0 * dt))
			clock = float(total_days) - 1.0 + lerpf(0.69, 0.738, smoothstep(0.0, ARRIVE, t))
			if t >= 1.6:
				hud.arrive()
	_place(dt)
	_hour()
	_sky_events(dt)
	_shoot(dt)
	hud.live(dt)


func _half_over() -> void:
	if not RoadTrip.after_half(get_tree()):
		_enter("safak")


func _place(_dt: float) -> void:
	var camping: bool = phase == "kamp" or (phase == "bekle" and _camp.visible)
	_camp.visible = camping
	for i in horses.size():
		var h: Horse = horses[i]
		var s: float = along + [0.0, 1.2][i]
		var side: float = [-0.5, 0.65][i]
		var d: Vector3 = road_dir(s, 1.2)
		h.position = road_at(s, side)
		var up: float = road_at(s + 0.9, side).y - road_at(s - 0.9, side).y
		h.rotation = Vector3(-atan2(up, 1.8) * 0.8, atan2(d.x, d.z), 0.0)
		h.speed = _speed / SCALE
		h.visible = not camping
	_road_mat.set_shader_parameter("varilan", along)
	_dust.position = road_at(along - 1.2) + Vector3.UP * 0.15
	_lantern.position = road_at(along + 1.3, 0.1) + Vector3.UP * 1.9
	_lantern.visible = not camping
	_dust.emitting = _speed > 1.5 and not camping and _wet < 0.3


## Günün saati: güneş döner, gece ay çıkar; renkler aradan geçer.
func _hour() -> void:
	var f: float = fposmod(clock, 1.0)
	var high: float = sin((f - 0.25) * TAU)               # güneşin yüksekliği, -1..1
	var day_k: float = smoothstep(-0.42, 0.28, high)
	var gold: float = smoothstep(0.55, 0.06, high) * smoothstep(-0.26, 0.02, high)
	var turn: float = (f - 0.25) * TAU
	var dir := Vector3(cos(turn), maxf(absf(high), 0.20) * 0.95, 0.42).normalized()
	if high < 0.0:
		dir = Vector3(cos(turn + PI) * 0.7, 0.75, 0.5).normalized()
	sun.look_at_from_position(dir * 10.0, Vector3.ZERO, Vector3.UP)
	var edge: float = smoothstep(0.0, 0.40, absf(high))
	var cloudy: float = maxf(_wet, _dry * 0.6)
	sun.light_color = Color(0.56, 0.68, 1.0) if high < 0.0 else Color(1.0, 0.95, 0.86).lerp(Color(1.0, 0.66, 0.38), gold)
	sun.light_energy = (0.95 if high < 0.0 else lerpf(1.75, 2.6, gold)) * edge * (1.0 - 0.72 * cloudy)
	var amb: Color = Color(0.20, 0.27, 0.44).lerp(Color(0.62, 0.70, 0.84), day_k).lerp(Color(0.72, 0.52, 0.50), gold * 0.55)
	env.ambient_light_color = amb.lerp(Color(0.60, 0.62, 0.66), _wet * 0.5 * day_k).lerp(Color(0.86, 0.66, 0.44), _dry * 0.7 * day_k)
	# Güneş inip ay çıkana dek göğün ışığı boşluğu doldurur: ekran bir an kararıp açılmasın.
	env.ambient_light_energy = lerpf(0.55, 0.62, day_k) + 1.2 * (1.0 - edge) * (1.0 - 0.5 * day_k) * (1.0 - 0.5 * cloudy) + 0.18 * cloudy * day_k
	var haze: Color = Color(0.050, 0.075, 0.14).lerp(Color(0.58, 0.68, 0.79), day_k).lerp(Color(0.90, 0.64, 0.46), gold * 0.8)
	haze = haze.lerp(Color(0.50, 0.54, 0.58) * lerpf(0.25, 1.0, day_k), _wet * 0.8).lerp(Color(0.80, 0.58, 0.36) * lerpf(0.22, 1.0, day_k), _dry * 0.9)
	env.fog_light_color = haze
	env.fog_light_energy = 1.0
	var low: float = smoothstep(40.0, 9.0, camera.position.y - road_at(along).y)   # yere indikçe uzaklar pusa girer
	sun.directional_shadow_max_distance = lerpf(150.0, 42.0, low)          # gölge haritası yakına toplanınca keskinleşir
	var near: float = lerpf(45.0, 11.0, low)
	var far: float = lerpf(260.0, 92.0, low)
	env.fog_depth_begin = lerpf(lerpf(near, 12.0, _wet), 4.0, _dry)
	env.fog_depth_end = lerpf(lerpf(far, 75.0, _wet), 42.0, _dry)
	env.background_color = haze
	var lin: Color = haze.srgb_to_linear()
	var top: Color = Color(0.012, 0.022, 0.06).lerp(Color(0.22, 0.42, 0.74), day_k).lerp(haze, maxf(cloudy, gold * 0.25)).srgb_to_linear()
	_dome.set_shader_parameter("ufuk", Vector3(lin.r, lin.g, lin.b))
	_dome.set_shader_parameter("tepe", Vector3(top.r, top.g, top.b))
	_lantern.light_energy = 1.5 * (1.0 - day_k)
	_ground.set_shader_parameter("pus", haze)
	_ground.set_shader_parameter("saat", clock * 4.0)
	_ground.set_shader_parameter("bulut", lerpf(0.10, 0.42, day_k) * (1.0 - 0.6 * cloudy))
	_water_mat.set_shader_parameter("gok", haze)
	_water_mat.set_shader_parameter("saat", clock * 6.0)
	_road_mat.set_shader_parameter("gun", maxf(day_k, 0.25))
	var light: Color = Color(0.16, 0.20, 0.32).lerp(Color(0.96, 0.96, 0.98), day_k).lerp(Color(1.0, 0.72, 0.52), gold * 0.8).lerp(Color(0.52, 0.55, 0.60), _wet * day_k)
	_cloud_mat.set_shader_parameter("isik", light)
	_cloud_mat.set_shader_parameter("saat", clock * 6.0)
	(_dust.draw_pass_1.surface_get_material(0) as StandardMaterial3D).albedo_color = Color(haze.lerp(Color(0.72, 0.62, 0.48), 0.6 * day_k), 0.085)
	(_sand.draw_pass_1.surface_get_material(0) as StandardMaterial3D).albedo_color = Color(haze, 0.15)
	for l: OmniLight3D in _camp_lamps:                     # fenerler akşam yanar
		l.light_energy = float(l.get_meta("fener")) * (1.0 - day_k * 0.9 + gold * 0.6)


func _sky_events(dt: float) -> void:
	var k: float = clampf((along - _from_s) / (_to_s - _from_s), 0.0, 1.0)
	var wet: float = 0.0
	var dry: float = 0.0
	for e: Array in RoadTrip.leg()["hava"]:
		var on: float = smoothstep(e[1], e[1] + 0.05, k) * smoothstep(e[2], e[2] - 0.05, k)
		if e[0] == "yagmur":
			wet = maxf(wet, on)
		else:
			dry = maxf(dry, on)
	_wet = lerpf(_wet, wet, 1.0 - exp(-3.0 * dt))
	_dry = lerpf(_dry, dry, 1.0 - exp(-3.0 * dt))
	var here: Vector3 = road_at(along)
	_rain.position = here + Vector3(0, 13, 0)
	_rain.emitting = _wet > 0.25
	_sand.position = here + Vector3(9, 1.6, 0)
	_sand.emitting = _dry > 0.2
	_wind.volume_db = lerpf(-26.0, -9.0, maxf(_dry, _wet * 0.6))
	for i in _clouds.size():
		_clouds[i].position.x += dt * (0.9 + 0.1 * i)


## Kamera: yüksekten iner, atlıları çaprazdan izler, kampta ateşe sokulur, varışta şehri gösterir.
func _shoot(dt: float) -> void:
	var s: float = minf(along, _to_s)
	var d: Vector3 = road_dir(s, 7.0)
	var right: Vector3 = d.cross(Vector3.UP)
	var me: Vector3 = road_at(s)
	var at: Vector3 = me - d * 8.6 + right * 4.4 + Vector3.UP * 4.9
	var to: Vector3 = me + d * 4.0 + Vector3.UP * 0.7
	var fov: float = 46.0
	match phase:
		"inis":
			var k: float = smoothstep(0.0, 1.0, clampf(t / CRANE, 0.0, 1.0))
			k = smoothstep(0.0, 1.0, k)
			var mid: Vector3 = road_at(_long * 0.5)
			var high: Vector3 = Vector3(mid.x + 6.0, 66.0, mid.z + 64.0)
			at = high.lerp(at, k) + Vector3.UP * sin(k * PI) * -3.0
			to = (mid + Vector3(2, 0, -4)).lerp(to, smoothstep(0.0, 0.85, k))
			_cam_at = at
			_cam_to = to
		"kamp":
			var c: Vector3 = _camp.position
			var k: float = t / CAMP_TIME
			at = c + Vector3(1.6 - k * 1.1, 2.0 + k * 0.5, 6.4 + k * 0.8)
			at.y = maxf(at.y, _height(at.x, at.z) + 1.2)
			to = c + Vector3(0, 0.75, -0.4)
			_cam_at = at
			_cam_to = to
			fov = 42.0
		"bekle":
			at = _cam_at
			to = _cam_to
			fov = camera.fov
		"varis":
			var k: float = smoothstep(0.0, 1.0, clampf(t / ARRIVE, 0.0, 1.0))
			var c: Vector3 = road_at(_long)
			at = at.lerp(me - d * 8.5 + right * 5.5 + Vector3.UP * 7.4, k)
			to = to.lerp(me.lerp(c, 0.42) + Vector3.DOWN * 0.6, k)
	if phase != "bekle":
		for i in 5:                                  # araya tepe girerse yüksel
			var p: Vector3 = at.lerp(me, i * 0.16)
			at.y = maxf(at.y, _height(p.x, p.z) + 2.0 - i * 0.18)
	if phase in ["yol", "varis"] and dt > 0.0 and _cam_at != Vector3.ZERO:
		_cam_at = _cam_at.lerp(at, 1.0 - exp(-3.2 * dt))
		_cam_to = _cam_to.lerp(to, 1.0 - exp(-4.5 * dt))
	else:
		_cam_at = at
		_cam_to = to
	camera.fov = lerpf(camera.fov, fov, 1.0 - exp(-4.0 * dt)) if dt > 0.0 else fov
	camera.look_at_from_position(_cam_at, _cam_to)


# ------------------------------------------------------------------ giriş

func go(ride: bool) -> void:
	if done:
		return
	done = true
	hud.dip(func() -> void: RoadTrip.arrive(get_tree(), ride))


## Yolu geç: ilk yarıda hikâyeye, ikinci yarıda varışa atlar.
func skip() -> void:
	if phase == "varis" or phase == "bekle" or done:
		return
	if RoadTrip.half == 0:
		phase = "bekle"
		hud.dip(_half_over)
	else:
		along = _to_s
		_speed = 0.0
		_wet = 0.0
		_dry = 0.0
		_cam_at = Vector3.ZERO
		_enter("varis")


func _unhandled_input(event: InputEvent) -> void:
	if Campaign.input_blocked() or event.is_echo() or not event.is_pressed():
		return
	if event is InputEventKey and event.physical_keycode == KEY_ESCAPE or event is InputEventJoypadButton and event.button_index == JOY_BUTTON_START:
		get_viewport().set_input_as_handled()
		skip()


func _exit_tree() -> void:
	Quality.restore(get_viewport())
	if get_tree() == null or not RoadTrip.in_3d:
		Kit.clear()
