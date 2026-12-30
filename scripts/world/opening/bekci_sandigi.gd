extends "res://scripts/world/opening/tent_set.gd"
## 6. Bekçinin sandığı: oyuncu ocağa yürür, sandık tıkırdar; İnal Kayra'ya değil sandığa bakar.

const SEAT := Vector3(0.55, 0, -1.45)
const SPOT := Vector3(1.15, 0, 0.55)         # sandığın yanı

var inal: Folk
var _view: int = 0                          # 0 oyuncu, 1 sandık, 2 İnal


func build() -> void:
	tent("aksam")
	keeper_chest()
	inal = person("kervanci", SEAT, 0.0, "Bilge İnal", "otur")
	walk_from(Vector3(0, 0, 2.75), 0.0)
	solid_box(Vector3(0.7, 1.2, 0.7), SEAT + Vector3.UP * 0.6)
	inal.look.target = Vector3(0, 0.3, 0)


func quality(level: int) -> void:
	super(level)
	light.look(Color(1.0, 0.62, 0.34), Color(0.46, 0.30, 0.24), Color(1.0, 0.50, 0.22), Vector3(1.0, 0.25, 1.0), level)


func play() -> void:
	music("hikaye_huzunlu")
	walker.locked = true
	d.hud.fade(0.0, 1.4)
	var talk: Array = of_kind("dialogue")
	await tell(0)
	walker.locked = false
	await reach(SPOT, 0.75, "Ocağa yürü: W A S D")
	walker.locked = true
	_view = 1
	t = 0.0
	rattle()
	for i in range(1, talk[0]):
		if i == talk[0] - 1:                              # "Bilge İnal başını kaldırdı..."
			_view = 2
			inal.look.target = chest.position + Vector3(0, 0.6, 0)
			rattle()
		await tell(i)
	await say(talk[0], talk.size())
	await wait(1.0)
	await fade(1.0, 1.4)


func live(dt: float) -> void:
	super(dt)
	if _view > 0:
		blue(smoothstep(0.2, 1.2, t) * (0.8 + 0.2 * sin(t * 2.3)))
	match _view:
		1:
			shot(Vector3(0.55, 0.85, 1.25), chest.position + Vector3(0, 0.45, 0), 44.0)
		2:                                               # resimdeki gibi: önde ocak, solda Kayra, sağda sandık
			shot(Vector3(0.95 - t * 0.004, 0.95, 2.75), Vector3(0.95, 0.72, -1.2), 46.0)
			walker.global_position = Vector3(-0.55, 0, 0.95)
			walker.face(Vector3(0.8, 0, 1.0))
