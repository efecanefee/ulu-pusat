extends CharacterBody3D
## Köyde serbest yürüyüş. WASD / ok tuşları / sol çubuk: yürü, Shift / RB: koş, fare / sağ çubuk: bak.

const Folk := preload("res://scripts/world/folk_body.gd")

const WALK := 1.9
const RUN := 4.8
const CREEP := 1.45
const TURN := 10.0

var locked: bool = false                 # konuşurken true: karakter durur
var low: bool = false:                   # çömelmiş (sığınak baskını): yavaş, alçak ve sessiz
	set(v):
		low = v
		body.idle = "sn/comel" if v else "dur"
		body.walk = "sn/comel_yuru" if v else "yuru"
var test_run: bool = false
var test_input: Vector2 = Vector2.ZERO   # otomatik testler için (kameraya göre x sağ, y ileri)
var yaw: float = 0.0
var pitch: float = -0.12
var body: Node3D
var camera: Camera3D
var _arm: SpringArm3D
var _pair: Vector3 = Vector3.INF         # konuşulan kişinin yeri: kamera ikisini yandan görür
var _pair_yaw: float = 0.0
var _eye: float = 1.55


func _ready() -> void:
	collision_layer = 2
	collision_mask = 1
	floor_snap_length = 0.35
	floor_max_angle = deg_to_rad(48.0)
	var cs := CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 0.3
	cap.height = 1.75
	cs.shape = cap
	cs.position.y = 0.9
	add_child(cs)
	body = Folk.new()
	add_child(body)
	body.build("kayra")
	_arm = SpringArm3D.new()
	_arm.spring_length = 3.6
	_arm.margin = 0.15
	_arm.collision_mask = 1
	var sh := SphereShape3D.new()
	sh.radius = 0.2
	_arm.shape = sh
	_arm.top_level = true
	_arm.add_excluded_object(get_rid())
	add_child(_arm)
	camera = Camera3D.new()
	camera.fov = 62.0
	camera.near = 0.08
	camera.far = 400.0
	_arm.add_child(camera)
	camera.current = true
	_place_camera(1.0)


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		var k: Vector2 = _look()
		yaw -= event.relative.x * 0.0026 * k.x
		pitch = clampf(pitch - event.relative.y * 0.0022 * k.y, -1.1, 0.5)


## Ayarlardaki bakış hızı ve ters bakış.
func _look() -> Vector2:
	var st: Node = get_node_or_null("/root/Settings")
	return st.look_scale() if st else Vector2.ONE


func _wish() -> Vector2:
	var v := test_input
	if Input.is_physical_key_pressed(KEY_A) or Input.is_physical_key_pressed(KEY_LEFT): v.x -= 1.0
	if Input.is_physical_key_pressed(KEY_D) or Input.is_physical_key_pressed(KEY_RIGHT): v.x += 1.0
	if Input.is_physical_key_pressed(KEY_W) or Input.is_physical_key_pressed(KEY_UP): v.y += 1.0
	if Input.is_physical_key_pressed(KEY_S) or Input.is_physical_key_pressed(KEY_DOWN): v.y -= 1.0
	var j := Vector2(Input.get_joy_axis(0, JOY_AXIS_LEFT_X), -Input.get_joy_axis(0, JOY_AXIS_LEFT_Y))
	if j.length() > 0.2:
		v += j
	return v.limit_length(1.0)


func _physics_process(delta: float) -> void:
	var look := Vector2(Input.get_joy_axis(0, JOY_AXIS_RIGHT_X), Input.get_joy_axis(0, JOY_AXIS_RIGHT_Y))
	if look.length() > 0.2:
		look *= _look()
		yaw -= look.x * delta * 2.6
		pitch = clampf(pitch - look.y * delta * 1.8, -1.1, 0.5)
	var w: Vector2 = Vector2.ZERO if locked else _wish()
	var fast: bool = Input.is_physical_key_pressed(KEY_SHIFT) or Input.is_joy_button_pressed(0, JOY_BUTTON_RIGHT_SHOULDER) or test_run
	var dir: Vector3 = Basis(Vector3.UP, yaw) * Vector3(w.x, 0, -w.y)
	var target: Vector3 = dir * (CREEP if low else RUN if fast else WALK)
	var k: float = 1.0 - exp(-9.0 * delta)
	velocity.x = lerpf(velocity.x, target.x, k)
	velocity.z = lerpf(velocity.z, target.z, k)
	velocity.y = -0.5 if is_on_floor() else velocity.y - 14.0 * delta
	move_and_slide()
	var flat := Vector2(velocity.x, velocity.z).length()
	body.speed = flat
	if flat > 0.3:
		face(Vector3(velocity.x, 0, velocity.z), 1.0 - exp(-TURN * delta))


## Modelin yüzü +Z yönüne bakar.
func face(dir: Vector3, k: float = 1.0) -> void:
	body.rotation.y = lerp_angle(body.rotation.y, atan2(dir.x, dir.z), k)


func _process(delta: float) -> void:
	_eye = lerpf(_eye, 1.12 if low else 1.55, 1.0 - exp(-8.0 * delta))
	_place_camera(1.0 - exp(-14.0 * delta))
	body.visible = _pair != Vector3.INF or _arm.get_hit_length() > 1.3      # duvara sıkışınca sırttaki kılıç ekranı kaplamasın


## Konuşma kamerası: iki kişiyi yandan, açık olan taraftan çeker. Vector3.INF ile normale döner.
func talk_view(who: Vector3) -> void:
	_pair = who
	if who == Vector3.INF:
		_arm.spring_length = 3.6
		return
	var d: Vector3 = who - global_position
	var mid: Vector3 = global_position + d * 0.5 + Vector3.UP * 1.45
	var best: float = -1.0
	for turn: float in [1.0, -1.0, 1.35, -1.35]:
		var a: float = atan2(-d.x, -d.z) + turn
		var out: Vector3 = Basis(Vector3.UP, a) * Vector3(0, 0, 2.9)
		var ray := PhysicsRayQueryParameters3D.create(mid, mid + out, 1, [get_rid()])
		var hit: Dictionary = get_world_3d().direct_space_state.intersect_ray(ray)
		var room: float = mid.distance_to(hit["position"]) if hit else 2.9
		if room > best + 0.2:
			best = room
			_pair_yaw = a
	_arm.spring_length = 2.5


## Konuşma kamerasının yaklaşık yeri (konuşma ışığı buna göre kurulur).
func talk_eye() -> Vector3:
	return (global_position + _pair) * 0.5 + Vector3.UP * 1.4 + Basis(Vector3.UP, _pair_yaw) * Vector3(0, 0, 2.5)


## Ara sahneden sonra görüntü yeniden oyuncunun arkasından.
func show_camera() -> void:
	camera.current = true
	_place_camera(1.0)


func _place_camera(k: float) -> void:
	if _pair != Vector3.INF:
		_arm.global_position = _arm.global_position.lerp((global_position + _pair) * 0.5 + Vector3.UP * 1.35, k)
		_arm.rotation = Vector3(-0.05, lerp_angle(_arm.rotation.y, _pair_yaw, k), 0)
		return
	var to: Vector3 = global_position + Vector3(0, _eye, 0) + Basis(Vector3.UP, yaw) * Vector3(0.45, 0, 0)
	_arm.global_position = _arm.global_position.lerp(to, k) if k < 1.0 else to
	_arm.rotation = Vector3(pitch, yaw, 0)
