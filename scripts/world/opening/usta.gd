extends "res://scripts/world/opening/oba_set.gd"
## 9. Ustanın yolu: Kutluğ dizgine yapışır. Oyuncu dizgini çeker, Kutluğ bırakmaz; son sözden sonra oyuncu dizgini bırakır.

const PLACE := Vector3(-6.0, 0, -31.0)       # İnal'in ayakta kalan çadırının yanı
const PULL := 1.1
const GIVE_UP := 8.0                         # dokunmayan oyuncuda sahne kendiliğinden sürer

var kutlug: Folk
var kayra: Folk
var mount: Horse
var strain: float = 0.0                     # dizginin gerilmesi 0-1
var hold_k: Lean
var hold_y: Lean
var _leather: StandardMaterial3D
var _reins_mesh: Array[MeshInstance3D] = []
var _let: float = 0.0                       # Kayra dizgini bıraktı


func build() -> void:
	oba("safak", 22000)
	_dawn()
	mount = horse(PLACE + Vector3(-1.55, 0, -0.75), 38.0, Color(0.62, 0.52, 0.47))
	kutlug = person("kutlug", PLACE + Vector3(0.0, 0, 0.0), 48.0, "Kutluğ")
	kayra = person("kayra", PLACE + Vector3(1.12, 0, 0.30), -98.0, "Kayra")
	hold_k = pose(kutlug, PLACE, PLACE)
	hold_k.left_k = 0.0
	hold_k.palm = true
	hold_y = pose(kayra, PLACE, PLACE)
	hold_y.right_k = 0.0
	hold_y.palm = true
	for h: Lean in [hold_k, hold_y]:                     # kayış avuca enlemesine oturur, parmaklar üstüne kapanır
		h.wrap = true
		h.deep = 0.012
	hold_k.elbow_right = Vector3(-0.8, -0.45, -0.3)
	hold_y.elbow_left = Vector3(0.6, -0.7, -0.4)
	_furs()
	if kutlug.face:
		hand(kutlug, "R", "kabza")
		hand(kutlug, "L", "rahat")
		kutlug.face.mood("cat", 0.4)
	if kayra.face:
		hand(kayra, "L", "kabza")
		hand(kayra, "R", "yumruk")
		kayra.face.mood("cat", 0.6)
	_leather = _mat("deri_koyu")
	_leather.cull_mode = BaseMaterial3D.CULL_DISABLED
	for i in 2:
		_reins_mesh.append(_mesh(ImmediateMesh.new(), _leather, Vector3.ZERO))
	person("kadin", PLACE + Vector3(-3.5, 0, -9.0), 20.0, "", "dinle")
	person("genc", PLACE + Vector3(4.6, 0, -8.0), -30.0)
	for y in [6, 7]:
		smoke(YURTS[y][0] + Vector3.UP * 3.0, 0.5, Color(0.5, 0.5, 0.55, 0.16), 1.6, 14)
	var fill := OmniLight3D.new()                        # güneşe sırtı dönük yüzlere yumuşak dolgu
	fill.position = PLACE + Vector3(0.3, 2.1, 2.6)
	fill.light_color = Color(1.0, 0.84, 0.70)
	fill.light_energy = 0.55
	fill.omni_range = 5.0
	fill.light_specular = 0.2
	add_child(fill)
	sound("ruzgar", -16.0)


## Dağların ardından doğan güneş: solda kurşuni bulut, sağda altın ışık; ova kat kat tepelerle dağa kavuşur.
func _dawn() -> void:
	camera.far = 1800.0
	sky(Color(0.12, 0.155, 0.25), Color(0.44, 0.40, 0.43), Color(1.0, 0.64, 0.27), Vector3(0.44, 0.095, -0.89), Color(1.0, 0.74, 0.46), 2.4, Color(0.56, 0.55, 0.62), 0.50)
	clouds(Vector3(0.115, 0.125, 0.165), Vector3(1.65, 0.95, 0.42), Vector3(1.20, 0.66, 0.22), Vector3(5.0, 3.6, 1.9), Vector3(0.62, 0.62, 0.74))
	var air: ShaderMaterial = env.sky.sky_material
	air.set_shader_parameter("dogal", 1.0)
	air.set_shader_parameter("pus", Vector3(0.52, 0.38, 0.27))
	air.set_shader_parameter("pus_guc", 0.5)
	fog(Color(0.52, 0.41, 0.33), 0.0014)
	env.fog_sky_affect = 0.0
	env.fog_sun_scatter = 0.18
	env.fog_aerial_perspective = 0.4
	env.glow_bloom = 0.04
	env.adjustment_enabled = true
	env.adjustment_contrast = 1.12
	env.adjustment_saturation = 1.0
	var front := DirectionalLight3D.new()                # arkamızdaki aydınlanan gök: yüzler karanlıkta kalmaz
	front.sky_mode = DirectionalLight3D.SKY_MODE_LIGHT_ONLY
	front.light_color = Color(0.97, 0.90, 0.84)
	front.light_energy = 0.62
	front.light_specular = 0.25
	front.basis = Basis.looking_at(Vector3(0.45, -0.50, -1.0))
	add_child(front)
	_hills(-3.0, PI)
	(_grass.material_override as ShaderMaterial).set_shader_parameter("tint", Vector3(1.45, 1.22, 0.86))


