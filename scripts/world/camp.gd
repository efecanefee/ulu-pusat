extends Node3D
## Köy kapısının önünde, fırtına dindikten sonra: Ak Sakal Kutluğ ile ateş başı.
## Oyuncu ne soracağını seçer; her konu bir kez konuşulur. Ana hikâyeyi değiştirmez, sırları açık etmez.

const FootGround := preload("res://scripts/world/foot_ground.gd")
const Kit := preload("res://scripts/world/world_kit.gd")
const Quality := preload("res://scripts/world/world_quality.gd")
const Horse := preload("res://scripts/world/horse_body.gd")
const Folk := preload("res://scripts/world/folk_body.gd")
const TalkBox := preload("res://scripts/world/talk_box.gd")
const Hud := preload("res://scripts/world/ride_hud.gd")
const Campfire := preload("res://scripts/world/campfire.gd")
const WorldLoader := preload("res://scripts/world/world_loader.gd")
const Journey := preload("res://scripts/world/journey.gd")
const CampGround := preload("res://scripts/world/camp_ground.gd")
const MemoryBow := preload("res://scripts/world/memory_bow.gd")
const Bell := preload("res://scripts/world/saddle_bell.gd")
const Serhan := preload("res://scripts/world/serhan_lines.gd")
const Companion := preload("res://scripts/world/companion.gd")
const MENU := "res://scenes/main/main_menu.tscn"

const HELPED := [["Kutluğ", "Geç kaldın. Et iki kere soğudu."], ["Kayra", "Yolda bir kervancıya yardım ettim."], ["Kutluğ", "Biliyorum. Senden önce geçti, bütün yol seni anlatmış. Otur, soğuk et de yenir."]]
const PASSED := [["Kutluğ", "Erken geldin. Fırtınadan önce bir ateş gördüm geride. Bir kervancının ateşi."], ["Kayra", "Tekeri kırılmıştı."], ["Kutluğ", "Bu gece yalnız, desene. Otur."]]
const GATE := [["Kayra", "Kapı neden kapalı?"], ["Kutluğ", "Uygurlar fırtınada kapı açmaz. Ay yükselince açarlar. O zamana kadar ateş bizim."]]
## Sorular: [düğme yazısı, konuşma, kimlik]
const ASKS := [
	["Atlılar kimdi?", [["Kayra", "Kumun içindeki atlılar. Yüzleri örtülüydü."], ["Kutluğ", "Kara Tamgalılar. Yüzlerini örterler, çünkü adlarını Kara Tolun'a verdiler. Adı olmayanın yüze de ihtiyacı kalmaz."], ["Kayra", "Beni nereden tanıyorlar?"], ["Kutluğ", "Seni tanımıyorlar, oğul. Sırtındakini tanıyorlar."]], "atli"],
	["Umay'ı hatırlıyor musun?", [["Kutluğ", "Altı yaşındaydı. Yayı boyundan uzundu. Bana \"Usta, sen neden hiç vuramıyorsun?\" diye sordu."], ["Kayra", "Ne dedin?"], ["Kutluğ", "Yaşlandım, dedim. \"Hayır,\" dedi, \"acele ediyorsun.\""], ["Kayra", "Hâlâ öyle söyler."], ["Kutluğ", "O zaman hâlâ haklıdır. Yarın Bitig Er'in karşısında aklında olsun."]], "umay"],
	["Pusat neden titriyor?", [["Kayra", "Kılıç titriyor. Ateşin yanında bile."], ["Kutluğ", "Demir gece soğur."], ["Kayra", "Bu soğuk değil."]], "pusat"],
]
const TalkLight := preload("res://scripts/world/talk_light.gd")
const VISION := [["Ses", "Bu kez farklı olacak."]]
const AFTER := [["Kutluğ", "Kayra. Kayra! Ne gördün?"], ["Kayra", "Ateşin öbür yanında biri vardı. Yüzünü göremedim."], ["Kutluğ", "...Ateşe çok baktın. Gözünü ateşe değil, ateşin başındakine ver."]]
const BYE := [["Kutluğ", "Ay yükseldi. Bak, kapıyı açıyorlar."], ["Kayra", "Sen gelmiyor musun?"], ["Kutluğ", "Ateş sönene kadar beklerim. Unutma: Bitig Er sabırlıdır. Sen ondan sabırlı ol."]]

