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
var _loose: Array = []                       # yanan obadan kaçan atlar: [at, hız]
var _knife := Node3D.new()
var _bow: Lean
var _take: float = -1.0                      # bıçağı avucuna alışı


func build() -> void:
	oba("yanik", 16000, FROM + 10.0)
	kumis()
	range_target()
	drum()
	for a: Array in [[Vector3(4.0, 0, -38.5), 150.0, Color(0.62, 0.50, 0.44)], [Vector3(-6.2, 0, -28.0), 35.0, Color(1.3, 1.2, 1.1)]]:
		horse(a[0], a[1], a[2])                          # sahipsiz kalan atlar
	for a: Array in [[-4.5, 118.0, 8.6, Color(0.7, 0.6, 0.55)], [14.5, 92.0, 7.9, Color.WHITE], [-8.0, 70.0, 9.2, Color(1.4, 1.3, 1.2)]]:
		var h: Horse = horse(Vector3(a[0], 0, a[1]), 0.0, a[3])
		h.visible = false
		_loose.append([h, a[2]])
	mount = horse(Vector3(x, 0, z), 180.0, Color.WHITE, "kayra")
	mount.hoof_db = -8.0
	for i in [4, 5]:                                     # hâlâ yanan iki çadır
		var f := Campfire.new()
		f.position = YURTS[i][0] + Vector3(-0.8, 0.1, 0.9)
		f.scale = Vector3.ONE * 1.7
		add_child(f)
		f.build(1.3, 8.0, -14.0)
	for a: Array in [[Vector3(9.6, 0, -31.5), 2.7], [Vector3(6.2, 0, -43.0), 2.6]]:      # diz çökünce görünen yanık çadırlar
		_ruin(a[0], a[1])
		var g := Campfire.new()
		g.position = a[0] + Vector3(-0.5, 0.1, 0.8)
		g.scale = Vector3.ONE * 1.6
		add_child(g)
		g.build(1.6, 7.0, -22.0)
	_knife_and_tamga()
	sound("ruzgar", -14.0)


## Umay'ın kırık bıçağı ve toprağa çakılmış demir tamga.
func _knife_and_tamga() -> void:
	var steel: Material = Kit.material("celik")
	add_child(_knife)
	_knife.position = KNIFE + Vector3(-0.17, 0.016, 0.15)
	_knife.rotation.y = 0.5
	box(Vector3(0.028, 0.006, 0.13), KNIFE + Vector3(-0.10, 0.012, 0.05), steel, 0.5)
	get_child(-1).reparent(_knife)
	box(Vector3(0.026, 0.006, 0.08), KNIFE + Vector3(0.10, 0.012, -0.08), steel, -0.7)
	box(Vector3(0.034, 0.024, 0.11), KNIFE + Vector3(-0.17, 0.014, 0.15), _mat("deri_kizil"), 0.5)
	get_child(-1).reparent(_knife)
	var iron: StandardMaterial3D = _mat("demir", Vector3.ONE, Color(0.30, 0.25, 0.24))
	var at: Vector3 = KNIFE + Vector3(0.62, 0, -0.30)                   # boynuzlu demir tamga
	_rod(self, at + Vector3.DOWN * 0.05, at + Vector3(0.01, 0.62, 0), 0.020, 0.026, iron)
	_rod(self, at + Vector3(-0.13, 0.40, 0), at + Vector3(0.14, 0.40, 0), 0.018, 0.018, iron)
	for s: float in [-1.0, 1.0]:
		var p: Vector3 = at + Vector3(0.01, 0.60, 0)
		for k in 5:
			var q: Vector3 = at + Vector3(0.01 + s * 0.17 * sin((k + 1) * 0.42), 0.60 + 0.20 * (1.0 - cos((k + 1) * 0.46)), 0)
			_rod(self, p, q, 0.022 - k * 0.003, 0.019 - k * 0.003, iron)
			p = q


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
	walker.global_position = KNIFE + Vector3(-0.42, 0, 0.62)
	walker.face(Vector3(0.45, 0, -1))
	walker.body.idle = "otur"                            # diz çökme hareketi 3. adımda gelecek
	walker.body.look.target = KNIFE + Vector3(0, 0.0, 0)
	var me: Vector3 = walker.global_position
	_bow = pose(walker.body, me + Vector3(-0.22, 0.24, -0.22), me + Vector3(0.36, 0.20, -0.12), 0.0, 20.0)
	mount.rider.get_parent().visible = true
	mount.rider.visible = false                          # at arkasında bekler
	mount.position = KNIFE + Vector3(-1.75, 0, -2.3)
	mount.rotation.y = deg_to_rad(65.0)
	for k: Array in [[Vector3(0.22, 0.03, 0.72), Vector2(0.62, 0.24), 0.5], [Vector3(0.52, 0.03, 0.90), Vector2(0.40, 0.12), 0.6]]:
		pelt(KNIFE + k[0], k[1], k[2], Color(1.15, 0.42, 0.14))   # tilki postu
	var ember := OmniLight3D.new()                       # yanan çadırların vurduğu ışık
	ember.position = KNIFE + Vector3(2.6, 1.3, 0.6)
	ember.light_color = Color(1.0, 0.46, 0.22)
	ember.light_energy = 2.6
	ember.omni_range = 6.0
	add_child(ember)
	_kneel = 0.0
	d.hud.fade(0.0, 0.7)
	for i in range(3, steps.size() - 1):
		if i == steps.size() - 2:                        # "Kayra bıçağı avucuna aldı."
			_take = 0.0
			hand(walker.body, "R", "acik")
		await tell(i)
	await wait(1.4)
	await tell(steps.size() - 1)                          # son cümle tek başına durur
	await wait(1.0)
	await fade(1.0, 1.8)


