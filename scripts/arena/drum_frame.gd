extends Node2D
## Trambolinleri tek bir dev kam davulu gibi gösterir (Efecan: "sol, sağ, orta üç parça gibi; bir bütün olsun").
## Fizik aynı kalır (üç ayrı trambolin); yalnızca görüntü birleşir:
##   - Orta trambolin ve iki eğik yastık kendi çerçeve direklerini çizmez (unified = true).
##   - Bu düğüm yastıkların üst ucundan ortaya kesintisiz bir davul kasnağı (ahşap, pirinç çiviler)
##     ve köşelerde yuvarlak geçişli deri çizer; altını davul gövdesiyle doldurur.
## ArenaBackdrop.attach çağırır.

const ArenaPaint := preload("res://scripts/arena/arena_paint.gd")

const RIM := 26.0           # kasnak kalınlığı
const CORNER := 46.0        # köşe yumuşatma uzunluğu
const BRASS := Color(0.86, 0.68, 0.3)

var _path := PackedVector2Array()   # davul derisinin dinlenme hattı (soldan sağa, global)
var _main: Node2D


static func attach(arena: Node) -> Node2D:
	if arena == null:
		return null
	var main: Node2D = arena.get_node_or_null("Trampoline")
	var lp: Node2D = arena.get_node_or_null("LeftPad")
	var rp: Node2D = arena.get_node_or_null("RightPad")
	if main == null or lp == null or rp == null:
		return null
	var f: Node2D = (load("res://scripts/arena/drum_frame.gd") as GDScript).new()
	f.name = "DrumFrame"
	var deco: Node = arena.get_node_or_null("Decorations")
	(deco if deco else arena).add_child(f)
	f.call("setup", main, lp, rp)
	return f


func setup(main: Node2D, lp: Node2D, rp: Node2D) -> void:
	_main = main
	var a_l: Vector2 = _ends(lp)[0]
	var b_l: Vector2 = _ends(lp)[1]
	var b_r: Vector2 = _ends(rp)[0]
	var a_r: Vector2 = _ends(rp)[1]
	var y: float = main.global_position.y
	var dir_l: Vector2 = (b_l - a_l).normalized()
	var dir_r: Vector2 = (a_r - b_r).normalized()
	var p1: Vector2 = b_l - dir_l * CORNER
	var q1: Vector2 = Vector2(b_l.x + CORNER, y)
	var p2: Vector2 = Vector2(b_r.x - CORNER, y)
	var q2: Vector2 = b_r + dir_r * CORNER
	_path.clear()
	_path.append(a_l)
	_bezier(p1, Vector2(b_l.x, y), q1)
	_bezier(p2, Vector2(b_r.x, y), q2)
	_path.append(a_r)
	# Orta trambolin yalnızca köşeler arasını çizer; hepsi direksiz.
	for t in [main, lp, rp]:
		t.set("unified", true)
	main.set("clip_x", Vector2(q1.x - main.global_position.x, p2.x - main.global_position.x))
	# Yastıklar iç uçlarında köşeye kadar çizilir (köşe derisini bu düğüm çizer).
	var hl: float = float(lp.get("width")) * 0.5
	lp.set("clip_x", Vector2(-hl, (lp.global_transform.affine_inverse() * p1).x))
	var hr: float = float(rp.get("width")) * 0.5
	var qr: float = (rp.global_transform.affine_inverse() * q2).x
	rp.set("clip_x", Vector2(qr, hr) if qr < 0.0 else Vector2(-hr, qr))
	queue_redraw()


## Trambolinin yüzey uçları (global): [sol/üst, sağ/alt] — yerel x = ±width/2.
func _ends(t: Node2D) -> Array:
	var hw: float = float(t.get("width")) * 0.5
	var a: Vector2 = t.global_transform * Vector2(-hw, 0.0)
	var b: Vector2 = t.global_transform * Vector2(hw, 0.0)
	return [a, b] if a.x < b.x else [b, a]


func _bezier(p0: Vector2, c: Vector2, p1: Vector2) -> void:
	for i in 9:
		var t: float = float(i) / 8.0
		_path.append(p0.lerp(c, t).lerp(c.lerp(p1, t), t))