var map := CampGround.new()
var env: Environment
var moon: DirectionalLight3D
var fire: Campfire
var kutlug: Folk
var kayra: Folk
var serhan: Folk
var camera: Camera3D
var hud: Hud
var talk: TalkBox
var asked: Array = []
var leaving: bool = false
var _who: String = ""
var _t: float = 0.0
var _then: Callable
var _ghost: Node3D
var _ghost_mat: ShaderMaterial
var _center: Vector3
var _hide: float = 0.0
var _light := TalkLight.new()
var memory: MemoryBow                    # Umay'ın sorusu; gösterilince silinir
var _gazing: bool = false                # Kayra ateşe dalmış: hatıradan önce ve sonra
var _wide: SceneTreeTimer


func _ready() -> void:
	FootGround.surface = FootGround.from_height(func(x: float, z: float) -> float: return map.shape(x, -z).x)
	_center = map.center()
	_sky_and_light()
	_ground()
	fire = Campfire.new()
	fire.position = _center
	add_child(fire)
	fire.build(2.3, 13.0, -6.0)
	fire.light.omni_attenuation = 0.75          # yakındaki yüzler patlamasın, uzak kum da ışık alsın
	kutlug = _sit("kutlug", Vector3(-1.45, 0, -0.35), "otur")
	kayra = _sit("kayra", Vector3(1.40, 0, 0.30), "otur")
	serhan = _sit("kervanbasi", Vector3(0.62, 0, -1.42), "otur")
	kutlug.look.target = _head(kayra)
	kayra.look.target = _head(kutlug)
	serhan.look.target = _center + Vector3(0, 0.45, 0)
	_props()
	_ghost_setup()
	camera = Camera3D.new()
	camera.far = 600.0
	camera.near = 0.05
	add_child(camera)
	camera.current = true
	hud = Hud.new()
	add_child(hud)
	hud.only_curtain()
	talk = TalkBox.new()
	add_child(talk)
	talk.clues_visible(false)
	talk.finished.connect(_next)
	talk.chosen.connect(_pick)
	add_child(_light)
	memory = MemoryBow.new()
	add_child(memory)
	apply_quality()
	_shot(1.0)
	_warm_up()
	if DisplayServer.get_name() != "headless":
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	var sfx: Node = get_node_or_null("/root/Sfx")
	if sfx:
		sfx.play_music("hikaye")
	_say_later(1.7, (HELPED if Journey.helped else PASSED) + GATE + Serhan.CAMP, _ask)


## Perde kapalıyken hatıralar birer kez çizilsin: başlarken oyun takılmasın.
func _warm_up() -> void:
	_swap(true)
	for i in 6:
		await get_tree().process_frame
		if not is_inside_tree():                   # sahne bu arada değiştiyse
			return
		if i == 2:
			_swap(false)
	_ghost.visible = false
	hud.fade(0.0, 2.2)


