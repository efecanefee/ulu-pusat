extends "res://scripts/world/opening/tent_set.gd"
## 6. Bekçinin sandığı: oyuncu ocağa yürür, sandık tıkırdar; İnal Kayra'ya değil sandığa bakar.

const SEAT := Vector3(0.62, 0, -0.86)
const SPOT := Vector3(1.15, 0, 0.75)         # sandığın yanı

var inal: Folk
var lean: Lean
var _view_t: float = 0.0
var _view: int = 0                          # 0 oyuncu, 1 sandık, 2 İnal


func build() -> void:
	tent("aksam")
	keeper_chest()
	_dress()
	inal = person("inal", SEAT, 0.0, "Bilge İnal", "otur")
	for k: String in ["yun_koyu", "keten_koyu"]:
		tint(inal, k, Color(0.34, 0.27, 0.24))
	tint(inal, "keten_kahve", Color(0.45, 0.38, 0.34))
	lean = Lean.new()
	lean.tilt = 11.0
	lean.bend = 7.0
	lean.left = SEAT + Vector3(0.52, 0.07, 0.36)
	lean.right = SEAT + Vector3(-0.27, 0.27, 0.36)
	lean.amount = 0.3
	inal.skeleton().add_child(lean)
	if inal.face:
		hand(inal, "L", "acik")
	walk_from(Vector3(0, 0, 2.75), 0.0)
	solid_box(Vector3(0.7, 1.2, 0.7), SEAT + Vector3.UP * 0.6)
	inal.look.target = Vector3(0, 0.3, 0)
	var dim := OmniLight3D.new()                          # karanlıkta kalan yüzlere ve kürklere çok hafif dolgu
	dim.position = Vector3(-0.6, 1.7, 2.5)
	dim.light_color = Color(1.0, 0.74, 0.55)
	dim.light_energy = 0.9
	dim.omni_range = 4.5
	dim.light_specular = 0.3
	add_child(dim)


## Resimdeki eşyalar: asılı kilimler, kürkler, kalkan, sadak, rulo postlar, testi ve kâseler.
func _dress() -> void:
	var tone := Color(0.58, 0.48, 0.42)
	wall_band(R - 0.09, WALL + 0.02, 0.17, _mat("serit_nine", Vector3.ONE, Color(0.75, 0.52, 0.45)))
	hung_rug(1.98, R - 0.08, 0.95, 1.72, 1.35, _mat("hali_kirmizi", Vector3.ONE, tone))
	hung_rug(2.38, R - 0.08, 0.62, 1.70, 1.10, _mat("serit_ic", Vector3.ONE, tone), Vector2(1, 3))
	hung_rug(4.30, R - 0.08, 1.2, 1.70, 1.25, _mat("hali_mavi", Vector3.ONE, tone))
	var wall := func(a: float, y: float) -> Vector3: return Vector3(sin(a) * (R - 0.11), y, cos(a) * (R - 0.11))
	var inward := func(a: float) -> Vector3: return -Vector3(sin(a), 0, cos(a))
	shield(wall.call(2.66, 1.28), inward.call(2.66), 0.27)
	hung_fur(wall.call(2.20, 1.72), inward.call(2.20), Vector2(0.26, 0.72), Color(0.66, 0.60, 0.54))
	hung_fur(wall.call(3.02, 1.70), inward.call(3.02), Vector2(0.24, 0.66), Color(0.50, 0.44, 0.40))
	quiver(wall.call(3.42, 0.95), inward.call(3.42))
	fur_roll(Vector3(1.42, 0.01, -0.10), 0.72, 0.075, -0.75, Color(0.52, 0.42, 0.34))
	fur_roll(Vector3(1.30, 0.01, -2.35), 0.9, 0.10, 0.4, Color(0.56, 0.50, 0.46))
	pelt(Vector3(1.75, 0.02, 0.55), Vector2(1.15, 0.8), 0.5, Color(0.58, 0.52, 0.46))
	jug(Vector3(0.62, 0.012, 0.12), 1.15)
	bowl(Vector3(0.52, 0.012, 0.50), 0.15)
	bowl(Vector3(-0.72, 0.012, 0.30), 0.10)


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
	await reach(SPOT, 0.75, "Ocağa yürü: W A S D     V: göz hizası")
	walker.locked = true
	_view = 1
	t = 0.0
	rattle()
	for i in range(1, talk[0]):
		if i == talk[0] - 1:                              # "Bilge İnal başını kaldırdı..."
			var show: Callable = func() -> void: await painting("bekci_sandigi.png", 2.4, Vector2(0.5, 0.52))
			show.call()                                       # onaylı resim belirir...
			await wait(0.5)
			_view = 2                                         # ...altında aynı kadraj kurulur ve resim canlanır
			_view_t = 0.0
			lean.amount = 1.0
			inal.look.target = chest.position + Vector3(0, 0.6, 0)
			if inal.face:
				inal.face.mood("cat", 0.55)
			await wait(2.3)
			rattle()
		await tell(i)
	await say(talk[0], talk.size())
	await wait(1.0)
	await fade(1.0, 1.4)


func live(dt: float) -> void:
	super(dt)
	if _view > 0:
		blue(smoothstep(0.2, 1.2, t) * (0.8 + 0.2 * sin(t * 2.3)))
	_view_t += dt
	match _view:
		1:
			shot(Vector3(0.52, 1.02 - t * 0.01, 1.05 - t * 0.02), chest.position + Vector3(-0.05, 0.42, 0), 44.0)
			walker.global_position = Vector3(0.9, 0, 1.95)
		2:                                               # resimdeki gibi: önde ocak, solda Kayra, sağda sandık
			var k: float = smoothstep(4.2, 9.5, _view_t)          # resmin kadrajında başlar, ağır ağır geri çekilir
			shot(Vector3(0.50, lerpf(1.0, 1.10, k), lerpf(1.75, 2.45, k)), Vector3(0.66, 0.42, -1.0).lerp(Vector3(0.62, 1.0, -1.0), k), lerpf(40.0, 46.0, k))
			walker.global_position = Vector3(-0.10, 0, 0.80)
			walker.face(Vector3(1.0, 0, 0.55))
			walker.body.look.target = Vector3(1.6, 0.9, 1.6).lerp(SEAT + Vector3(0, 0.8, 0), smoothstep(5.0, 7.0, _view_t))     # sonra İnal'e döner