## Eli bıçağa uzanır, kavrar, göğsünün önüne kaldırır.
func _lift_knife(dt: float) -> void:
	_take += dt
	var me: Vector3 = walker.global_position
	var low: Vector3 = KNIFE + Vector3(-0.17, 0.03, 0.15)
	if _take < 1.0:
		_bow.right = (me + Vector3(0.36, 0.20, -0.12)).lerp(low, smoothstep(0.0, 1.0, _take))
		return
	if not _bow.palm:
		_bow.palm = true
		var gleam := OmniLight3D.new()                     # yanan çadırların bıçakta çakan ışığı
		gleam.position = Vector3(0.22, 0.10, 0.20)
		gleam.light_color = Color(1.0, 0.55, 0.28)
		gleam.light_energy = 0.9
		gleam.omni_range = 0.75
		_knife.add_child(gleam)
		hand(walker.body, "R", "kavra")
	var k: float = smoothstep(1.25, 2.9, _take)
	_bow.right = low.lerp(me + Vector3(0.44, 0.60, -0.30), k)
	_bow.bend = lerpf(20.0, 11.0, k)
	_bow.rod_right = Vector3(-0.35, 0.75, -0.45) if k > 0.0 else Vector3.ZERO
	_knife.global_position = _bow.right
	_knife.quaternion = Quaternion(Vector3.UP, 0.5).slerp(Quaternion(Basis.looking_at(Vector3(-0.35, 0.75, -0.45))), k)
	walker.body.look.target = _bow.right


func _process(dt: float) -> void:
	for a: Array in _loose:                                # oyuncu yaklaşınca karşıdan koşup geçerler
		var h: Horse = a[0]
		if riding and z < h.position.z + 75.0 and h.position.z < FROM + 10.0:
			h.visible = true
			h.speed = a[1]
			h.position.z += a[1] * dt
			h.position.y = _height(h.position.x, h.position.z)
		elif not riding or h.position.z > z + 30.0:
			h.visible = false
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
		if _take >= 0.0:
			_lift_knife(dt)
		light.off()
		shot(KNIFE + Vector3(0.0, 1.0, 2.75 - minf(_kneel, 14.0) * 0.03), KNIFE + Vector3(0.95, 0.66, -1.0), 48.0)
	super(dt)
