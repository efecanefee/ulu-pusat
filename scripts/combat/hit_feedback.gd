extends Node
## Basit vuruş hissi (geçici; gelişmiş efektler Aşama 9'da):
##   - hit-stop: vuruş anında oyun çok kısa bir an yavaşlar,
##   - ekran sarsıntısı,
##   - vuruş noktasından kıvılcım parçacıkları.
## Güçlü vuruş (yüksek uç hızı) = daha uzun duraklama, daha çok sarsıntı ve kıvılcım.
## Kullanım: sahneye ekle, camera_path'i ayarla, karakterlerin sword_hit sinyalini on_hit'e bağla.

const GameSpeed := preload("res://scripts/managers/game_speed.gd")

@export var camera_path: NodePath
## Bu hızdaki vuruş "tam güç" sayılır (px/s).
@export var full_strength_speed: float = 1200.0
@export_group("Hit-stop")
## Vuruş anında donma: hafif vuruş en az, tam güçlü vuruş en çok bu kadar (gerçek sn).
@export var hitstop_min: float = 0.0
@export var hitstop_max: float = 0.11
@export_range(0.0, 1.0) var hitstop_time_scale: float = 0.05
## Temiz isabette ağır çekimden önceki donma (gerçek sn).
@export var clean_freeze: float = 0.075
## Blokta donma (gerçek sn).
@export var block_freeze: float = 0.05
@export_group("Temiz isabet ağır çekimi")
## Senin temiz isabetin: oyun gerçek zamanda bu kadar saniye, bu hızda akar (Efecan 2027-01-01: "vurduğumu anlayayım, ağır çekim olsun").
@export_range(0.02, 1.0) var clean_slowmo_scale: float = 0.15
@export var clean_slowmo_time: float = 0.9
## Senin güçlü isabetin (2 puan).
@export_range(0.02, 1.0) var strong_slowmo_scale: float = 0.08
@export var strong_slowmo_time: float = 1.3
## Rakip sana temiz vurduğunda (kısa: dövüş sürekli durmasın).
@export_range(0.02, 1.0) var taken_slowmo_scale: float = 0.35
@export var taken_slowmo_time: float = 0.35
## Bir ağır çekimden sonra bu kadar süre (gerçek sn) içinde gelen isabetin ağır çekimi yarıya iner.
@export var slowmo_rest: float = 2.0
## Ağır çekimin sonunda oyun hızına yumuşak dönüş (gerçek sn).
@export var slowmo_ease_out: float = 0.3
@export_group("Sarsıntı")
@export var shake_max: float = 7.0
@export var shake_decay: float = 60.0
@export_group("Kıvılcım")
@export var spark_max: int = 40
@export var spark_color: Color = Color(1.0, 0.8, 0.35)
@export_group("Yakınlaşma")
## Her vuruşta kamera bu kadar yakınlaşır (0.06 = %6, vuruş gücüyle ölçeklenir).
@export var zoom_hit: float = 0.06
## Ağır çekimde (güçlü vuruş, düşürme) yakınlaşma.
@export var zoom_slowmo: float = 0.35
## Kamera vuruş noktasına ne kadar kayar (0 = hiç, 1 = tam ortalar).
@export var zoom_follow: float = 0.6
@export var zoom_in_speed: float = 12.0
## Takip kamerası: dövüşçüleri çerçeveler, yakınken en fazla bu kadar yaklaşır (1 = arenanın tamamı).
@export var follow_enabled: bool = true
@export var follow_max_zoom: float = 2.3
## Çerçevede dövüşçülerin çevresinde bırakılan pay (px, dünya).
@export var follow_margin: Vector2 = Vector2(240.0, 130.0)
@export var side_trim: float = 160.0
## Takibin yumuşaklığı (büyük = daha çabuk).
@export var follow_speed: float = 2.5
@export var zoom_out_speed: float = 3.0

var _camera: Camera2D
var _shake: float = 0.0
var _hitstop_left: float = 0.0
var _slow_scale: float = 1.0
var _slow_ramp: bool = false
## Donmadan sonra başlayacak ağır çekim [ölçek, süre] (önce donma, sonra ağır çekim).
var _pending_slow: Array = []
var _last_clean_ms: int = -100000
var _quiet_until_ms: int = 0
var _base_zoom: Vector2 = Vector2.ONE
var _base_pos: Vector2 = Vector2.ZERO
var _focus: Vector2 = Vector2.ZERO
var _zoom_extra: float = 0.0
var _zoom_target: float = 0.0
var _zoom_hold: float = 0.0
var _follow_z: float = 1.0
var _follow_c: Vector2 = Vector2.INF
## Son kılıç çarpışma sesi (savunma olayı aynı karede gelirse susturulur).
var _clash_player: AudioStreamPlayer
var _clash_frame: int = -10


