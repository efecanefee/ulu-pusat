extends "res://scripts/world/opening/tent_set.gd"
## 10. Kayınpederin armağanı: paslı kılıç. Oyuncu Savur tuşunu basılı tutarak kaldırır; erken bırakırsa yavaşça iner.

const REST := Vector3(-0.22, 0.46, -0.36)
const LIE := 2.94                            # kabza Kayra'ya bakar
const SEAT := Vector3(-0.60, 0, -0.80)
const KNEE := Vector3(0.62, 0, 0.12)
const LIFT_TIME := 2.8

var inal: Folk
var kayra: Folk
var sword: Node3D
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
	inal.look.target = REST
	kayra.look.target = REST
	give = pose(inal, REST + Vector3(0.10, -0.05, -0.12), REST + Vector3(-0.34, -0.05, 0.02), 0.0, 12.0)
	take = pose(kayra, KNEE, KNEE, 0.0, 14.0)
	take.amount = 0.0
	var wool: StandardMaterial3D = _mat("kece", Vector3(2, 1, 1), Color(0.50, 0.44, 0.38))
	wool.cull_mode = BaseMaterial3D.CULL_DISABLED
	var turn := Basis(Vector3.UP, LIE)
	_cloth = _sheet(func(u: float, v: float) -> Vector3:            # kılıcın sarıldığı bez: iki yandan sarkar, kırışık
		var x: float = (u - 0.42) * 0.95
		var z: float = (v - 0.5) * 0.56
		var drop: float = pow(absf(v - 0.5) * 2.0, 2.2) * (0.20 + 0.07 * sin(u * 11.0)) + 0.14 * pow(maxf(0.0, absf(u - 0.5) * 2.0 - 0.75) * 4.0, 2.0)
		return REST + turn * Vector3(x, 0.0, z * (0.9 + 0.1 * sin(u * 9.0))) + Vector3.UP * (-0.022 - drop + 0.010 * sin(u * 19.0 + v * 7.0)), 30, 18, wool)
	sword = Node3D.new()
	sword.position = REST
	sword.rotation = Vector3(0, LIE, 0)
	add_child(sword)
	var rust: StandardMaterial3D = _mat("demir", Vector3(1, 4, 1), Color(0.55, 0.32, 0.22))
	var b := BoxMesh.new()
	b.size = Vector3(0.86, 0.012, 0.055)
	sword.add_child(_mesh(b, rust, Vector3(0.18, 0, 0), false))
	var g := BoxMesh.new()
	g.size = Vector3(0.035, 0.04, 0.22)
	sword.add_child(_mesh(g, rust, Vector3(-0.27, 0, 0), false))
	_rod(sword, Vector3(-0.27, 0, 0), Vector3(-0.46, 0, 0), 0.017, 0.017, _mat("deri_koyu"))
	var e := PrismMesh.new()
	e.size = Vector3(0.07, 0.06, 0.035)
	sword.add_child(_mesh(e, rust, Vector3(-0.49, 0, 0), false))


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
	var up: Vector3 = Vector3(0.24, 0.40, 0.16) * k                # Kayra'ya doğru yükselir
	sword.position = REST + up + Vector3(0, 0.004 * sin(t * 31.0) * (1.0 - k) * minf(1.0, lift * 6.0), 0)
	sword.rotation = Vector3(0, LIE - 0.25 * k, -0.30 * k)
	take.amount = move_toward(take.amount, 1.0 if _view != "genis" or lift > 0.0 else 0.0, dt * 1.1)
	take.right = sword.to_global(Vector3(-0.39, -0.03, 0.02))      # sağ el kabzada, sol el namlunun altında
	take.left = sword.to_global(Vector3(0.02, -0.05, 0.03))
	give.amount = 1.0 - 0.55 * k
	if kayra.face:
		kayra.face.grip("R", "kavra" if take.amount > 0.8 else "rahat")
	if _view != "genis":
		kayra.look.target = sword.global_position
	match _view:
		"kilic":
			shot(Vector3(-0.35, 1.05 + 0.15 * k, 1.75), REST + Vector3(0.30, 0.12 + 0.32 * k, 0), 42.0)
		"inal":
			close_up(inal, 0.35, 1.35)
		_:
			if d.talk.speaker() == "Bilge İnal":
				close_up(inal, 0.35, 1.45)
			else:
				light.off()
				shot(Vector3(0.10, 1.02, 1.95 + minf(t, 14.0) * 0.02), Vector3(-0.10, 0.72, -0.8), 44.0)
