extends Node2D
## Öğrenilmiş boy hareketinin maçtaki işaretleri. Güç vermez, yapay zekâyı değiştirmez, yalnızca gösterir.
##   İşaret : rakip hareketini şu an kullanabilecek durumdaysa (hazır ve uzaklığı uygun) başının üstünde dönen ok.
##   Parıltı: hareket bitti, rakip ne vurabilir ne savunabilir: altın yıldızlar. Yalnızca gerçekten açıkken yanar.
## Kullanım: MoveSigns.attach(sahne, rakip, oyuncu). Hareket öğrenilmemişse null döner.

const MoveQuest := preload("res://scripts/progression/move_quest.gd")
const TribeMove := preload("res://scripts/combat/tribe_move.gd")
const AT := Vector2(0, -172)          # adın ve ünlemin üstünde
const GOLD := Color(1.0, 0.86, 0.35)

var fighter: RigidBody2D
var foe: Node2D
var move: Node
var weak_extra: float = 0.0          # talimde rakip daha uzun açık kalır; parıltı da o kadar sürer
var warn: float = 0.0                # talimde hareketin geleceğini haber veren halka (0..1)
var sign_on: float = 0.0             # 0..1 görünürlük
var weak_left: float = 0.0
var weak_seen: int = 0               # kaç kez parladı (test için)
var _was: bool = false
var _t: float = 0.0


static func attach(parent: Node, rival: RigidBody2D, player: Node2D, always: bool = false) -> Node2D:
	if rival == null or not rival.has_meta("tribe_move"):
		return null
	var mv: Node = rival.get_meta("tribe_move")
	if not always and not MoveQuest.is_learned(str(mv.get("kind"))):
		return null
	var s: Node2D = (load("res://scripts/combat/move_signs.gd") as GDScript).new()
	s.name = "MoveSigns"
	s.fighter = rival
	s.foe = player
	s.move = mv
	parent.add_child(s)
	return s


func _ready() -> void:
	z_index = 52


func can_come() -> bool:
	return bool(move.call("ai_defense_ok", foe)) or bool(move.call("ai_offense_ok", foe))


func _physics_process(delta: float) -> void:
	if not is_instance_valid(fighter) or not is_instance_valid(move):
		queue_free()
		return
	_t += delta
	weak_left = maxf(weak_left - delta, 0.0)
	var active: bool = bool(move.call("is_active"))
	# Hareket yeni bitti ve rakip gerçekten kilitliyse (Karluk'un tutan karşılaması gibi durumlarda kilit yoktur).
	if _was and not active and float(fighter.get("attack_lock")) > 0.05:
		weak_left = maxf(float(fighter.get("attack_lock")), weak_extra)
		weak_seen += 1
		var sfx: Node = get_node_or_null("/root/Sfx")
		if sfx:
			sfx.call("play", "beep", -8.0, 1.7)
	_was = active
	var down: bool = bool(fighter.call("is_down"))
	if down:
		weak_left = 0.0
	sign_on = move_toward(sign_on, 1.0 if can_come() and not down and not active and weak_left <= 0.0 else 0.0, delta * 6.0)
	global_position = fighter.global_position
	queue_redraw()


func _draw() -> void:
	if sign_on > 0.0:
		_sign(AT, Color(TribeMove.COLORS.get(str(move.get("kind")), Color.WHITE)))
	if warn > 0.0:
		var c: Color = TribeMove.COLORS.get(str(move.get("kind")), Color.WHITE)
		draw_arc(AT, 25.0 + 46.0 * (1.0 - warn), 0.0, TAU, 48, Color(c, 0.25 + 0.75 * warn), 6.0, true)
		draw_arc(Vector2(0, -8), 58.0, 0.0, TAU, 48, Color(c, 0.5 + 0.4 * sin(_t * 26.0)), 4.0, true)
	if weak_left > 0.0:
		_glint()


## Tanıdık işaret: koyu madalyon içinde boyun renginde ok. Yan Kayış'ta ok arkaya dolanır.
func _sign(c: Vector2, col: Color) -> void:
	var a: float = sign_on * (0.82 + 0.18 * sin(_t * 7.0))
	draw_circle(c, 25.0, Color(0.04, 0.03, 0.03, 0.78 * sign_on))
	draw_arc(c, 25.0, 0.0, TAU, 40, Color(col, a), 3.0, true)
	var side: float = signf(foe.global_position.x - fighter.global_position.x) if is_instance_valid(foe) else 1.0
	if str(move.get("kind")) == "yan_kayis":
		var pts := PackedVector2Array()
		for i in 13:
			var g: float = PI + PI * i / 12.0
			pts.append(c + Vector2(cos(g) * 12.0 * side, sin(g) * 13.0 + 5.0))
		draw_polyline(pts, Color(col, a), 4.0, true)
		_head(pts[12], Vector2(0, 1), col, a)
	else:
		draw_line(c - Vector2(11.0 * side, 0), c + Vector2(6.0 * side, 0), Color(col, a), 4.0, true)
		_head(c + Vector2(6.0 * side, 0), Vector2(side, 0), col, a)


func _head(at: Vector2, dir: Vector2, col: Color, a: float) -> void:
	var n := Vector2(-dir.y, dir.x)
	draw_colored_polygon(PackedVector2Array([at + dir * 9.0, at + n * 7.0, at - n * 7.0]), Color(col, a))


## Zayıf an: gövdenin çevresinde dışa açılan altın yıldızlar.
func _glint() -> void:
	var a: float = clampf(weak_left / 0.15, 0.0, 1.0)
	draw_arc(Vector2(0, -8), 62.0 + 4.0 * sin(_t * 22.0), 0.0, TAU, 48, Color(GOLD, 0.75 * a), 3.5, true)
	for i in 5:
		var g: float = _t * 2.4 + TAU * i / 5.0
		_star(Vector2(0, -8) + Vector2(cos(g), sin(g)) * 62.0, 11.0 + 3.0 * sin(_t * 18.0 + i * 1.7), a)


func _star(p: Vector2, r: float, a: float) -> void:
	var pts := PackedVector2Array()
	for i in 8:
		var g: float = TAU * i / 8.0
		pts.append(p + Vector2(cos(g), sin(g)) * (r if i % 2 == 0 else r * 0.28))
	draw_colored_polygon(pts, Color(GOLD, a))
