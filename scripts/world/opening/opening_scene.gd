extends "res://scripts/world/steppe_props.gd"
## Açılış sahnelerinin ortak tabanı. Alt sınıf build() ile mekânı kurar, play() ile akışı yazar.
## Bütün beklemeler `tick` ile yapılır: sahne atlanıp silinince yarım kalan akış sessizce biter.

signal tick

const Quality := preload("res://scripts/world/world_quality.gd")
const Folk := preload("res://scripts/world/folk_body.gd")
const Horse := preload("res://scripts/world/horse_body.gd")
const Walker := preload("res://scripts/world/world_walker.gd")
const TalkLight := preload("res://scripts/world/talk_light.gd")
const Campfire := preload("res://scripts/world/campfire.gd")
const Lean := preload("res://scripts/world/opening/lean_hand.gd")
const SKY := preload("res://assets/world/shaders/ani_goku.gdshader")

const ART_OUT := 0.55                       # resmin kararması (sn)
const ART_IN := 0.80                        # 3D sahnenin karanlıktan açılması (sn)

var d: Node                                # opening.gd
var steps: Array = []                      # bu sayfanın sözleri (story_steps.gd)
var env: Environment
var sun: DirectionalLight3D
var camera: Camera3D
var light := TalkLight.new()
var walker: Walker
var goal: Vector3 = Vector3.INF            # oyuncunun gitmesi beklenen yer (ipucu ve otomatik deneme)
var t: float = 0.0                         # sahne süresi
var delta: float = 0.0
var folk: Dictionary = {}                  # konuşan adı -> Folk
var _used: bool = false
var _prompted: bool = false
var _sound: AudioStreamPlayer


# --- Alt sınıfın yazdıkları ---

func build() -> void:
	pass


func play() -> void:
	pass


## Her karede (kamera kayması gibi).
func live(_dt: float) -> void:
	pass


# --- Akış ---

func start() -> void:
	await play()
	d.done(self)


func _ready() -> void:
	env = Environment.new()
	sun = DirectionalLight3D.new()
	sun.shadow_enabled = true
	add_child(sun)
	camera = Camera3D.new()
	camera.near = 0.05
	camera.far = 500.0
	camera.environment = env
	camera.attributes = CameraAttributesPractical.new()
	add_child(camera)
	add_child(light)
	camera.current = true
	build()


func _process(dt: float) -> void:
	t += dt
	delta = dt
	for who: String in folk:
		var f: Folk = folk[who]
		if is_instance_valid(f):
			f.talking = d.talk.active and d.talk.speaker() == who
	live(dt)
	tick.emit()
	_used = false


func use() -> void:
	if d.hud.telling() and not _prompted:
		d.hud.hurry()
		d.hush_voice(true)
	else:
		_used = true


func wait(sec: float) -> void:
	var until: float = t + sec
	while t < until:
		await tick


func fade(to: float, sec: float, col: Color = Color(0.008, 0.007, 0.008)) -> void:
	d.hud.fade(to, sec, col)
	await wait(sec)


## Onaylı resim görünür, `hold` saniye durur, yumuşakça kararır; karanlıktan aynı kadrajdaki 3D sahne açılır. from_black = perde kapalıyken.
func painting(file: String, hold: float = 2.4, center: Vector2 = Vector2(0.5, 0.5), zoom: float = 1.0, from_black: bool = false) -> void:
	d.hud.art(load("res://assets/story/" + file), center, zoom, 0.0 if from_black else 0.45)
	if from_black:
		d.hud.fade(0.0, 1.0)
	var t0: float = t
	while t - t0 < hold + ART_OUT:
		var s: float = t - t0
		d.hud.art_look(1.0 + 0.012 * s, smoothstep(0.0, 1.0, (s - hold) / ART_OUT))
		await tick
	d.hud.art_off()
	d.hud.black(1.0)
	d.hud.fade(0.0, ART_IN)
	await wait(ART_IN)


