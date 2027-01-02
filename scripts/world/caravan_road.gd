extends Node3D
## Uygur köyüne giden kervan yolu (3D yolculuk). At yolu kendisi izler; oyuncu hızlanır, yavaşlar, yana kaçar, yol seçer.
## Sıra: açık yol → tekeri kırık kervan (karar) → yol ayrımı (kanyon / kervan yolu) → kum fırtınası ve kovalamaca → köy kapısı.

const FootGround := preload("res://scripts/world/foot_ground.gd")
const Kit := preload("res://scripts/world/world_kit.gd")
const Quality := preload("res://scripts/world/world_quality.gd")
const Horse := preload("res://scripts/world/horse_body.gd")
const Folk := preload("res://scripts/world/folk_body.gd")
const TalkBox := preload("res://scripts/world/talk_box.gd")
const Hud := preload("res://scripts/world/ride_hud.gd")
const StoryPlate := preload("res://scripts/world/story_plate.gd")
const Raider := preload("res://scripts/world/raider.gd")
const RoadMap := preload("res://scripts/world/road_map.gd")
const RoadLife := preload("res://scripts/world/road_life.gd")
const FarHills := preload("res://scripts/world/far_hills.gd")
const SteppeGrass := preload("res://scripts/world/steppe_grass.gd")
const ArrowShot := preload("res://scripts/world/arrow_shot.gd")
const WorldLoader := preload("res://scripts/world/world_loader.gd")
const Companion := preload("res://scripts/world/companion.gd")
const Tracks := preload("res://scripts/world/hoof_tracks.gd")
const TalkLight := preload("res://scripts/world/talk_light.gd")
const Serhan := preload("res://scripts/world/serhan_lines.gd")
const Journey := preload("res://scripts/world/journey.gd")
const OldCamp := preload("res://scripts/world/old_camp.gd")
const Archery := preload("res://scripts/world/horse_archery.gd")
const LightRider := preload("res://scripts/world/light_rider.gd")
const BrushFire := preload("res://scripts/world/brush_fire.gd")
const RaftRiders := preload("res://scripts/world/raft_riders.gd")
const Choices := preload("res://scripts/progression/tribe_choices.gd")
const MENU := "res://scenes/main/main_menu.tscn"

const WALK := 1.9
const CRUISE := 6.0
const GALLOP := 10.6
const EDGE := 3.7                  # yolun ortasından en çok uzaklaşma
const BREATH_USE := 0.095          # dörtnalda saniyede harcanan nefes
const BREATH_GAIN := 0.085
const CARAVAN := 215.0             # kervanın yeri
const STORM := 715.0               # fırtınanın başladığı yer
const GATE := RoadMap.LENGTH + 2.0                # köyün kapısı
const LIVES := 3
const SECOND := STORM + 235.0      # fırtınanın ikinci yarısı: burayı geçen, yakalanınca buradan dener
const LIGHT_AT := GATE - 150.0     # Aziz ışığıyla burada bekler
const FLEE := LIGHT_AT - 40.0      # dar geçidin ağzı: atlılar arka arkaya dizilir, sonra Aziz'in yaktığı ateş yollarını keser
const GLANCE := 2.3                # ateş parlayınca kamera bu kadar geriye bakar (sn)
const RAFT_AT := SECOND + 18.0     # Peçenekler burada yetişir (salı aldılarsa)
const SHOOT_BACK := true           # kaçarken atlılara ok atılabilsin mi (etkisi raider.gd'nin başında)
const HORSE_DODGES := true         # yay gerilirken at öndeki taştan kendi dolansın
const CAM := Vector3(2.9, 3.2, -0.75)            # at kamerası: geri, yukarı, yana (metre)
const CAM_AHEAD := 13.0            # kamera bu kadar öndeki yola bakar: taşlar vaktinde görünür
const REVEAL := 2.6                # fırtına başında kamera bu kadar atlılara bakar (sn)

const MEET := [["Kervancı", "Dur yolcu! Tekerim kırıldı, güneş de batıyor."], ["Kayra", "Uygur köyüne ne kadar var?"],
	["Kervancı", "Atla az kaldı. Ama ufka bak: kum kalkıyor. Kum kalkınca Kara Tamgalı atlılar da kalkar."], Serhan.CARAVAN]
const QUESTION := "Tekeri birlikte takarsak ben de yola çıkarım. Karar senin."
const OPTIONS := ["Atından in, yardım et", "Yoluna devam et"]
const THANKS := [["Kervancı", "Tamam, dönüyor! Param yok ama suyum var. Atına içir, nefesi açılır."],
	["Kervancı", "Bir de şunu bil: Bitig Er karşı duruşa geçince sakın vurma. Darben sana döner."], ["Kayra", "Yolun açık olsun."]]
const REFUSE := [["Kayra", "Beni bekleyenler var."], ["Kervancı", "Herkesi bir bekleyen var, yolcu. Git hadi, fırtına seni burada bulmasın."]]

var map := RoadMap.new()
var env: Environment
var sun: DirectionalLight3D
var lamps: Array = []
var horse: Horse
var camera: Camera3D
var hud: Hud
var talk: TalkBox
var life: RoadLife
var mate: Companion                       # Serhan
var oba := OldCamp.new()                  # terk edilmiş oba, hedefler ve yazıtlar
var bow := Archery.new()
var aziz := LightRider.new()              # fırtınanın sonunda ışığıyla yol gösterir
var brush: BrushFire                      # dar geçitteki çalı seti
var raft: RaftRiders                      # Sadık ve iki Peçenek; sal verilmediyse yok
var _after: Callable                      # açık konuşma bitince yapılacak iş
var _helper: Folk                         # araba kaldırılırken yerde duran Serhan
var _talk_light := TalkLight.new()
var _ready_band: Array[Raider] = []      # önceden kurulmuş atlılar: kovalamaca başlarken oyun takılmasın
var shot: ArrowShot                       # havadaki ok (okçu atlı)
var raiders: Array[Raider] = []
var rocks: Array = []              # [s, lat, yarıçap, branch]

var s: float = 4.0
var lat: float = 0.0
var branch: int = 0
var speed: float = 0.0
var breath: float = 1.0
var breath_gain: float = 1.0
var tired: bool = false
var lives: int = LIVES
var storm: float = 0.0
var locked: bool = false
var met: bool = false
var chased: bool = false
var done: bool = false
var test_input: Vector2 = Vector2.ZERO      # sınama için: x yana, y hız (1 dörtnal, -1 yavaş)
var _look: Vector2 = Vector2.ZERO
var _shake: float = 0.0
var _side: float = 0.0
var _reveal: float = 0.0                  # fırtına başında kameranın atlılara dönüşü (kalan saniye)
var _rock: Array = []                      # atın yanından dolandığı taş
var _aside: float = 0.0
var _reveal_long: float = REVEAL
var _own: bool = false                     # oyuncu nişanı eline aldı: kamera artık atlıya kendi dönmez
var _foe: Raider                   # yay gerilince bakışın döndüğü atlı
var _pause: float = 0.0                   # iki saldırı arasındaki nefes
var _turn: int = 0                        # kaçıncı saldırı
var _last_raider: int = -1
var _said: Dictionary = {}
var _cart: Node3D
var _wheel: Node3D
var _trader: Folk
var _tracks: Tracks
var _pebbles: Array = []                  # yol kenarındaki küçük taşlar (Düşük'te çizilmez)
var _sand: GPUParticles3D
var _wind: AudioStreamPlayer
var _hills: Node3D
var _grass: SteppeGrass


