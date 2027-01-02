extends Node3D
## Gece kanyonunda geçen sahnelerin ortak gövdesi: gökyüzü, ay, zemin, oyuncu, konuşma ve yazılar.
## Kullananlar: hideout.gd (sığınak baskını), trail.gd (iz sürme).

const Kit := preload("res://scripts/world/world_kit.gd")
const Quality := preload("res://scripts/world/world_quality.gd")
const Walker := preload("res://scripts/world/world_walker.gd")
const Folk := preload("res://scripts/world/folk_body.gd")
const Sneak := preload("res://scripts/world/sneak_moves.gd")
const TalkLight := preload("res://scripts/world/talk_light.gd")
const TalkBox := preload("res://scripts/world/talk_box.gd")
const Hud := preload("res://scripts/world/ride_hud.gd")
const StoryPlate := preload("res://scripts/world/story_plate.gd")
const Campfire := preload("res://scripts/world/campfire.gd")
const Ground := preload("res://scripts/world/hideout_ground.gd")
const Lines := preload("res://scripts/world/hideout_lines.gd")
const Journey := preload("res://scripts/world/journey.gd")
const WorldLoader := preload("res://scripts/world/world_loader.gd")
const Balloon := preload("res://scripts/world/balloon.gd")
const UiStyle := preload("res://scripts/ui/ui_style.gd")

const FACE := {Lines.SCOUT: "gozcu", Lines.WATCHMAN: "nobetci"}

var ground := Ground.new()
var env: Environment
var moon: DirectionalLight3D
var fires: Array = []
var player: Walker
var talk: TalkBox
var hud: Hud
var talk_light := TalkLight.new()
var _then: Callable
var _people: Dictionary = {}           # konuşan adı -> gövde
var _whispers: Dictionary = {}         # ad -> Balloon: uzaktan söylenenler. Söz ekrandaki kutuda, ad kişinin başının üstünde
var _whisper: Balloon                  # şu an konuşan
var _whisper_left: float = 0.0
var _aim: Label
var _shade: Label
var _keys: Label
var _leaving: bool = false
var _menu: bool = false


## Oyuncuyu, konuşma kutusunu ve perdeyi kurar; x, y'de dir yönüne bakar.
func _stage(x: float, y: float, dir: Vector3) -> void:
	player = Walker.new()
	player.position = _at(x, y) + Vector3.UP * 0.15
	add_child(player)
	Sneak.teach(player.body.skeleton(), player.body.player)
	player.face(dir)
	player.yaw = atan2(-dir.x, -dir.z)
	_people["Kayra"] = player.body
	add_child(talk_light)
	hud = Hud.new()
	add_child(hud)
	hud.only_curtain()
	talk = TalkBox.new()
	add_child(talk)
	talk.clues_visible(false)
	talk.finished.connect(func() -> void: _then.call())
	_labels()
	apply_quality()
	if DisplayServer.get_name() != "headless":
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	var sfx: Node = get_node_or_null("/root/Sfx")
	if sfx:
		sfx.play_music("hikaye")
	player.locked = true


func _labels() -> void:
	var ui := CanvasLayer.new()
	ui.layer = 3
	add_child(ui)
	_aim = _label(ui, Vector2(60, 44), Vector2(900, 50), 36, Color(1.0, 0.86, 0.5))
	_shade = _label(ui, Vector2(60, 100), Vector2(700, 50), 36, Color.WHITE)
	_keys = _label(ui, Vector2(60, 150), Vector2(900, 40), 26, Color(0.85, 0.82, 0.75))
	_aim.visible = false
	_shade.visible = false
	_keys.visible = false


## [model, x, y, açı, ölçek, çarpışma] satırlarını yerleştirir.
func _place(places: Array) -> void:
	for p: Array in places:
		var n: Node3D = Kit.make(p[0], p[5])
		n.position = _at(p[1], p[2]) - Vector3(0, 0.08 if str(p[0]).begins_with("yol/kaya") else 0.0, 0)
		n.rotation.y = deg_to_rad(float(p[3]))
		n.scale = Vector3.ONE * float(p[4])
		add_child(n)


## Yanındakilerin sözü ekrandaki kutuda çıkar (oyunu durdurmaz). Aynı anda tek kişi konuşur.
func _tell(who: String, text: String, time: float = 2.8) -> void:
	if not _whispers.has(who):
		var b: Balloon = Balloon.make(who, FACE[who])
		b.position.y = 1.7
		_people[who].add_child(b)
		_whispers[who] = b
	if _whisper and _whisper != _whispers[who]:
		_whisper.modulate.a = 0.0
		_whisper.outline_modulate.a = 0.0
		_whisper.words = ""
	_whisper = _whispers[who]
	_whisper.words = tr(text)
	_whisper_left = time


func _fade_whisper(delta: float) -> void:
	if _whisper == null:
		return
	_whisper_left = maxf(0.0, _whisper_left - delta)
	_whisper.modulate.a = move_toward(_whisper.modulate.a, 1.0 if _whisper_left > 0.0 and not talk.active else 0.0, delta * 4.0)
	_whisper.outline_modulate.a = _whisper.modulate.a


