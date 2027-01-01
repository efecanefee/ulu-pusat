extends "res://scripts/world/opening/oba_set.gd"
## 4. Bahar sabahı: Kayra'nın gözünden uyanış, Umay kapıda; sonra şenliğin içinden Umay'ın yanına yürüyüş.

const Tent := preload("res://scripts/world/opening/tent_set.gd")
const BED := Vector3(-1.35, 0.62, 0.75)       # çadırın içinde; kapı +Z

var room: Tent
var umay: Folk
var _yaw: float = 0.0
var _pitch: float = 0.92
var _bed: bool = true
var _rise: float = 0.0


func build() -> void:
	oba("sabah")
	kumis()
	range_target()
	drum()
	feast()
	umay = person("umay", KNIFE, 180.0, "Umay")
	person("genc", MANE + Vector3(0.9, 0, 0.2), -90.0, "", "uzan")
	horse(MANE, 0.0, Color(1.7, 1.65, 1.6))
	horse(MANE + Vector3(-2.6, 0, 1.2), 25.0)
	person("kadin", SKINS + Vector3(-1.9, 0, 0.6), 70.0, "", "tasi_dur")
	person("nine", Vector3(-6.0, 0, -17.0), 60.0, "", "dinle")
	person("kervanci", Vector3(6.2, 0, -20.5), -100.0, "", "konus")
	person("cocuk", Vector3(-4.0, 0, -13.0), 120.0)
	for p in [["kiz", 5.4, -12.4, -120.0, "konus"], ["kadin", 4.6, -13.2, 40.0, "dinle"], ["tuccar", -5.2, -8.0, 100.0, "konus"], ["cocuk", -2.6, -11.2, 20.0, "dur"], ["kiz", -7.4, -19.0, 150.0, "supur"], ["kervanci", 8.6, -12.0, -60.0, "tasi_dur"], ["nine", 7.6, -23.5, -80.0, "konus"]]:
		person(p[0], Vector3(p[1], 0, p[2]), p[3], "", p[4])
	flowers()
	for y in [1, 2, 4, 5, 7]:
		smoke(YURTS[y][0] + Vector3.UP * 3.0, 0.5, Color(0.80, 0.80, 0.82, 0.16), 1.6, 14)
	room = Tent.new()                                 # çadırın içi: kapısından şenlik görünür
	room.d = d
	room.position = HOME + Vector3.UP * 0.05
	room.rotation.y = PI
	add_child(room)
	home.visible = false
	room.tent("sabah")
	_dress()
	room.camera.fov = 66.0
	room.quality(d.level)
	room.camera.environment = env


## Kayra'nın çadırı: kürklü yatak, asılı kilimler, kapıda püsküller.
func _dress() -> void:
	room.box(Vector3(1.05, 0.30, 2.1), Vector3(BED.x - 0.25, 0.15, BED.z - 0.2), room._mat("yun_koyu", Vector3(2, 2, 1)))
	room.pelt(Vector3(BED.x - 0.2, 0.33, BED.z + 0.1), Vector2(1.25, 1.9), 0.1, Color(0.72, 0.62, 0.52))
	room.pelt(Vector3(-0.1, 0.02, 1.7), Vector2(1.2, 0.9), 0.8, Color(0.85, 0.78, 0.70))
	room.wall_band(Tent.R - 0.09, Tent.WALL + 0.02, 0.17, room._mat("serit_nine"))
	var wall := func(a: float, y: float) -> Vector3: return Vector3(sin(a) * (Tent.R - 0.11), y, cos(a) * (Tent.R - 0.11))
	var inward := func(a: float) -> Vector3: return -Vector3(sin(a), 0, cos(a))
	room.hung_rug(0.62, Tent.R - 0.08, 0.95, 1.70, 1.30, room._mat("hali_mavi"))
	room.hung_rug(5.55, Tent.R - 0.08, 0.80, 1.70, 1.20, room._mat("hali_kirmizi"))
	room.shield(wall.call(1.12, 1.25), inward.call(1.12), 0.27)
	room.quiver(wall.call(1.42, 0.95), inward.call(1.42))
	for k in 4:
		var c: Color = [Color(0.10, 0.22, 0.55), Color(0.62, 0.06, 0.04)][k % 2]
		room.tassel(room, Vector3([-0.52, -0.38, 0.40, 0.54][k], 1.68, Tent.R - 0.14), 0.26, room.plain(c, 0.95), room._mat("altin"))
	var fill := OmniLight3D.new()                        # sabahın içeri vuran yumuşak ışığı
	fill.position = Vector3(-0.35, 1.75, 2.0)
	fill.light_color = Color(1.0, 0.90, 0.76)
	fill.light_energy = 0.28
	fill.omni_range = 5.0
	fill.light_specular = 0.2
	room.add_child(fill)


## Umay kapıdan başını uzatır.
func _visit(on: bool) -> void:
	umay.position = room.to_global(Vector3(0.16, -0.05, 3.25)) if on else KNIFE
	umay.rotation.y = deg_to_rad(28.0 if on else 0.0)
	umay.look.target = room.to_global(BED + Vector3(0, 0.4, 0)) if on else HOME


func play() -> void:
	music("hikaye")
	var talk: Array = of_kind("dialogue")
	umay.visible = false
	room.camera.current = true
	d.hud.fade(0.0, 3.0)
	for i in talk[0]:
		if i == talk[0] - 1:                              # "Umay çadırın kapısından başını uzattı."
			_visit(true)
			umay.visible = true
			if umay.face:
				umay.face.mood("gulus", 1.7)
			umay.gesture("selam")
		await tell(i)
	await say(talk[0], talk.size())
	await fade(1.0, 1.1, Color(1.0, 0.96, 0.86))           # kapının ışığı ekranı kaplar
	_bed = false
	_visit(false)
	room.visible = false
	room.position = Vector3(0, 0, 900)                     # duvarları yolu kapatmasın
	home.visible = true
	room.camera.current = false
	walk_from(HOME + Vector3(0, 0, -3.9), 0.0)
	walker.camera.current = true
	await wait(0.2)
	d.hud.fade(0.0, 1.4, Color(1.0, 0.96, 0.86))
	await reach(KNIFE, 2.6, "Yürü: W A S D     Bak: fare     V: göz hizası")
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
		_pitch = lerpf(_pitch, 0.035, 1.0 - exp(-2.2 * dt) if _rise < 1.0 else 0.0)
	var up: float = smoothstep(0.0, 1.0, _rise)
	var eye: Vector3 = BED + Vector3(0.45 * up, 0.05 + 0.62 * up, 0.55 * up)
	room.camera.position = eye
	var roof: float = atan2(BED.x, BED.z)                # önce tündüğe bakar
	var door: float = atan2(eye.x - 0.12, eye.z - 3.5)
	room.camera.rotation = Vector3(_pitch, lerp_angle(roof, door, up) + _yaw, 0)
	room.camera.fov = lerpf(66.0, 34.0, up)