func _ready() -> void:
	FootGround.surface = func(x: float, z: float) -> Array: return map.ground(x, -z)
	Journey.reset()
	_sky_and_light()
	map.build_ground(self, _ground_material())
	_scatter()
	_stones()
	_caravan()
	life = RoadLife.new()
	add_child(life)
	life.build(map, CARAVAN)
	_village_front()
	_hills = FarHills.new()
	_hills.build(430.0, 760.0, 150.0)
	add_child(_hills)
	horse = Horse.new()
	add_child(horse)
	horse.build("kayra")
	horse.hoof_db = -8.0
	mate = Companion.new()
	add_child(mate)
	mate.build(map, horse)
	add_child(oba)
	oba.build(map)
	for k: Array in oba.stones:
		mate.guests["%s %d" % [Serhan.STONE, oba.stones.find(k)]] = k[3]
	add_child(bow)
	bow.build(horse.rider, oba)
	bow.struck = _target_hit
	bow.foes = _foes
	bow.foe_struck = _raider_hit
	add_child(aziz)
	brush = BrushFire.new()
	add_child(brush)
	brush.build(map, LIGHT_AT, _puff(1.5, 0.34))
	aziz.build(map, brush)
	mate.guests[Serhan.WATCHMAN] = aziz.voice
	add_child(_talk_light)
	camera = Camera3D.new()
	camera.far = 900.0
	camera.fov = 62.0
	add_child(camera)
	camera.current = true
	_tracks = Tracks.new()
	add_child(_tracks)
	_tracks.build(map, _puff(1.15, 0.50))
	_tracks.follow(horse)
	_weather()
	_tracks.follow(mate.body)
	_tracks.follow(aziz.body)
	for r: Array in life.riders:
		_tracks.follow(r[0])
	_sand = _flying_sand()
	camera.add_child(_sand)
	hud = Hud.new()
	add_child(hud)
	talk = TalkBox.new()
	add_child(talk)
	talk.finished.connect(_talk_done)
	talk.chosen.connect(_decide)
	talk.clues_visible(false)
	_prepare_band()
	apply_quality()
	place()
	_camera(1.0)
	hud.fade(0.0, 1.6)
	talk.toast("Kervan yolu. At yolu kendi izler: A/D ile yana kaç, W ile dörtnala kalk, S ile yavaşla.")
	if DisplayServer.get_name() != "headless":
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
		_wind = AudioStreamPlayer.new()
		var w: AudioStreamWAV = load("res://assets/audio/sfx/ruzgar.wav").duplicate()
		w.loop_mode = AudioStreamWAV.LOOP_FORWARD
		w.loop_end = int(w.get_length() * w.mix_rate)
		_wind.stream = w
		_wind.bus = "SFX" if AudioServer.get_bus_index("SFX") != -1 else "Master"
		_wind.volume_db = -26.0
		add_child(_wind)
		_wind.play()
	_music("hikaye")


func apply_quality(level: int = -1) -> void:
	var st: Node = get_node_or_null("/root/Settings")
	if level < 0:
		level = int(st.graphics) if st else Quality.DEFAULT
	Quality.apply(level, env, sun, lamps, get_viewport())
	env.fog_enabled = true                     # uzak ufkun pusu her kalitede açık
	env.ssr_enabled = false                    # bu bölümde su yok
	_talk_light.look(Color(1.0, 0.80, 0.60), Color(0.70, 0.74, 0.95), Color(1.0, 0.78, 0.55), Vector3(0.8, 0.85, 0.9), level)
	_tracks.set_level(level)
	_grass.visible = level > 0
	for n: MultiMeshInstance3D in _pebbles:
		n.visible = level > 0
	sun.directional_shadow_max_distance = [45.0, 80.0, 130.0][clampi(level, 0, 2)]


func _sfx(sound: String, db: float = 0.0, pitch: float = 1.0) -> void:
	var n: Node = get_node_or_null("/root/Sfx")
	if n:
		n.play(sound, db, pitch)


func _music(track: String) -> void:
	var n: Node = get_node_or_null("/root/Sfx")
	if n:
		n.play_music(track)


# --- Dünya ---

func _sky_and_light() -> void:
	env = Environment.new()
	var sky := Sky.new()
	var sm := ShaderMaterial.new()
	sm.shader = preload("res://assets/world/shaders/aksam_goku.gdshader")
	sky.sky_material = sm
	sky.radiance_size = Sky.RADIANCE_SIZE_64
	sky.process_mode = Sky.PROCESS_MODE_QUALITY
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.tonemap_mode = Environment.TONE_MAPPER_AGX
	env.tonemap_exposure = 1.1
	env.glow_intensity = 0.4
	env.glow_bloom = 0.03
	env.glow_hdr_threshold = 1.2
	env.fog_sun_scatter = 0.25
	env.fog_aerial_perspective = 0.35
	env.volumetric_fog_anisotropy = 0.6
	env.volumetric_fog_length = 90.0
	env.ssao_radius = 1.4
	env.ssao_intensity = 2.0
	env.ssil_intensity = 0.7
	env.adjustment_enabled = true
	env.adjustment_saturation = 1.08
	env.adjustment_contrast = 1.05
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	sun = DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-15, 128, 0)      # sol önde alçak güneş: uzun gölgeler, kenarları parlayan at
	sun.light_angular_distance = 0.6
	sun.shadow_enabled = true
	sun.shadow_blur = 1.2
	sun.shadow_normal_bias = 1.0
	add_child(sun)
	_weather()


## storm 0 = altın akşam, 1 = kum fırtınası.
func _weather() -> void:
	var k: float = smoothstep(0.0, 1.0, storm)
	sun.light_energy = lerpf(2.3, 0.7, k)
	sun.light_color = Color(1.0, 0.72, 0.44).lerp(Color(1.0, 0.70, 0.46), k)
	sun.light_volumetric_fog_energy = lerpf(1.0, 1.1, k)
	env.ambient_light_color = Color(0.56, 0.60, 0.80).lerp(Color(0.80, 0.56, 0.36), k)
	env.ambient_light_energy = lerpf(0.55, 0.62, k)
	env.background_energy_multiplier = lerpf(1.0, 0.42, k)
	env.fog_light_color = Color(0.93, 0.70, 0.50).lerp(Color(0.60, 0.47, 0.34), k)
	env.fog_sun_scatter = lerpf(0.25, 0.05, k)
	env.fog_density = lerpf(0.0014, 0.015, k)
	env.fog_sky_affect = lerpf(0.12, 0.96, k)
	env.volumetric_fog_density = lerpf(0.0028, 0.019, k)
	env.volumetric_fog_albedo = Color(0.95, 0.84, 0.72).lerp(Color(0.88, 0.74, 0.58), k)
	env.volumetric_fog_emission = Color(0.52, 0.42, 0.32)
	env.volumetric_fog_emission_energy = lerpf(0.0, 0.30, k)
	if _tracks:
		_tracks.tint(Color(0.86, 0.58, 0.36).lerp(Color(0.50, 0.35, 0.22), k))


func _ground_material() -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = preload("res://assets/world/shaders/kum_zemin.gdshader")
	for d in [["kum", "kum"], ["kum_n", "kum_n"], ["yol", "toprak"], ["yol_n", "toprak_n"], ["kaya", "kaya"], ["kaya_n", "kaya_n"], ["cakil", "cakil"], ["cakil_n", "cakil_n"], ["eski_iz", "eski_iz"]]:
		m.set_shader_parameter(d[0], load(Kit.TEX % d[1]))
	return m


## Aynı modelden çok sayıda: 160 metrelik parçalara böler ki görünmeyenler çizilmesin.
func _many(model: String, spots: Array, far: float, shadow: bool = true) -> Array:
	var made: Array = []
	var root: Node3D = Kit.make(model)
	var src: MeshInstance3D = root.find_children("*", "MeshInstance3D", true, false)[0]
	var groups: Dictionary = {}
	for t: Transform3D in spots:
		var g: int = int(-t.origin.z / 160.0)
		if not groups.has(g):
			groups[g] = []
		groups[g].append(t)
	for g in groups:
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = src.mesh
		mm.instance_count = groups[g].size()
		for i in mm.instance_count:
			mm.set_instance_transform(i, groups[g][i])
		var n := MultiMeshInstance3D.new()
		n.multimesh = mm
		n.material_override = src.get_surface_override_material(0)
		n.visibility_range_end = far
		if not shadow:
			n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(n)
		made.append(n)
	root.free()
	return made


