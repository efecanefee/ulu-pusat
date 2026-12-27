extends Node2D
## Savaşçının başının üstünde küçük denge çubuğu ve saldırı uyarısı.
## - Çubuk: denge (poise). Azaldıkça renk kırmızıya döner. Yere yığılınca kalkış süresini gösterir.
## - Uyarı: savaşçı kılıcını kaldırdığında (hazırlık) sarı "!" çıkar; güç biriktirdikçe
##   turuncuya döner ve büyür, tam güçte titreşir. Rakibin ne zaman vuracağını okumak için.
## Kullanım: Overhead.new() oluşturup savaşçıya bağla: overhead.fighter = savaşçı; add_child.

const CharacterPhysics := preload("res://scripts/character/character_physics.gd")

## Başın ne kadar üstünde dursun (piksel, ekran yönünde; gövde dönse de dik kalır).
@export var offset: Vector2 = Vector2(0, -126)
@export var bar_size: Vector2 = Vector2(84, 9)

var fighter: CharacterPhysics
## false: denge çubuğu çizilmez (temiz vuruş puanlamasında); yalnızca saldırı uyarısı görünür.
var show_poise: bool = true
## Başın üstündeki ad etiketi (örn. "SEN"); oyuncu ile rakip karışmasın diye. Boşsa çizilmez.
var tag: String = ""
var tag_color: Color = Color.WHITE
## true: etiketin altında başa doğru bakan ok (oyuncu için).
var tag_arrow: bool = false
var _time: float = 0.0
var _font: Font
## Ad etiketleri birbirine yaklaşınca yana açılır (iki savaşçı iç içeyken adlar üst üste binmesin).
static var _all: Array = []
var _tag_dx: float = 0.0


func _ready() -> void:
	top_level = true  # Gövdeyle birlikte dönmesin.
	z_index = 50
	_font = ThemeDB.fallback_font
	_all.append(self)


func _exit_tree() -> void:
	_all.erase(self)


func _tag_w() -> float:
	return _font.get_string_size(tr(tag), HORIZONTAL_ALIGNMENT_LEFT, -1, 20).x if tag != "" and _font else 0.0


## Başka bir etiketle çakışıyorsa yana kayma miktarı: ikisi de çakışmanın yarısı kadar karşı yöne.
func _target_dx() -> float:
	if tag == "":
		return 0.0
	var want: float = 0.0
	var my_x: float = fighter.global_position.x
	for o in _all:
		if o == self or not is_instance_valid(o) or o.tag == "" or o.fighter == null or not is_instance_valid(o.fighter):
			continue
		var ox: float = o.fighter.global_position.x
		if absf(o.fighter.global_position.y + o.offset.y - global_position.y) > 30.0:
			continue
		var need: float = (_tag_w() + o._tag_w()) * 0.5 + 10.0
		var gap: float = absf(my_x - ox)
		if gap < need:
			var side: float = signf(my_x - ox)
			if side == 0.0:
				side = -1.0 if get_instance_id() < o.get_instance_id() else 1.0
			want += side * (need - gap) * 0.5
	return want


func _process(delta: float) -> void:
	if fighter == null or not is_instance_valid(fighter):
		visible = false
		return
	_time += delta
	global_position = fighter.global_position + offset
	_tag_dx = lerpf(_tag_dx, _target_dx(), clampf(delta * 14.0, 0.0, 1.0))
	queue_redraw()