func apply_quality(level: int = -1) -> void:
	var st: Node = get_node_or_null("/root/Settings")
	if level < 0:
		level = int(st.graphics) if st else Quality.DEFAULT
	if memory:
		memory.apply_quality(level, get_viewport())
	Quality.apply(level, env, moon, [], get_viewport())
	env.fog_enabled = true
	env.ssr_enabled = false
	_light.look(Color(1.0, 0.62, 0.36), Color(0.62, 0.66, 0.95), Color(0.55, 0.70, 1.0), Vector3(0.60, 0.42, 1.1), level)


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
	env.ambient_light_color = Color(0.34, 0.40, 0.70)
	env.ambient_light_energy = 0.42
	env.tonemap_mode = Environment.TONE_MAPPER_AGX
	env.tonemap_exposure = 1.35
	env.glow_intensity = 0.6
	env.glow_bloom = 0.04
	env.glow_hdr_threshold = 1.1
	env.fog_light_color = Color(0.20, 0.18, 0.30)
	env.fog_density = 0.0028
	env.fog_sky_affect = 0.1
	env.volumetric_fog_density = 0.0045
	env.volumetric_fog_albedo = Color(0.85, 0.80, 0.80)
	env.volumetric_fog_length = 60.0
	env.ssao_radius = 1.0
	env.ssao_intensity = 2.0
	env.adjustment_enabled = true
	env.adjustment_saturation = 1.08
	env.adjustment_contrast = 1.04
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	moon = DirectionalLight3D.new()
	moon.rotation_degrees = Vector3(-26, 158, 0)
	moon.light_color = Color(0.55, 0.66, 1.0)
	moon.light_energy = 0.55
	moon.shadow_enabled = true
	moon.shadow_blur = 1.4
	add_child(moon)


func _ground() -> void:
	var m := ShaderMaterial.new()
	m.shader = preload("res://assets/world/shaders/kum_zemin.gdshader")
	for d in [["kum", "kum"], ["kum_n", "kum_n"], ["yol", "toprak"], ["yol_n", "toprak_n"], ["kaya", "kaya"], ["kaya_n", "kaya_n"], ["cakil", "cakil"], ["cakil_n", "cakil_n"], ["eski_iz", "eski_iz"]]:
		m.set_shader_parameter(d[0], load(Kit.TEX % d[1]))
	m.set_shader_parameter("dalga", 0.45)
	map.build_near(self, m)


func _sit(model: String, off: Vector3, idle: String) -> Folk:
	var f := Folk.new()
	add_child(f)
	f.build(model, idle)
	f.position = _center + off
	f.rotation.y = atan2(-off.x, -off.z)
	var rug: Node3D = Kit.make("hali_kirmizi" if model == "kutlug" else "hali_mavi")
	rug.scale = Vector3(0.75, 1.0, 0.60)
	rug.position = f.position + Vector3(off.x, 0, off.z).normalized() * 0.1 + Vector3.UP * 0.005
	rug.rotation.y = f.rotation.y
	add_child(rug)
	return f


func _put(model: String, off: Vector3, yaw: float, size: float = 1.0) -> Node3D:
	var n: Node3D = Kit.make(model)
	n.position = Vector3(_center.x + off.x, map.height(_center.x + off.x, -(_center.z + off.z)) + off.y, _center.z + off.z)
	n.rotation.y = deg_to_rad(yaw)
	n.scale = Vector3.ONE * size
	add_child(n)
	return n


