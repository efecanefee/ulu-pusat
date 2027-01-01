extends CanvasLayer
## Haritanın yazıları: üstte gün ve mevsim, güneş-ay kadranı; boyların tamga madalyonları; varış kartı.

const UiStyle := preload("res://scripts/ui/ui_style.gd")
const TamgaArt := preload("res://scripts/ui/tamga_art.gd")
const Tribes := preload("res://scripts/progression/tribes.gd")
const Campaign := preload("res://scripts/progression/campaign.gd")
const RoadTrip := preload("res://scripts/progression/road_trip.gd")
const GOLD := Color(0.95, 0.78, 0.44)
const PAPER := Color(0.96, 0.92, 0.83)

var map: Node3D
var _paint: Control
var _curtain: ColorRect
var _card: Control
var _beaten: Array = []
var _day: int = 0
var _pop: float = 0.0              # gün değişince yazı hafifçe büyür
var _spot: String = ""
var _spot_a: float = 0.0
var _show: float = 0.0
var _time: float = 0.0


func build(m: Node3D) -> void:
	map = m
	layer = 5
	_beaten = Campaign.get_beaten()
	if not RoadTrip.from_id in _beaten:
		_beaten.append(RoadTrip.from_id)
	_paint = Control.new()
	_paint.size = Vector2(1920, 1080)
	_paint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_paint.draw.connect(_draw_all)
	add_child(_paint)
	_curtain = ColorRect.new()
	_curtain.color = Color(0.02, 0.015, 0.01, 0.0)
	_curtain.size = Vector2(1920, 1080)
	_curtain.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_curtain)


## Kısa kararma; karanlıkta do çağrılır, sonra açılır.
func dip(do: Callable) -> void:
	var tw := create_tween()
	tw.tween_property(_curtain, "color:a", 1.0, 0.35)
	tw.tween_callback(do)
	tw.tween_interval(0.08)
	tw.tween_property(_curtain, "color:a", 0.0, 0.45)


func live(dt: float) -> void:
	_time += dt
	_show = move_toward(_show, 0.0 if map.phase == "varis" else 1.0, dt * 1.4)
	var d: int = map.day()
	if d != _day:
		_day = d
		_pop = 1.0
	_pop = move_toward(_pop, 0.0, dt * 2.2)
	var k: float = clampf((map.along - map._from_s) / (map._to_s - map._from_s), 0.0, 1.0)
	var name: String = ""
	for s: Array in RoadTrip.leg()["yer"]:
		if k >= s[0] - 0.001:
			name = str(s[1])
	if map.phase in ["kamp", "bekle"]:
		name = _spot
	if name != _spot:
		_spot_a = move_toward(_spot_a, 0.0, dt * 3.0)
		if _spot_a <= 0.0:
			_spot = name
	else:
		_spot_a = move_toward(_spot_a, 1.0, dt * 2.0)
	_paint.queue_redraw()


func _centered(f: Font, text: String, x: float, y: float, size: int, col: Color, ink: int = 8) -> void:
	var w: float = f.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
	_paint.draw_string_outline(f, Vector2(x - w * 0.5, y), text, HORIZONTAL_ALIGNMENT_LEFT, -1, size, ink, Color(0.03, 0.02, 0.01, 0.82 * col.a))
	_paint.draw_string(f, Vector2(x - w * 0.5, y), text, HORIZONTAL_ALIGNMENT_LEFT, -1, size, col)


