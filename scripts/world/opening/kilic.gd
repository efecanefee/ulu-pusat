extends "res://scripts/world/opening/tent_set.gd"
## 10. Kayınpederin armağanı: paslı kılıç. Oyuncu Savur tuşunu basılı tutarak kaldırır; erken bırakırsa yavaşça iner.

const REST := Vector3(-0.05, 0.36, -0.55)
const LIFT_TIME := 2.8

var inal: Folk
var kayra: Folk
var sword: Node3D
var lift: float = 0.0
var _view: String = "genis"


func build() -> void:
	tent("safak")
	keeper_chest(Vector3(-2.1, 0, -1.0), 0.8)
	wreck(true)
	inal = person("kervanci", Vector3(-0.75, 0, -1.05), 50.0, "Bilge İnal", "otur")
	kayra = person("kayra", Vector3(0.75, 0, -0.05), -130.0, "Kayra", "otur")
	inal.look.target = REST
	kayra.look.target = REST
	var cloth: MeshInstance3D = box(Vector3(1.0, 0.04, 0.5), REST + Vector3(0, -0.05, 0), _mat("kece", Vector3(2, 1, 1)), 0.75)
	cloth.rotation.y = 0.75
	sword = Node3D.new()
	sword.position = REST
	sword.rotation = Vector3(0, 0.75, 0)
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


func quality(level: int) -> void:
	super(level)
	light.look(Color(1.0, 0.84, 0.66), Color(0.50, 0.46, 0.50), Color(0.8, 0.8, 1.0), Vector3(0.9, 0.35, 0.9), level)


func play() -> void:
	music("hikaye")
	d.hud.fade(0.0, 1.8)
	var talk: Array = of_kind("dialogue")
	for i in talk[0]:
		await tell(i)
	await say(talk[0], talk.size())
	_view = "kilic"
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
	sword.position = REST + Vector3(0.22, 0.62, 0.18) * k + Vector3(0, 0.004 * sin(t * 31.0) * (1.0 - k) * minf(1.0, lift * 6.0), 0)
	sword.rotation = Vector3(0, 0.75, 0.42 * k)
	match _view:
		"kilic":
			shot(Vector3(0.95, 1.15 + 0.2 * k, 1.35), REST + Vector3(0.1, 0.1 + 0.5 * k, 0), 40.0)
		"inal":
			close_up(inal, 0.35, 1.35)
		_:
			if d.talk.speaker() == "Bilge İnal":
				close_up(inal, 0.35, 1.45)
			else:
				light.off()
				shot(Vector3(0.35, 1.25, 2.55 - minf(t, 14.0) * 0.02), Vector3(0.0, 0.75, -0.7), 46.0)