func _props() -> void:
	_put("yol/siginak", Vector3(-3.5, 0, -2.6), 42.0, 1.15)
	_put("yol/odun", Vector3(-0.3, 0, -2.2), 12.0)
	_put("kup", Vector3(-2.5, 0, 0.55), 20.0, 0.55)
	_put("yol/sandik", Vector3(-3.2, 0, -1.0), 62.0, 0.8)
	_put("yol/balbal", Vector3(4.6, -0.05, -5.0), 205.0, 1.1)
	_put("yol/kaya_2", Vector3(3.3, -0.12, 1.4), 40.0, 0.8)
	_put("yol/kaya_1", Vector3(6.5, -0.2, -2.0), 100.0, 1.2)
	for d in [[2.9, -2.6, 0.9], [-1.6, 3.4, 0.8], [5.2, -3.4, 1.2], [-5.6, 0.5, 1.1], [1.6, -6.0, 1.0], [3.9, 2.8, 0.7], [-2.6, -5.8, 1.2]]:
		_put("yol/ot", Vector3(d[0], -0.05, d[1]), d[0] * 70.0, d[2])
	var pusat_spot := Horse.new()                       # üç at bağlı bekler
	add_child(pusat_spot)
	pusat_spot.build()
	pusat_spot.position = _put("yol/ot", Vector3(3.4, -0.05, -4.9), 0.0, 0.6).position
	pusat_spot.rotation.y = deg_to_rad(-115)
	var grey := Horse.new()
	add_child(grey)
	grey.build("", Color(0.75, 0.72, 0.70))
	grey.position = _put("yol/ot", Vector3(1.5, -0.05, -5.9), 0.0, 0.5).position
	grey.rotation.y = deg_to_rad(-80)
	var his := Horse.new()                              # Serhan'ın atı: susturulmuş çan ateşin ışığında görünür
	add_child(his)
	his.build("", Companion.COAT)
	his.position = _put("yol/ot", Vector3(-0.55, -0.05, -4.3), 0.0, 0.5).position
	his.rotation.y = deg_to_rad(-78)
	Bell.new().hang(his)
	# uzakta köyün kapısı ve ışıkları
	var g: Vector3 = map.gate()
	for d in [["kapi", 0.0, 0.0], ["sur", -8.7, 0.6], ["sur", -14.7, 0.6], ["sur", -20.7, 0.6], ["sur", -26.7, 0.6], ["sur", 8.7, 0.6], ["sur", 14.7, 0.6], ["sur", 20.7, 0.6], ["sur", 26.7, 0.6]]:
		var n: Node3D = Kit.make(d[0])
		n.position = g + Vector3(d[1], 0, -d[2])
		add_child(n)
	for d in [[-13.0, 9.0, 1.2], [-21.0, 12.0, 1.4], [12.0, 9.5, 1.3], [20.0, 13.0, 1.2], [4.0, 17.0, 1.5], [-5.0, 19.0, 1.4]]:
		var n: Node3D = Kit.make("ev")
		n.position = g + Vector3(d[0], 0, -d[1])
		n.rotation.y = PI
		n.scale = Vector3.ONE * float(d[2])
		add_child(n)
	for d in [[-3.6, 9.0, 2.8, 3.0], [3.6, 9.0, 2.8, 3.0], [0.0, 2.2, 3.7, 4.0], [0.0, -4.0, 3.2, 6.0]]:
		if absf(d[0]) > 1.0:
			var pole: Node3D = Kit.make("fener_diregi")
			pole.position = g + Vector3(d[0], 0, d[1])
			pole.rotation.y = 0.0 if d[0] < 0.0 else PI
			add_child(pole)
		var l := OmniLight3D.new()
		l.position = g + Vector3(d[0] * 0.76, d[2], d[1])
		l.light_color = Color(1.0, 0.65, 0.36)
		l.light_energy = d[3]
		l.omni_range = 15.0
		add_child(l)


func _head(f: Folk) -> Vector3:
	return f.global_position + Vector3(0, 0.80, 0)


func _ghost_setup() -> void:
	_ghost_mat = ShaderMaterial.new()
	_ghost_mat.shader = preload("res://assets/world/shaders/hayalet.gdshader")
	var solid := ShaderMaterial.new()
	solid.shader = preload("res://assets/world/shaders/hayalet_derinlik.gdshader")
	solid.render_priority = -1
	solid.next_pass = _ghost_mat
	_ghost = Folk.new()
	add_child(_ghost)
	_ghost.build("atli", "dur")
	for mi: MeshInstance3D in _ghost.find_children("*", "MeshInstance3D", true, false):
		if mi.name == "golge":
			mi.visible = false
			continue
		mi.material_override = solid
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_ghost.position = _center + Vector3(-0.35, 0.0, -2.0)
	_ghost.rotation.y = 0.55
	_ghost_mat.set_shader_parameter("guc", 0.0)


# --- Konuşma akışı ---

func _say_later(sec: float, lines: Array, then: Callable) -> void:
	_then = then
	await get_tree().create_timer(sec).timeout
	if not leaving:
		talk.start(lines)


func _next() -> void:
	if _then.is_valid():
		_then.call()


