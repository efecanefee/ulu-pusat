extends "res://scripts/world/opening/tent_set.gd"
## 8. Fidye: dağılmış çadırda direğe kazınmış söz; İnal sandığın başında, hiç konuşmaz.

const POST := Vector3(-0.95, 0, 0.9)

var inal: Folk
var _view: int = 0


func build() -> void:
	tent("gece")
	keeper_chest()
	wreck(false)
	_rod(self, POST, POST + Vector3.UP * 2.55, 0.13, 0.12, _mat("ahsap", Vector3(1, 3, 1), Color(0.7, 0.55, 0.48)))
	solid_box(Vector3(0.3, 2.4, 0.3), POST + Vector3.UP * 1.2)
	inal = person("kervanci", Vector3(1.25, 0, -1.2), 60.0, "", "otur")
	inal.look.target = chest.position + Vector3(0, 0.3, 0)
	solid_box(Vector3(0.7, 1.2, 0.7), inal.position + Vector3.UP * 0.6)
	walk_from(Vector3(0.1, 0, 2.7), 10.0)
	sound("ruzgar", -18.0)


func play() -> void:
	music("hikaye_huzunlu")
	d.hud.fade(0.0, 1.6)
	await press(POST, 1.25, "Direğe yaklaş", "Yazıya bak: E")
	walker.locked = true
	_view = 1
	t = 0.0
	for i in 3:                                          # giriş, kazınmış söz, imza
		await tell(i)
	_view = 2
	t = 0.0
	await wait(0.8)
	for i in range(3, steps.size()):
		await tell(i)
	await wait(1.2)
	await fade(1.0, 1.5)


func live(dt: float) -> void:
	super(dt)
	match _view:
		1:
			shot(POST + Vector3(0.55, 1.72 - minf(t, 9.0) * 0.04, 0.95), POST + Vector3(0, 1.5 - minf(t, 9.0) * 0.05, 0), 36.0)
		2:
			shot(Vector3(-1.7 + t * 0.02, 1.25, 1.5), Vector3(1.3, 0.62, -1.0), 48.0)
			walker.body.visible = false