func _stand(x: float, at_s: float, size: float, rng: RandomNumberGenerator, sink: float = 0.0) -> Transform3D:
	var b := Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * size)
	return Transform3D(b, Vector3(x, map.height(x, at_s) - sink, -at_s))


## Yakın otların kökleri: yolun iki yanında kümeler, yola doğru seyrelir.
func _blades() -> Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = 41
	var out: Array = []
	for i in 15000:
		var at_s: float = rng.randf_range(-20.0, GATE - 6.0)
		var b: int = 0 if at_s < RoadMap.FORK_A or at_s > RoadMap.FORK_B else (1 if i % 2 == 0 else -1)
		var l: float = (1.0 if rng.randf() < 0.5 else -1.0) * (3.0 + absf(rng.randfn(0.0, 8.0)))
		var x: float = RoadMap.road_x(at_s, b) + l
		if map._fine.get_noise_2d(x * 0.5, at_s * 0.5 + 40.0) < 0.05 - 0.08 * float(i % 7 == 0):
			continue
		var q: Vector3 = map.shape(x, at_s)
		if q.y > 0.12 or q.z > 0.2:
			continue
		var t: Transform3D = _stand(x, at_s, rng.randf_range(0.75, 1.25), rng)
		t.origin.y = map.ground(x, at_s)[0] - 0.02
		out.append(t)
	return out


## Otlar, yol kenarı taşları ve yola düşmüş kayalar.
func _scatter() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 40
	var grass: Array = []
	var small: Array = []
	var big: Array = []
	var huge: Array = []
	for i in 6800:
		var at_s: float = rng.randf_range(-30.0, GATE - 12.0)
		var x: float = RoadMap.middle(at_s) + rng.randfn(0.0, 26.0)
		var q: Vector3 = map.shape(x, at_s)
		if q.y > 0.12 or q.z > 0.2:
			continue
		var clump: float = map._fine.get_noise_2d(x * 0.5, at_s * 0.5 + 40.0)
		if clump > 0.02:
			grass.append(_stand(x, at_s, rng.randf_range(0.6, 1.35), rng, 0.05))
		elif i % 9 == 0:
			small.append(_stand(x, at_s, rng.randf_range(0.15, 0.7), rng, 0.05))
		elif i % 37 == 0:
			big.append(_stand(x, at_s, rng.randf_range(0.7, 1.6), rng, 0.15))
	for i in 62:
		var at_s: float = rng.randf_range(10.0, GATE - 62.0)
		var x: float = RoadMap.middle(at_s) + (1.0 if rng.randf() < 0.5 else -1.0) * (RoadMap.bump(at_s) + rng.randf_range(15.0, 48.0))
		huge.append(_stand(x, at_s, rng.randf_range(0.6, 1.7), rng, 0.6))
	# yoldaki engeller: kumdan koyu, uzaktan seçilir
	var road_big: Array = []
	var road_small: Array = []
	var p: float = 40.0
	while p < GATE - 37.0:
		var forked: bool = p > RoadMap.FORK_A + 25.0 and p < RoadMap.FORK_B - 25.0
		var near_event: bool = absf(p - CARAVAN) < 34.0 or absf(p - RoadMap.FORK_A) < 28.0 or absf(p - RoadMap.FORK_B) < 25.0
		if not near_event:
			for b: int in ([-1, 1] if forked else [0]):
				if b == 1 and rng.randf() < 0.45:
					continue                    # kervan yolu daha açık, kanyon daha taşlı
				var l: float = rng.randf_range(-3.2, 3.2)
				var r: float = rng.randf_range(0.6, 0.95)
				if absf(p - Companion.WAIT_AT) < 9.0 or absf(p - LIGHT_AT) < 16.0:
					continue                    # Serhan'ın beklediği yer ve dar geçit açık kalsın
				rocks.append([p, l, r, b])
				var x: float = RoadMap.road_x(p, b) + l
				(road_big if r > 0.72 else road_small).append(_stand(x, p, (r if r > 0.72 else r * 1.4) * 1.2, rng, 0.12))
		p += rng.randf_range(15.0, 25.0) if p < STORM else rng.randf_range(17.0, 24.0) if p < SECOND else rng.randf_range(15.0, 21.0)
	var gravel: Array = []
	var weeds: Array = []
	for i in 7300:                                 # yolun iki yanında çakıl ve kuru ot öbekleri: zemin yakından boş durmasın
		var at_s: float = rng.randf_range(-20.0, GATE - 2.0)
		var b: int = 0 if at_s < RoadMap.FORK_A or at_s > RoadMap.FORK_B else (1 if i % 2 == 0 else -1)
		var l: float = (1.0 if rng.randf() < 0.5 else -1.0) * (2.0 + absf(rng.randfn(0.0, 2.6)))
		var x: float = RoadMap.road_x(at_s, b) + l
		if map._fine.get_noise_2d(x * 1.7 + 70.0, at_s * 1.7) < 0.03 or map.shape(x, at_s).z > 0.2:
			continue
		var g: Array = map.ground(x, at_s)
		var t: Transform3D = _stand(x, at_s, rng.randf_range(0.03, 0.11) * (1.0 + 0.8 * float(i % 11 == 0)), rng)
		t.origin.y = g[0] - 0.012
		if i % 9 == 0 and absf(l) > 3.4:
			t.basis = t.basis.orthonormalized().scaled(Vector3.ONE * rng.randf_range(0.28, 0.6))
			weeds.append(t)
		else:
			gravel.append(t)
	_pebbles = _many("yol/kaya_2", gravel, 34.0, false) + _many("yol/ot", weeds, 45.0, false)
	_many("yol/ot", grass, 75.0)
	_grass = SteppeGrass.new()
	add_child(_grass)
	_grass.build(_blades())
	_many("yol/kaya_2", small, 110.0)
	var dark := StandardMaterial3D.new()
	dark.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	dark.albedo_color = Color(0.10, 0.06, 0.05, 0.55)
	dark.roughness = 1.0
	for m: GeometryInstance3D in _many("yol/kaya_2", road_small, 160.0) + _many("yol/kaya_1", road_big, 260.0):
		m.material_overlay = dark
	_many("yol/kaya_1", big, 260.0)
	_many("yol/kaya_3", huge, 600.0)


## Balballar: yol boyunca dikilmiş taş atalar. Ayrımda ikisi iki yolu gösterir.
func _stones() -> void:
	var spots: Array = []
	for d in [[56, 5.0], [96, -5.6], [150, 5.8], [262, -5.4], [318, 5.6], [372, -5.6], [402, -1.1], [403, 1.1], [404.5, 0.0], [700, 5.6], [706, -5.6], [846, 5.6], [968, -5.7], [1090, 5.6], [GATE - 37.0, -5.8], [GATE - 37.0, 5.8]]:
		var at_s: float = d[0]
		var x: float = RoadMap.middle(at_s) + float(d[1])
		if at_s > 401.0 and at_s < 405.0:          # ayrımın tam ortasındaki üçlü
			at_s += 24.0
			x = RoadMap.middle(at_s) + float(d[1])
		var b := Basis(Vector3.UP, -signf(float(d[1])) * 0.45) * Basis(Vector3.BACK, sin(at_s) * 0.07)
		spots.append(Transform3D(b.scaled(Vector3.ONE * (1.0 + 0.16 * sin(at_s * 3.1))), Vector3(x, map.height(x, at_s) - 0.05, -at_s)))
	_many("yol/balbal", spots, 300.0)


