extends Node2D
## Boylara özel arena düzenekleri (Efecan'ın seçimi: "her boya özel düzenek").
## ArenaLayout.attach(arena, theme) arenaya platformlar, hareketli parçalar ve olaylar ekler.
##   gokturk  : farklı yükseklikte iki yazıt taşı + ara sıra esen bozkır rüzgârı (uyarılı)
##   hun      : ortadan geçen, ileri geri giden kağnı tahtası
##   uygur    : ipe asılı, ters yönde inip çıkan iki fener tablası
##   kipcak   : ortada üstüne çıkılabilen balbal taşı (engel)
##   pecenek  : nehirde ters yönlere akan iki sal + yerdekileri sürükleyen, yönü dönen akıntı
##   karluk   : iki yüksek kaya çıkıntısı + ara sıra düşen taşlar (gölgesiyle önceden belli olur)
##   selcuklu : ortada çinili kemer, iki yanda balkon
##   kut      : düzenli aralıklarla davul vurur, yerdeki herkesi zıplatır (final)
## Platformlar tek yönlüdür (alttan zıplayıp geçilir, üstüne basılır) ve yalnızca savaşçılarla çarpışır:
## kılıçlar içinden geçer. Platformun üstünde durmak trambolin üstünde durmak gibidir (yürü, zıpla).

const ArenaPaint := preload("res://scripts/arena/arena_paint.gd")
const PLATFORM_LAYER := 1 << 5  # 6. katman: yalnızca savaşçıların maskesinde

const INK := Color(0.05, 0.035, 0.025, 0.95)

var theme_id: String = ""
var _time: float = 0.0
var _movers: Array = []  # [body, from, to, period, phase]
var _rng := RandomNumberGenerator.new()
var _rock_timer: float = 4.0
var _drum_timer: float = 7.0
var _drum_warn: float = 0.0
var _drum_flash: float = 0.0
var _surface_y: float = 820.0
## Göktürk: bozkır rüzgârı. _wind_timer saniye sonra uyarı (1.2 sn), sonra WIND_TIME sn eser.
var _wind_timer: float = 6.0
var _wind_left: float = 0.0
var _wind_dir: float = 1.0
const WIND_TIME := 2.6
const WIND_ACCEL := 520.0
## Peçenek: nehir akıntısı yerdekileri sürükler, yönü ara sıra döner.
var _current_dir: float = 1.0
var _current_timer: float = 10.0
const CURRENT_ACCEL := 300.0


## Arenaya düzeneği ekler. theme: boy id'si, "kut" ya da "oba" (antrenman: düzenek yok).
static func attach(arena: Node, theme: String) -> Node2D:
	if arena == null:
		return null
	var layout: Node2D = (load("res://scripts/arena/arena_layout.gd") as GDScript).new()
	layout.name = "ArenaLayout"
	layout.theme_id = theme
	layout.z_index = 2
	arena.add_child(layout)
	return layout


func _ready() -> void:
	_rng.randomize()
	var tramp: Node = get_parent().get_node_or_null("Trampoline")
	if tramp and tramp.has_method("get_surface_y"):
		_surface_y = tramp.call("get_surface_y")
	match theme_id:
		"gokturk":
			# Farklı yükseklikte iki yazıt taşı + bozkır rüzgârı.
			_platform(Vector2(520, 600), 220, "stone")
			_platform(Vector2(1400, 500), 200, "stone")
		"hun":
			_mover(Vector2(560, 540), Vector2(1360, 540), 260, "cart", 7.0)
		"uygur":
			# Ters yönde inip çıkan iki fener tablası.
			var l1 := _platform(Vector2(640, 420), 200, "lantern", true)
			_movers.append([l1, Vector2(640, 400), Vector2(640, 640), 6.0, 0.0])
			var l2 := _platform(Vector2(1280, 640), 200, "lantern", true)
			_movers.append([l2, Vector2(1280, 400), Vector2(1280, 640), 6.0, PI])
		"kipcak":
			_balbal(Vector2(960, _surface_y - 4.0))
		"pecenek":
			_current_dir = 1.0 if _rng.randf() < 0.5 else -1.0
			_mover(Vector2(420, 600), Vector2(860, 600), 200, "raft", 6.5)
			_mover(Vector2(1500, 600), Vector2(1060, 600), 200, "raft", 6.5)
		"karluk":
			_platform(Vector2(400, 440), 220, "rock")
			_platform(Vector2(1520, 440), 220, "rock")
		"selcuklu":
			_platform(Vector2(960, 470), 380, "arch")
			_platform(Vector2(360, 500), 170, "balcony")
			_platform(Vector2(1560, 500), 170, "balcony")
	_add_platform_mask.call_deferred()


