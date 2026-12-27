extends RigidBody2D
## Kol ya da bacağın tek parçası (üst kol, ön kol, uyluk, baldır). Ragdoll oluşturur.
## Parça yerel +x yönünde uzanır: (0,0) eklem, (length,0) uç.
## "Kas": her fizik adımında hedef açıya doğru tork uygular. muscle 0 iken tamamen gevşektir
## (vurulunca, yere yığılınca). Parça yalnızca kılıçlarla çarpışır (katman 5); zemine,
## gövdelere ve diğer parçalara değmez. Kılıç parçaya gelirse vuruş sahibine sayılır
## (meta "fighter").

const LIMB_LAYER := 1 << 4
const FighterSprites := preload("res://scripts/character/fighter_sprites.gd")

var fighter: Node2D
var length: float = 16.0
var width: float = 7.0
var color: Color = Color.GRAY
## Uçta el ya da çizme çizilsin mi (renk alfa 0 ise çizilmez).
var end_color: Color = Color(0, 0, 0, 0)
var end_radius: float = 4.0
## Hedef açı (dünya, radyan) ve kas gücü (0..1).
var target_angle: float = PI * 0.5
var muscle: float = 1.0
var stiffness: float = 260.0
## false: parça çizilmez (yalnızca isabet alanı, örn. baş).
var draw_enabled: bool = true
var damping: float = 22.0
## Boyalı parça resmi (varsa kodla çizilen çubuk yerine bu çizilir). lower: el/çizme ucu taşar.
var sprite: Texture2D
var sprite_lower: bool = false
## Teçhizat çizimi için parça adı: upper_arm / forearm / thigh / shin.
var gear_part: String = ""
## Yalnızca çizim: parça draw_from'dan draw_tip'e çizilir (savaşçının yerel uzayında; kılıç kolu kabzaya uzansın).
## draw_tip Vector2.ZERO ise parça kendi boyunda çizilir. Fizik ve isabet alanı değişmez.
var draw_tip: Vector2 = Vector2.ZERO
var draw_from: Vector2 = Vector2.ZERO

var _snap_pending: bool = false
var _snap_xf: Transform2D
var _snap_vel: Vector2


func _ready() -> void:
	collision_layer = LIMB_LAYER
	collision_mask = 0
	can_sleep = false
	continuous_cd = RigidBody2D.CCD_MODE_CAST_RAY
	if fighter:
		set_meta("fighter", fighter)
	var cap := CapsuleShape2D.new()
	cap.radius = width * 0.5
	cap.height = length + width
	var cs := CollisionShape2D.new()
	cs.shape = cap
	cs.rotation = PI * 0.5
	cs.position = Vector2(length * 0.5, 0.0)
	add_child(cs)


func get_end_position() -> Vector2:
	return global_transform * Vector2(length, 0.0)


func request_snap(xf: Transform2D, velocity: Vector2 = Vector2.ZERO) -> void:
	_snap_xf = xf
	_snap_vel = velocity
	_snap_pending = true


func _integrate_forces(state: PhysicsDirectBodyState2D) -> void:
	if _snap_pending:
		_snap_pending = false
		state.transform = _snap_xf
		state.linear_velocity = _snap_vel
		state.angular_velocity = 0.0


func _physics_process(_delta: float) -> void:
	if muscle <= 0.001:
		return
	var err: float = wrapf(target_angle - global_rotation, -PI, PI)
	# Çubuğun ucuna göre eylemsizlik momenti (yaklaşık): m * L² / 3.
	var inertia_est: float = mass * length * length / 3.0
	apply_torque(inertia_est * (stiffness * err - damping * angular_velocity) * muscle)


func _process(_delta: float) -> void:
	queue_redraw()


func _draw() -> void:
	if not draw_enabled:
		return
	if sprite:
		var face: float = 1.0
		var tint := Color.WHITE
		if fighter:
			face = float(fighter.get("_look_face"))
			var t: Variant = fighter.get("sprite_tint")
			if t is Color:
				tint = t
		var arm_style: int = int(fighter.get("armor_style")) if fighter else 0
		var tip := Vector2(length, 0.0)
		var from := Vector2.ZERO
		if draw_tip != Vector2.ZERO and fighter:
			tip = to_local(fighter.to_global(draw_tip))
			from = to_local(fighter.to_global(draw_from))
		FighterSprites.draw_limb(self, Transform2D.IDENTITY, FighterSprites.worn(gear_part, sprite, arm_style), from,
			tip, face, sprite_lower, tint, FighterSprites.worn_wmul(gear_part, sprite, arm_style))
		if fighter and gear_part != "":
			FighterSprites.gear_tint = tint
			FighterSprites.draw_limb_gear(self, Transform2D.IDENTITY, gear_part, from, tip,
				int(fighter.get("armor_style")), face)
		return
	# Aşama 9: koyu kenar çizgisi + gövdeyle aynı ışıkta ince parlak şerit.
	var ink: Color = color.darkened(0.6)
	var tip := Vector2(length, 0.0)
	draw_line(Vector2.ZERO, tip, ink, width + 2.4)
	draw_circle(Vector2.ZERO, width * 0.5 + 1.2, ink)
	draw_circle(tip, width * 0.5 + 0.7, ink)
	draw_line(Vector2.ZERO, tip, color, width)
	draw_circle(Vector2.ZERO, width * 0.5, color)
	draw_circle(tip, width * 0.5 - 0.5, color)
	draw_line(Vector2(1.0, -width * 0.22), tip + Vector2(-1.0, -width * 0.22), color.lightened(0.22), maxf(1.0, width * 0.25))
	if end_color.a > 0.0:
		draw_circle(tip, end_radius + 1.0, end_color.darkened(0.6))
		draw_circle(tip, end_radius, end_color)