func _ready() -> void:
	_camera = get_node_or_null(camera_path) as Camera2D
	Engine.time_scale = GameSpeed.SCALE
	if _camera:
		_base_zoom = _camera.zoom
		_base_pos = _camera.global_position
		_focus = _base_pos
	process_mode = Node.PROCESS_MODE_ALWAYS
	add_to_group("hit_feedback")


## Kamera sarsıntısı (boy hareketleri, ör. Yer Sarsan).
func shake(amount: float) -> void:
	_shake = maxf(_shake, amount)


func on_hit(_target: Node2D, speed: float, point: Vector2) -> void:
	var strength: float = clampf(speed / full_strength_speed, 0.15, 1.0)
	_start_hitstop(maxf(hitstop_max * strength, hitstop_min))
	_shake = maxf(_shake, shake_max * strength)
	_spawn_sparks(point, strength)
	_spawn_impact(point, strength, Color(1.0, 0.9, 0.6))
	_focus = point
	_kick_zoom(zoom_hit * strength, 0.2)
	_spawn_dust(point, strength)
	if strength > 0.75:
		_screen_flash(0.22 * strength)
	_sfx("hit", -7.0 + 7.0 * strength, randf_range(0.88, 1.12) - 0.1 * strength)
	_sfx("body_fall", -12.0 + 8.0 * strength, randf_range(0.6, 0.75))


## Kılıç kılıca çarptı (savunma): daha kısa duraklama, mavi-beyaz kıvılcım.
func on_clash(point: Vector2, speed: float) -> void:
	var strength: float = clampf(speed / full_strength_speed, 0.15, 1.0) * 0.6
	_start_hitstop(hitstop_max * strength)
	_shake = maxf(_shake, shake_max * strength)
	_spawn_sparks(point, strength, Color(0.75, 0.85, 1.0))
	_spawn_impact(point, strength * 0.7, Color(0.75, 0.85, 1.0))
	_clash_player = _sfx("clash", -6.0 + 6.0 * strength, randf_range(0.88, 1.12))
	_clash_frame = Engine.get_physics_frames()


## Savunma olayı (combat_system.guard_event): blok, parry ya da savunma kırılması.
func on_guard_event(kind: String, point: Vector2) -> void:
	# Aynı anda çalan kılıç çarpışma sesinin yerini savunma sesi alır.
	if _clash_player != null and is_instance_valid(_clash_player) \
			and Engine.get_physics_frames() - _clash_frame <= maxi(1, Engine.physics_ticks_per_second / 60):
		_clash_player.stop()
	_clash_player = null
	match kind:
		"parry":
			_start_hitstop(hitstop_max * 1.2)
			_shake = maxf(_shake, shake_max * 0.6)
			_spawn_sparks(point, 1.0, Color(1.0, 0.95, 0.6))
			_spawn_impact(point, 1.0, Color(1.0, 0.92, 0.5))
			_sfx("parry", 0.0, randf_range(0.96, 1.04))
			slowmo(0.35, 0.45)
			_float_text(point, tr("SAVUŞTURMA!"), Color(1.0, 0.88, 0.35), 54)
		"break":
			_start_hitstop(hitstop_max)
			_shake = maxf(_shake, shake_max)
			_spawn_sparks(point, 1.0, Color(1.0, 0.5, 0.3))
			_spawn_impact(point, 1.0, Color(1.0, 0.45, 0.25))
			_spawn_dust(point, 1.0)
			_screen_flash(0.18)
			_sfx("guard_break", 0.0, randf_range(0.95, 1.03))
			_float_text(point, tr("SAVUNMA KIRILDI"), Color(1.0, 0.45, 0.3), 44)
		"armor":
			_spawn_sparks(point, 0.5, Color(0.75, 0.8, 0.9))
			_sfx("block", -2.0, randf_range(0.75, 0.85))
			_float_text(point, tr("ULU ZIRH"), Color(0.75, 0.8, 0.95), 30)
		"dodge":
			# Alçak kaçış: kılıç başın üstünden geçti.
			_sfx("swing", -4.0, randf_range(0.7, 0.8))
			slowmo(0.5, 0.3)
			_float_text(point, tr("KAÇIŞ!"), Color(0.7, 1.0, 0.75), 40)
		"scales":
			# Pullu zırh puanı yuttu: yazıyı teçhizat kendisi gösterir ("PULLU KALKAN!").
			_spawn_sparks(point, 0.5, Color(0.85, 0.8, 0.6))
			_sfx("block", -2.0, randf_range(0.8, 0.9))
		_:
			_start_hitstop(block_freeze)
			_sfx("block", -3.0, randf_range(0.88, 1.12))
			_float_text(point, tr("BLOK"), Color(0.75, 0.88, 1.0), 34)