## Savaşçılar platform katmanıyla çarpışsın (kılıçlar çarpışmaz).
func _add_platform_mask() -> void:
	for f in get_tree().get_nodes_in_group("fighters"):
		if f is CollisionObject2D:
			(f as CollisionObject2D).collision_mask |= PLATFORM_LAYER


# ----------------------------------------------------------------------------- parçalar

func _make_body(moving: bool) -> PhysicsBody2D:
	var b: PhysicsBody2D
	if moving:
		var ab := AnimatableBody2D.new()
		ab.sync_to_physics = true
		b = ab
	else:
		b = StaticBody2D.new()
	b.collision_layer = PLATFORM_LAYER
	b.collision_mask = 0
	var mat := PhysicsMaterial.new()
	mat.friction = 1.0
	mat.bounce = 0.0
	if b is StaticBody2D:
		(b as StaticBody2D).physics_material_override = mat
	else:
		(b as AnimatableBody2D).physics_material_override = mat
	return b


func _platform(pos: Vector2, width: float, kind: String, moving: bool = false) -> PhysicsBody2D:
	var b := _make_body(moving)
	b.position = pos
	var cs := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2(width, 22)
	cs.shape = rect
	cs.one_way_collision = true
	cs.one_way_collision_margin = 12.0
	b.add_child(cs)
	var vis := PlatformVisual.new()
	vis.kind = kind
	vis.width = width
	vis.layout = self
	b.add_child(vis)
	var foot := FootSensor.new()
	foot.width = width
	b.add_child(foot)
	add_child(b)
	return b


func _mover(a: Vector2, b: Vector2, width: float, kind: String, period: float) -> void:
	var body := _platform(a, width, kind, true)
	_movers.append([body, a, b, period, _rng.randf() * TAU])


func _balbal(base: Vector2) -> void:
	# Taş heykel: yanları sert (geçilmez), tepesine çıkılır.
	var b := _make_body(false)
	b.position = base + Vector2(0, -80)
	var cs := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2(70, 160)
	cs.shape = rect
	b.add_child(cs)
	var vis := PlatformVisual.new()
	vis.kind = "balbal"
	vis.width = 70
	vis.layout = self
	b.add_child(vis)
	var foot := FootSensor.new()
	foot.width = 70
	foot.position = Vector2(0, -80)
	b.add_child(foot)
	add_child(b)


# ----------------------------------------------------------------------------- akış

func _physics_process(delta: float) -> void:
	_time += delta
	for m in _movers:
		var body: AnimatableBody2D = m[0]
		var t: float = 0.5 - 0.5 * cos(_time * TAU / float(m[3]) + float(m[4]))
		body.position = (m[1] as Vector2).lerp(m[2], t)
	if theme_id == "gokturk":
		_update_wind(delta)
	if theme_id == "pecenek":
		_current_timer -= delta
		if _current_timer <= 0.0:
			_current_timer = _rng.randf_range(8.0, 12.0)
			_current_dir = -_current_dir
			_sfx("bounce", -10.0, 0.6)
		for f in get_tree().get_nodes_in_group("fighters"):
			var rb := f as RigidBody2D
			if rb and rb.get("is_grounded") == true and rb.global_position.y > _surface_y - 90.0:
				rb.apply_central_impulse(Vector2(_current_dir * CURRENT_ACCEL * delta * rb.mass, 0.0))
	if theme_id == "karluk":
		_rock_timer -= delta
		if _rock_timer <= 0.0:
			_rock_timer = _rng.randf_range(5.0, 8.0)
			_spawn_rock()
	if theme_id == "kut":
		_drum_timer -= delta
		var was_warn: bool = _drum_warn > 0.0
		_drum_warn = clampf(_drum_timer, 0.0, 1.0) if _drum_timer <= 1.0 else 0.0
		if _drum_warn > 0.0 and not was_warn:
			_sfx("beep", -10.0, 0.5)
		if _drum_timer <= 0.0:
			_drum_timer = _rng.randf_range(7.0, 10.0)
			_drum_warn = 0.0
			_drum_flash = 1.0
			_drum_pulse()
	_drum_flash = maxf(_drum_flash - delta * 2.0, 0.0)
	queue_redraw()


