extends "res://scripts/world/opening/oba_set.gd"
## 7. Baskın: at sırtında kısa dönüş yolu, sonra sabahki yoldan yürüyüş. Baskının kendisi gösterilmez; sözler oyuncu yerine varınca gelir.

const FROM := 218.0                          # yolun başı (z)
const STOP := 17.0                           # attan indiği yer
const FAST := 9.4

var mount: Horse
var x: float = 5.0
var z: float = FROM
var speed: float = 5.0
var riding: bool = true
var _look: float = 0.0
var _kneel: float = -1.0
var pelt: MeshInstance3D


func build() -> void:
	oba("yanik", 16000, FROM + 10.0)
	kumis()
	range_target()
	mount = horse(Vector3(x, 0, z), 180.0, Color.WHITE, "kayra")
	mount.hoof_db = -8.0
	_knife_and_tamga()
	sound("ruzgar", -14.0)


## Umay'ın kırık bıçağı ve toprağa çakılmış demir tamga.
func _knife_and_tamga() -> void:
	var steel: Material = Kit.material("celik")
	box(Vector3(0.028, 0.006, 0.13), KNIFE + Vector3(-0.10, 0.012, 0.05), steel, 0.5)
	box(Vector3(0.026, 0.006, 0.08), KNIFE + Vector3(0.10, 0.012, -0.08), steel, -0.7)
	box(Vector3(0.034, 0.024, 0.11), KNIFE + Vector3(-0.17, 0.014, 0.15), _mat("deri_kizil"), 0.5)
	var iron: StandardMaterial3D = _mat("demir", Vector3.ONE, Color(0.45, 0.42, 0.42))
	_rod(self, KNIFE + Vector3(0.45, -0.05, -0.35), KNIFE + Vector3(0.47, 0.52, -0.36), 0.018, 0.022, iron)
	var ring := TorusMesh.new()
	ring.inner_radius = 0.085
	ring.outer_radius = 0.115
	var mi: MeshInstance3D = _mesh(ring, iron, KNIFE + Vector3(0.47, 0.62, -0.36))
	mi.rotation.x = PI / 2
	_rod(self, KNIFE + Vector3(0.38, 0.62, -0.36), KNIFE + Vector3(0.56, 0.62, -0.36), 0.012, 0.012, iron)


func play() -> void:
	music("hikaye_huzunlu")
	d.hud.fade(0.0, 1.4)
	await tell(0)
	d.hud.hint("At sür: W A S D")
	while z > STOP:
		if z < FROM - 40.0:
			d.hud.hint("")
		await tick
	d.hud.hint("")
	await fade(1.0, 0.5)                                 # iniş kararmada geçer
	riding = false
	mount.speed = 0.0
	mount.rider.get_parent().visible = false
	mount.position = Vector3(5.0, 0, STOP + 1.0)
	walk_from(Vector3(3.6, 0, STOP - 0.6), 0.0)
	walker.camera.current = true
	await wait(0.2)
	d.hud.fade(0.0, 0.8)
	await tell(1)
	await reach(Vector3(0.5, 0, -8.0), 4.0, "Obaya yürü")
	await tell(2, false)                                 # "Umay yoktu."
	await reach(KNIFE, 1.5, "Yerdeki parıltıya yaklaş")
	walker.locked = true
	d.hud.fade(1.0, 0.45)
	await wait(0.5)
	walker.global_position = KNIFE + Vector3(0, 0, 0.75)
	walker.face(Vector3(0, 0, -1))
	walker.body.idle = "otur"                            # diz çökme hareketi 3. adımda gelecek
	pelt = box(Vector3(0.55, 0.05, 0.28), KNIFE + Vector3(0.55, 0.03, 0.75), _mat("kurk", Vector3.ONE, Color(1.5, 0.75, 0.4)), 0.6)
	_kneel = 0.0
	d.hud.fade(0.0, 0.7)
	for i in range(3, steps.size() - 1):
		await tell(i)
	await wait(1.4)
	await tell(steps.size() - 1)                          # son cümle tek başına durur
	await wait(1.0)
	await fade(1.0, 1.8)


func _process(dt: float) -> void:
	if riding:
		var w: Vector2 = Vector2.ZERO
		if Input.is_physical_key_pressed(KEY_A) or Input.is_physical_key_pressed(KEY_LEFT): w.x -= 1.0
		if Input.is_physical_key_pressed(KEY_D) or Input.is_physical_key_pressed(KEY_RIGHT): w.x += 1.0
		if Input.is_physical_key_pressed(KEY_W) or Input.is_physical_key_pressed(KEY_UP): w.y += 1.0
		if Input.is_physical_key_pressed(KEY_S) or Input.is_physical_key_pressed(KEY_DOWN): w.y -= 1.0
		w += Vector2(Input.get_joy_axis(0, JOY_AXIS_LEFT_X), -Input.get_joy_axis(0, JOY_AXIS_LEFT_Y))
		w = w.limit_length(1.0)
		var near: float = smoothstep(STOP, STOP + 26.0, z)      # obaya yaklaşırken at yavaşlar
		speed = move_toward(speed, clampf(7.4 + 2.0 * w.y, 4.5, FAST) * lerpf(0.45, 1.0, near), dt * 3.0)
		x = clampf(x + w.x * dt * 3.2, 1.8, 11.0)
		z -= speed * dt
		mount.speed = speed
		mount.position = Vector3(x, _height(x, z), z)
		mount.rotation.y = PI - w.x * 0.18
		_look = lerpf(_look, w.x * 0.10, 1.0 - exp(-3.0 * dt))
		shot(mount.position + Vector3(0.7, 2.55, 5.4), mount.position + Vector3(-_look * 6.0, 1.7, -6.0), 58.0)
	elif _kneel >= 0.0:
		_kneel += dt
		shot(KNIFE + Vector3(1.25, 1.45, 4.0 - minf(_kneel, 14.0) * 0.04), KNIFE + Vector3(0, 0.65, -0.6), 44.0)
	super(dt)