## Kutluğ'un omzunu ve bileklerini saran uzun tüylü kürk.
func _furs() -> void:
	var sk: Skeleton3D = kutlug.skeleton()
	var at := func(b: String) -> Vector3: return sk.get_bone_global_rest(sk.find_bone(b)).origin
	var back := BoneAttachment3D.new()
	back.bone_name = "spine02"
	sk.add_child(back)
	var neck: float = at.call("neck01").y - at.call("spine02").y
	_fur(func(u: float, v: float) -> Vector3:
		var a: float = PI + (u - 0.5) * 4.5
		var r := Vector2(lerpf(0.090, 0.235, smoothstep(0.0, 0.5, v)), lerpf(0.100, 0.165, smoothstep(0.0, 0.5, v)) + 0.03 * v)
		return Vector3(sin(a) * r.x, neck + 0.045 - 0.25 * pow(v, 1.5) + 0.016 * sin(u * 19.0) * v, cos(a) * r.y + 0.012), 76, 20, 1.35, 0.36, 0.040, 0.042, Color(0.40, 0.285, 0.19), back)
	for s: String in ["L", "R"]:
		var ends: Array = []
		for b: String in ["lowerarm01_", "wrist_"]:
			var n := BoneAttachment3D.new()
			n.bone_name = b + s
			sk.add_child(n)
			ends.append(n)
		var ring := Node3D.new()
		add_child(ring)
		_cuffs.append([ends[0], ends[1], ring])
		_fur(func(u: float, v: float) -> Vector3:
			var q: float = v * PI
			return Vector3(sin(u * TAU) * (0.036 + 0.034 * sin(q)), 0.005 + 0.095 * (1.0 - v), cos(u * TAU) * (0.036 + 0.034 * sin(q))), 32, 10, 0.42, 0.13, 0.022, 0.014, Color(0.40, 0.285, 0.19), ring)


var _cuffs: Array = []                       # [dirsek, bilek, yenin kürkü]
var _ease: bool = false                      # Kutluğ dizgini gevşek tutuyor
var _slack: float = 0.0


func play() -> void:
	music("hikaye")
	kutlug.look.target = kayra.head_point()
	kayra.look.target = kutlug.head_point()
	d.hud.fade(0.0, 1.4)
	var pull: int = _narration(1)                        # "Kayra dizginleri çekti..."
	await tell(0)
	await say(1, pull - 1)
	await _reins(true)
	await tell(pull)
	for i in range(pull + 1, steps.size()):
		if steps[i]["type"] == "dialogue":
			await say(i)
		else:                                            # "Kutluğ'un eli dizginlerde gevşedi. Bir an kuzeye baktı."
			_ease = true
			hand(kutlug, "R", "rahat")
			await wait(0.5)
			kutlug.look.target = PLACE + Vector3(3.0, 2.2, -30.0)
			await tell(i)
			await wait(0.8)
			_ease = false
			kutlug.look.target = kayra.head_point()
			hand(kutlug, "R", "kabza")
	await _reins(false)
	await wait(0.8)
	await fade(1.0, 1.6)


## Sayfadaki n. anlatıcı sözünün sırası.
func _narration(n: int) -> int:
	return of_kind("narrator")[n]


## pull: oyuncu S'yi basılı tutarak çeker. Değilse: basıp bırakınca Kayra dizgini bırakır.
func _reins(pull: bool) -> void:
	d.hud.hint("Dizgini çek: S basılı" if pull else "Dizgini bırak: S'ye bas ve bırak")
	var idle: float = 0.0
	var held: float = 0.0
	while true:
		if d.pulling():
			held += delta
			idle = 0.0
			strain = move_toward(strain, 1.0, delta / 0.6)
			if pull and held > PULL:
				break
		else:
			if not pull and held > 0.0:
				break
			idle += delta
			strain = move_toward(strain, 0.0 if pull else 0.35, delta)
			if idle > GIVE_UP:
				break
		await tick
	d.hud.hint("")
	if not pull:
		sfx("ui_click", -20.0, 0.5)
		while strain > 0.0:
			strain = move_toward(strain, 0.0, delta / 0.9)
			_let = 1.0 - strain
			await tick
		_let = 1.0
		kayra.look.target = kayra.head_point() + Vector3(-0.5, -0.9, 0)        # başını eğer