func _draw_all() -> void:
	_medals()
	if _show <= 0.0:
		return
	var a: float = _show
	var big: Font = UiStyle.title_font()
	var small: Font = _paint.get_theme_default_font()
	var top := Color(0.02, 0.013, 0.008, 0.78 * a)
	_paint.draw_polygon(PackedVector2Array([Vector2(0, 0), Vector2(1920, 0), Vector2(1920, 210), Vector2(0, 210)]), PackedColorArray([top, top, Color(top, 0), Color(top, 0)]))
	# Kadran: güneş ve ay yarım dairenin üstünde döner.
	var c := Vector2(960, 104)
	var r: float = 74.0
	_paint.draw_arc(c, r, PI, TAU, 48, Color(GOLD, 0.75 * a), 2.5, true)
	for i in 9:
		var g: float = PI + PI * i / 8.0
		_paint.draw_line(c + Vector2(cos(g), sin(g)) * (r - 5), c + Vector2(cos(g), sin(g)) * (r + 2), Color(GOLD, 0.6 * a), 2.0, true)
	var f: float = fposmod(map.clock, 1.0)
	var sun_on: bool = f > 0.235 and f < 0.765
	var p: float = (f - 0.25) / 0.5 if sun_on else fposmod(f - 0.75, 1.0) / 0.5
	var q: float = PI + PI * clampf(p, 0.0, 1.0)
	var o: Vector2 = c + Vector2(cos(q), sin(q)) * r
	if sun_on:
		for i in 4:
			_paint.draw_circle(o, 22.0 - i * 3.5, Color(1.0, 0.72, 0.30, 0.12 * a))
		_paint.draw_circle(o, 11.0, Color(1.0, 0.86, 0.48, a))
		for i in 8:
			var v := Vector2.from_angle(i * PI / 4.0 + _time * 0.4)
			_paint.draw_line(o + v * 14.0, o + v * 19.0, Color(1.0, 0.82, 0.42, 0.9 * a), 2.0, true)
	else:
		_paint.draw_circle(o, 17.0, Color(0.6, 0.72, 1.0, 0.14 * a))
		_paint.draw_circle(o, 11.0, Color(0.88, 0.92, 1.0, a))
		_paint.draw_circle(o + Vector2(5, -3), 9.0, Color(0.07, 0.08, 0.13, a))
	# Gün: kadranın içinde, değişince büyüyüp oturur.
	var size: int = int(50.0 + 12.0 * _pop * _pop)
	_centered(big, str(RoadTrip.first_day() + _day - 1), 960, 100, size, Color(1.0, 0.90, 0.62, a), 9)
	_centered(small, tr("YOLCULUĞUN GÜNÜ"), 960, 128, 17, Color(PAPER, 0.85 * a), 5)
	_centered(small, tr(RoadTrip.SEASONS[RoadTrip.season()]), 960, 156, 22, Color(GOLD, a), 6)
	# Altta nereden nereye ve geçilen yer.
	var low := Color(0.02, 0.013, 0.008, 0.72 * a)
	_paint.draw_polygon(PackedVector2Array([Vector2(0, 900), Vector2(1920, 900), Vector2(1920, 1080), Vector2(0, 1080)]), PackedColorArray([Color(low, 0), Color(low, 0), low, low]))
	var from: String = tr(RoadTrip.name_of(RoadTrip.from_id))
	var to: String = tr(RoadTrip.name_of(RoadTrip.to_id))
	var x0: float = 640.0
	var x1: float = 1280.0
	var k: float = clampf((map.along - map._from_s) / (map._to_s - map._from_s), 0.0, 1.0)
	_paint.draw_line(Vector2(x0, 1008), Vector2(x1, 1008), Color(PAPER, 0.30 * a), 3.0, true)
	_paint.draw_line(Vector2(x0, 1008), Vector2(lerpf(x0, x1, k), 1008), Color(GOLD, a), 4.0, true)
	for i in map.total_days + 1:
		_paint.draw_circle(Vector2(lerpf(x0, x1, float(i) / map.total_days), 1008), 4.0, Color(GOLD if float(i) / map.total_days <= k + 0.001 else PAPER, 0.9 * a))
	var m := Vector2(lerpf(x0, x1, k), 1008)
	_paint.draw_colored_polygon(PackedVector2Array([m + Vector2(0, -12), m + Vector2(12, 0), m + Vector2(0, 12), m + Vector2(-12, 0)]), Color(1.0, 0.9, 0.6, a))
	_side(small, from, x0 - 24.0, true, Color(PAPER, 0.9 * a))
	_side(small, to, x1 + 24.0, false, Color(1.0, 0.90, 0.62, a))
	if _spot != "":
		_centered(big, tr(_spot), 960, 974, 34, Color(PAPER, a * _spot_a), 8)
	_paint.draw_string(small, Vector2(1560, 1056), tr("Boşluk: hızlandır   ·   Esc: geç"), HORIZONTAL_ALIGNMENT_RIGHT, 330, 18, Color(PAPER, 0.55 * a))


func _side(f: Font, text: String, x: float, left: bool, col: Color) -> void:
	var w: float = f.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 27).x
	var p := Vector2(x - w if left else x, 1017)
	_paint.draw_string_outline(f, p, text, HORIZONTAL_ALIGNMENT_LEFT, -1, 27, 7, Color(0.03, 0.02, 0.01, 0.8 * col.a))
	_paint.draw_string(f, p, text, HORIZONTAL_ALIGNMENT_LEFT, -1, 27, col)