## Anlatıcının sözü (sayfadaki sıra numarası). hold: sözün bitmesi beklenir.
func tell(i: int, hold: bool = true) -> void:
	if i >= steps.size():
		push_error("Eksik söz: %s %d" % [name, i])
		return
	d.hud.tell(steps[i]["text"], d.read_aloud(steps[i]))
	while hold and d.hud.telling():
		await tick


## i. sözden başlayarak n konuşma satırını kutuda söyletir.
func say(i: int, n: int = 1) -> void:
	var lines: Array = []
	for k in range(i, mini(i + n, steps.size())):
		lines.append([steps[k]["speaker"], steps[k]["text"]])
	d.talk.start(lines)
	while d.talk.active:
		await tick


## İlk sözden başlayarak türü verilen (narrator / dialogue) sözlerin sıra numaraları.
func of_kind(kind: String) -> Array:
	var out: Array = []
	for i in steps.size():
		if steps[i]["type"] == kind:
			out.append(i)
	return out


## Oyuncu yerine varana kadar bekler.
func reach(point: Vector3, radius: float, hint: String = "") -> void:
	goal = point
	d.hud.hint(hint)
	while _flat(walker.global_position, point) > radius:
		await tick
	goal = Vector3.INF
	d.hud.hint("")


## Oyuncu yere varıp E'ye basana kadar bekler.
func press(point: Vector3, radius: float, far_hint: String, near_hint: String) -> void:
	goal = point
	while true:
		var near: bool = _flat(walker.global_position, point) < radius
		_prompted = near
		d.hud.hint(near_hint if near else far_hint)
		if near and _used:
			break
		await tick
	_prompted = false
	goal = Vector3.INF
	d.hud.hint("")


