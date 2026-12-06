extends Node2D
## Boylara özel arena düzenekleri (Efecan'ın seçimi: "her boya özel düzenek").
## ArenaLayout.attach(arena, theme) arenaya platformlar, hareketli parçalar ve olaylar ekler.
##   gokturk  : iki yazıt taşı platform
##   hun      : ortadan geçen, ileri geri giden kağnı tahtası
##   uygur    : ipe asılı, inip çıkan fener platformu
##   kipcak   : ortada üstüne çıkılabilen balbal taşı (engel)
##   pecenek  : nehirde ters yönlere akan iki sal
##   karluk   : iki yüksek kaya çıkıntısı + ara sıra düşen taşlar (gölgesiyle önceden belli olur)
##   selcuklu : ortada çinili kemer, iki yanda balkon
##   kut      : düzenli aralıklarla davul vurur, yerdeki herkesi zıplatır (final)
## Platformlar tek yönlüdür (alttan zıplayıp geçilir, üstüne basılır) ve yalnızca savaşçılarla çarpışır:
## kılıçlar içinden geçer. Platformun üstünde durmak trambolin üstünde durmak gibidir (yürü, zıpla).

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
			_platform(Vector2(560, 560), 230, "stone")
			_platform(Vector2(1360, 560), 230, "stone")
		"hun":
			_mover(Vector2(560, 540), Vector2(1360, 540), 260, "cart", 7.0)
		"uygur":
			_mover(Vector2(960, 380), Vector2(960, 620), 240, "lantern", 6.0)
		"kipcak":
			_balbal(Vector2(960, _surface_y - 4.0))
		"pecenek":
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

	func _process(_delta: float) -> void:
		if kind == "lantern":
			queue_redraw()

	func _draw() -> void:
		var w: float = width
		var ink := Color(0.05, 0.035, 0.025, 0.95)
		match kind:
			"stone":
				var r := Rect2(-w * 0.5, -12, w, 30)
				draw_rect(r.grow(2.0), ink)
				draw_rect(r, Color(0.46, 0.44, 0.42))
				draw_rect(Rect2(r.position, Vector2(w, 6)), Color(0.6, 0.58, 0.55))
				# Yazıt çizgileri.
				for i in 9:
					var x: float = -w * 0.42 + i * w * 0.105
					draw_line(Vector2(x, -2), Vector2(x + 4, 4), Color(0.25, 0.23, 0.22), 2.0)
					draw_line(Vector2(x + 4, 4), Vector2(x, 10), Color(0.25, 0.23, 0.22), 2.0)
			"cart":
				var r2 := Rect2(-w * 0.5, -12, w, 20)
				draw_rect(r2.grow(2.0), ink)
				draw_rect(r2, Color(0.5, 0.34, 0.2))
				for i in 6:
					var x2: float = -w * 0.5 + i * w / 6.0
					draw_line(Vector2(x2, -12), Vector2(x2, 8), Color(0.3, 0.2, 0.12), 2.0)
				for sx in [-w * 0.32, w * 0.32]:
					draw_circle(Vector2(sx, 20), 15.0, ink)
					draw_circle(Vector2(sx, 20), 13.0, Color(0.42, 0.28, 0.16))
					draw_circle(Vector2(sx, 20), 4.0, Color(0.25, 0.17, 0.1))
			"lantern":
				# İp tavana kadar.
				var top: float = -global_position.y + 20.0
				for sx in [-w * 0.45, w * 0.45]:
					draw_line(Vector2(sx, -10), Vector2(sx, top), Color(0.35, 0.28, 0.2), 2.0)
				var r3 := Rect2(-w * 0.5, -12, w, 18)
				draw_rect(r3.grow(2.0), ink)
				draw_rect(r3, Color(0.45, 0.3, 0.18))
				var flick: float = 0.85 + 0.15 * sin(Time.get_ticks_msec() / 130.0)
				for sx in [-w * 0.3, 0.0, w * 0.3]:
					draw_circle(Vector2(sx, 22), 18.0, Color(1.0, 0.55, 0.2, 0.18 * flick))
					draw_rect(Rect2(sx - 8, 10, 16, 22), ink)
					draw_rect(Rect2(sx - 7, 11, 14, 20), Color(0.85, 0.2, 0.12) * Color(flick, flick, flick))
					draw_line(Vector2(sx, 6), Vector2(sx, 10), Color(0.35, 0.28, 0.2), 2.0)
			"raft":
				for i in 5:
					var x3: float = -w * 0.5 + (i + 0.5) * w / 5.0
					draw_rect(Rect2(x3 - w * 0.1 - 1, -13, w * 0.2 + 2, 24), ink)
					draw_rect(Rect2(x3 - w * 0.1 + 1, -11, w * 0.2 - 2, 20), Color(0.52, 0.38, 0.24).darkened(0.08 * (i % 2)))
				draw_line(Vector2(-w * 0.5, -2), Vector2(w * 0.5, -2), Color(0.3, 0.22, 0.13), 2.0)
				# Su halkaları.
				var wv: float = sin(Time.get_ticks_msec() / 300.0) * 6.0
				draw_line(Vector2(-w * 0.6 + wv, 16), Vector2(w * 0.6 + wv, 16), Color(0.5, 0.7, 0.85, 0.35), 3.0)
			"rock":
				var pts := PackedVector2Array([Vector2(-w * 0.5, -12), Vector2(w * 0.5, -12), Vector2(w * 0.42, 14),
					Vector2(w * 0.15, 44), Vector2(-w * 0.2, 30), Vector2(-w * 0.45, 12)])
				var outline := pts.duplicate()
				outline.append(pts[0])
				draw_colored_polygon(pts, Color(0.42, 0.34, 0.28))
				draw_polyline(outline, ink, 2.5)
				draw_line(Vector2(-w * 0.5, -12), Vector2(w * 0.5, -12), Color(0.58, 0.5, 0.42), 4.0)
				draw_line(Vector2(-w * 0.1, -4), Vector2(w * 0.05, 26), Color(0.28, 0.22, 0.18), 2.0)
			"arch":
				# Çinili kemer: üst tabla + iki ayak + kavis.
				var r4 := Rect2(-w * 0.5, -12, w, 24)
				draw_rect(r4.grow(2.0), ink)
				draw_rect(r4, Color(0.15, 0.48, 0.5))
				for i in 12:
					var x4: float = -w * 0.5 + (i + 0.5) * w / 12.0
					draw_rect(Rect2(x4 - 6, -8, 12, 12), Color(0.9, 0.85, 0.7) if i % 2 == 0 else Color(0.1, 0.32, 0.45))
				draw_line(Vector2(-w * 0.5, 12), Vector2(w * 0.5, 12), Color(0.85, 0.68, 0.3), 3.0)
				draw_arc(Vector2(0, 12), w * 0.36, 0.0, PI, 32, Color(0.15, 0.48, 0.5, 0.6), 8.0)
			"balcony":
				var r5 := Rect2(-w * 0.5, -12, w, 18)
				draw_rect(r5.grow(2.0), ink)
				draw_rect(r5, Color(0.62, 0.5, 0.36))
				for i in 6:
					var x5: float = -w * 0.45 + i * w * 0.18
					draw_line(Vector2(x5, 6), Vector2(x5, 40), Color(0.15, 0.48, 0.5), 3.0)
				draw_line(Vector2(-w * 0.5, 40), Vector2(w * 0.5, 40), Color(0.85, 0.68, 0.3), 3.0)
			"balbal":
				# Taş heykel: baş, gövde, elinde kap.
				var body := Rect2(-35, -80, 70, 160)
				draw_rect(body.grow(2.5), ink)
				draw_rect(body, Color(0.5, 0.48, 0.45))
				draw_circle(Vector2(0, -98), 24.0, ink)
				draw_circle(Vector2(0, -98), 22.0, Color(0.55, 0.53, 0.5))
				draw_line(Vector2(-10, -102), Vector2(-3, -102), Color(0.25, 0.24, 0.22), 2.5)
				draw_line(Vector2(3, -102), Vector2(10, -102), Color(0.25, 0.24, 0.22), 2.5)
				draw_line(Vector2(-8, -90), Vector2(8, -90), Color(0.25, 0.24, 0.22), 2.0)
				draw_rect(Rect2(-14, -40, 28, 16), Color(0.4, 0.38, 0.36))
				draw_line(Vector2(-30, -60), Vector2(-14, -34), Color(0.3, 0.29, 0.27), 3.0)
				draw_line(Vector2(30, -60), Vector2(14, -34), Color(0.3, 0.29, 0.27), 3.0)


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
		draw_colored_polygon(pts, Color(0.45, 0.38, 0.32))
		var o := pts.duplicate()
		o.append(pts[0])
		draw_polyline(o, Color(0.05, 0.035, 0.025), 2.5)
