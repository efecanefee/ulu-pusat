extends "res://scripts/world/opening/tent_set.gd"
## 10. Kayınpederin armağanı: paslı kılıç. Oyuncu Savur tuşunu basılı tutarak kaldırır; erken bırakırsa yavaşça iner.

const REST := Vector3(-0.22, 0.46, -0.36)
const LIE := 2.94                            # kabza Kayra'ya bakar
const SEAT := Vector3(-0.56, 0, -0.84)
const KNEE := Vector3(0.58, 0, 0.10)
const LIFT_TIME := 2.8
const ROLL := Vector2(-0.95, -1.25)             # yüzü yatarken de kalkarken de görünsün diye kendi ekseninde dönük durur

const Pusat := preload("res://scripts/world/pusat_model.gd")

var inal: Folk
var kayra: Folk
var sword: Node3D
var old: Pusat
var lift: float = 0.0
var give: Lean
var take: Lean
var _cloth: MeshInstance3D
var _view: String = "genis"


func build() -> void:
	tent("safak")
	keeper_chest(Vector3(-1.45, 0, 0.30), 0.75)
	_dress()
	wreck(true)
	inal = person("inal", SEAT, 46.0, "Bilge İnal", "otur")
	kayra = person("kayra", KNEE, -122.0, "Kayra", "otur")
	for k: String in ["yun_koyu", "keten_koyu", "keten_kahve"]:
		tint(inal, k, Color(0.34, 0.28, 0.25))
	inal.look.target = REST
	kayra.look.target = REST
	give = pose(inal, REST, REST, 0.0, 14.0)
	give.wrap = true
	give.deep = 0.036
	give.elbow_left = Vector3(0.5, -0.22, -0.8)
	give.elbow_right = Vector3(-0.7, -0.10, -0.7)
	take = pose(kayra, KNEE, KNEE, 0.0, 7.0)
	take.wrap = true
	take.elbow_left = Vector3(1.0, -0.35, -0.15)
	take.elbow_right = Vector3(-1.0, -0.35, -0.15)
	take.amount = 0.0
	var wool: StandardMaterial3D = _mat("kece", Vector3(2, 1, 1), Color(0.32, 0.27, 0.23))
	wool.cull_mode = BaseMaterial3D.CULL_DISABLED
	var turn := Basis(Vector3.UP, LIE)
	_cloth = _sheet(func(u: float, v: float) -> Vector3:            # kılıcın sarıldığı bez: iki yandan sarkar, kırışık
		var x: float = (u - 0.42) * 0.86
		var z: float = (v - 0.5) * 0.44
		var drop: float = pow(absf(v - 0.5) * 2.0, 2.2) * (0.10 + 0.05 * sin(u * 11.0)) + 0.07 * pow(maxf(0.0, absf(u - 0.5) * 2.0 - 0.75) * 4.0, 2.0)
		return REST + turn * Vector3(x, 0.0, z * (0.9 + 0.1 * sin(u * 9.0))) + Vector3.UP * (-0.022 - drop + 0.010 * sin(u * 19.0 + v * 7.0)), 30, 18, wool)
	sword = Node3D.new()
	sword.position = REST
	sword.rotation = Vector3(0, LIE, 0)
	add_child(sword)
	old = Pusat.new()                                # aynı kılıç, paslı hâli; tamgası görünmez
	old.position = Vector3(-0.27, 0, 0)
	_roll(0.0)
	sword.add_child(old)
	old.build(true)


func _roll(k: float) -> void:
	old.basis = Basis(Vector3.RIGHT, lerpf(ROLL.x, ROLL.y, k)) * Basis(Vector3.FORWARD, Vector3.LEFT, Vector3.UP)


## Resimdeki eşyalar ve tündükten inen ışık huzmesi.
func _dress() -> void:
	var tone := Color(0.55, 0.48, 0.44)
	wall_band(R - 0.09, WALL + 0.02, 0.17, _mat("serit_nine", Vector3.ONE, tone))
	hung_rug(3.95, R - 0.08, 1.15, 1.70, 1.30, _mat("hali_kirmizi", Vector3.ONE, tone))
	hung_rug(2.55, R - 0.08, 0.80, 1.70, 1.10, _mat("serit_ic", Vector3.ONE, tone), Vector2(1, 3))
	var wall := func(a: float, y: float) -> Vector3: return Vector3(sin(a) * (R - 0.11), y, cos(a) * (R - 0.11))
	var inward := func(a: float) -> Vector3: return -Vector3(sin(a), 0, cos(a))
	hung_fur(wall.call(4.45, 1.70), inward.call(4.45), Vector2(0.24, 0.66), Color(0.70, 0.64, 0.58))
	quiver(wall.call(3.10, 1.05), inward.call(3.10))
	pelt(Vector3(-0.9, 0.02, 0.75), Vector2(0.9, 0.6), 0.6, Color(0.58, 0.52, 0.46))
	bowl(Vector3(-1.02, 0.012, 1.05), 0.16)
	var key := SpotLight3D.new()                         # tündükten inen şafak ışığı
	add_child(key)
	key.look_at_from_position(Vector3(-0.15, 2.80, -0.30), Vector3(-0.10, 0.4, -0.35), Vector3.BACK)
	key.light_color = Color(0.92, 0.94, 1.0)
	key.light_energy = 5.0
	key.spot_range = 4.0
	key.spot_angle = 44.0
	key.shadow_enabled = true
	var fill := OmniLight3D.new()
	fill.position = Vector3(0.1, 1.5, 1.9)
	fill.light_color = Color(1.0, 0.82, 0.64)
	fill.light_energy = 0.8
	fill.omni_range = 4.5
	fill.light_specular = 0.2
	add_child(fill)
	var cone := CylinderMesh.new()
	cone.top_radius = 0.42
	cone.bottom_radius = 0.95
	cone.height = 2.5
	cone.cap_top = false
	cone.cap_bottom = false
	var m := ShaderMaterial.new()
	m.shader = preload("res://assets/world/shaders/isik_huzmesi.gdshader")
	var mi: MeshInstance3D = _mesh(cone, m, Vector3(-0.12, 1.70, -0.45))
	mi.rotation = Vector3(0.10, 0, -0.05)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func quality(level: int) -> void:
	super(level)
	light.look(Color(1.0, 0.84, 0.66), Color(0.50, 0.46, 0.50), Color(0.8, 0.8, 1.0), Vector3(0.9, 0.35, 0.9), level)