func _update_wind(delta: float) -> void:
	if _wind_left > 0.0:
		_wind_left -= delta
		for f in get_tree().get_nodes_in_group("fighters"):
			var rb := f as RigidBody2D
			if rb:
				var k: float = 1.0 if rb.get("is_grounded") != true else 0.7
				rb.apply_central_impulse(Vector2(_wind_dir * WIND_ACCEL * k * delta * rb.mass, 0.0))
		return
	_wind_timer -= delta
	if _wind_timer <= 0.0:
		_wind_timer = _rng.randf_range(6.0, 9.0) + WIND_TIME
		_wind_left = WIND_TIME
		_sfx("swing_heavy", 2.0, 0.45)
	elif _wind_timer < 1.2 and _wind_timer + delta >= 1.2:
		_wind_dir = 1.0 if _rng.randf() < 0.5 else -1.0
		_sfx("swing", -6.0, 0.5)


## Kut Arenası'nın davulu vurur: yerdeki herkes havaya fırlar.
func _drum_pulse() -> void:
	_sfx("bounce", 4.0, 0.55)
	_sfx("knockdown", -6.0, 0.6)
	for f in get_tree().get_nodes_in_group("fighters"):
		if f is RigidBody2D and f.get("is_grounded") == true:
			var rb := f as RigidBody2D
			rb.apply_central_impulse(Vector2(0, -620.0 * rb.mass))


func _spawn_rock() -> void:
	var x: float = _rng.randf_range(300.0, 1620.0)
	for f in get_tree().get_nodes_in_group("fighters"):
		if f.get("display_name") is String and _rng.randf() < 0.5:
			x = clampf((f as Node2D).global_position.x + _rng.randf_range(-80.0, 80.0), 260.0, 1660.0)
			break
	var rock := FallingRock.new()
	rock.target_x = x
	rock.floor_y = _surface_y
	rock.layout = self
	add_child(rock)


func _draw() -> void:
	var now: float = Time.get_ticks_msec() / 1000.0
	if theme_id == "gokturk" and (_wind_left > 0.0 or _wind_timer < 1.2):
		# Rüzgâr çizgileri: uyarıda soluk ve seyrek, eserken yoğun.
		var strong: bool = _wind_left > 0.0
		var count: int = 26 if strong else 8
		for i in count:
			var y: float = 120.0 + fmod(i * 97.3, 700.0)
			var sp: float = 1400.0 if strong else 500.0
			var x: float = fmod(i * 331.0 + now * sp, 2200.0) - 140.0
			if _wind_dir < 0.0:
				x = 1920.0 - x
			var ln: float = 90.0 + fmod(i * 53.0, 80.0)
			draw_line(Vector2(x, y), Vector2(x - _wind_dir * ln, y + sin(now * 3.0 + i) * 4.0),
				Color(0.95, 0.92, 0.8, 0.45 if strong else 0.22), 2.0 if strong else 1.5)
		if not strong:
			var ax: float = 960.0 + _wind_dir * 40.0
			draw_string(ThemeDB.fallback_font, Vector2(ax - 70.0, 200.0), tr("RÜZGÂR"), HORIZONTAL_ALIGNMENT_LEFT, -1, 30,
				Color(0.95, 0.92, 0.8, 0.7))
	if theme_id == "pecenek":
		# Akıntı okları trambolin yüzeyinde kayar.
		for i in 9:
			var x2: float = fmod(i * 213.0 + now * 90.0 * _current_dir + 4000.0, 1600.0) + 160.0
			var y2: float = _surface_y + 26.0
			var d: float = _current_dir
			draw_line(Vector2(x2 - d * 22.0, y2), Vector2(x2 + d * 10.0, y2), Color(0.6, 0.85, 1.0, 0.45), 3.0)
			draw_line(Vector2(x2 + d * 10.0, y2), Vector2(x2, y2 - 7.0), Color(0.6, 0.85, 1.0, 0.45), 3.0)
			draw_line(Vector2(x2 + d * 10.0, y2), Vector2(x2, y2 + 7.0), Color(0.6, 0.85, 1.0, 0.45), 3.0)
	if theme_id == "kut" and (_drum_warn > 0.0 or _drum_flash > 0.0):
		var c := Vector2(960, _surface_y)
		if _drum_warn > 0.0:
			var k: float = 1.0 - _drum_warn
			draw_arc(c, 120.0 + 700.0 * k, PI, TAU, 48, Color(1.0, 0.8, 0.4, 0.35 * _drum_warn), 6.0)
		if _drum_flash > 0.0:
			draw_arc(c, 200.0 + 900.0 * (1.0 - _drum_flash), PI, TAU, 64, Color(1.0, 0.9, 0.6, _drum_flash), 14.0 * _drum_flash)


