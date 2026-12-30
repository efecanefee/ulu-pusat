extends "res://scripts/world/opening/oba_set.gd"
## 4. Bahar sabahı: Kayra'nın gözünden uyanış, Umay kapıda; sonra şenliğin içinden Umay'ın yanına yürüyüş.

const Tent := preload("res://scripts/world/opening/tent_set.gd")
const BED := Vector3(-1.1, 0.62, -1.5)

var room: Tent
var umay: Folk
var _yaw: float = 0.0
var _pitch: float = 1.15
var _bed: bool = true
var _rise: float = 0.0


func build() -> void:
	oba("sabah")
	kumis()
	range_target()
	umay = person("umay", KNIFE, 180.0, "Umay")
	person("genc", MANE + Vector3(0.9, 0, 0.2), -90.0, "", "uzan")
	horse(MANE, 0.0, Color(1.7, 1.65, 1.6))
	horse(MANE + Vector3(-2.6, 0, 1.2), 25.0)
	person("kadin", SKINS + Vector3(-1.9, 0, 0.6), 70.0, "", "tasi_dur")
	person("nine", Vector3(-6.0, 0, -17.0), 60.0, "", "dinle")
	person("kervanci", Vector3(6.2, 0, -20.5), -100.0, "", "konus")
	person("cocuk", Vector3(-4.0, 0, -13.0), 120.0)
	room = Tent.new()                                 # çadırın içi ayrı yerde kurulur
	room.d = d
	room.position = Vector3(0, 0, 900)
	add_child(room)
	room.tent("sabah")
	room.box(Vector3(1.0, 0.35, 2.1), Vector3(BED.x, 0.18, BED.z), _mat("kurk", Vector3(3, 3, 1)))
	room.camera.fov = 66.0
	room.quality(d.level)


## Umay kapıdan başını uzatır.
func _visit(on: bool) -> void:
	umay.position = room.position + Vector3(0.32, 0, 3.25) if on else KNIFE
	umay.rotation.y = deg_to_rad(195.0 if on else 0.0)
	umay.look.target = room.position + BED + Vector3(0, 0.4, 0) if on else HOME


func play() -> void:
	music("hikaye")
	var talk: Array = of_kind("dialogue")
	umay.visible = false
	room.camera.current = true
	sun.visible = false
	d.hud.fade(0.0, 3.0)
	for i in talk[0]:
		if i == talk[0] - 1:                              # "Umay çadırın kapısından başını uzattı."
			_visit(true)
			umay.visible = true
		await tell(i)
	await say(talk[0], talk.size())
	await fade(1.0, 1.1, Color(1.0, 0.96, 0.86))           # kapının ışığı ekranı kaplar
	_bed = false
	_visit(false)
	room.visible = false
	room.camera.current = false
	sun.visible = true
	walk_from(HOME + Vector3(0, 0, -3.9), 0.0)
	walker.camera.current = true
	await wait(0.2)
	d.hud.fade(0.0, 1.4, Color(1.0, 0.96, 0.86))
	await reach(KNIFE, 2.6, "Yürü: W A S D     Bak: fare")
	umay.gesture("selam")
	umay.look.target = walker.body.head_point()
	await wait(1.6)
	await fade(1.0, 1.2)


func _unhandled_input(event: InputEvent) -> void:
	if _bed and event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		var k: Vector2 = d.look_scale()
		_yaw = clampf(_yaw - event.relative.x * 0.0024 * k.x, -1.2, 1.2)
		_pitch = clampf(_pitch - event.relative.y * 0.0022 * k.y, -0.5, 1.3)


func live(dt: float) -> void:
	super(dt)
	if not _bed:
		return
	var j := Vector2(Input.get_joy_axis(0, JOY_AXIS_RIGHT_X), Input.get_joy_axis(0, JOY_AXIS_RIGHT_Y))
	if j.length() > 0.2:
		_yaw = clampf(_yaw - j.x * dt * 2.0, -1.2, 1.2)
		_pitch = clampf(_pitch - j.y * dt * 1.6, -0.5, 1.3)
	if umay.visible:                                    # Umay gelince doğrulur ve kapıya döner
		_rise = minf(1.0, _rise + dt * 0.7)
		_pitch = lerpf(_pitch, 0.02, 1.0 - exp(-1.6 * dt) if _rise < 1.0 else 0.0)
	var eye: Vector3 = BED + Vector3(0, 0.05 + 0.40 * smoothstep(0.0, 1.0, _rise), 0.35 * _rise)
	room.camera.position = eye
	var door: float = atan2(BED.x - 0.32, BED.z - 3.25)
	room.camera.rotation = Vector3(_pitch, door + _yaw, 0)