func _put(model: String, at_s: float, l: float, yaw: float, size: float = 1.0, up: float = 0.0) -> Node3D:
	var n: Node3D = Kit.make(model)
	n.position = map.point(at_s, l) + Vector3.UP * up
	n.rotation.y = deg_to_rad(yaw)
	n.scale = Vector3.ONE * size
	add_child(n)
	return n


func _caravan() -> void:
	_cart = _put("yol/kagni", CARAVAN + 5.0, 5.6, 78.0)
	_wheel = _put("yol/kirik_teker", CARAVAN + 2.6, 4.2, 20.0, 1.0, 0.13)
	_wheel.rotation_degrees = Vector3(82, 20, 0)
	for d in [["yol/sandik", 1.2, 6.6, 20.0, 1.0], ["yol/sandik", 1.8, 7.5, 70.0, 1.0], ["yol/sandik", 1.4, 6.9, 40.0, 0.7], ["uygur/kup", 0.0, 5.4, 0.0, 0.8], ["uygur/kup", -0.7, 6.0, 60.0, 0.6], ["uygur/hali_mavi", -0.6, 7.4, 30.0, 0.8]]:
		var n: Node3D = _put(d[0], CARAVAN + float(d[1]), d[2], d[3], d[4])
		if d[4] == 0.7:
			n.position.y += 0.45
	var tied := Horse.new()
	add_child(tied)
	tied.build("", Color(0.62, 0.55, 0.50))
	tied.position = map.point(CARAVAN + 11.0, 7.6)
	tied.rotation_degrees.y = -118.0
	_trader = Folk.new()
	add_child(_trader)
	_trader.build("kervanci")
	_trader.position = map.point(CARAVAN + 0.6, 3.6)
	_trader.rotation_degrees.y = -38.0


func _village_front() -> void:
	var g: float = GATE + 14.0
	for d in [["kapi", 0.0, 0.0], ["sur", -8.7, 0.6], ["sur", -14.7, 0.6], ["sur", -20.7, 0.6], ["sur", -26.7, 0.6], ["sur", 8.7, 0.6], ["sur", 14.7, 0.6], ["sur", 20.7, 0.6], ["sur", 26.7, 0.6]]:
		_put(d[0], g + d[2], d[1], 0.0)
	for d in [[-13.0, 9.0, 1.2], [-21.0, 12.0, 1.4], [12.0, 9.5, 1.3], [20.0, 13.0, 1.2], [4.0, 17.0, 1.5], [-5.0, 19.0, 1.4]]:
		_put("ev", g + d[1], d[0], 180.0, d[2])
	for d in [[-7.5, -5.0], [8.2, -6.5], [-15.0, -3.5], [16.0, -4.5]]:
		_put("kavak", g + d[1], d[0], d[0] * 40.0)
	for x: float in [-3.6, 3.6]:
		_put("fener_diregi", g - 9.0, x, 0.0 if x < 0.0 else 180.0)
		_lamp(map.point(g - 9.0, x - signf(x) * 0.85) + Vector3.UP * 2.8, 3.0, 12.0)
	_lamp(map.point(g - 2.2, 0.0) + Vector3.UP * 3.7, 3.0, 12.0)
	_lamp(map.point(g + 4.0, 0.0) + Vector3.UP * 3.2, 5.0, 16.0)


func _lamp(pos: Vector3, energy: float, reach: float) -> void:
	var l := OmniLight3D.new()
	l.position = pos
	l.light_color = Color(1.0, 0.65, 0.36)
	l.light_energy = energy
	l.omni_range = reach
	l.light_volumetric_fog_energy = 2.0
	l.set_meta("golge", false)
	add_child(l)
	lamps.append(l)


func _puff(size: float, alpha: float) -> QuadMesh:
	var g := GradientTexture2D.new()
	g.fill = GradientTexture2D.FILL_RADIAL
	g.fill_from = Vector2(0.5, 0.5)
	g.fill_to = Vector2(0.5, 0.0)
	var gr := Gradient.new()
	gr.set_color(0, Color(1, 1, 1, alpha))
	gr.set_color(1, Color(1, 1, 1, 0))
	g.gradient = gr
	var m := StandardMaterial3D.new()
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	m.vertex_color_use_as_albedo = true
	m.albedo_texture = g
	m.roughness = 1.0
	m.proximity_fade_enabled = true
	m.proximity_fade_distance = 0.6
	var q := QuadMesh.new()
	q.size = Vector2.ONE * size
	q.material = m
	return q


func _fading(pm: ParticleProcessMaterial) -> void:
	var gr := Gradient.new()
	gr.offsets = PackedFloat32Array([0.0, 0.2, 1.0])
	gr.colors = PackedColorArray([Color(1, 1, 1, 0), Color(1, 1, 1, 1), Color(1, 1, 1, 0)])
	var t := GradientTexture1D.new()
	t.gradient = gr
	pm.color_ramp = t


func _flying_sand() -> GPUParticles3D:
	var p := GPUParticles3D.new()
	p.amount = 420
	p.lifetime = 1.6
	p.preprocess = 1.6
	p.local_coords = false
	p.visibility_aabb = AABB(Vector3(-40, -20, -50), Vector3(80, 40, 80))
	p.position = Vector3(0, 0, -11)
	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	pm.emission_box_extents = Vector3(17, 5, 13)
	pm.direction = Vector3(1, 0.05, 0.25)
	pm.spread = 8.0
	pm.initial_velocity_min = 11.0
	pm.initial_velocity_max = 20.0
	pm.gravity = Vector3.ZERO
	pm.scale_min = 0.5
	pm.scale_max = 2.4
	pm.color = Color(0.82, 0.58, 0.36)
	pm.turbulence_enabled = true
	pm.turbulence_noise_strength = 1.4
	_fading(pm)
	p.process_material = pm
	p.draw_pass_1 = _puff(1.5, 0.16)
	p.amount_ratio = 0.0
	return p


# --- Oyun ---

func _input_vector() -> Vector2:
	if locked or done:
		return Vector2(0, -2)                  # dur
	if test_input != Vector2.ZERO:
		return test_input
	var v := Vector2.ZERO
	v.x = float(Input.is_physical_key_pressed(KEY_D) or Input.is_physical_key_pressed(KEY_RIGHT)) - float(Input.is_physical_key_pressed(KEY_A) or Input.is_physical_key_pressed(KEY_LEFT))
	v.y = float(Input.is_physical_key_pressed(KEY_W) or Input.is_physical_key_pressed(KEY_UP) or Input.is_physical_key_pressed(KEY_SHIFT)) - float(Input.is_physical_key_pressed(KEY_S) or Input.is_physical_key_pressed(KEY_DOWN))
	var stick := Vector2(Input.get_joy_axis(0, JOY_AXIS_LEFT_X), -Input.get_joy_axis(0, JOY_AXIS_LEFT_Y))
	if stick.length() > 0.25:
		v = stick
	return v


func _physics_process(delta: float) -> void:
	var v: Vector2 = _input_vector()
	_ride(v, delta)
	_story()
	_company(delta)
	if chased and not done:
		_chase(delta)
	place()
	match aziz.live(delta, Vector3(s, lat, speed), -mate.side, mate.s > LIGHT_AT + 1.2):
		"cagirir":
			mate.say(Serhan.LIGHT_HERE, true)
		"yakar":
			mate.say(Serhan.LIGHT_PASS, true)
			_reveal = GLANCE
			_reveal_long = GLANCE
			_sfx("charge_full")
	_old_camp(delta)
	life.live(delta, horse.position, s, speed > 4.0, talk.active)
	storm = move_toward(storm, _storm_goal(), delta * 0.16)
	_weather()
	hud.visible = not talk.active or locked and not met
	hud.show_state(breath, tired, lives, chased, GATE - s)