func _float_text(point: Vector2, text: String, col: Color, size: int) -> void:
	# Temiz isabetin ağır çekiminde yalnızca vuruş öne çıksın: başka yüzen yazı çıkmaz.
	if Time.get_ticks_msec() < _quiet_until_ms:
		return
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", col)
	l.add_theme_constant_override("outline_size", 10)
	l.add_theme_color_override("font_outline_color", Color(0.02, 0.015, 0.01, 0.95))
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.size = Vector2(600, size * 1.4)
	l.position = point + Vector2(-300, -size * 2.2)
	l.z_index = 40
	l.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(l)
	var tw := l.create_tween()
	tw.set_ignore_time_scale(true)
	tw.set_parallel(true)
	tw.tween_property(l, "position:y", l.position.y - 60.0, 0.9).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	tw.tween_property(l, "modulate:a", 0.0, 0.9).set_delay(0.35)
	tw.chain().tween_callback(l.queue_free)


## Ağır çekim: oyun gerçek zamanda "duration" saniye boyunca "scale" hızında akar.
func slowmo(scale: float, duration: float) -> void:
	if _hitstop_left > 0.0 and _slow_ramp and scale > _slow_scale and _hitstop_left >= duration:
		return  # Daha güçlü bir ağır çekim sürüyor.
	_hitstop_left = maxf(_hitstop_left, duration)
	_slow_scale = scale
	_slow_ramp = true
	Engine.time_scale = scale * GameSpeed.SCALE
	_kick_zoom(zoom_slowmo, duration)


## Temiz (puanlık) isabet: vuranın kim olduğuna göre belirgin ağır çekim, kırmızı-beyaz patlama, tok ses.
## Sürtünme ve savunmaya gelen vuruşta gelmez: yalnızca puan yazan vuruşta.
func on_clean_hit(point: Vector2, strong: bool, by_player: bool) -> void:
	var now: int = Time.get_ticks_msec()
	if by_player:
		# Üst üste binmesin: bir öncekinden hemen sonra gelen isabetin ağır çekimi kısalır.
		var soon: bool = now - _last_clean_ms < int(slowmo_rest * 1000.0)
		var k: float = 0.5 if soon else 1.0
		if strong:
			_freeze_then_slow(strong_slowmo_scale, strong_slowmo_time * k)
		else:
			_freeze_then_slow(clean_slowmo_scale, clean_slowmo_time * k)
		_last_clean_ms = now
		_quiet_until_ms = now + int(clean_slowmo_time * 1000.0)
	else:
		_freeze_then_slow(taken_slowmo_scale, taken_slowmo_time)
	_focus = point
	_shake = maxf(_shake, shake_max * (1.3 if strong else 1.0))
	_spawn_sparks(point, 1.0, Color(1.0, 0.35, 0.25))
	_spawn_impact(point, 1.4 if strong else 1.15, Color(1.0, 0.3, 0.2))
	_spawn_dust(point, 1.0)
	_screen_flash(0.35 if strong else 0.25)
	_sfx("hit", 3.0, randf_range(0.66, 0.8))
	# Altta kalın, tok bir gümleme katmanı (vuruş "etli" duyulsun).
	_sfx("body_fall", 0.0 if strong else -3.0, randf_range(0.55, 0.68))
	_sfx("knockdown", -2.0 if strong else -6.0, (0.9 if strong else 1.1) * randf_range(0.94, 1.06))


## Kamerayı "amount" kadar yakınlaştırır, "hold" saniye (gerçek zaman) tutar, sonra yavaşça geri açar.
## Önce kısa donma (vuruşun ağırlığı), ardından ağır çekim (vurduğunu anla). İkisi birbirini bozmaz.
func _freeze_then_slow(scale: float, duration: float) -> void:
	_hitstop_left = clean_freeze
	_slow_scale = hitstop_time_scale
	_slow_ramp = false
	Engine.time_scale = hitstop_time_scale * GameSpeed.SCALE
	_pending_slow = [scale, duration]
	_kick_zoom(zoom_slowmo, duration + clean_freeze)


func _kick_zoom(amount: float, hold: float) -> void:
	if _zoom_hold <= 0.0 or amount >= _zoom_target:
		_zoom_target = amount
	_zoom_hold = maxf(_zoom_hold, hold)


