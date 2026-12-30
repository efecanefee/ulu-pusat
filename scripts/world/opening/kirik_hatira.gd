extends "res://scripts/world/opening/opening_scene.gd"
## 1. Kırık hatıra: Kut Arenası'nda zırhlı biri; kara duman içinden çıkar. Yüzler görünmez. Son söz yarıda kesilir.
## Gizli yol açıksa (Künay'lı hâl) kamera zırhlının arkasındadır ve gök kızıldır.

const DRUM := 11.0

var lord: Node3D
var woman: Node3D
var _walk: float = 0.0


func build() -> void:
	var red: bool = d.secret
	sky(Color(0.05, 0.05, 0.13) if not red else Color(0.16, 0.03, 0.03), Color(0.20, 0.18, 0.34) if not red else Color(0.42, 0.10, 0.07), Color(0.34, 0.32, 0.50) if not red else Color(0.70, 0.22, 0.12),
		Vector3(-0.3, 0.55, -0.7), Color(0.55, 0.60, 1.0) if not red else Color(1.0, 0.45, 0.30), 0.7, Color(0.36, 0.34, 0.56), 0.35)
	fog(Color(0.20, 0.18, 0.32), 0.018)
	env.adjustment_enabled = true
	env.adjustment_saturation = 0.65
	var c := CylinderMesh.new()
	c.top_radius = DRUM
	c.bottom_radius = DRUM * 0.93
	c.height = 3.0
	c.radial_segments = 72
	_mesh(c, _mat("deri", Vector3(8, 8, 1), Color(0.85, 0.70, 0.66)), Vector3(0, -1.5, 0))
	for i in 7:                                      # yedi sancak yerde
		var a: float = 0.6 + i * TAU / 7.0
		var p := Vector3(sin(a) * (5.0 + i % 3), 0.05, cos(a) * (5.0 + i % 2))
		_rod(self, p, p + Vector3(cos(a * 2.0), 0.03, sin(a * 2.0)) * 2.8, 0.045, 0.03, _mat("ahsap"))
		box(Vector3(1.3, 0.03, 0.8), p + Vector3(0.4, 0.0, 0.2), _mat(["kumas_mavi", "kumas_kirmizi", "kumas_krem", "ipek_yesil", "ipek_al", "ipek_lacivert", "keten_boz"][i]), a)
	for i in 14:
		var a: float = i * 2.4
		var stain: MeshInstance3D = box(Vector3(0.5 + 0.1 * (i % 5), 0.012, 0.35), Vector3(sin(a) * (1.0 + i * 0.4), 0.004, cos(a) * (1.0 + i * 0.4)), plain(Color(0.10, 0.008, 0.006), 0.25), a)
		stain.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	lord = figure(Vector3(0, 0, -2.4), Color(0.012, 0.012, 0.016), 1.95, true)
	smoke(Vector3(0, 1.1, 0), 1.7, Color(0.010, 0.008, 0.014, 0.75), 1.5, 70, lord)
	woman = figure(Vector3(0.25, 0, 5.4), Color(0.020, 0.018, 0.028), 1.68, false)
	woman.rotation.y = PI
	var blade := BoxMesh.new()
	blade.size = Vector3(0.05, 1.05, 0.012)
	var b: MeshInstance3D = _mesh(blade, plain(Color(1.0, 0.72, 0.30), 0.4, 3.0), Vector3(-0.52, 0.62, 0.22), false)
	b.rotation = Vector3(0.25, 0, 0.22)
	lord.add_child(b)
	var glow := OmniLight3D.new()
	glow.position = Vector3(-0.6, 0.7, 0.5)
	glow.light_color = Color(1.0, 0.70, 0.34)
	glow.light_energy = 1.6
	glow.omni_range = 4.0
	lord.add_child(glow)
	sound("ugultu", -14.0)


## Yüzü olmayan pelerinli gövde (kaba).
func figure(at: Vector3, col: Color, h: float, horns: bool) -> Node3D:
	var n := Node3D.new()
	n.position = at
	add_child(n)
	var m: StandardMaterial3D = plain(col, 0.75)
	var c := CylinderMesh.new()
	c.bottom_radius = 0.42
	c.top_radius = 0.17
	c.height = h * 0.84
	n.add_child(_mesh(c, m, Vector3(0, h * 0.42, 0), false))
	var sh := SphereMesh.new()
	sh.radius = 0.30
	sh.height = 0.34
	n.add_child(_mesh(sh, m, Vector3(0, h * 0.78, 0), false))
	var head := SphereMesh.new()
	head.radius = 0.135
	head.height = 0.32
	n.add_child(_mesh(head, m, Vector3(0, h * 0.92, 0), false))
	if horns:
		_rod(n, Vector3(0, h, 0), Vector3(0, h + 0.28, -0.05), 0.03, 0.004, m)
	return n


func play() -> void:
	music("kut")
	sfx("ani", -2.0)
	var talk: Array = of_kind("dialogue")
	var show: Callable = func() -> void: await painting("kirik_hatira_kunay.png" if d.secret else "kirik_hatira.jpg", 2.6, Vector2(0.5, 0.5), 1.0, true)
	show.call()
	await wait(3.4)
	for i in talk[0]:
		await tell(i)
	await say(talk[0], talk.size() - 1)
	# Son söz yarıda kesilir: oyuncu basmadan görüntü birden kararır.
	var last: Dictionary = steps[talk[-1]]
	d.talk.start([[last["speaker"], last["text"]]])
	await wait(0.5 + str(last["text"]).length() / 48.0)
	d.talk.active = false
	d.talk._panel.visible = false
	d.hud.black(1.0)
	sfx("hit_2", -10.0, 0.5)
	await wait(0.8)


func live(dt: float) -> void:
	_walk = minf(_walk + dt, 26.0)
	woman.position.z = 5.4 - _walk * 0.16
	if d.secret:
		shot(Vector3(0.9, 2.0, -5.6 + _walk * 0.03), Vector3(0.15, 1.35, 2.0), 42.0)
	else:
		shot(Vector3(0.95, 2.25 - _walk * 0.012, 9.0 - _walk * 0.13), Vector3(-0.1, 1.15, -2.4), 42.0)