func _storm_goal() -> float:
	if s < STORM - 25.0:
		return 0.0
	return 1.0 if s < LIGHT_AT + 30.0 else 0.25


func _ride(v: Vector2, delta: float) -> void:
	var want: float = CRUISE
	if v.y <= -1.5:
		want = 0.0
	elif v.y < -0.3:
		want = WALK
	elif v.y > 0.3 and not tired:
		want = GALLOP
	if chased and not done:                      # kovalamacada nefes hiç bitmez: aksiyon kesilmesin
		breath = 1.0
		tired = false
	elif want == GALLOP:
		breath = maxf(0.0, breath - BREATH_USE * delta)
		if breath <= 0.0:
			tired = true
			_say("nefes", "Atın nefesi kesildi. Toparlanana kadar dörtnala kalkamaz.")
	else:
		breath = minf(1.0, breath + BREATH_GAIN * breath_gain * delta)
		if breath > 0.3:
			tired = false
	if HORSE_DODGES and chased and bow.aim > 0.2 and absf(v.x) < 0.1:
		v.x = _dodge()
	if chased and not done and s > FLEE and s < LIGHT_AT + 6.0:      # ardında atlılar, önünde ateş: at dar geçitte durmaz
		want = maxf(want, CRUISE)
	speed = move_toward(speed, want, (6.5 if want < speed else 4.0) * delta)
	_side = lerpf(_side, v.x * minf(speed * 0.75, 4.6), 1.0 - exp(-7.0 * delta))
	if not _rock.is_empty():
		if s > _rock[0] + 1.6 or absf(lat - _rock[1]) > _rock[2] + 0.55:
			_rock = []
		else:
			_side = _aside * 4.2
			speed = minf(speed, 1.6)
	lat = clampf(lat + _side * delta, -EDGE, EDGE)
	s += speed * delta / sqrt(1.0 + pow(RoadMap.slope_x(s, branch), 2.0))
	for r in rocks:
		if r.size() > 4 and r[4] > s - 3.0:
			continue
		if (r[3] == 0 or r[3] == branch) and absf(r[0] - s - 0.9) < 0.75 and absf(r[1] - lat) < r[2] + 0.35:
			if r.size() < 5:
				r.append(0.0)
			r[4] = s                            # aynı kayaya üst üste çarpmasın
			_trip(r)


## Öndeki taştan kaçış yönü: -1, 1 ya da yol boşsa 0.
func _dodge() -> float:
	for r in rocks:
		if (r[3] == 0 or r[3] == branch) and r[0] > s and r[0] < s + 15.0 and absf(r[1] - lat) < r[2] + 0.9:
			var way: float = 1.0 if lat >= r[1] else -1.0
			return -way if absf(r[1] + way * (r[2] + 0.9)) > EDGE else way
	return 0.0


func _trip(at: Array) -> void:
	if speed < 3.0 or _reveal > 0.0:              # kamera atlılardayken kayaya takılmasın
		return
	speed = 1.6
	_aside = signf(lat - at[1]) if absf(lat - at[1]) > 0.05 else -signf(at[1] + 0.01)      # at taşın içinden geçmez, yanına atlar
	if absf(at[1] + _aside * (at[2] + 0.6)) > EDGE:
		_aside = -_aside
	_rock = at
	if not chased:
		breath = maxf(0.0, breath - 0.12)
	_shake = 0.5
	_sfx("body_fall")
	_say("kaya", "At kayaya takıldı ve hızını yitirdi. Kayaların yanından dolan.")


## Bir uyarıyı yalnızca ilk seferinde gösterir.
func _say(key: String, text: String) -> void:
	if not _said.has(key):
		_said[key] = true
		talk.toast(text)


func _story() -> void:
	if not mate.riding and not _said.has("tanis") and s > Companion.WAIT_AT - 9.5:
		locked = true
		if speed < 0.1:
			_said["tanis"] = true
			_after = func() -> void:
				mate.riding = true
				locked = false
			talk.start(Serhan.MEET)
	if _once("soz1", s > 84.0 and not talk.active):
		mate.say(Serhan.RIDE_1)
	if _once("soz2", s > 140.0 and not talk.active):
		mate.say(Serhan.RIDE_2)
	if _once("coban", s > RoadLife.SHEPHERD_AT + 14.0):
		mate.say(Serhan.SHEPHERD)
	if _once("ikinci", chased and s > SECOND):          # soluklanma: bir can geri gelir, yakalanırsa buradan dener
		lives = mini(LIVES, lives + 1)
		mate.say(Serhan.SECOND, true)
	if _once("isik", s > LIGHT_AT - 100.0):
		mate.say(Serhan.LIGHT, true)
	if _once("kapida", _said.has("dindi") and aziz.back(s) and s > GATE - 40.0):
		mate.say(Serhan.LIGHT_BACK)
	if _once("dindi", s > LIGHT_AT + 10.0 and not mate.busy()):
		mate.say(Serhan.CALM, true)
	if not met and s > CARAVAN - 8.0:
		locked = true
		if speed < 0.1:
			met = true
			_said["konu"] = "karsilasma"
			_trader.talking = true
			talk.start(MEET)
	if s > RoadMap.FORK_A - 75.0:
		_say("ayrim", "Yol ikiye ayrılıyor. Solda kısa ama taşlı kanyon, sağda açık ama daha uzun kervan yolu. Yolun o yanına geç.")
	if branch == 0 and s >= RoadMap.FORK_A and s < RoadMap.FORK_B:
		branch = 1 if lat > 0.0 else -1
		talk.toast("Kervan yolu" if branch == 1 else "Kanyon")
		mate.say(Serhan.LONG_WAY if branch == 1 else Serhan.CANYON, true)
	elif branch != 0 and s >= RoadMap.FORK_B:
		branch = 0
	if not chased and s > STORM and s < FLEE:
		_start_chase()
	if not done and s > GATE:
		_arrive()


## Terk edilmiş oba ve yazıtlar: geçerken ok atılır, yavaşlayınca taş okunur.
func _old_camp(delta: float) -> void:
	var near: bool = s > OldCamp.FROM and s < OldCamp.TO and met
	if _once("oba", near and not talk.active and not mate.busy()):
		mate.say(Serhan.BOW)
		talk.toast("Sol fareyi ya da boşluğu basılı tut: yayı ger. Bırak: ok gider. Fareyle nişan al.")
	if _once("oba_son", _said.has("oba") and s > OldCamp.TO and bow.shots > 0):
		mate.say(Serhan.BOW_NONE if bow.hits == 0 else Serhan.BOW_SOME if bow.hits < 4 else Serhan.BOW_GOOD)
	var fight: bool = SHOOT_BACK and chased and not done and _reveal <= 0.0 and s < LIGHT_AT + 1.0
	if _once("ok_kacarken", fight and s > STORM + 48.0 and bow.foe_hits == 0):
		talk.toast("Kaçarken ok atabilirsin: sol fareyi basılı tut, bırak. Yay gerilirken atın taşlardan kendi dolanır.")
	bow.chase = fight
	bow.by_hand = _own
	bow.carry = (map.point(s + 1.0, lat, branch) - map.point(s, lat, branch)) * speed
	bow.live(delta, (near or fight) and not locked and not talk.active, camera)
	for i in oba.stones.size():
		var k: Array = oba.stones[i]
		if k[1] != branch or s < k[0] - 26.0 or s > k[0] + 5.0:
			continue
		if speed > 3.4:
			_say("yazi", "Taşta yazı var. Okumak için S ile yavaşla.")
		elif s > k[0] - 9.0 and not mate.busy() and _once("yazit%d" % i, true):
			var words: Array = k[2].duplicate(true)
			words[0][0] = "%s %d" % [Serhan.STONE, i]          # hangi taş konuşuyor
			mate.say(words)