func _sfx(sound: String, volume_db: float, pitch: float) -> AudioStreamPlayer:
	var sfx: Node = get_node_or_null("/root/Sfx")
	if sfx:
		return sfx.call("play", sound, volume_db, pitch)
	return null


func _start_hitstop(duration: float) -> void:
	if not _pending_slow.is_empty():
		return  # Temiz isabet donması sürüyor; ardından ağır çekim gelecek.
	if _hitstop_left > duration and _slow_ramp:
		return  # Ağır çekim sürüyor; kısa donma onu bozmasın.
	_hitstop_left = maxf(_hitstop_left, duration)
	_slow_scale = hitstop_time_scale
	_slow_ramp = false
	Engine.time_scale = hitstop_time_scale * GameSpeed.SCALE


func _process(delta: float) -> void:
	# Engine.time_scale delta'yı küçültür; gerçek süreyi bulmak için geri böl.
	var real_delta: float = delta / maxf(Engine.time_scale, 0.001)
	if _hitstop_left > 0.0:
		_hitstop_left -= real_delta
		if _hitstop_left <= 0.0:
			Engine.time_scale = GameSpeed.SCALE
			_slow_ramp = false
			if not _pending_slow.is_empty():
				var ps: Array = _pending_slow
				_pending_slow = []
				slowmo(ps[0], ps[1])
		elif _slow_ramp and _hitstop_left < slowmo_ease_out:
			var k: float = _hitstop_left / maxf(slowmo_ease_out, 0.001)
			Engine.time_scale = lerpf(1.0, _slow_scale, k * k) * GameSpeed.SCALE
	if _camera:
		var shake := Vector2.ZERO
		if _shake > 0.0:
			_shake = maxf(_shake - shake_decay * real_delta, 0.0)
			shake = Vector2(randf_range(-1.0, 1.0), randf_range(-1.0, 1.0)) * _shake
		_camera.offset = _update_zoom(real_delta) + shake


## Yakınlaşmayı ilerletir; kameranın kayma miktarını döndürür (arena dışını göstermez).
func _update_zoom(real_delta: float) -> Vector2:
	if _zoom_hold > 0.0:
		_zoom_hold -= real_delta
	else:
		_zoom_target = 0.0
	var speed: float = zoom_in_speed if _zoom_target > _zoom_extra else zoom_out_speed
	_zoom_extra = lerpf(_zoom_extra, _zoom_target, 1.0 - exp(-speed * real_delta))
	if _zoom_extra < 0.001 and _zoom_target == 0.0:
		_zoom_extra = 0.0
	var view: Vector2 = get_viewport().get_visible_rect().size * 0.5
	# Takip kamerası (2027-01-01): iki dövüşçüyü çerçeveler. Yakınken belirgin yaklaşır, uzaklaşınca
	# yumuşakça açılır. Vuruştaki yakınlaşma bunun üstüne gelir; ağır çekimde vuruş noktasına kayar.
	var box: Rect2 = _fighters_box()
	if follow_enabled and box.size != Vector2.ZERO:
		var fit: Vector2 = (view * 2.0) / (box.size + follow_margin * 2.0)
		var want: float = clampf(minf(fit.x, fit.y) / maxf(_base_zoom.x, 0.001), 1.0, follow_max_zoom)
		var k: float = 1.0 - exp(-follow_speed * real_delta)
		if _follow_c == Vector2.INF:
			_follow_c = box.get_center()
			_follow_z = want
		_follow_z = lerpf(_follow_z, want, k)
		_follow_c = _follow_c.lerp(box.get_center(), 1.0 - exp(-follow_speed * 2.0 * real_delta))
	var base_c: Vector2 = _follow_c if (follow_enabled and _follow_c != Vector2.INF) else _base_pos
	var fz: float = _follow_z if follow_enabled else 1.0
	var z: Vector2 = _base_zoom * fz * (1.0 + _zoom_extra)
	_camera.zoom = z
	var frac: float = clampf(_zoom_extra / maxf(zoom_slowmo, 0.001), 0.0, 1.0)
	var center: Vector2 = base_c.lerp(_focus, zoom_follow * frac)
	var room: Vector2 = view / _base_zoom - view / z  # Yakınlaşınca açılan pay (arena dışı görünmez).
	# Arenanın iki yanındaki karanlık duvar şeridi (ArenaBackdrop 160 px) yakın çekimde görünmesin.
	var trim: float = minf(side_trim, room.x)
	center.x = clampf(center.x, _base_pos.x - room.x + trim, _base_pos.x + room.x - trim)
	center.y = clampf(center.y, _base_pos.y - room.y, _base_pos.y + room.y)
	return center - _base_pos


