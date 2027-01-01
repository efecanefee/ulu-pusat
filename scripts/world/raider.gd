extends Node3D
## Kara Tamgalı atlı: fırtınada Kayra'yı kovalar, yanına gelince önce hazırlanır (ünlem), sonra vurur.
## Kaçış: vuruş anında yana açıl ya da hızlan. Kayaya çarpan atlı geride kalır.

const Horse := preload("res://scripts/world/horse_body.gd")

## true: atlılar iki yanda ve önde at sürer, hep görünür, sırayla saldırır. false: eski kovalamaca (arkadan gelir).
const CLOSE_CHASE := true
const FAST := 10.4                 # yakın kovalamacada en yüksek hız: dörtnal bundan biraz hızlı
const CATCH_UP := 13.0             # geride kalınca yetişme hızı
const SPRINT := 15.5               # çok geride kalınca (12 metreden fazla)

const PACE := 8.6                  # rahat kovalama hızı (m/sn); dörtnaldan yavaş, eşkinden hızlı
const WARN := 0.75                 # vuruştan önceki uyarı süresi
# Kayra'nın okunun etkisi: hepsi buradan değişir
const ARROWS_TO_FALL := 2          # kaçıncı isabette atlı kovalamacadan düşer
const ARROW_REST := 3.0            # ilk isabette bu kadar saniye geride kalır
const ARROW_BRAKE := 0.55          # isabet anında hızının bu kadarı kalır
const AWAY_TIME := 7.0             # düşenin yerine bu kadar saniye sonra yeni atlı yetişir

const REACH := 1.75                # yana vuruş menzili

var s: float
var lat: float
var branch: int = 0
var speed: float = 0.0
var rest: float = 0.0              # bu süre boyunca geride kalır
var warn: float = -1.0
var side: float = 1.0              # Kayra'nın hangi yanından yaklaşır
var body: Horse
var flank: Vector2 = Vector2(5.0, 2.5)   # beklerken Kayra'ya göre yeri: x yana, y öne (metre)
var my_turn: bool = false          # saldırı sırası onda
var lured: float = 0.0             # ışığın peşine takıldı: bu kadar saniyedir geri dönüyor
var wounds: int = 0                # yediği ok
var gone: float = 0.0              # kovalamacadan düştü: yenisinin gelmesine kalan süre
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
	if CLOSE_CHASE:
		return _close_chase(delta, ps, plat, pspeed)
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


## Yakın kovalamaca: yanda bekler; sırası gelince yaklaşır, uyarır, vurur ve yerine döner.
func _close_chase(delta: float, ps: float, plat: float, pspeed: float) -> bool:
	var slot: Vector2 = Vector2(plat + side * 1.35, 0.7) if my_turn else flank
	var off: float = ps + slot.y - s                       # artı: yerinin gerisinde
	var want: float = clampf(pspeed + off * 1.1, 0.0, SPRINT if off > 12.0 else CATCH_UP if off > 6.0 else FAST)
	if rest > 0.0:
		rest -= delta
		want = minf(want, pspeed * 0.75)
	speed = move_toward(speed, want, 7.0 * delta)
	s += speed * delta
	lat = move_toward(lat, clampf(slot.x, -4.2, 4.2) if my_turn else slot.x, (0.7 if warn >= 0.0 else 3.4) * delta)
	var struck: bool = false
	if warn >= 0.0:
		warn -= delta
		if warn < 0.0:
			struck = absf(ps - s) < 2.8 and absf(plat - lat) < REACH
			my_turn = false
	elif my_turn and rest <= 0.0 and absf(ps - s) < 2.4 and absf(plat - lat) < 2.3:
		warn = WARN
	_mark.visible = warn >= 0.0
	body.speed = speed
	if body.rider:
		body.rider.lean = lerpf(body.rider.lean, (signf(plat - lat) * 0.42 if warn >= 0.0 else 0.0), 1.0 - exp(-9.0 * delta))
	return struck


## Okçu olarak ok atabilir mi: ayakta, yakında ve ışığa dönmemiş.
func can_shoot(ps: float) -> bool:
	return rest <= 0.0 and lured <= 0.0 and s > ps - 2.0 and s < ps + 14.0


## Aziz'in ışığını görünce ona bakar, atını çevirir ve peşinden uzaklaşır. ps: Kayra'nın yeri, to_lat: Aziz'in yanı.
func follow_light(delta: float, light: Vector3, ps: float, to_lat: float) -> void:
	lured += delta
	if body.rider:
		body.rider.look.target = light
	_mark.visible = false
	my_turn = false
	warn = -1.0
	speed = move_toward(speed, 3.0 if lured < 0.9 else 9.5, 9.0 * delta)
	s += speed * delta * lerpf(1.0, -1.0, smoothstep(0.2, 1.3, lured))
	if s < ps - 5.0:                       # Kayra'nın gerisine geçince ışığın ardına düşer
		lat = move_toward(lat, to_lat, 2.0 * delta)
	body.speed = speed


## Yeni bir kovalamaca için sıfırlar.
func fresh() -> void:
	lured = 0.0
	wounds = 0
	gone = 0.0
	warn = -1.0
	rest = 0.0
	my_turn = false
	_mark.visible = false
	if body.rider:
		body.rider.lean = 0.0
		body.rider.look.target = Vector3.INF


## Kayra'nın oku değdi. Atlı kovalamacadan düştüyse true döner.
func arrow() -> bool:
	wounds += 1
	my_turn = false
	warn = -1.0
	_mark.visible = false
	speed *= ARROW_BRAKE
	rest = maxf(rest, ARROW_REST)
	if wounds < ARROWS_TO_FALL:
		return false
	gone = AWAY_TIME
	return true


## Vurulan atlı eyerine yığılır, atı yoldan çıkıp geride kalır. back: yenisi gelebilir mi, kaç metre geriden (0 = gelmesin).
func leave(delta: float, ps: float, back: float) -> void:
	gone = maxf(0.01, gone - delta)
	rest = 5.0
	speed = move_toward(speed, 3.5, 5.0 * delta)
	s += speed * delta
	lat = move_toward(lat, (1.0 if lat > 0.0 else -1.0) * 8.0, 2.5 * delta)
	body.speed = speed
	if body.rider:
		body.rider.lean = lerpf(body.rider.lean, signf(lat) * 0.8, 1.0 - exp(-5.0 * delta))
	if ps - s > 36.0:
		visible = false
	if back > 0.0 and gone <= 0.01 and not visible:
		join(ps - back)


## Düşenin yerine yeni atlı: at_s'te belirir, dörtnala yetişir.
func join(at_s: float) -> void:
	fresh()
	visible = true
	s = at_s
	lat = side * 3.5
	speed = CATCH_UP


func stumble() -> void:
	my_turn = false
	rest = 5.0
	warn = -1.0
	speed = 2.0