## Okun değebileceği atlılar: [atlı, göğsünün yeri, hızı].
func _foes() -> Array:
	var out: Array = []
	if chased:
		for r: Raider in raiders:
			if r.gone <= 0.0 and r.fear <= 0.0 and r.visible and r != mate.duel:
				out.append([r, r.position + Vector3.UP * 2.0, (map.point(r.s + 1.0, r.lat) - map.point(r.s, r.lat)) * r.speed])
	return out


func _raider_hit(r: Raider) -> void:
	_sfx("hit")
	if r.arrow():
		_sfx("body_fall")
		if _once("gitti", true):
			mate.say(Serhan.GONE, true)
		_say("atli_dustu", "Atlı kovalamacadan düştü! Yerine yenisi yetişene kadar nefes aldın.")
	else:
		_say("atli_vuruldu", "İsabet! Atlı geride kaldı. Bir ok daha yerse kovalamacadan düşer.")


func _target_hit() -> void:
	_sfx("saplan")
	talk.toast(tr("Vurulan hedef: %d / %d") % [bow.hits, oba.marks.size()])


## Koşul ilk kez sağlandığında bir kez true döner.
func _once(key: String, now: bool) -> bool:
	if not now or _said.has(key):
		return false
	_said[key] = true
	return true


## Serhan'ı yürütür; kayaların yanında karşıdan gelen yolcular da ona engeldir.
func _company(delta: float) -> void:
	var blocks: Array = rocks.duplicate()
	for r in life.riders:
		blocks.push_front([r[1], r[2], 1.1, 0])
	var keep: float = -1.0 if s > CARAVAN - 45.0 and s < CARAVAN + 16.0 else 0.0      # kervan sağda
	for r in raiders:
		if r.my_turn or r.warn >= 0.0:
			keep = -r.side
	var beaten: Raider = mate.live(delta, Vector3(s, lat, speed), branch, blocks, keep, talk.active or hud.dark())
	if beaten:
		beaten.stumble()
		_sfx("clash")
		_sfx("body_fall")
		if _once("gitti", true):
			mate.say(Serhan.GONE, true)


func _talk_done() -> void:
	if _after.is_valid():
		var next: Callable = _after
		_after = Callable()
		next.call()
		return
	if not _said.has("karar"):
		talk.ask("Kervancı", QUESTION, OPTIONS)
		return
	_go_on()


func _go_on() -> void:
	_trader.talking = false
	locked = false


func _decide(i: int) -> void:
	_said["karar"] = i
	if DisplayServer.get_name() != "headless":
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	if i != 0:
		_after = func() -> void:
			_go_on()
			mate.say(Serhan.REFUSED)
		talk.start(REFUSE)
		return
	Journey.helped = true
	breath_gain = 1.7                         # su: at daha çabuk toparlanır
	breath = 1.0
	_trader.talking = false
	mate.say(Serhan.LIFT, true)
	var tw: Tween = create_tween()
	tw.tween_interval(2.6)
	tw.tween_property(hud._black, "color:a", 1.0, 0.8)
	tw.tween_callback(func() -> void:
		_mend()
		_on_foot(true)
		_sfx("block"))
	StoryPlate.into(tw, self, "serhan_teker")      # tekeri birlikte takarlar
	tw.tween_interval(0.4)
	tw.tween_property(hud._black, "color:a", 0.0, 0.9)
	tw.tween_callback(func() -> void:
		_trader.talking = true
		life.farewell()
		_after = func() -> void:
			var back: Tween = hud.fade(1.0, 0.35)
			back.tween_callback(_on_foot.bind(false))
			back.tween_property(hud._black, "color:a", 0.0, 0.5)
			back.tween_callback(_go_on)
		talk.start(THANKS.slice(0, 2) + Serhan.LIFTED + THANKS.slice(2)))


## Serhan arabayı kaldırırken atından iner; konuşma bitince yeniden biner.
func _on_foot(yes: bool) -> void:
	mate.body.rider.visible = not yes
	if not yes:
		_helper.queue_free()
		return
	_helper = Folk.new()
	add_child(_helper)
	_helper.build("kervanbasi")
	_helper.position = map.point(CARAVAN + 2.9, 2.5)
	_helper.rotation_degrees.y = -20.0
	_helper.look.target = horse.position + Vector3(0, 2.3, 0)


## Teker takılır: kağnı doğrulur, kırık teker yerine geçer.
func _mend() -> void:
	_wheel.queue_free()
	var up: Node3D = _cart.get_child(0) if _cart.get_child_count() > 0 else _cart
	up.rotate_object_local(Vector3.RIGHT, 0.30)
	var w: Node3D = Kit.make("yol/kirik_teker")
	w.position = Vector3(0, 0.62, -0.72)
	_cart.add_child(w)


## Atlıları ve oku perde kapalıyken kurup birkaç kare çizer; sonra gizler.
func _prepare_band() -> void:
	for i in 3:
		var r := Raider.new()
		add_child(r)
		r.build([Color(0.22, 0.18, 0.17), Color(0.36, 0.28, 0.25), Color(0.13, 0.12, 0.13)][i])
		r.position = map.point(12.0 + i, (i - 1) * 2.0)
		r._mark.visible = true
		_ready_band.append(r)
		_tracks.follow(r.body)
	if Choices.get_choice("pecenek") == "a":
		raft = RaftRiders.new()
		add_child(raft)
		raft.build(map)
		mate.guests[Serhan.SCOUT] = raft.voice
		for e: Array in raft.riders:
			_tracks.follow(e[0])
	var a := ArrowShot.new()
	add_child(a)
	a.fly(ArrowShot.FOLLOW + ArrowShot.WAIT - 0.1, map.point(12.0, 0.0), map.point(16.0, 0.0) + Vector3.UP * 2.0)
	for i in 5:
		await get_tree().process_frame
	a.queue_free()
	if raft:
		raft.away()
	for r in _ready_band:
		r.visible = false
		r._mark.visible = false
		r.process_mode = Node.PROCESS_MODE_DISABLED


func _start_chase() -> void:
	chased = true
	lives = LIVES
	_music("savas")
	talk.toast("Kum fırtınası! Kara Tamgalı atlılar arkanda. Ünlemi görünce yana kaç, kayaları aralarına al.")
	_sfx("charge_full")
	_reveal = REVEAL if Raider.CLOSE_CHASE else 0.0
	_reveal_long = REVEAL
	_pause = 3.4
	mate.say(Serhan.AMBUSH, true)
	var back: float = (7.0 if Journey.helped else 9.5) if Raider.CLOSE_CHASE else 20.0 if Journey.helped else 32.0      # yardım eden vakit kaybetti: atlılar daha yakın
	for i in 3:
		var r: Raider = _ready_band[i]
		r.visible = true
		r.process_mode = Node.PROCESS_MODE_INHERIT
		r.fresh()
		r.s = s - back - i * (3.5 if Raider.CLOSE_CHASE else 7.0)
		r.lat = [-2.0, 2.0, 0.0][i]
		r.side = [-1.0, 1.0, 1.0][i]
		r.speed = 9.0
		r.flank = [Vector2(-5.2, 2.6), Vector2(5.2, 2.2), Vector2(-7.6, 7.0)][i]
		raiders.append(r)


## Yeni atlı bu kadar geride belirir: kamera öne bakarken yakında, arkaya nişan alınırken uzakta.
func _out_of_sight() -> float:
	return 17.0 if bow.aim <= 0.0 else 32.0