## Havada duran, her uzaklıktan okunan işaret ("?", "!", iz numarası).
static func sign_label(size: int) -> Label3D:
	var l := Label3D.new()
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	l.fixed_size = true
	l.pixel_size = 0.00095
	l.font_size = size
	l.outline_size = 14
	l.modulate = Color(1.0, 0.94, 0.78)
	l.outline_modulate = Color(0.05, 0.03, 0.02)
	l.no_depth_test = true
	l.render_priority = 5
	l.outline_render_priority = 4
	l.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	return l


## Konuşurken ağız ve bakışlar.
func _talk_faces() -> void:
	var who: String = talk.speaker()
	for n: String in _people:
		_people[n].talking = n == who
		_people[n].look.target = player.global_position + Vector3(0, 1.5, 0) if n != "Kayra" else Vector3.INF


func _at(x: float, y: float) -> Vector3:
	return Vector3(x, ground.shape(x, y).x, -y)


func apply_quality(level: int = -1) -> void:
	var st: Node = get_node_or_null("/root/Settings")
	if level < 0:
		level = int(st.graphics) if st else Quality.DEFAULT
	Quality.apply(level, env, moon, fires.map(func(c: Campfire) -> OmniLight3D: return c.light), get_viewport())
	env.ssr_enabled = false
	talk_light.look(Color(1.0, 0.70, 0.46), Color(0.60, 0.68, 0.98), Color(0.55, 0.70, 1.0), Vector3(0.55, 0.55, 1.1), level)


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
	env.ambient_light_color = Color(0.34, 0.42, 0.74)
	env.ambient_light_energy = 0.42
	env.tonemap_mode = Environment.TONE_MAPPER_AGX
	env.tonemap_exposure = 1.45
	env.glow_intensity = 0.6
	env.glow_bloom = 0.04
	env.glow_hdr_threshold = 1.1
	env.fog_light_color = Color(0.17, 0.19, 0.32)
	env.fog_density = 0.006
	env.fog_sky_affect = 0.1
	env.volumetric_fog_density = 0.008
	env.volumetric_fog_albedo = Color(0.80, 0.80, 0.90)
	env.volumetric_fog_length = 60.0
	env.ssao_radius = 1.0
	env.ssao_intensity = 2.0
	env.adjustment_enabled = true
	env.adjustment_saturation = 1.06
	env.adjustment_contrast = 1.04
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	moon = DirectionalLight3D.new()
	moon.rotation_degrees = Vector3(-52, 152, 0)
	moon.light_color = Color(0.55, 0.66, 1.0)
	moon.light_energy = 0.40
	moon.shadow_enabled = true
	moon.shadow_blur = 1.4
	add_child(moon)


func _ground(dalga: float = 0.45) -> void:
	var m := ShaderMaterial.new()
	m.shader = preload("res://assets/world/shaders/kum_zemin.gdshader")
	for d in [["kum", "kum"], ["kum_n", "kum_n"], ["yol", "toprak"], ["yol_n", "toprak_n"], ["kaya", "kaya"], ["kaya_n", "kaya_n"], ["cakil", "cakil"], ["cakil_n", "cakil_n"], ["eski_iz", "eski_iz"]]:
		m.set_shader_parameter(d[0], load(Kit.TEX % d[1]))
	m.set_shader_parameter("dalga", dalga)
	ground.build(self, m)


func _solid(radius: float, pos: Vector3, tall: float = 1.8) -> StaticBody3D:
	var b := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var c := CylinderShape3D.new()
	c.radius = radius
	c.height = tall
	cs.shape = c
	b.position = pos + Vector3(0, tall * 0.5, 0)
	b.add_child(cs)
	add_child(b)
	return b


func _person(model: String, pos: Vector3, to: Vector3, idle: String, swap: Dictionary = {}) -> Folk:
	var f := Folk.new()
	add_child(f)
	f.build(model, idle, swap)
	f.position = pos
	f.rotation.y = atan2(to.x, to.z)
	return f


func _label(to: Node, pos: Vector2, sz: Vector2, font: int, col: Color) -> Label:
	var l := Label.new()
	l.position = pos
	l.size = sz
	l.add_theme_font_size_override("font_size", font)
	l.add_theme_color_override("font_color", col)
	UiStyle.outline(l)
	to.add_child(l)
	return l


func _talk(lines: Array, who: Folk, then: Callable) -> void:
	_then = then
	player.locked = true
	player.velocity = Vector3.ZERO
	player.body.listening = true
	player.talk_view(who.global_position)
	player.face(who.global_position - player.global_position)
	talk_light.aim(who.head_point(), player.talk_eye())
	_keys.visible = false
	_shade.visible = false
	talk.start(lines)


func _end_talk() -> void:
	player.locked = false
	player.body.listening = false
	player.talk_view(Vector3.INF)
	talk_light.off()
	for n: String in _people:
		_people[n].talking = false


func _objective(t: String) -> void:
	_aim.text = tr(t)
	_aim.visible = true
	_aim.modulate = Color(2.0, 1.8, 1.4)
	create_tween().tween_property(_aim, "modulate", Color.WHITE, 1.2)


func _exit_tree() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	Quality.restore(get_viewport())
	Kit.clear()