func _flat(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()


# --- Kurulum yardımcıları ---

func quality(level: int) -> void:
	Quality.apply(level, env, sun, [], get_viewport())
	env.fog_enabled = env.fog_density > 0.0
	env.volumetric_fog_enabled = false
	env.ssr_enabled = false


## Açık hava: gök renkleri, güneşin yönü ve ışığı.
func sky(top: Color, mid: Color, low: Color, dir: Vector3, col: Color, energy: float, ambient: Color, amb: float) -> void:
	var s := Sky.new()
	var m := ShaderMaterial.new()
	m.shader = SKY
	m.set_shader_parameter("top", top)
	m.set_shader_parameter("mid", mid)
	m.set_shader_parameter("low", low)
	s.sky_material = m
	s.radiance_size = Sky.RADIANCE_SIZE_64
	s.process_mode = Sky.PROCESS_MODE_QUALITY
	env.background_mode = Environment.BG_SKY
	env.sky = s
	sun.basis = Basis.looking_at(-dir.normalized())
	sun.light_color = col
	sun.light_energy = energy
	_tone(ambient, amb)


## Göğün bulut, hale, güneş/ay ve dağ renkleri (verilmezse gün batımı).
func clouds(dark: Vector3, lit: Vector3, halo: Vector3, disc: Vector3, hills: Vector3 = Vector3.ONE) -> void:
	var m: ShaderMaterial = env.sky.sky_material
	for p: Array in [["bulut_koyu", dark], ["bulut_isik", lit], ["hale", halo], ["kurs", disc], ["dag", hills]]:
		m.set_shader_parameter(p[0], p[1])


## Kapalı ya da karanlık yer: düz renk arka plan.
func gloom(back: Color, ambient: Color, amb: float) -> void:
	env.background_mode = Environment.BG_COLOR
	env.background_color = back
	sun.visible = false
	_tone(ambient, amb)


func _tone(ambient: Color, amb: float) -> void:
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = ambient
	env.ambient_light_energy = amb
	env.tonemap_mode = Environment.TONE_MAPPER_AGX
	env.tonemap_exposure = 1.15
	env.glow_intensity = 0.7
	env.glow_bloom = 0.05
	env.fog_density = 0.0
	env.ssao_radius = 0.8
	env.ssao_intensity = 1.6


func fog(col: Color, density: float) -> void:
	env.fog_light_color = col
	env.fog_density = density
	env.fog_sky_affect = 0.0


func person(model: String, at: Vector3, yaw: float, who: String = "", idle: String = "dur", swap: Dictionary = {}) -> Folk:
	var f := Folk.new()
	add_child(f)
	f.build(model, idle, swap)
	f.position = at
	f.rotation.y = deg_to_rad(yaw)
	if model == "kayra":
		unarm(f)
	if who != "":
		folk[who] = f
	return f


## Bir nesnenin tek malzemesini yalnızca bu sahnede koyultur/renklendirir.
func tint(node: Node3D, name: String, col: Color) -> void:
	var from: Material = Kit.material(name)
	var own: StandardMaterial3D = null
	for mi: MeshInstance3D in node.find_children("*", "MeshInstance3D", true, false):
		for s in mi.mesh.get_surface_count():
			if from is StandardMaterial3D and mi.get_active_material(s) == from:
				if own == null:
					own = from.duplicate()
					own.albedo_color = own.albedo_color * col
					own.emission_energy_multiplier *= col.v
				mi.set_surface_override_material(s, own)


## Kişiye duruş ekler; noktalar dünyada verilir.
func pose(f: Folk, left: Vector3, right: Vector3, tilt: float = 0.0, bend: float = 0.0, flat: bool = false) -> Lean:
	var p: Lean = Lean.new()
	p.left = left
	p.right = right
	p.tilt = tilt
	p.bend = bend
	p.flat = flat
	f.skeleton().add_child(p)
	return p


## Elin tutuşu; dolu el konuşma jestlerine karışmaz.
func hand(f: Folk, side: String, kind: String) -> void:
	f.skeleton().set_meta("dolu_" + side, true)
	if f.face:
		f.face.grip(side, kind)


func horse(at: Vector3, yaw: float, coat: Color = Color.WHITE, rider: String = "") -> Horse:
	var h := Horse.new()
	add_child(h)
	h.build(rider, coat)
	h.position = at
	h.rotation.y = deg_to_rad(yaw)
	if rider == "kayra":
		unarm(h.rider)
	return h


## Oyuncunun yürüttüğü Kayra (sırtında kılıç yok).
func walk_from(at: Vector3, yaw: float) -> void:
	walker = Walker.new()
	walker.position = at
	walker.yaw = deg_to_rad(yaw)
	add_child(walker)
	walker.camera.environment = env
	walker.camera.attributes = CameraAttributesPractical.new()
	unarm(walker.body)
	walker.body.rotation.y = deg_to_rad(yaw + 180.0)
	folk["Kayra"] = walker.body


## Konuşma: oyuncu durur, kamera ikisini yandan görür.
func face_to(who: Folk) -> void:
	walker.locked = true
	walker.face(who.global_position - walker.global_position)
	walker.body.look.target = who.head_point()
	who.look.target = walker.body.head_point()
	walker.talk_view(who.global_position)
	light.aim(light.to_local(who.head_point()), light.to_local(walker.talk_eye()), 1.0)


func free_walk() -> void:
	walker.talk_view(Vector3.INF)
	walker.locked = false
	light.off()


## Görünmez zemin ve engeller.
func solid_floor(y: float = 0.0) -> void:
	var b := StaticBody3D.new()
	var c := CollisionShape3D.new()
	var w := WorldBoundaryShape3D.new()
	w.plane = Plane(Vector3.UP, y)
	c.shape = w
	b.add_child(c)
	add_child(b)


func solid_box(size: Vector3, at: Vector3, yaw: float = 0.0) -> void:
	var b := StaticBody3D.new()
	var c := CollisionShape3D.new()
	var s := BoxShape3D.new()
	s.size = size
	c.shape = s
	b.add_child(c)
	b.position = at
	b.rotation.y = yaw
	add_child(b)


## Kaba parça: kutu.
func box(size: Vector3, at: Vector3, mat: Material, yaw: float = 0.0, solid: bool = false) -> MeshInstance3D:
	var m := BoxMesh.new()
	m.size = size
	var mi: MeshInstance3D = _mesh(m, mat, at)
	mi.rotation.y = yaw
	if solid:
		solid_box(size, at, yaw)
	return mi


func plain(col: Color, rough: float = 0.9, glow: float = 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = col
	m.roughness = rough
	if glow > 0.0:
		m.emission_enabled = true
		m.emission = col
		m.emission_energy_multiplier = glow
	return m


## Yükselen duman sütunu.
func smoke(at: Vector3, size: float, col: Color, rise: float = 1.4, amount: int = 40, parent: Node3D = self) -> GPUParticles3D:
	var p := GPUParticles3D.new()
	p.amount = amount
	p.lifetime = 5.0
	p.preprocess = 5.0
	p.position = at
	p.visibility_aabb = AABB(Vector3(-size * 6, -2, -size * 6), Vector3(size * 12, rise * 9 + 6, size * 12))
	var m := ParticleProcessMaterial.new()
	m.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	m.emission_sphere_radius = size * 0.35
	m.direction = Vector3.UP
	m.spread = 18.0
	m.gravity = Vector3(0.12, 0.05, 0)
	m.initial_velocity_min = rise * 0.7
	m.initial_velocity_max = rise
	m.turbulence_enabled = true
	m.turbulence_noise_strength = 0.8
	m.angle_max = 360.0
	var grow := Curve.new()
	grow.add_point(Vector2(0, 0.35))
	grow.add_point(Vector2(1, 1.0))
	var ct := CurveTexture.new()
	ct.curve = grow
	m.scale_curve = ct
	var g := Gradient.new()
	g.set_color(0, Color(col, 0.0))
	g.add_point(0.15, col)
	g.set_color(g.get_point_count() - 1, Color(col, 0.0))
	var gt := GradientTexture1D.new()
	gt.gradient = g
	m.color_ramp = gt
	p.process_material = m
	var q := QuadMesh.new()
	q.size = Vector2.ONE * size
	if size > 0.4:                                    # kıvrımlı duman; ufak zerreler noktadır
		q.material = puff_material()
		m.scale_min = 0.8
		m.scale_max = 1.5
		m.angular_velocity_min = -9.0
		m.angular_velocity_max = 9.0
		p.draw_pass_1 = q
		parent.add_child(p)
		return p
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	mat.vertex_color_use_as_albedo = true
	mat.albedo_texture = Kit.soft_dot()
	q.material = mat
	p.draw_pass_1 = q
	parent.add_child(p)
	return p


func puff_material(under: Color = Color.BLACK) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = preload("res://assets/world/shaders/duman.gdshader")
	m.set_shader_parameter("doku", load(Kit.TEX % "bulut_kume"))
	m.set_shader_parameter("alt_isik", under)
	return m


func sound(what: String, db: float) -> void:
	if _sound == null:
		_sound = AudioStreamPlayer.new()
		if AudioServer.get_bus_index("SFX") != -1:
			_sound.bus = "SFX"
		add_child(_sound)
	_sound.stream = Campfire.looped(what)
	_sound.volume_db = db
	_sound.play()


func sfx(what: String, db: float = 0.0, pitch: float = 1.0) -> void:
	var s: Node = get_node_or_null("/root/Sfx")
	if s:
		s.call("play", what, db, pitch)


func music(track: String) -> void:
	var s: Node = get_node_or_null("/root/Sfx")
	if s:
		s.call("play_music", track)


func shot(from: Vector3, to: Vector3, fov: float = 46.0) -> void:
	camera.current = true
	camera.look_at_from_position(global_transform * from, global_transform * to)
	camera.fov = fov


## Yüz çekimi: side = kameranın kişinin önünden kayması (radyan).
func close_up(f: Folk, side: float, dist: float = 1.5, fov: float = 38.0) -> void:
	var head: Vector3 = f.head_point()
	var out: Vector3 = f.global_basis.z.rotated(Vector3.UP, side)
	camera.current = true
	camera.look_at_from_position(head + out * dist + Vector3(0, 0.05, 0), head + Vector3(0, -0.14, 0))
	camera.fov = fov
	light.aim(light.to_local(head), light.to_local(camera.global_position), 1.0)
	light.snap()