## Kadrajda tutulacak dövüşçüler: gövde + baş üstündeki ad ve kılıç payı.
const FRAME_MARGIN := Vector2(160.0, 120.0)


func _fighters_box() -> Rect2:
	var box := Rect2()
	var first := true
	for f in get_tree().get_nodes_in_group("fighters"):
		if not (f is Node2D) or not (f as Node2D).is_visible_in_tree():
			continue
		var p: Vector2 = (f as Node2D).global_position
		var r := Rect2(p + Vector2(-90.0, -250.0), Vector2(180.0, 330.0))
		box = r if first else box.merge(r)
		first = false
	return box


func _exit_tree() -> void:
	Engine.time_scale = 1.0
	if _camera:
		_camera.zoom = _base_zoom
		_camera.offset = Vector2.ZERO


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
	p.z_index = 30  # Savaşçıların (z 10) önünde.
	add_child(p)
	p.emitting = true
	get_tree().create_timer(1.0, true, false, false).timeout.connect(p.queue_free)


## Vuruşta yükselen toz bulutu (deri/kumaştan kalkan toz).
func _spawn_dust(point: Vector2, strength: float) -> void:
	var p := CPUParticles2D.new()
	p.one_shot = true
	p.explosiveness = 0.9
	p.amount = 6 + int(10.0 * strength)
	p.lifetime = 0.7
	p.direction = Vector2.UP
	p.spread = 70.0
	p.initial_velocity_min = 40.0
	p.initial_velocity_max = 120.0 + 120.0 * strength
	p.gravity = Vector2(0.0, -30.0)
	p.damping_min = 60.0
	p.damping_max = 120.0
	p.scale_amount_min = 6.0
	p.scale_amount_max = 12.0 + 8.0 * strength
	var ramp := Gradient.new()
	ramp.set_color(0, Color(0.72, 0.62, 0.48, 0.55))
	ramp.set_color(1, Color(0.5, 0.44, 0.36, 0.0))
	p.color_ramp = ramp
	p.position = point
	p.z_index = 29
	add_child(p)
	p.emitting = true
	get_tree().create_timer(1.2, true, false, false).timeout.connect(p.queue_free)


var _flash_rect: ColorRect


## Çok güçlü vuruşta ekranın kısa bir an ağarması.
func _screen_flash(alpha: float) -> void:
	if _flash_rect == null:
		var layer := CanvasLayer.new()
		layer.layer = 50
		add_child(layer)
		_flash_rect = ColorRect.new()
		_flash_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
		_flash_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_flash_rect.color = Color(1.0, 0.96, 0.88, 0.0)
		layer.add_child(_flash_rect)
	_flash_rect.color.a = alpha
	var tw := create_tween().set_ignore_time_scale(true)
	tw.tween_property(_flash_rect, "color:a", 0.0, 0.14)


## Aşama 9: vuruş noktasında genişleyen halka ve dört köşeli parlama (gerçek zamanla söner, ağır çekimden etkilenmez).
func _spawn_impact(point: Vector2, strength: float, col: Color) -> void:
	var f := ImpactFlash.new()
	f.strength = strength
	f.color = col
	f.position = point
	f.z_index = 31
	add_child(f)


class ImpactFlash extends Node2D:
	var strength: float = 1.0
	var color: Color = Color.WHITE
	var _age: float = 0.0
	var _start_ms: int = 0
	const LIFE := 0.28

	func _ready() -> void:
		process_mode = Node.PROCESS_MODE_ALWAYS
		rotation = randf() * TAU
		_start_ms = Time.get_ticks_msec()

	func _process(_delta: float) -> void:
		_age = (Time.get_ticks_msec() - _start_ms) / 1000.0
		if _age >= LIFE:
			queue_free()
			return
		queue_redraw()

	func _draw() -> void:
		var k: float = _age / LIFE
		var a: float = 1.0 - k
		var r: float = (14.0 + 46.0 * strength) * (0.3 + 0.7 * sqrt(k))
		draw_arc(Vector2.ZERO, r, 0.0, TAU, 28, Color(color.r, color.g, color.b, a * 0.9), 2.0 + 4.0 * strength * a)
		var len_: float = (24.0 + 60.0 * strength) * (1.0 - 0.5 * k)
		var wid: float = (4.0 + 6.0 * strength) * a
		for i in 4:
			var d := Vector2.RIGHT.rotated(i * PI * 0.5)
			var side := d.orthogonal() * wid
			draw_colored_polygon(PackedVector2Array([side, d * len_, -side]), Color(1, 1, 1, a))
		draw_circle(Vector2.ZERO, (6.0 + 8.0 * strength) * a, Color(1, 1, 1, a))