## Salın karşılığı: iki saldırı arasında Sadık'la Peçenekler gelir, iki atlıyı üstlerine alır.
func _raft_help(delta: float) -> void:
	if raft == null:
		return
	if raft.ready_to_come() and s > RAFT_AT and s < FLEE - 90.0 and shot == null and mate.duel == null \
			and not raiders.any(func(r: Raider) -> bool: return r.my_turn or r.warn >= 0.0):
		for r: Raider in raiders.slice(0, 2):          # Kayra okla düşürdüyse yerine yenisi yetişir: dövüşecek atlı olsun
			if r.gone > 0.0:
				r.join(s - _out_of_sight())
		raft.come(s, raiders.slice(0, 2))
	if raft.helping():
		_pause = maxf(_pause, 0.8)
		if raft.beside(s) and _once("sal", true):
			mate.say([[Serhan.SCOUT, Serhan.RAFT_KEPT]], true)
		if s > FLEE - 15.0 or not raft.fighting() and _said.has("sal") and not mate.busy():
			raft.turn_back()
	if raft.live(delta, Vector3(s, lat, speed), -mate.side, rocks):
		_sfx("clash")
		_sfx("body_fall")


## Yakın kovalamacada sıradaki saldıranı seçer: aynı anda yalnızca biri gelir.
func _next_attack(delta: float) -> void:
	if shot != null:
		_fly_arrow(delta)
		return
	for r in raiders:
		if r.my_turn:
			return
	_pause -= delta
	if _pause > 0.0 or s > FLEE:
		return
	_turn += 1
	if _turn == 2:                              # ikinci saldırıyı Serhan karşılar
		for r in raiders.slice(0, 2):
			if r.rest <= 0.0 and absf(r.s - s) < 10.0:
				mate.take(r)
				mate.say(Serhan.MINE_LEFT if r.lat < lat else Serhan.MINE_RIGHT, true)
				_sfx("swing_heavy")
				_pause = 2.0
				return
	if _turn % 3 == 0 and raiders[-1].can_shoot(s):      # her üçüncü saldırı okçunun; geride kaldıysa başkası saldırır
		shot = ArrowShot.new()
		add_child(shot)
		_sfx("charge")
		if _once("okcu_soz", true):
			mate.say(Serhan.ARCHER, true)
		_say("okcu", "Öndeki okçu nişan alıyor! Kızıl halka durunca içinden çık.")
		return
	for i in range(1, raiders.size() + 1):
		var n: int = (_last_raider + i) % raiders.size()
		var r: Raider = raiders[n]
		if r.rest <= 0.0 and absf(r.s - s) < 10.0:
			r.side = signf(r.lat - lat) if absf(r.lat - lat) > 0.1 else 1.0
			r.my_turn = true
			_last_raider = n
			_pause = 1.1
			return


## Okçunun oku: halka bir süre Kayra'yı izler, sonra yana uzaklığı kilitlenir.
func _fly_arrow(delta: float) -> void:
	var archer: Raider = raiders[-1]
	if archer.fear > 0.0 or s > FLEE and shot.left > ArrowShot.FLY or archer.gone > 0.0 and shot.left > ArrowShot.FLY or shot.left > ArrowShot.FLY and archer.rest > 2.0:      # geçide girildi ya da atlı kayaya çarptı: ok atılmaz
		shot.queue_free()
		shot = null
		_pause = 1.0
		return
	if shot.left > ArrowShot.WAIT:
		shot.lat = lat
	var was: float = shot.left
	var down: bool = shot.fly(delta, map.point(s, shot.lat), archer.position + Vector3.UP * 2.1)
	if was >= ArrowShot.FLY and shot.left < ArrowShot.FLY:
		_sfx("ok")
	if not down:
		return
	var hit: bool = absf(lat - shot.lat) < ArrowShot.RADIUS
	_sfx("saplan")
	shot.stick()
	shot = null
	_pause = 1.3
	if hit:
		_struck()


func _chase(delta: float) -> void:
	if Raider.CLOSE_CHASE:
		_raft_help(delta)
		_next_attack(delta)
		if raiders.is_empty():
			return
	var busy: bool = false
	for r in raiders:
		if r.warn >= 0.0:
			busy = true
	for r in raiders:
		if r.gone > 0.0:
			r.leave(delta, s, _out_of_sight() if s < FLEE else 0.0)
			r.position = map.point(r.s, r.lat)
			r.rotation.y = PI - atan(RoadMap.slope_x(r.s)) - signf(r.lat) * 0.25
			continue
		if s > FLEE:
			if brush.lit > 0:
				r.balk(delta, LIGHT_AT, raiders.find(r))
			else:
				r.fall_in(delta, s, speed, raiders.find(r))
				r.s = minf(r.s, LIGHT_AT - 5.0) if r.s < LIGHT_AT else r.s
			r.position = map.point(r.s, r.lat)
			r.rotation.y = PI - atan(RoadMap.slope_x(r.s)) + r.turn
			if r.s < s - 75.0:
				r.visible = false
			continue
		var before: float = r.warn
		if not Raider.CLOSE_CHASE and busy and r.warn < 0.0 and r.rest <= 0.0:
			r.rest = 0.25                       # aynı anda yalnızca biri vurur
		var hit: bool = r.chase(delta, s, lat, speed)
		if before < 0.0 and r.warn >= 0.0:
			busy = true
			_sfx("charge")
		elif before >= 0.0 and r.warn < 0.0:
			_sfx("swing_heavy")
		for k in rocks:
			if k[3] == 0 and r.rest < 2.0 and absf(k[0] - r.s) < 0.8 and absf(k[1] - r.lat) < k[2] + 0.2:
				r.stumble()
				if s - r.s < 14.0:
					_sfx("body_fall")
					if _once("gitti", true):
						mate.say(Serhan.GONE, true)
					_say("atli_kaya", "Bir atlı kayaya takıldı! Kayaları aralarına almaya devam et.")
		if hit:
			_struck()
			if done or lives == LIVES and not chased:
				return
		r.position = map.point(r.s, r.lat)
		r.rotation.y = PI - atan(RoadMap.slope_x(r.s))


func _struck() -> void:
	lives -= 1
	_shake = 0.6
	speed *= 0.75
	_sfx("hit")
	if lives > 0:
		if _once("vuruldu%d" % lives, lives == 2):
			mate.say(Serhan.HIT, true)
		return
	# yeniden dene: fırtınanın başına dön
	_sfx("knockdown")
	if shot != null:
		shot.queue_free()
		shot = null
	for r in raiders:
		r.visible = false
		r.process_mode = Node.PROCESS_MODE_DISABLED
	raiders.clear()
	if raft:
		raft.away()
		_said.erase("sal")
	aziz.reset()
	chased = false
	lives = LIVES
	s = SECOND + 2.0 if _said.has("ikinci") else STORM - 12.0
	lat = 0.0
	_rock = []
	speed = 0.0
	breath = 1.0
	tired = false
	mate.reset(s, lat)
	mate.say(Serhan.AGAIN, true)
	hud.fade(1.0, 0.0)
	hud.fade(0.0, 1.4)


func _arrive() -> void:
	done = true
	Journey.by_road = true
	talk.toast("Fırtına diniyor. Kapının önünde bir ateş yanıyor.")
	while mate.busy():                         # Serhan sözünü bitirsin
		await get_tree().physics_frame
		if not is_inside_tree():
			return
	var tw: Tween = hud.fade(1.0, 1.8)
	tw.tween_callback(func() -> void: WorldLoader.open(get_tree(), Journey.CAMP, "Fırtına diniyor"))