func _draw() -> void:
	if _path.size() < 2:
		return
	var inv: Transform2D = global_transform.affine_inverse()
	var path := PackedVector2Array()
	for p in _path:
		path.append(inv * p)
	# Davul gövdesi: kasnağın altından ekranın altına kadar koyu ahşap.
	var body := path.duplicate()
	body.append(inv * Vector2(_path[_path.size() - 1].x + 60.0, _path[_path.size() - 1].y))
	body.append(inv * Vector2(_path[_path.size() - 1].x + 60.0, 1100.0))
	body.append(inv * Vector2(_path[0].x - 60.0, 1100.0))
	body.append(inv * Vector2(_path[0].x - 60.0, _path[0].y))
	ArenaPaint.tpoly(self, body, "wood_dark", Color(0.62, 0.55, 0.5), 0.6, true, 0.0)
	# Gövdede boydan boya kam davulu süsleri: ince pirinç şeritler.
	var low: float = (inv * Vector2(0, _main.global_position.y)).y if _main else path[0].y
	var band_tex: Texture2D = ArenaPaint.tex("drum_body")
	if band_tex:
		# 2.1: boyalı davul gövdesi (koçboynuzu ve kurt oymaları, pirinç çiviler, deri bağ) yan yana döşenir.
		var bx0: float = path[0].x - 60.0
		var bx1: float = path[path.size() - 1].x + 60.0
		var by0: float = low + 26.0
		var by1: float = inv.basis_xform(Vector2(0, 1100.0)).y + inv.origin.y
		var th: float = 214.0
		var tw: float = th * float(band_tex.get_width()) / float(band_tex.get_height())
		var quad := PackedVector2Array([Vector2(bx0, by0), Vector2(bx1, by0), Vector2(bx1, by1), Vector2(bx0, by1)])
		var uvs := PackedVector2Array()
		for q in quad:
			uvs.append(Vector2((q.x - bx0) / tw, (q.y - by0) / th))
		draw_polygon(quad, PackedColorArray([Color(0.74, 0.68, 0.62)]), uvs, band_tex)
		ArenaPaint.shade_poly(self, quad, 0.05, 0.45)
		draw_line(Vector2(bx0, by0), Vector2(bx1, by0), Color(0.08, 0.05, 0.03, 0.85), 3.0)
	else:
		for k in 3:
			var yy: float = low + 70.0 + k * 55.0
			draw_line(Vector2(path[0].x - 60.0, yy), Vector2(path[path.size() - 1].x + 60.0, yy), Color(0.75, 0.58, 0.3, 0.35), 3.0)
	# Kasnak: deri hattının hemen altında kesintisiz kalın ahşap şerit.
	_strip(path, 8.0, 8.0 + RIM, "wood_dark", Color(1, 1, 1))
	_strip(path, 8.0 + RIM, 12.0 + RIM, "wood", Color(0.9, 0.75, 0.5))
	# Pirinç çiviler.
	var acc: float = 0.0
	for i in path.size() - 1:
		var a: Vector2 = path[i]
		var b: Vector2 = path[i + 1]
		var seg: float = a.distance_to(b)
		var n: Vector2 = (b - a).normalized().orthogonal() * -1.0
		if n.y < 0.0:
			n = -n
		while acc < seg:
			var p: Vector2 = a.lerp(b, acc / seg) + n * (8.0 + RIM * 0.5)
			draw_circle(p, 4.0, ArenaPaint.INK)
			draw_circle(p, 3.0, BRASS)
			draw_circle(p + Vector2(-1, -1), 1.0, Color(1, 0.95, 0.75))
			acc += 64.0
		acc -= seg
	# Köşelerdeki deri (trambolinlerin çizmediği kıvrımlar): yol[1..9] ve yol[10..18].
	for rng_ in [[1, 9], [10, 18]]:
		var sub := path.slice(rng_[0], rng_[1] + 1)
		_strip(sub, -1.0, 9.0, "hide", Color.WHITE)
		draw_polyline(sub, Color(0.88, 0.74, 0.52), 2.0, true)
	draw_polyline(path, Color(0.1, 0.065, 0.04), 3.0, true)


## Yol boyunca, aşağı (dış) normal yönünde off0..off1 arası dokulu şerit.
func _strip(path: PackedVector2Array, off0: float, off1: float, tex_name: String, tint: Color) -> void:
	for i in path.size() - 1:
		var a: Vector2 = path[i]
		var b: Vector2 = path[i + 1]
		var n: Vector2 = (b - a).normalized().orthogonal() * -1.0
		if n.y < 0.0:
			n = -n
		var quad := PackedVector2Array([a + n * off0, b + n * off0, b + n * off1, a + n * off1])
		ArenaPaint.tpoly(self, quad, tex_name, tint, 0.4, false, 0.0)