func _sfx(sound: String, volume_db: float, pitch: float) -> void:
	var sfx: Node = get_node_or_null("/root/Sfx")
	if sfx:
		sfx.call("play", sound, volume_db, pitch)


# ----------------------------------------------------------------------------- yardımcı sınıflar

## Platformun üstünde duran savaşçıya "yerdesin" der (trambolin teması gibi): yürür, zıplar.
class FootSensor extends Area2D:
	var width: float = 200.0

	func _ready() -> void:
		collision_layer = 0
		collision_mask = 1
		monitoring = true
		var cs := CollisionShape2D.new()
		var r := RectangleShape2D.new()
		r.size = Vector2(width - 6.0, 16)
		cs.shape = r
		cs.position = Vector2(0, -18)
		add_child(cs)

	func _physics_process(_delta: float) -> void:
		for b in get_overlapping_bodies():
			if b.has_method("notify_trampoline_contact") and (b as RigidBody2D).linear_velocity.y > -60.0:
				b.call("notify_trampoline_contact", Vector2.UP)


## Platform çizimi (boyalı arka plana uyan koyu konturlu şekiller).
class PlatformVisual extends Node2D:
	var kind: String = "stone"
	var width: float = 200.0
	var layout: Node2D

	func _ready() -> void:
		texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED

	func _process(_delta: float) -> void:
		if kind in ["lantern", "raft", "cart"]:
			queue_redraw()

	func _floor_local() -> float:
		var fy: float = 820.0
		if layout:
			fy = float(layout.get("_surface_y"))
		return fy - global_position.y

	# Boyalı düzenek resimleri (2.1, assets/arena/props). Yoksa aşağıdaki kod çizimi kullanılır.
	const PROPS := {"stone": "gokturk_tas", "cart": "hun_araba", "lantern": "uygur_fener", "raft": "pecenek_sal",
		"rock": "karluk_kaya", "arch": "selcuklu_kemer", "balcony": "selcuklu_balkon", "balbal": "balbal"}
	const PROP_TINT := Color(0.9, 0.88, 0.86)
	static var _tex: Dictionary = {}

	static func _prop_tex(k: String) -> Texture2D:
		if not PROPS.has(k):
			return null
		if not _tex.has(k):
			var p: String = "res://assets/arena/props/%s.png" % PROPS[k]
			_tex[k] = load(p) if ResourceLoader.exists(p) else null
		return _tex[k]

	## Resmi genişliği dw olacak şekilde, resmin y_anchor oranındaki satırı y'ye gelecek biçimde çizer.
	## band = [a, b]: resmin bu dikey aralığı (sütun/ayak) zemine kadar uzatılır (bottom_y), alt kısım zemine oturur.
	## crop_top: resmin bu oranın üstü çizilmez. ysc: dikey ölçek çarpanı.
	func _paint(t: Texture2D, dw: float, y: float, y_anchor: float, band: Array = [], bottom_y: float = 0.0,
			crop_top: float = 0.0, ysc: float = 1.0, dx: float = 0.0, tint: Color = PROP_TINT) -> void:
		var tw: float = t.get_width()
		var th: float = t.get_height()
		var s: float = dw / tw
		var sy: float = s * ysc
		var top: float = y - (y_anchor - crop_top) * th * sy
		var x0: float = -dw * 0.5 + dx
		if band.is_empty():
			draw_texture_rect_region(t, Rect2(x0, top, dw, (1.0 - crop_top) * th * sy),
				Rect2(0, crop_top * th, tw, (1.0 - crop_top) * th), tint)
			return
		var a: float = band[0]
		var b: float = band[1]
		var h_top: float = (a - crop_top) * th * sy
		var h_bot: float = (1.0 - b) * th * sy
		draw_texture_rect_region(t, Rect2(x0, top, dw, h_top), Rect2(0, crop_top * th, tw, (a - crop_top) * th), tint)
		var mid_h: float = maxf(bottom_y - h_bot - (top + h_top), 4.0)
		draw_texture_rect_region(t, Rect2(x0, top + h_top, dw, mid_h), Rect2(0, a * th, tw, (b - a) * th), tint)
		draw_texture_rect_region(t, Rect2(x0, top + h_top + mid_h, dw, h_bot), Rect2(0, b * th, tw, (1.0 - b) * th), tint)

	func _draw_painted(t: Texture2D, w: float, now: float) -> void:
		match kind:
			"stone":
				_paint(t, w * 1.04, -13.0, 0.03, [0.42, 0.9], _floor_local() + 4.0)
			"arch":
				_paint(t, w * 1.03, -13.0, 0.01, [0.58, 0.95], _floor_local() + 4.0)
			"balcony":
				_paint(t, w * 1.06, -13.0, 0.01, [0.42, 0.95], _floor_local() + 4.0)
			"cart":
				_paint(t, w * 1.06, -13.0, 0.07)
			"raft":
				_paint(t, w * 1.1, -14.0 + sin(now * 2.1) * 1.5, 0.03)
			"rock":
				_paint(t, w * 1.12, -14.0, 0.02, [], 0.0, 0.0, 0.72)
			"lantern":
				var top: float = -global_position.y + 20.0
				for sx in [-w * 0.45, w * 0.45]:
					draw_line(Vector2(sx, -10), Vector2(sx, top), ArenaPaint.INK, 4.0)
					draw_line(Vector2(sx, -10), Vector2(sx, top), Color(0.62, 0.48, 0.3), 2.0)
				var flick: float = 0.85 + 0.15 * sin(now * 7.7)
				for i in 3:
					draw_circle(Vector2((-0.33 + 0.33 * i) * w, 46), 40.0, Color(1.0, 0.55, 0.2, 0.1 * flick))
				_paint(t, w * 1.12, -13.0, 0.41, [], 0.0, 0.39)
			"balbal":
				_paint(t, 66.0, -100.0, 0.0, [], 0.0, 0.0, 0.856)  # -100..82: heykelin başı da basılabilir tepeye denk gelir

	func _draw() -> void:
		var w: float = width
		var now: float = Time.get_ticks_msec() / 1000.0
		var pt: Texture2D = _prop_tex(kind)
		if pt:
			_draw_painted(pt, w, now)
			return
		match kind:
			"stone":
				# Göktürk yazıt taşı: yere dikili koyu taş ayak + üstte oyma yazıtlı taş tabla.
				var fl: float = _floor_local()
				ArenaPaint.tpoly(self, PackedVector2Array([Vector2(-w * 0.16, 10), Vector2(w * 0.16, 10),
					Vector2(w * 0.2, fl), Vector2(-w * 0.2, fl)]), "stone", Color(0.55, 0.56, 0.62), 0.5, true, 2.0)
				var slab := ArenaPaint.rect_pts(Rect2(-w * 0.5, -12, w, 34), 7.0)
				ArenaPaint.tpoly(self, slab, "stone")
				ArenaPaint.top_light(self, Vector2(-w * 0.47, -12), Vector2(w * 0.47, -12))
				# Göktürk harflerine benzeyen oymalar (koyu oyuk + açık kenar).
				for i in 10:
					var x: float = -w * 0.42 + i * w * 0.093
					var y: float = 0.0
					var g: Array = [[Vector2(0, -6), Vector2(4, 0), Vector2(0, 6)], [Vector2(0, -6), Vector2(0, 6), Vector2(4, 2)],
						[Vector2(-2, -6), Vector2(3, 6)], [Vector2(0, -6), Vector2(4, -2), Vector2(0, 2), Vector2(4, 6)]][i % 4]
					for j in g.size() - 1:
						draw_line(Vector2(x, y) + g[j], Vector2(x, y) + g[j + 1], Color(0.16, 0.15, 0.17), 2.4)
						draw_line(Vector2(x + 1, y + 1) + g[j], Vector2(x + 1, y + 1) + g[j + 1], Color(0.8, 0.78, 0.72, 0.35), 1.0)
			"cart":
				# Hun kağnısı: tahta kasa, keçe örtü, parmaklı iki büyük tekerlek.
				var bed := ArenaPaint.rect_pts(Rect2(-w * 0.5, -12, w, 22), 4.0)
				ArenaPaint.tpoly(self, bed, "wood")
				ArenaPaint.top_light(self, Vector2(-w * 0.48, -12), Vector2(w * 0.48, -12))
				ArenaPaint.tpoly(self, PackedVector2Array([Vector2(-w * 0.46, 10), Vector2(w * 0.46, 10), Vector2(w * 0.42, 24),
					Vector2(-w * 0.42, 24)]), "felt", Color.WHITE, 0.4, true, 2.0)
				for i in 7:
					var gx: float = -w * 0.4 + i * w * 0.133
					draw_circle(Vector2(gx, 17), 2.2, Color(0.86, 0.68, 0.3))
				var spin: float = global_position.x / 22.0
				for sx in [-w * 0.3, w * 0.3]:
					var c := Vector2(sx, 30)
					ArenaPaint.tcircle(self, c, 21.0, "wood_dark")
					draw_arc(c, 17.0, 0.0, TAU, 24, Color(0.3, 0.2, 0.12), 3.0)
					for k in 8:
						var d := Vector2.from_angle(spin + k * TAU / 8.0)
						draw_line(c + d * 4.0, c + d * 17.0, Color(0.55, 0.38, 0.22), 2.4)
					draw_circle(c, 5.0, ArenaPaint.INK)
					draw_circle(c, 3.5, Color(0.7, 0.55, 0.3))
			"lantern":
				# Uygur fener tablası: iplere asılı koyu ahşap, kırmızı kâğıt fenerler, altın kapaklar.
				var top: float = -global_position.y + 20.0
				for sx in [-w * 0.45, w * 0.45]:
					draw_line(Vector2(sx, -10), Vector2(sx, top), ArenaPaint.INK, 4.0)
					draw_line(Vector2(sx, -10), Vector2(sx, top), Color(0.62, 0.48, 0.3), 2.0)
				var board := ArenaPaint.rect_pts(Rect2(-w * 0.5, -12, w, 18), 4.0)
				ArenaPaint.tpoly(self, board, "wood_dark")
				ArenaPaint.top_light(self, Vector2(-w * 0.48, -12), Vector2(w * 0.48, -12), Color(1.0, 0.8, 0.5, 0.35))
				draw_line(Vector2(-w * 0.5, 4), Vector2(w * 0.5, 4), Color(0.86, 0.68, 0.3), 2.0)
				var flick: float = 0.85 + 0.15 * sin(now * 7.7)
				for i in 3:
					var sx2: float = (-0.3 + 0.3 * i) * w
					var sway: float = sin(now * 1.6 + i) * 2.0
					var c2 := Vector2(sx2 + sway, 30)
					draw_circle(c2, 34.0, Color(1.0, 0.55, 0.2, 0.12 * flick))
					draw_line(Vector2(sx2, 6), c2 + Vector2(0, -16), Color(0.35, 0.28, 0.2), 2.0)
					var lan := PackedVector2Array()
					for k in 16:
						var a: float = k * TAU / 16.0
						lan.append(c2 + Vector2(cos(a) * 12.0, sin(a) * 15.0))
					ArenaPaint.tpoly(self, lan, "paper", Color(flick, flick, flick), 0.25, true, 1.8)
					draw_rect(Rect2(c2 + Vector2(-7, -18), Vector2(14, 4)), Color(0.86, 0.68, 0.3))
					draw_rect(Rect2(c2 + Vector2(-7, 14), Vector2(14, 4)), Color(0.86, 0.68, 0.3))
					draw_line(c2 + Vector2(0, 18), c2 + Vector2(0, 28), Color(0.85, 0.2, 0.12), 2.0)
			"raft":
				# Peçenek salı: yuvarlak kütükler, iple bağlı; altında suda dalga halkaları.
				var wv: float = sin(now * 2.1) * 5.0
				var water := PackedVector2Array([Vector2(-w * 0.62 + wv, 8), Vector2(w * 0.62 + wv, 8),
					Vector2(w * 0.55 + wv, 22), Vector2(-w * 0.55 + wv, 22)])
				ArenaPaint.tpoly(self, water, "water", Color(1, 1, 1, 0.65), 0.5, false, 0.0, Vector2(now * 20.0, 0))
				var n: int = 5
				var lw: float = w / float(n)
				for i in n:
					var x0: float = -w * 0.5 + i * lw
					var lg := ArenaPaint.rect_pts(Rect2(x0 + 1, -13, lw - 2, 24), 8.0)
					ArenaPaint.tpoly(self, lg, "wood", Color(1, 1, 1).darkened(0.08 * (i % 2)), 0.3)
				for bx in [-w * 0.32, w * 0.32]:
					draw_line(Vector2(bx, -13), Vector2(bx, 11), Color(0.75, 0.62, 0.4), 3.5)
					draw_line(Vector2(bx + 4, -13), Vector2(bx + 4, 11), Color(0.75, 0.62, 0.4), 3.5)
				ArenaPaint.top_light(self, Vector2(-w * 0.48, -12), Vector2(w * 0.48, -12))
			"rock":
				# Karluk kaya çıkıntısı: katmanlı kaya, üstte kar/çimen yok, yosun lekeleri.
				var pts := PackedVector2Array([Vector2(-w * 0.5, -12), Vector2(-w * 0.2, -15), Vector2(w * 0.15, -13),
					Vector2(w * 0.5, -12), Vector2(w * 0.44, 10), Vector2(w * 0.3, 24), Vector2(w * 0.12, 52),
					Vector2(-w * 0.05, 40), Vector2(-w * 0.22, 34), Vector2(-w * 0.4, 16)])
				ArenaPaint.tpoly(self, pts, "rock", Color.WHITE, 0.45)
				draw_line(Vector2(-w * 0.48, -11), Vector2(w * 0.48, -11), Color(0.42, 0.5, 0.32, 0.8), 4.0)
				draw_line(Vector2(-w * 0.1, -2), Vector2(w * 0.04, 30), Color(0.2, 0.15, 0.12, 0.8), 2.0)
				draw_line(Vector2(w * 0.2, 0), Vector2(w * 0.3, 14), Color(0.2, 0.15, 0.12, 0.8), 2.0)
			"arch":
				# Selçuklu çinili kemer: çini kuşak, altın pervaz, sivri kemer ve iki sütun (arkada).
				var fl2: float = _floor_local()
				for sx in [-w * 0.42, w * 0.42]:
					ArenaPaint.tpoly(self, ArenaPaint.rect_pts(Rect2(sx - 12, 12, 24, fl2 - 12)), "stone",
						Color(0.62, 0.58, 0.52), 0.4, true, 2.0)
					draw_rect(Rect2(sx - 15, 12, 30, 8), Color(0.75, 0.6, 0.3))
				var arc := PackedVector2Array()
				for i in 25:
					var t: float = float(i) / 24.0
					var x: float = lerpf(-w * 0.42 + 12, w * 0.42 - 12, t)
					var y: float = 16.0 + pow(absf(t - 0.5) * 2.0, 0.55) * 70.0
					arc.append(Vector2(x, y))
				arc.append(Vector2(w * 0.42 - 12, 12))
				arc.append(Vector2(-w * 0.42 + 12, 12))
				ArenaPaint.tpoly(self, arc, "tile", Color(0.9, 0.9, 0.9), 0.3, true, 2.0)
				var band := ArenaPaint.rect_pts(Rect2(-w * 0.5, -12, w, 26), 3.0)
				ArenaPaint.tpoly(self, band, "tile", Color.WHITE, 0.22)
				draw_line(Vector2(-w * 0.5, -11), Vector2(w * 0.5, -11), Color(0.9, 0.74, 0.36), 3.0)
				draw_line(Vector2(-w * 0.5, 13), Vector2(w * 0.5, 13), Color(0.9, 0.74, 0.36), 3.0)
			"balcony":
				var fl3: float = _floor_local()
				ArenaPaint.tpoly(self, PackedVector2Array([Vector2(-w * 0.1, 30), Vector2(w * 0.1, 30), Vector2(w * 0.13, fl3),
					Vector2(-w * 0.13, fl3)]), "stone", Color(0.55, 0.52, 0.48), 0.4, true, 2.0)
				var deck := ArenaPaint.rect_pts(Rect2(-w * 0.5, -12, w, 16), 3.0)
				ArenaPaint.tpoly(self, deck, "wood_dark")
				ArenaPaint.tpoly(self, ArenaPaint.rect_pts(Rect2(-w * 0.46, 4, w * 0.92, 28)), "tile", Color.WHITE, 0.2, true, 2.0)
				ArenaPaint.top_light(self, Vector2(-w * 0.48, -12), Vector2(w * 0.48, -12))
			"balbal":
				# Kıpçak balbal taşı: elinde kap tutan taş heykel (yanları sert, tepesine çıkılır).
				var body := PackedVector2Array([Vector2(-34, -80), Vector2(34, -80), Vector2(38, -50), Vector2(36, 80),
					Vector2(-36, 80), Vector2(-38, -50)])
				ArenaPaint.tpoly(self, body, "stone", Color(0.85, 0.82, 0.78), 0.45)
				var head := PackedVector2Array()
				for i in 18:
					var a2: float = i * TAU / 18.0
					head.append(Vector2(cos(a2) * 22.0, -100.0 + sin(a2) * 24.0))
				ArenaPaint.tpoly(self, head, "stone", Color(0.9, 0.87, 0.82), 0.45)
				var carve := Color(0.22, 0.21, 0.2)
				draw_line(Vector2(-11, -104), Vector2(-3, -102), carve, 2.5)
				draw_line(Vector2(3, -102), Vector2(11, -104), carve, 2.5)
				draw_line(Vector2(0, -101), Vector2(0, -92), carve, 2.0)
				draw_line(Vector2(-9, -88), Vector2(9, -88), carve, 2.0)
				draw_line(Vector2(-12, -86), Vector2(-4, -82), carve, 1.5)
				draw_line(Vector2(12, -86), Vector2(4, -82), carve, 1.5)
				draw_line(Vector2(-30, -60), Vector2(-12, -32), carve, 3.0)
				draw_line(Vector2(30, -60), Vector2(12, -32), carve, 3.0)
				ArenaPaint.tpoly(self, PackedVector2Array([Vector2(-15, -40), Vector2(15, -40), Vector2(11, -22), Vector2(-11, -22)]),
					"stone", Color(0.7, 0.68, 0.64), 0.4, true, 2.0)
				draw_line(Vector2(-30, 10), Vector2(30, 10), carve, 2.0)