func live(dt: float) -> void:
	super(dt)
	var let: float = smoothstep(0.0, 1.0, _let)
	_slack = move_toward(_slack, 1.0 if _ease else 0.0, dt * 1.4)
	var bit: Vector3 = mount.global_transform * Vector3(0, 1.55, 1.15)
	var hand: Vector3 = PLACE + Vector3(-0.30 + 0.10 * strain, 1.12 + 0.05 * strain - 0.10 * smoothstep(0.0, 1.0, _slack), 0.42)
	var mine: Vector3 = PLACE + Vector3(0.68 + 0.13 * strain, 1.00 + 0.09 * strain, 0.46 + 0.02 * sin(t * 23.0) * strain)
	kutlug.rotation.y = deg_to_rad(lerpf(48.0, 98.0, smoothstep(0.0, 1.0, _slack)))      # gövdesiyle de kuzeye döner
	hold_k.right = hand
	hold_k.rod_right = bit - hand
	hold_k.tilt = 7.0 * strain
	hold_k.bend = 5.0
	hold_y.left = mine
	hold_y.left_k = 1.0 - let
	hold_y.bend = -9.0 * strain
	_strap(_reins_mesh[0], bit, hand, 0.10 * (1.0 - 0.8 * strain) + 0.07 * _slack)
	_strap(_reins_mesh[1], hand, mine.lerp(hand + Vector3(0.12, -0.62, 0.10), let), (0.12 * (1.0 - strain) + 0.08 * _slack) * (1.0 - let))
	for c: Array in _cuffs:                              # yenin kürkü kolun doğrultusunda durur
		var y: Vector3 = (c[0].global_position - c[1].global_position).normalized()
		var x: Vector3 = y.cross(Vector3.BACK if absf(y.z) < 0.9 else Vector3.RIGHT).normalized()
		c[2].global_transform = Transform3D(Basis(x, y, x.cross(y)), c[1].global_position)
	match d.talk.speaker():
		"Kutluğ":
			_near(kutlug, 48.0, -0.45)
		"Kayra":
			_near(kayra, -98.0, 0.45)
		_:
			light.off()
			shot(PLACE + Vector3(0.16, 1.44, 2.25 - minf(t, 20.0) * 0.015), PLACE + Vector3(0.14, 1.32, 0), 41.0)


## Yakın çekim; kişi gövdesiyle dönse de kamera yerinde kalır, ötekinin ensesine girmez.
func _near(f: Folk, yaw: float, side: float) -> void:
	var now: float = f.rotation.y
	f.rotation.y = deg_to_rad(yaw)
	close_up(f, side, 1.6)
	f.rotation.y = now


## Sarkan deri dizgin (yassı şerit).
func _strap(mi: MeshInstance3D, a: Vector3, b: Vector3, sag: float) -> void:
	var im: ImmediateMesh = mi.mesh
	im.clear_surfaces()
	im.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
	var ring := func(k: float) -> Array:                 # yassı kayışın dört köşesi
		var p: Vector3 = a.lerp(b, k) + Vector3.DOWN * sag * 4.0 * k * (1.0 - k)
		var way: Vector3 = (b - a + Vector3.DOWN * sag * 4.0 * (1.0 - 2.0 * k)).normalized()
		var up: Vector3 = (Vector3.UP - way * way.y).normalized().rotated(way, 0.5 * sin(k * 5.0 + a.x))      # kayış hafifçe burulur
		var out: Vector3 = way.cross(up)
		return [p + up * 0.011 + out * 0.0025, p - up * 0.011 + out * 0.0025, p - up * 0.011 - out * 0.0025, p + up * 0.011 - out * 0.0025, out, up, way]
	var last: Array = ring.call(0.0)
	for i in range(1, 25):
		var next: Array = ring.call(i / 24.0)
		for f in 4:
			var n: Vector3 = [last[4], -last[5], -last[4], last[5]][f]
			for q: Array in [[last, f, 0], [next, f, 0], [last, (f + 1) % 4, 1], [last, (f + 1) % 4, 1], [next, f, 0], [next, (f + 1) % 4, 1]]:
				im.surface_set_normal(n)
				im.surface_set_tangent(Plane(last[6], 1.0))
				im.surface_set_uv(Vector2((i - (1 if q[0] == last else 0)) / 8.0, q[2] * 0.25))
				im.surface_add_vertex(q[0][q[1]])
		last = next
	im.surface_end()