func _draw() -> void:
	if fighter == null:
		return
	var half: Vector2 = bar_size * 0.5
	var rect := Rect2(-half, bar_size)
	if tag != "":
		_text(tr(tag), Vector2(_tag_dx, 18), 20, tag_color)
		if tag_arrow:
			var bob: float = 2.0 * sin(_time * 5.0)
			var ax: float = _tag_dx * 0.5
			draw_colored_polygon(PackedVector2Array([Vector2(ax - 9, 24 + bob), Vector2(ax + 9, 24 + bob), Vector2(0, 35 + bob)]), tag_color)
	if show_poise:
		draw_rect(rect.grow(2.0), Color(0, 0, 0, 0.55))

	if show_poise and fighter.is_down():
		# Yerde: gri çubuk, kalkışa kalan süre dolar.
		var knock_time: float = maxf(fighter.knockdown_time, 0.01)
		var t: float = 1.0 - clampf(fighter.down_time / knock_time, 0.0, 1.0)
		draw_rect(Rect2(rect.position, Vector2(bar_size.x * t, bar_size.y)), Color(0.6, 0.6, 0.6))
		_text("YERDE", Vector2(0, -12), 16, Color(0.85, 0.85, 0.85))
		return

	if show_poise:
		var ratio: float = clampf(fighter.poise / maxf(fighter.max_poise, 1.0), 0.0, 1.0)
		var col: Color = Color(0.95, 0.25, 0.2).lerp(fighter.body_color, clampf(ratio * 1.4 - 0.2, 0.0, 1.0))
		draw_rect(Rect2(rect.position, Vector2(bar_size.x * ratio, bar_size.y)), col)

	# Sersem (parry yedi): başın üstünde dönen yıldızlar.
	if fighter.stun_time > 0.0:
		for i in 3:
			var a: float = _time * 6.0 + i * TAU / 3.0
			var p := Vector2(cos(a) * 26.0, -10.0 + sin(a) * 7.0)
			_star(p, 7.0, Color(1.0, 0.9, 0.35))
	# Savunma kırık: çatlak kalkan ve kalan süre.
	if fighter.guard_cooldown > 0.0:
		var c := Vector2(0, -22)
		var t: float = fighter.get_guard_break()
		draw_arc(c, 13.0, -PI * 0.5, -PI * 0.5 + TAU * t, 24, Color(1.0, 0.45, 0.3, 0.9), 3.0)
		var shield := PackedVector2Array([c + Vector2(-8, -8), c + Vector2(8, -8), c + Vector2(7, 3), c + Vector2(0, 10), c + Vector2(-7, 3)])
		draw_colored_polygon(shield, Color(0.45, 0.4, 0.38, 0.9))
		draw_polyline(PackedVector2Array([c + Vector2(-1, -8), c + Vector2(2, -2), c + Vector2(-2, 2), c + Vector2(1, 9)]), Color(1.0, 0.45, 0.3), 2.0)

	# Saldırı uyarısı.
	var sword: Node = fighter.sword
	if sword == null or not sword.has_method("is_winding_up") or not sword.call("is_winding_up"):
		return
	var charge: float = float(sword.call("get_charge")) if sword.has_method("get_charge") else 0.0
	var warn: Color = Color(1.0, 0.9, 0.25).lerp(Color(1.0, 0.45, 0.1), charge)
	var size: int = int(26 + 16 * charge)
	var shake: Vector2 = Vector2.ZERO
	if charge >= 1.0:
		shake = Vector2(randf_range(-2, 2), randf_range(-2, 2))
	# Güç çubuğu: dengenin hemen altında ince turuncu şerit.
	if charge > 0.0:
		draw_rect(Rect2(rect.position + Vector2(0, bar_size.y + 3), Vector2(bar_size.x * charge, 4)), warn)
	var pulse: float = 0.75 + 0.25 * sin(_time * 18.0)
	_text("!", Vector2(0, -14) + shake, size, Color(warn, pulse))


func _star(c: Vector2, r: float, col: Color) -> void:
	var pts := PackedVector2Array()
	for i in 10:
		var rr: float = r if i % 2 == 0 else r * 0.45
		var a: float = -PI * 0.5 + i * PI / 5.0
		pts.append(c + Vector2(cos(a), sin(a)) * rr)
	draw_colored_polygon(pts, col)


func _text(s: String, center_bottom: Vector2, size: int, color: Color) -> void:
	var w: float = _font.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
	var pos: Vector2 = center_bottom + Vector2(-w * 0.5, 0)
	draw_string_outline(_font, pos, s, HORIZONTAL_ALIGNMENT_LEFT, -1, size, 6, Color(0, 0, 0, 0.85))
	draw_string(_font, pos, s, HORIZONTAL_ALIGNMENT_LEFT, -1, size, color)