## Boyların üstünde duran tamga madalyonları: yenilen altın, sıradaki parlar, ötekiler soluk.
func _medals() -> void:
	var cam: Camera3D = map.camera
	var k: Vector2 = Vector2(1920, 1080) / _paint.get_viewport_rect().size
	var f: Font = _paint.get_theme_default_font()
	for id: String in RoadTrip._data()["yerler"]:
		var c: Vector2 = RoadTrip.place(id)
		var at: Vector3 = map._on(c.x, c.y) + Vector3.UP * (7.0 if id == "uygur" else 5.2)
		if cam.is_position_behind(at):
			continue
		var far: float = cam.global_position.distance_to(at)
		var p: Vector2 = cam.unproject_position(at) * k
		var next: bool = id == RoadTrip.to_id
		var won: bool = id in _beaten
		var a: float = smoothstep(150.0, 95.0, far) * smoothstep(9.0, 16.0, far) * (1.0 if next or won else 0.75)
		if map.phase == "varis":
			a *= 1.0 - smoothstep(0.4, 1.4, map.t)
		if map.phase == "kamp" or a <= 0.01 or p.y < 190.0 and map.phase != "inis":
			continue
		var s: float = clampf(46.0 / far, 0.55, 1.25)
		var tribe := Tribes.get_by_id(id)
		var body: Color = tribe.body_color if tribe else Color(0.45, 0.08, 0.06)
		_paint.draw_set_transform(p, 0.0, Vector2.ONE * s)
		_paint.draw_line(Vector2(0, 30), Vector2(0, 62), Color(0.05, 0.03, 0.02, 0.7 * a), 5.0)
		_paint.draw_line(Vector2(0, 30), Vector2(0, 62), Color(GOLD, 0.9 * a), 2.0)
		if next:
			var b: float = 0.5 + 0.5 * sin(_time * 4.0)
			_paint.draw_circle(Vector2.ZERO, 42.0 + 6.0 * b, Color(1.0, 0.78, 0.36, (0.12 + 0.10 * b) * a))
		_paint.draw_circle(Vector2.ZERO, 33.0, Color(0.03, 0.02, 0.01, 0.75 * a))
		_paint.draw_circle(Vector2.ZERO, 29.0, Color(body.darkened(0.45), a))
		_paint.draw_arc(Vector2.ZERO, 29.0, 0, TAU, 44, Color(GOLD, a * (1.0 if next or won else 0.5)), 3.0, true)
		_paint.draw_set_transform(p, 0.0, Vector2.ONE * s * 1.25)
		TamgaArt.draw(_paint, Vector2.ZERO, id, Color(1.0, 0.90, 0.60, a) if next or won else Color(0.82, 0.78, 0.70, 0.8 * a), 3.0)
		_paint.draw_set_transform(Vector2.ZERO)
		_centered(f, tr(RoadTrip.name_of(id)), p.x, p.y - 42.0 * s, int(24.0 * clampf(s, 0.8, 1.1)), Color(1.0, 0.92, 0.70, a) if next else Color(PAPER, a), 7)


## Varış kartı: boyun adı, arenası, şampiyonu ve düğmeler.
func arrive() -> void:
	if _card:
		return
	_card = Control.new()
	_card.size = Vector2(1920, 1080)
	_card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_card.modulate.a = 0.0
	add_child(_card)
	move_child(_curtain, -1)
	var shade := Control.new()
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	shade.draw.connect(func() -> void:
		var dk := Color(0.02, 0.013, 0.008, 0.9)
		shade.draw_polygon(PackedVector2Array([Vector2(0, 640), Vector2(1920, 640), Vector2(1920, 1080), Vector2(0, 1080)]), PackedColorArray([Color(dk, 0), Color(dk, 0), dk, dk])))
	_card.add_child(shade)
	var info: Dictionary = Campaign.INFO.get(RoadTrip.to_id, {})
	_line(tr("Yolculuğun %d. günü  ·  %s") % [RoadTrip.first_day() + map.day() - 1, tr(RoadTrip.SEASONS[RoadTrip.season()])], 738, 25, Color(PAPER, 0.85), false)
	_line(UiStyle.upper(tr(RoadTrip.name_of(RoadTrip.to_id))), 766, 76, GOLD, true)
	UiStyle.divider(_card, 960.0, 862.0, 460.0)
	if not info.is_empty():
		_line("%s   ·   %s" % [tr(info["arena"]), tr("Boy Şampiyonu: %s") % info["champion"]], 892, 27, PAPER, false)
	var items: Array = [[tr("Devam  (Enter)"), func() -> void: map.go(false)]]
	if RoadTrip.has_village():
		items = [[tr("Kervan yolundan git (3D)"), func() -> void: map.go(true)], [tr("Doğrudan arenaya"), func() -> void: map.go(false)]]
	var row := UiStyle.button_row(_card, items, 962.0, 430.0, 30.0, 70.0, 26)
	Campaign.block_input(get_tree(), 0.7)
	get_tree().create_timer(0.75).timeout.connect(func() -> void:
		if is_instance_valid(row[0]) and row[0].is_inside_tree():
			row[0].grab_focus())
	create_tween().tween_property(_card, "modulate:a", 1.0, 0.8)
	var sfx: Node = get_node_or_null("/root/Sfx")
	if sfx:
		sfx.play("knockdown", -10.0, 0.7)


func _line(text: String, y: float, size: int, col: Color, big: bool) -> void:
	var l := Label.new()
	l.text = text
	l.position = Vector2(160, y)
	l.size = Vector2(1600, 40)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	if big:
		UiStyle.title(l, size, col)
	else:
		l.add_theme_font_size_override("font_size", size)
		l.add_theme_color_override("font_color", col)
		UiStyle.outline(l, 6)
	_card.add_child(l)