func _left() -> Array:
	return (ASKS + [Serhan.ASK_BELL, Serhan.ASK_GUARD]).filter(func(a: Array) -> bool: return not a[2] in asked)


func _ask() -> void:
	var opts: Array = _left().map(func(a: Array) -> String: return a[0])
	opts.append("Vakit geldi, kalkalım.")
	talk.ask("Kutluğ", "Gece uzun. Sor, aklında ne varsa." if asked.is_empty() else "Başka?", opts)


func _pick(i: int) -> void:
	var left: Array = _left()
	if DisplayServer.get_name() != "headless":
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	if i >= left.size():
		_bye()
		return
	asked.append(left[i][2])
	_then = _memory if left[i][2] == "pusat" else _silence if left[i][2] == "can" else _after_topic
	talk.start(left[i][1])


func _after_topic() -> void:
	if _left().is_empty():
		_bye()
	else:
		_ask()


## "Oradaydım." sözünden sonra iki saniye yalnız ateşin sesi: kamera Kayra'nın yüzünde.
func _silence() -> void:
	_gazing = true
	_who = "Ateş"
	_t = 0.0
	kayra.look.target = _head(serhan)
	await get_tree().create_timer(2.0).timeout
	_gazing = false
	if leaving:
		return
	kayra.look.target = _head(kutlug)
	_then = _after_topic
	talk.start(Serhan.BELL_END)


## Kayra ateşe dalar; alevin altını Umay'la geçen bir akşama açılır.
func _memory() -> void:
	if memory == null:
		_vision()
		return
	_gazing = true
	_who = "Ateş"
	_t = 0.0
	kayra.look.target = _center + Vector3(0, 0.35, 0)
	var sfx: Node = get_node_or_null("/root/Sfx")
	if sfx:
		sfx.play("ani", -4.0)
	var tw := create_tween()
	tw.tween_interval(1.1)
	tw.tween_method(memory.veil, 0.0, 1.0, 0.45)
	tw.tween_callback(func() -> void:
		_swap(true)
		_wide = get_tree().create_timer(4.0)          # önce tablo gibi geniş çekim; basınca kısalır
		_wide.timeout.connect(_memory_talk))
	tw.tween_method(memory.veil, 1.0, 0.0, 0.5)


func _memory_talk() -> void:
	_wide = null
	_then = _memory_end
	talk.start(MemoryBow.LINES)


func _memory_end() -> void:
	var tw := create_tween()
	tw.tween_interval(0.7)
	tw.tween_method(memory.veil, 0.0, 1.0, 0.45)
	tw.tween_callback(func() -> void: _swap(false))
	tw.tween_method(memory.veil, 1.0, 0.0, 0.5)
	tw.tween_interval(0.5)
	tw.tween_callback(func() -> void:
		memory.queue_free()
		memory = null
		_gazing = false
		_vision())


## Kampla hatıra arasında geçiş: kamera, ışık ve gök birlikte değişir.
func _swap(to_memory: bool) -> void:
	if to_memory:
		_light.off()
		_light.snap()
		memory.open()
	else:
		memory.close()
		camera.current = true
	moon.visible = not to_memory


## Pusat bir hatırasını gösterir: ateş mavileşir, öbür yanda yüzü olmayan bir alp belirir.
func _vision() -> void:
	_who = "Ses"
	_ghost.visible = true
	kayra.look.target = _ghost.position + Vector3(0, 1.6, 0)
	var sfx: Node = get_node_or_null("/root/Sfx")
	if sfx:
		sfx.play("ani", 2.0)
	var tw := create_tween()
	tw.tween_method(_haunt, 0.0, 1.0, 1.6)
	tw.tween_interval(0.5)
	tw.tween_callback(func() -> void:
		_then = _vision_end
		talk.start(VISION))