## Atı yola oturtur.
func place() -> void:
	horse.position = map.point(s, lat, branch)
	var ahead: Vector3 = map.point(s + 1.1, lat, branch)
	var back: Vector3 = map.point(s - 1.1, lat, branch)
	var turn: float = clampf(_side / maxf(speed, 3.0), -0.6, 0.6)
	horse.rotation = Vector3(-atan2(ahead.y - back.y, 2.2) * 0.8, PI - atan(RoadMap.slope_x(s, branch)) - turn, 0.0)
	horse.speed = speed
	_sand.amount_ratio = clampf(storm * 1.2 - 0.1, 0.0, 1.0)
	_hills.position = Vector3(horse.position.x, -7.0, horse.position.z)
	if _wind:
		_wind.volume_db = lerpf(-26.0, -5.0, storm)


func _process(delta: float) -> void:
	_camera(delta)


## Tanışma konuşması: kamera konuşanın yüzüne geçer.
func _face_shot() -> bool:
	if not talk.active or mate.riding:
		_talk_light.off()
		return false
	var serhan: bool = talk.speaker() == Serhan.NAME
	var who: Folk = mate.body.rider if serhan else horse.rider
	var other: Folk = horse.rider if serhan else mate.body.rider
	var head: Vector3 = who.head_point()
	var to: Vector3 = (other.head_point() - head) * Vector3(1, 0, 1)
	to = to.normalized().rotated(Vector3.UP, 0.42 if serhan else -0.42)
	who.look.target = other.head_point()
	other.look.target = head
	camera.look_at_from_position(head + to * 2.3 + Vector3(0, 0.12, 0), head + Vector3(0, -0.24, 0))
	camera.fov = 40.0
	_talk_light.aim(head, camera.position, -1.0)
	return true


## Oyun kolunda sağ çubukla nişan.
func _aim_stick(delta: float) -> void:
	var v := Vector2(Input.get_joy_axis(0, JOY_AXIS_RIGHT_X), Input.get_joy_axis(0, JOY_AXIS_RIGHT_Y))
	if v.length() > 0.2:
		_own = true
		_look.x = _turned(_look.x - v.x * 2.2 * delta)
		_look.y = clampf(_look.y + v.y * 0.9 * delta, -0.5, 0.8)


## Bakış ne kadar yana dönebilir: ok atılabilen her yerde tam arkaya da nişan alınır.
func _turned(x: float) -> float:
	return wrapf(x, -PI, PI) if chased or bow.on else clampf(x, -1.4, 1.4)


## Yay gerilirken bakışı bir atlıya döndürür: önce saldırana, yoksa en yakına. Fare oynayınca nişan oyuncunundur: nereye isterse oraya atar.
func _seek(delta: float, road: float) -> void:
	if _own:
		_foe = null
		return
	var all: Array = _foes().filter(func(e: Array) -> bool: return horse.position.distance_to(e[1]) < Archery.FOE_RANGE)
	if all.is_empty():
		_foe = null
		return
	if _foe == null or not all.any(func(e: Array) -> bool: return e[0] == _foe):
		all.sort_custom(func(a: Array, b: Array) -> bool:
			return _nearness(a[0]) < _nearness(b[0]))
		_foe = all[0][0]
	for e: Array in all:
		if e[0] == _foe:
			var to: Vector3 = e[1] - bow.view(road + _look.x, 0.0).origin
			var x: float = wrapf(atan2(-to.x, -to.z) - road, -PI, PI)
			var y: float = -(atan2(to.y, Vector2(to.x, to.z).length()) + 0.03) / 0.6
			if absf(x - _look.x) > PI:              # kısa yoldan dönsün
				x += TAU * signf(_look.x - x)
			_look = _look.lerp(Vector2(x, clampf(y, -0.5, 0.8)), 1.0 - exp(-lerpf(9.0, 2.5, bow.pull) * minf(delta, 0.1)))
			_look.x = wrapf(_look.x, -PI, PI)


func _nearness(r: Raider) -> float:
	return absf(r.s - s) + absf(r.lat - lat) - (20.0 if r.my_turn or r.warn >= 0.0 else 0.0)


func _camera(delta: float) -> void:
	if _face_shot():
		return
	var fast: float = clampf((speed - CRUISE) / (GALLOP - CRUISE), 0.0, 1.0)
	if speed > 1.0 and bow.aim <= 0.0 and (chased or not bow.on):      # fare bırakılınca bakış yola döner
		_look = _look.lerp(Vector2.ZERO, 1.0 - exp(-(1.4 if chased else 0.8) * delta))
	var road: float = -atan(RoadMap.slope_x(s + 4.0, branch))
	if chased and bow.aim > 0.0:
		_seek(delta, road)
	else:
		_foe = null
		if bow.aim <= 0.0 and absf(_look.x) < 0.5:
			_own = false
	var yaw: float = road + _look.x
	var show: float = 0.0
	if _reveal > 0.0:
		_reveal = maxf(0.0, _reveal - minf(delta, 0.1))
		show = smoothstep(0.0, 0.7, _reveal_long - _reveal) * smoothstep(0.0, 0.6, _reveal)
		yaw += show * 2.75
	# Yakın ve yüksekçe: atın başının üstünden öndeki taşlar görünsün. Sayılar: geri, yukarı, yana.
	var back := Vector3(sin(yaw), 0, cos(yaw))
	var want: Vector3 = horse.position + back * (CAM.x + fast * 0.35) + Vector3.UP * (CAM.y + _look.y * 3.0) + back.cross(Vector3.UP) * CAM.z
	var floor_y: float = map.height(want.x, -want.z) + 0.7
	want.y = maxf(want.y, floor_y)
	camera.position = want if delta >= 1.0 else camera.position.lerp(want, 1.0 - exp(-14.0 * delta))
	var aim: Vector3 = map.point(s + CAM_AHEAD, lat * 0.85, branch) + Vector3.UP * 0.9
	aim = aim.lerp(horse.position + Vector3.UP * 1.6 - back * 8.0, maxf(smoothstep(0.05, 0.5, absf(_look.x)), show))
	camera.look_at(aim)
	if bow.aim > 0.0:                          # yay gerilirken omuz kamerası
		_aim_stick(delta)
		var t: Transform3D = bow.view(yaw, -0.03 - _look.y * 0.6)
		camera.transform = t if bow.aim >= 1.0 else camera.transform.interpolate_with(t, smoothstep(0.0, 1.0, bow.aim))
		camera.fov = lerpf(camera.fov, 52.0, 1.0 - exp(-6.0 * minf(delta, 1.0)))
		return
	camera.fov = lerpf(camera.fov, 62.0 + 8.0 * fast, 1.0 - exp(-3.0 * minf(delta, 1.0)))
	_shake = maxf(0.0, _shake - delta)
	if _shake > 0.0:
		camera.rotate_object_local(Vector3.RIGHT, randf_range(-0.03, 0.03) * _shake * 2.0)
		camera.rotate_object_local(Vector3.UP, randf_range(-0.03, 0.03) * _shake * 2.0)


func use() -> void:
	if talk.active:
		talk.advance()


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		if bow.aim > 0.0 and event.relative.length() > 2.0 or absf(_look.x) > 0.5:
			_own = true
		_look.x = _turned(_look.x - event.relative.x * 0.0025)
		_look.y = clampf(_look.y + event.relative.y * 0.0015, -0.5, 0.8)
		return
	if event.is_echo() or not event.is_pressed():
		return
	if event is InputEventKey and event.physical_keycode == KEY_ESCAPE or event is InputEventJoypadButton and event.button_index == JOY_BUTTON_START:
		get_viewport().set_input_as_handled()
		if talk.leaving():
			done = true
			get_tree().change_scene_to_file(MENU)
	elif event is InputEventKey and event.physical_keycode in [KEY_E, KEY_ENTER] or event is InputEventJoypadButton and event.button_index == JOY_BUTTON_A or event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		get_viewport().set_input_as_handled()
		use()


func _exit_tree() -> void:
	FootGround.surface = Callable()
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	Quality.restore(get_viewport())
	Kit.clear()
