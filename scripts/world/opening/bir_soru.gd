extends "res://scripts/world/opening/oba_set.gd"
## 5. Bir soru: oyuncu üç ok atar (nereye nişan alırsa oraya), Umay tam ortaya. Sonra kamp anısındaki çekimle soru gelir.

const Memory := preload("res://scripts/world/memory_bow.gd")
const SHOTS := 3
const SPEED := 46.0
const MIDDLE := Vector3(0, 1.22, 0.04)       # hedefin göbeği

var umay: Folk
var kayra: Folk
var memory: Memory
var yaw: float = 0.0
var pitch: float = 0.0
var draw: float = 0.0                       # yayın gerilmesi 0-1
var left: int = SHOTS
var aim_bot: Vector3 = Vector3.INF          # otomatik deneme buraya nişan alır
var _aiming: bool = false
var _bow: Node3D
var _dot: Label


func build() -> void:
	d.my_arrows.clear()
	oba("aksam")
	range_target()
	kumis()
	kayra = person("kayra", RANGE, 180.0, "Kayra")
	umay = person("umay", RANGE + Vector3(1.5, 0, 0.3), 180.0, "Umay", "dinle")
	_bow = _make_bow()
	kayra.hold(_bow, "wrist_L", Transform3D(Basis(Vector3.UP, 0.0), Vector3(0, -0.06, 0)))
	umay.look.target = TARGET + MIDDLE
	memory = Memory.new()
	add_child(memory)
	memory.apply_quality(d.level, get_viewport())
	var l := CanvasLayer.new()
	add_child(l)
	_dot = Label.new()
	_dot.text = "+"
	_dot.position = Vector2(930, 505)
	_dot.size = Vector2(60, 60)
	_dot.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_dot.add_theme_font_size_override("font_size", 40)
	_dot.modulate = Color(1, 0.95, 0.8, 0.85)
	_dot.visible = false
	l.add_child(_dot)
	_place()


func quality(level: int) -> void:
	super(level)
	if memory and memory.on:
		memory.apply_quality(level, get_viewport())


func play() -> void:
	music("hikaye")
	d.hud.fade(0.0, 1.2)
	_aiming = true
	_dot.visible = true
	d.hud.hint("Yayı ger: sol fare basılı     Bırak: ok gider")
	await wait(0.6)
	while d.lifting():                                   # önceki sahneden basılı kalan tuş ok atmasın
		await tick
	while left > 0:
		await _one_shot()
	d.hud.hint("")
	_aiming = false
	_dot.visible = false
	await wait(0.6)
	umay.gesture("uzan")                                 # Umay son oku tam ortaya atar
	sfx("ok", -4.0)
	await _fly(umay.global_position + Vector3(0, 1.5, -0.5), TARGET + MIDDLE, false)
	await wait(0.8)
	await tell(0)
	await fade(1.0, 0.7)
	var talk: Array = of_kind("dialogue")
	memory.open()
	memory.veil(0.0)
	memory._veil.set_shader_parameter("kenar", 0.0)
	sun.visible = false
	Quality.apply(d.level, memory.env, memory.sun, [], get_viewport())
	memory.apply_quality(d.level, get_viewport())
	d.hud.fade(0.0, 0.8)
	for i in range(1, steps.size()):
		if i in talk:
			await say(i)
		else:
			await tell(i)
	await wait(1.2)
	await fade(1.0, 1.2)


func _one_shot() -> void:
	while not d.lifting():
		await tick
	d.hud.hint("")
	while d.lifting():
		draw = minf(1.0, draw + delta / 0.7)
		await tick
	var k: float = draw
	draw = 0.0
	if k < 0.35:                                         # tuşa yalnızca dokundu: ok gitmez, yay gevşer
		d.hud.hint("Yayı ger: sol fare basılı     Bırak: ok gider")
		return
	left -= 1
	sfx("ok", -3.0)
	var from: Vector3 = camera.global_position + _dir() * 0.8
	await _fly(from, _landing(), true)
	await wait(0.5)


func _dir() -> Vector3:
	return Basis.from_euler(Vector3(pitch, yaw, 0)) * Vector3.FORWARD


## Nişan çizgisi hedefin önüne ya da çayıra nerede değer?
func _landing() -> Vector3:
	var o: Vector3 = camera.global_position
	var v: Vector3 = _dir()
	if v.z < -0.01:
		var p: Vector3 = o + v * ((TARGET.z + 0.04 - o.z) / v.z)
		if Vector2(p.x - TARGET.x, p.y - MIDDLE.y).length() < 0.66:
			return p
	var far: float = 42.0
	if v.y < -0.02:
		far = minf(far, -o.y / v.y)
	var g: Vector3 = o + v * far
	g.y = _height(g.x, g.z) + 0.02
	return g


func _fly(from: Vector3, to: Vector3, mine: bool) -> void:
	var n := Node3D.new()
	add_child(n)
	var v: Vector3 = (to - from).normalized()
	_arrow(n, Vector3.ZERO, -v)
	var time: float = from.distance_to(to) / SPEED
	var t0: float = t
	while t - t0 < time:
		n.position = from.lerp(to, (t - t0) / time) + Vector3.UP * 0.35 * sin(PI * (t - t0) / time)
		await tick
	n.position = to
	sfx("saplan", -4.0)
	if mine:
		d.my_arrows.append([to, -v])


func _unhandled_input(event: InputEvent) -> void:
	if _aiming and event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		var k: Vector2 = d.look_scale()
		yaw = clampf(yaw - event.relative.x * 0.0014 * k.x, -0.6, 0.6)
		pitch = clampf(pitch - event.relative.y * 0.0012 * k.y, -0.3, 0.4)


func _place() -> void:
	var back: Vector3 = Vector3(0.55, 1.62, 1.55).lerp(Vector3(0.42, 1.60, 0.95), smoothstep(0.0, 1.0, draw))
	camera.position = RANGE + back
	camera.rotation = Vector3(pitch, yaw, 0)
	camera.fov = lerpf(50.0, 36.0, smoothstep(0.0, 1.0, draw))


func live(dt: float) -> void:
	super(dt)
	if memory.on:
		memory.speak(d.talk.speaker())
		return
	if _aiming:
		var j := Vector2(Input.get_joy_axis(0, JOY_AXIS_RIGHT_X), Input.get_joy_axis(0, JOY_AXIS_RIGHT_Y))
		if j.length() > 0.15:
			yaw = clampf(yaw - j.x * dt * 0.8, -0.6, 0.6)
			pitch = clampf(pitch - j.y * dt * 0.6, -0.3, 0.4)
		if aim_bot != Vector3.INF:
			var v: Vector3 = (aim_bot - camera.global_position).normalized()
			yaw = atan2(-v.x, -v.z)
			pitch = asin(v.y)
	kayra.rotation.y = PI + yaw
	_pull(Vector3(-BRACE - 0.42 * draw, 0, 0))
	_place()
