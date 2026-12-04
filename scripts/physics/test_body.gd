extends RigidBody2D
## Aşama 1 test gövdesi: basit dikdörtgen bir RigidBody2D.
##
## Görseli geçicidir (_draw ile çizilir). Gövde kendi ölçümlerini tutar:
## sekme sayısı, her sekmeden sonraki tepe yüksekliği ve trambolinde ne kadar çöktüğü.
## Konum hiçbir zaman doğrudan değiştirilmez; sıfırlama bile _integrate_forces içinde
## fizik durumu (state) üzerinden yapılır (GDD §10).

@export var display_name: String = "Gövde"
@export var body_color: Color = Color(0.85, 0.35, 0.25)
## Gövdenin boyutu (piksel). Çarpışma şekli _ready içinde bu değerden üretilir.
@export var size: Vector2 = Vector2(40, 80)
## Yay modelinin kuvvet uyguladığı kenar noktalarının aralığı (piksel).
@export var sample_spacing: float = 10.0

## Trambolin yüzeyinin dünya koordinatındaki y değeri (laboratuvar atar).
var surface_y: float = 0.0
## Kenar boyunca örnek noktalar (yerel koordinat). Trambolin bunlara kuvvet uygular.
var contact_points: PackedVector2Array = PackedVector2Array()
var selected: bool = false:
	set(value):
		selected = value
		queue_redraw()

# --- Ölçümler ---
var bounce_count: int = 0
## Her sekmeden sonra ulaşılan tepe yüksekliği (gövdenin alt ucu ile yüzey arası, piksel).
var apex_heights: Array[float] = []
## Gövdenin alt ucunun yüzeyin altına indiği en büyük mesafe (piksel).
var max_sink_depth: float = 0.0

var _spawn_transform: Transform2D
var _reset_pending: bool = false
var _teleport_transform: Transform2D
var _teleport_linear: Vector2 = Vector2.ZERO
var _teleport_angular: float = 0.0
var _fall_speed: float = 0.0
var _rising_after_bounce: bool = false
var _prev_vy: float = 0.0


func _ready() -> void:
	add_to_group("trampoline_bodies")
	# Her gövdenin kendi şekli olsun (iki gövde aynı kaynağı paylaşmasın).
	var shape := RectangleShape2D.new()
	shape.size = size
	($CollisionShape2D as CollisionShape2D).shape = shape
	_spawn_transform = global_transform
	_build_contact_points()
	queue_redraw()


func _build_contact_points() -> void:
	contact_points.clear()
	var h: Vector2 = size * 0.5
	var corners: Array[Vector2] = [
		Vector2(-h.x, -h.y), Vector2(h.x, -h.y), Vector2(h.x, h.y), Vector2(-h.x, h.y)
	]
	for i in 4:
		var a: Vector2 = corners[i]
		var b: Vector2 = corners[(i + 1) % 4]
		var n: int = maxi(1, roundi(a.distance_to(b) / sample_spacing))
		for j in n:
			contact_points.append(a.lerp(b, float(j) / float(n)))


## Gövdenin dünyadaki en alt noktasının y değeri (dönmüş olsa da doğru çalışır).
func get_bottom_y() -> float:
	var xf: Transform2D = global_transform
	var bottom: float = -INF
	for p: Vector2 in contact_points:
		bottom = maxf(bottom, (xf * p).y)
	return bottom


## Gövdeyi başlangıç noktasına geri koyar (bir sonraki fizik adımında).
func request_reset() -> void:
	request_teleport(_spawn_transform)


## Gövdeyi verilen konum/açıya ve hıza taşır (bir sonraki fizik adımında, fizik durumu üzerinden).
## Testler ve sıfırlama içindir; oynanışta kullanılmaz.
func request_teleport(xf: Transform2D, linear: Vector2 = Vector2.ZERO, angular: float = 0.0) -> void:
	_teleport_transform = xf
	_teleport_linear = linear
	_teleport_angular = angular
	_reset_pending = true


func reset_stats() -> void:
	bounce_count = 0
	apex_heights.clear()
	max_sink_depth = 0.0
	_fall_speed = 0.0
	_rising_after_bounce = false
	_prev_vy = 0.0


func _integrate_forces(state: PhysicsDirectBodyState2D) -> void:
	if _reset_pending:
		_reset_pending = false
		state.transform = _teleport_transform
		state.linear_velocity = _teleport_linear
		state.angular_velocity = _teleport_angular
		reset_stats()
		_on_teleported()


## Alt sınıflar (karakter) sıfırlamada kendi durumlarını temizlemek için bunu kullanır.
func _on_teleported() -> void:
	pass


func _physics_process(_delta: float) -> void:
	var vy: float = linear_velocity.y  # Godot'ta +y aşağı yöndür.
	var sink: float = get_bottom_y() - surface_y
	max_sink_depth = maxf(max_sink_depth, sink)

	# Sekme: düşerken (vy > 0) yükselmeye (vy <= 0) geçiş, yüzeyin yakınındayken.
	if vy > 0.0:
		_fall_speed = maxf(_fall_speed, vy)
	elif _prev_vy > 0.0:
		if _fall_speed > 80.0 and sink > -10.0:
			bounce_count += 1
			_rising_after_bounce = true
		_fall_speed = 0.0

	# Tepe: yükselmeden (vy < 0) düşmeye (vy >= 0) geçiş.
	if _rising_after_bounce and _prev_vy < 0.0 and vy >= 0.0:
		_rising_after_bounce = false
		var height: float = -sink
		if height > 2.0:
			apex_heights.append(height)

	_prev_vy = vy


func get_last_apex() -> float:
	return apex_heights[-1] if not apex_heights.is_empty() else 0.0


func get_first_apex() -> float:
	return apex_heights[0] if not apex_heights.is_empty() else 0.0


func _draw() -> void:
	var h: Vector2 = size * 0.5
	var rect := Rect2(-h, size)
	draw_rect(rect, body_color)
	# Üst şerit: gövdenin ne kadar döndüğünü görmeyi kolaylaştırır.
	draw_rect(Rect2(-h, Vector2(size.x, 10.0)), body_color.lightened(0.4))
	var outline: Color = Color.WHITE if selected else body_color.darkened(0.5)
	draw_rect(rect, outline, false, 4.0 if selected else 2.0)
	if not _show_body_name():
		return
	var font: Font = ThemeDB.fallback_font
	draw_string(font, Vector2(-h.x - 10.0, -h.y - 8.0), display_name,
		HORIZONTAL_ALIGNMENT_CENTER, size.x + 20.0, 16, Color.WHITE)


## Alt sınıflar gövde üstündeki adı gizleyebilir (örn. miğfer çizen savaşçı).
func _show_body_name() -> bool:
	return true
