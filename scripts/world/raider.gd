extends Node3D
## Kara Tamgalı atlı: fırtınada Kayra'yı kovalar, yanına gelince önce hazırlanır (ünlem), sonra vurur.
## Kaçış: vuruş anında yana açıl ya da hızlan. Kayaya çarpan atlı geride kalır.

const Horse := preload("res://scripts/world/horse_body.gd")

const PACE := 8.6                  # rahat kovalama hızı (m/sn); dörtnaldan yavaş, eşkinden hızlı
const WARN := 0.75                 # vuruştan önceki uyarı süresi
const REACH := 1.75                # yana vuruş menzili

var s: float
var lat: float
var branch: int = 0
var speed: float = 0.0
var rest: float = 0.0              # bu süre boyunca geride kalır
var warn: float = -1.0
var side: float = 1.0              # Kayra'nın hangi yanından yaklaşır
var body: Horse
var _mark: MeshInstance3D


func build(coat: Color) -> void:
	body = Horse.new()
	add_child(body)
	body.build("atli", coat)
	_mark = MeshInstance3D.new()
	var tm := TextMesh.new()
	tm.text = "!"
	tm.font_size = 96
	tm.pixel_size = 0.012
	tm.depth = 0.02
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(1.0, 0.16, 0.05)
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	m.disable_fog = true                   # fırtınada da net görünsün
	m.no_depth_test = true
	m.render_priority = 5
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	tm.material = m
	_mark.mesh = tm
	_mark.position.y = 3.3
	_mark.visible = false
	add_child(_mark)


## Bir adım ilerler. Vuruş bu karede inerse true döner.
func chase(delta: float, ps: float, plat: float, pspeed: float) -> bool:
	var gap: float = ps - s
	var want: float = PACE
	if rest > 0.0:
		rest -= delta
		want = minf(pspeed, 5.0) * 0.8
	elif gap > 26.0:
		want = maxf(PACE, pspeed) + 1.6        # çok uzakta kalırsa arayı kapatır
	elif gap < 1.0:
		want = pspeed - 1.0
	elif gap < 4.0:
		want = minf(PACE + 0.8, pspeed + 1.5)
	speed = move_toward(speed, want, 4.5 * delta)
	s += speed * delta
	if rest <= 0.0:
		lat = move_toward(lat, clampf(plat + side * 1.35, -4.2, 4.2), (0.7 if warn >= 0.0 else 2.4) * delta)
	var struck: bool = false
	var close: bool = absf(ps - s) < 2.4 and absf(plat - lat) < 2.3
	if warn >= 0.0:
		warn -= delta
		if warn < 0.0:
			struck = absf(ps - s) < 2.8 and absf(plat - lat) < REACH
			rest = 3.4
	elif rest <= 0.0 and close:
		warn = WARN
	_mark.visible = warn >= 0.0
	body.speed = speed
	if body.rider:
		body.rider.lean = lerpf(body.rider.lean, (signf(plat - lat) * 0.42 if warn >= 0.0 else 0.0), 1.0 - exp(-9.0 * delta))
	return struck


func stumble() -> void:
	rest = 5.0
	warn = -1.0
	speed = 2.0
