extends "res://scripts/world/opening/oba_set.gd"
## 9. Ustanın yolu: Kutluğ dizgine yapışır. Oyuncu dizgini çeker, Kutluğ bırakmaz; son sözden sonra oyuncu dizgini bırakır.

const PLACE := Vector3(-6.0, 0, -31.0)       # İnal'in ayakta kalan çadırının yanı
const PULL := 1.1
const GIVE_UP := 8.0                         # dokunmayan oyuncuda sahne kendiliğinden sürer

var kutlug: Folk
var kayra: Folk
var mount: Horse
var strain: float = 0.0                     # dizginin gerilmesi 0-1
var _rein: MeshInstance3D


func build() -> void:
	oba("safak", 14000)
	mount = horse(PLACE + Vector3(-1.55, 0, -0.35), 78.0)
	kutlug = person("kutlug", PLACE + Vector3(0.05, 0, 0.05), 78.0, "Kutluğ")
	kayra = person("kayra", PLACE + Vector3(1.35, 0, 0.35), -102.0, "Kayra")
	var c := CylinderMesh.new()
	c.top_radius = 0.012
	c.bottom_radius = 0.012
	c.height = 1.0
	_rein = _mesh(c, _mat("deri_koyu"), Vector3.ZERO)
	sound("ruzgar", -16.0)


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
		else:
			await tell(i)
			await wait(0.8)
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
			await tick
		kayra.look.target = kayra.head_point() + Vector3(-0.5, -0.9, 0)        # başını eğer


func live(dt: float) -> void:
	super(dt)
	var hand: Vector3 = kutlug.global_position + Vector3(-0.10, 1.12, -0.42)
	var bit: Vector3 = mount.global_transform * Vector3(0, 1.55, 1.15)
	var mine: Vector3 = kayra.global_position + Vector3(-0.42 + 0.14 * strain, 1.02 + 0.10 * strain, -0.35)
	_line(_rein, bit, hand.lerp(mine, 0.98))
	_rein.visible = strain > 0.02 or t < 9999.0
	kayra.lean = 0.0
	match d.talk.speaker():
		"Kutluğ":
			close_up(kutlug, -0.45, 1.6)
		"Kayra":
			close_up(kayra, 0.45, 1.6)
		_:
			light.off()
			shot(PLACE + Vector3(0.15, 1.45, 3.9 - minf(t, 20.0) * 0.02), PLACE + Vector3(-0.1, 1.25, 0), 46.0)


func _line(mi: MeshInstance3D, a: Vector3, b: Vector3) -> void:
	var y: Vector3 = b - a
	var n: Vector3 = y.normalized()
	var r: Vector3 = n.cross(Vector3.BACK).normalized()
	mi.transform = Transform3D(Basis(r, y, r.cross(n)), (a + b) * 0.5)