## Karluk dağ kalesinde düşen taş: önce yerde gölgesi büyür, sonra taş düşer. Değerse savurur (puan yok).
class FallingRock extends Node2D:
	var target_x: float = 960.0
	var floor_y: float = 820.0
	var layout: Node2D
	var _t: float = 0.0
	var _y: float = -40.0
	var _vy: float = 0.0
	var _hit: Dictionary = {}
	const WARN := 1.1

	func _physics_process(delta: float) -> void:
		_t += delta
		if _t > WARN:
			_vy += 2200.0 * delta
			_y += _vy * delta
			var p := Vector2(target_x, _y)
			for f in get_tree().get_nodes_in_group("fighters"):
				var rb := f as RigidBody2D
				if rb == null or _hit.has(rb):
					continue
				if rb.global_position.distance_to(p) < 60.0:
					_hit[rb] = true
					var dir: Vector2 = Vector2(signf(rb.global_position.x - target_x) if rb.global_position.x != target_x else 1.0, -0.6).normalized()
					rb.apply_central_impulse(dir * 520.0 * rb.mass)
					if rb.has_method("flash_hurt"):
						rb.call("flash_hurt")
					if rb.has_method("notify_hit"):
						rb.call("notify_hit")
					if layout:
						layout.call("_sfx", "hit", -2.0, 0.6)
			if _y > floor_y:
				if layout:
					layout.call("_sfx", "bounce", -4.0, 0.5)
				queue_free()
		queue_redraw()

	func _draw() -> void:
		var k: float = clampf(_t / WARN, 0.0, 1.0)
		var shadow := Vector2(target_x, floor_y - 4.0)
		draw_set_transform(shadow, 0.0, Vector2(1.0, 0.3))
		draw_circle(Vector2.ZERO, 20.0 + 25.0 * k, Color(0, 0, 0, 0.25 + 0.3 * k))
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		if _t < WARN:
			draw_line(Vector2(target_x, 0), Vector2(target_x, floor_y), Color(1.0, 0.6, 0.3, 0.12 * k), 3.0)
			return
		var c := Vector2(target_x, _y)
		var pts := PackedVector2Array([c + Vector2(-26, -10), c + Vector2(-10, -28), c + Vector2(18, -24),
			c + Vector2(30, 0), c + Vector2(14, 24), c + Vector2(-20, 20)])
		ArenaPaint.tpoly(self, pts, "rock", Color.WHITE, 0.3)