func play() -> void:
	music("hikaye")
	var show: Callable = func() -> void: await painting("kilic.jpg", 2.6, Vector2(0.5, 0.5), 1.0, true)
	show.call()
	await wait(2.6)
	var talk: Array = of_kind("dialogue")
	for i in talk[0]:
		await tell(i)
	await say(talk[0], talk.size())
	_view = "kilic"
	inal.look.target = kayra.head_point()
	await _raise_sword()
	var after: int = talk[-1] + 1
	await tell(after)                                    # "Kayra kılıcı aldı. Ağırdı..."
	_view = "inal"
	inal.look.target = kayra.head_point()
	if after + 1 < steps.size():
		await tell(after + 1)
	_view = "genis"
	for i in range(after + 2, steps.size()):
		_view = "kabza" if "tamga" in str(steps[i]["text"]) else "genis"      # silik tamgayı oyuncu görür, Kayra görmez
		await tell(i)
	await fade(1.0, 1.8)


func _raise_sword() -> void:
	d.hud.hint("Kılıcı kaldır: sol fare ya da Boşluk basılı")
	while d.lifting():                                   # konuşmayı geçen tıklama sayılmasın
		await tick
	while lift < 1.0:
		if d.lifting():
			d.hud.hint("")
			lift = minf(1.0, lift + delta / LIFT_TIME * (0.55 + 0.75 * lift))     # beklenenden ağır: önce zor kalkar
		else:
			lift = maxf(0.0, lift - delta * 0.35)
			if lift <= 0.0:
				d.hud.hint("Kılıcı kaldır: sol fare ya da Boşluk basılı")
		await tick
	sfx("swing_heavy_1", -16.0, 0.6)


func live(dt: float) -> void:
	super(dt)
	var k: float = smoothstep(0.0, 1.0, lift)
	var turn: float = 1.05 * smoothstep(0.15, 1.0, lift)             # önce kabza kalkar, sonra namlu doğrulur
	var hilt: Vector3 = (REST + Basis(Vector3.UP, LIE) * Vector3(-0.39, 0.045, 0)).lerp(KNEE + Vector3(-0.36, 0.50, -0.22), k)
	sword.rotation = Vector3(0, LIE, turn)
	_roll(k)
	sword.position = hilt + sword.basis.x * 0.39 + Vector3(0, 0.004 * sin(t * 31.0) * (1.0 - k) * minf(1.0, lift * 6.0), 0)
	take.amount = move_toward(take.amount, 1.0 if _view != "genis" or lift > 0.0 else 0.0, dt * 1.1)
	take.right = sword.to_global(Vector3(-0.335, 0, 0))      # iki el kabzada
	take.left = sword.to_global(Vector3(-0.428, 0, 0))
	take.rod_right = sword.global_basis.x
	take.rod_left = sword.global_basis.x
	give.amount = 1.0
	var lie := Transform3D(Basis(Vector3.UP, LIE), REST + Vector3(0, 0.045 - 0.04 * k, 0))      # namlu avuçlarında yatar; kalkınca elleri boşalır, iner
	give.left = lie * Vector3(0.00, 0, 0)
	give.right = lie * Vector3(0.30, 0, 0)
	give.rod_left = -lie.basis.x
	give.rod_right = lie.basis.x
	if kayra.face:
		for s: String in ["L", "R"]:
			hand(kayra, s, "kabza" if take.amount > 0.8 else "rahat")
	if _view != "genis":
		kayra.look.target = sword.global_position
	match _view:
		"kilic":
			shot(Vector3(-0.35, 1.05 + 0.15 * k, 1.75), REST + Vector3(0.28, 0.12 + 0.24 * k, 0), 37.0)
		"inal":
			close_up(inal, -0.45, 1.35)
		"kabza":
			light.off()
			var mark: Vector3 = old.to_global(Vector3(0, -0.02, 0))
			var out: Vector3 = old.global_basis.z * signf(old.global_basis.z.z)
			shot(mark + out * 0.50 + Vector3(-0.10, 0.05, 0), mark, 32.0)
		_:
			if d.talk.speaker() == "Bilge İnal":
				close_up(inal, -0.45, 1.45)
			else:
				light.off()
				shot(Vector3(0.0, 0.98, 1.50 + minf(t, 14.0) * 0.02), Vector3(-0.12, 0.62, -0.8), 46.0)
