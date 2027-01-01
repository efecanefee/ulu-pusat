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
	oba("safak", 14000)
	mount = horse(PLACE + Vector3(-1.55, 0, -0.75), 38.0)
	kutlug = person("kutlug", PLACE + Vector3(0.0, 0, 0.0), 48.0, "Kutluğ")
	kayra = person("kayra", PLACE + Vector3(1.12, 0, 0.30), -98.0, "Kayra")
	hold_k = pose(kutlug, PLACE, PLACE)
	hold_k.left_k = 0.0
	hold_k.palm = true
	hold_y = pose(kayra, PLACE, PLACE)
	hold_y.right_k = 0.0
	hold_y.palm = true
	if kutlug.face:
		hand(kutlug, "R", "yumruk")
		kutlug.face.mood("cat", 0.4)
	if kayra.face:
		hand(kayra, "L", "yumruk")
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
	fill.light_energy = 1.3
	fill.omni_range = 5.0
	fill.light_specular = 0.2
	add_child(fill)
	sound("ruzgar", -16.0)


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
			hand(kutlug, "R", "yumruk")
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
	match d.talk.speaker():
		"Kutluğ":
			close_up(kutlug, -0.45, 1.6)
		"Kayra":
			close_up(kayra, 0.45, 1.6)
		_:
			light.off()
			shot(PLACE + Vector3(0.08, 1.45, 2.65 - minf(t, 20.0) * 0.015), PLACE + Vector3(0.0, 1.34, 0), 41.0)


## Sarkan deri dizgin (yassı şerit).
func _strap(mi: MeshInstance3D, a: Vector3, b: Vector3, sag: float) -> void:
	var im: ImmediateMesh = mi.mesh
	im.clear_surfaces()
	im.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
	for i in 15:
		var k: float = i / 14.0
		var p: Vector3 = a.lerp(b, k) + Vector3.DOWN * sag * 4.0 * k * (1.0 - k)
		for s in 2:
			im.surface_set_normal(Vector3(0, 0.3, 1).normalized())
			im.surface_set_tangent(Plane(1, 0, 0, 1))
			im.surface_set_uv(Vector2(k * 3.0, s))
			im.surface_add_vertex(p + Vector3(0, 0.013 * (s * 2 - 1), 0.004 * s))
	im.surface_end()