func _vision_end() -> void:
	var tw := create_tween()
	tw.tween_method(_haunt, 1.0, 0.0, 0.7)
	tw.tween_callback(func() -> void:
		_ghost.visible = false
		kayra.look.target = _head(kutlug)
		_then = _after_topic
		talk.start(AFTER + Serhan.AFTER_VISION))


func _haunt(k: float) -> void:
	_ghost_mat.set_shader_parameter("guc", k)
	fire.haunt(k)
	env.adjustment_saturation = lerpf(1.08, 0.7, k)
	env.ambient_light_energy = lerpf(0.42, 0.20, k)


func _bye() -> void:
	_then = _leave
	talk.start(BYE + Serhan.CAMP_BYE)


func _leave() -> void:
	if leaving:
		return
	leaving = true
	var tw: Tween = hud.fade(1.0, 1.4)
	tw.tween_callback(func() -> void: WorldLoader.open(get_tree(), Journey.VILLAGE, "Köy kapısı açılıyor"))


# --- Kamera: konuşana göre kesme, her çekimde ağır bir kayma ---

func _process(delta: float) -> void:
	_t += delta
	var who: String = talk.speaker()
	if memory and memory.on:
		memory.speak(who)
		return
	if talk.asking():
		who = "Soru"
	elif who == "":
		who = _who if _ghost.visible or _gazing else ""
	if who != _who:
		_who = who
		_t = 0.0
	kutlug.talking = talk.active and _who == "Kutluğ"
	kayra.talking = talk.active and _who == "Kayra"
	serhan.talking = talk.active and _who == Serhan.NAME
	_shot(delta)


func _shot(_delta: float) -> void:
	var slow: float = minf(_t, 14.0)
	_light.off()
	match _who:
		"Kutluğ":
			_close(kutlug, 0.62, slow, 1.0)
		"Kayra":
			_close(kayra, -0.55, slow, -1.0)
		Serhan.NAME:
			_close(serhan, 0.45, slow, 1.0)
		"Ateş":                                   # hatıradan önce: yavaşça yüzüne yaklaşır
			_close(kayra, -0.42, slow * 6.0, -1.0)
		"Soru":                                   # seçenekler solda: iki kişi sağda dursun
			_frame(_center + Vector3(-1.0, 1.25, 3.9 - slow * 0.03), _center + Vector3(-1.05, 0.75, 0.0), 50.0)
		"Ses":
			_frame(_center + Vector3(1.75, 1.12, 1.9 - slow * 0.05), _center + Vector3(-0.35, 1.05, -2.0), 46.0)
		_:
			_frame(_center + Vector3(0.5 - slow * 0.03, 1.55, 5.6 - slow * 0.06), _center + Vector3(0.1, 0.95, 0.0), 48.0)


func _close(f: Folk, side: float, slow: float, key: float) -> void:
	var head: Vector3 = _head(f)
	var out: Vector3 = f.global_basis.z.rotated(Vector3.UP, side)
	_frame(head + out * (1.55 - slow * 0.012) + Vector3(0, 0.10, 0), head + Vector3(0, -0.19, 0), 40.0)
	_light.aim(head + Vector3(0, 0.08, 0), camera.position, key)
	_light.snap()


func _frame(from: Vector3, to: Vector3, fov: float) -> void:
	camera.look_at_from_position(from, to)
	camera.fov = fov


func use() -> void:
	if _wide:
		_wide.time_left = 0.0
	talk.advance()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_echo() or not event.is_pressed():
		return
	if event is InputEventKey and event.physical_keycode == KEY_ESCAPE or event is InputEventJoypadButton and event.button_index == JOY_BUTTON_START:
		get_viewport().set_input_as_handled()
		leaving = true
		get_tree().change_scene_to_file(MENU)
	elif event is InputEventKey and event.physical_keycode in [KEY_E, KEY_ENTER] or event is InputEventJoypadButton and event.button_index == JOY_BUTTON_A or event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		get_viewport().set_input_as_handled()
		use()


func _exit_tree() -> void:
	FootGround.surface = Callable()
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	Quality.restore(get_viewport())
	Kit.clear()
