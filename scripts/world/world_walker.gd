extends CharacterBody3D
## Köyde serbest yürüyüş. WASD / ok tuşları / sol çubuk: yürü, Shift / RB: koş, fare / sağ çubuk: bak.

const Folk := preload("res://scripts/world/folk_body.gd")

const WALK := 2.6
const RUN := 5.4
const TURN := 10.0

var locked: bool = false                 # konuşurken true: karakter durur
var test_input: Vector2 = Vector2.ZERO   # otomatik testler için (kameraya göre x sağ, y ileri)
var yaw: float = 0.0
var pitch: float = -0.12
var body: Node3D
var camera: Camera3D
var _arm: SpringArm3D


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
	body.build("orgu", "kumas_krem", Color(0.34, 0.45, 0.72))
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
		yaw -= event.relative.x * 0.0026
		pitch = clampf(pitch - event.relative.y * 0.0022, -1.1, 0.5)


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
		yaw -= look.x * delta * 2.6
		pitch = clampf(pitch - look.y * delta * 1.8, -1.1, 0.5)
	var w: Vector2 = Vector2.ZERO if locked else _wish()
	var fast: bool = Input.is_physical_key_pressed(KEY_SHIFT) or Input.is_joy_button_pressed(0, JOY_BUTTON_RIGHT_SHOULDER)
	var dir: Vector3 = Basis(Vector3.UP, yaw) * Vector3(w.x, 0, -w.y)
	var target: Vector3 = dir * (RUN if fast else WALK)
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
	_place_camera(1.0 - exp(-14.0 * delta))


func _place_camera(k: float) -> void:
	var to: Vector3 = global_position + Vector3(0, 1.55, 0) + Basis(Vector3.UP, yaw) * Vector3(0.45, 0, 0)
	_arm.global_position = _arm.global_position.lerp(to, k) if k < 1.0 else to
	_arm.rotation = Vector3(pitch, yaw, 0)
