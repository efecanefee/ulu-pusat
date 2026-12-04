extends Node
## Basit vuruş hissi (geçici; gelişmiş efektler Aşama 9'da):
##   - hit-stop: vuruş anında oyun çok kısa bir an yavaşlar,
##   - ekran sarsıntısı,
##   - vuruş noktasından kıvılcım parçacıkları.
## Güçlü vuruş (yüksek uç hızı) = daha uzun duraklama, daha çok sarsıntı ve kıvılcım.
## Kullanım: sahneye ekle, camera_path'i ayarla, karakterlerin sword_hit sinyalini on_hit'e bağla.

@export var camera_path: NodePath
## Bu hızdaki vuruş "tam güç" sayılır (px/s).
@export var full_strength_speed: float = 1200.0
@export_group("Hit-stop")
@export var hitstop_max: float = 0.09
@export_range(0.0, 1.0) var hitstop_time_scale: float = 0.05
@export_group("Sarsıntı")
@export var shake_max: float = 14.0
@export var shake_decay: float = 60.0
@export_group("Kıvılcım")
@export var spark_max: int = 40
@export var spark_color: Color = Color(1.0, 0.8, 0.35)

var _camera: Camera2D
var _shake: float = 0.0
var _hitstop_left: float = 0.0


func _ready() -> void:
	_camera = get_node_or_null(camera_path) as Camera2D
	process_mode = Node.PROCESS_MODE_ALWAYS


func on_hit(_target: Node2D, speed: float, point: Vector2) -> void:
	var strength: float = clampf(speed / full_strength_speed, 0.15, 1.0)
	_start_hitstop(hitstop_max * strength)
	_shake = maxf(_shake, shake_max * strength)
	_spawn_sparks(point, strength)
	_sfx("hit", -8.0 + 8.0 * strength, randf_range(0.9, 1.1) - 0.15 * strength)


## Kılıç kılıca çarptı (savunma): daha kısa duraklama, mavi-beyaz kıvılcım.
func on_clash(point: Vector2, speed: float) -> void:
	var strength: float = clampf(speed / full_strength_speed, 0.15, 1.0) * 0.6
	_start_hitstop(hitstop_max * strength)
	_shake = maxf(_shake, shake_max * strength)
	_spawn_sparks(point, strength, Color(0.75, 0.85, 1.0))
	_sfx("clash", -6.0 + 6.0 * strength, randf_range(0.9, 1.15))


## Ağır çekim: oyun gerçek zamanda "duration" saniye boyunca "scale" hızında akar.
func slowmo(scale: float, duration: float) -> void:
	_hitstop_left = maxf(_hitstop_left, duration)
	Engine.time_scale = scale


func _sfx(sound: String, volume_db: float, pitch: float) -> void:
	var sfx: Node = get_node_or_null("/root/Sfx")
	if sfx:
		sfx.call("play", sound, volume_db, pitch)


func _start_hitstop(duration: float) -> void:
	_hitstop_left = maxf(_hitstop_left, duration)
	Engine.time_scale = hitstop_time_scale


func _process(delta: float) -> void:
	# Engine.time_scale delta'yı küçültür; gerçek süreyi bulmak için geri böl.
	var real_delta: float = delta / maxf(Engine.time_scale, 0.001)
	if _hitstop_left > 0.0:
		_hitstop_left -= real_delta
		if _hitstop_left <= 0.0:
			Engine.time_scale = 1.0
	if _camera:
		if _shake > 0.0:
			_shake = maxf(_shake - shake_decay * real_delta, 0.0)
			_camera.offset = Vector2(randf_range(-1.0, 1.0), randf_range(-1.0, 1.0)) * _shake
		else:
			_camera.offset = Vector2.ZERO


func _exit_tree() -> void:
	Engine.time_scale = 1.0


func _spawn_sparks(point: Vector2, strength: float, color: Color = Color(0, 0, 0, 0)) -> void:
	var col: Color = spark_color if color.a == 0.0 else color
	var p := CPUParticles2D.new()
	p.one_shot = true
	p.explosiveness = 1.0
	p.amount = maxi(6, int(spark_max * strength))
	p.lifetime = 0.35
	p.direction = Vector2.UP
	p.spread = 180.0
	p.initial_velocity_min = 150.0 + 250.0 * strength
	p.initial_velocity_max = 350.0 + 550.0 * strength
	p.gravity = Vector2(0.0, 980.0)
	p.damping_min = 100.0
	p.damping_max = 300.0
	p.scale_amount_min = 2.0
	p.scale_amount_max = 4.0 + 3.0 * strength
	var ramp := Gradient.new()
	ramp.set_color(0, col.lightened(0.5))
	ramp.set_color(1, Color(col.r, col.g * 0.4, col.b * 0.4, 0.0))
	p.color_ramp = ramp
	p.position = point
	add_child(p)
	p.emitting = true
	get_tree().create_timer(1.0, true, false, true).timeout.connect(p.queue_free)
