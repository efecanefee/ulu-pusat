extends RefCounted
## Hikâye sahnelerinin kodla çizilmiş görselleri (Aşama 8, geçici; savaşçılarla aynı tarz).
## draw_scene(ci, id, rect, t, info): id = story_data sayfasının görsel adı, t = geçen süre (sn).
## info: {"tribe_body", "tribe_acc", "tribe_headgear"} oyuncunun boy renkleri (Kayra için).
## Aynı adla res://assets/story/<id>.png konursa hikâye ekranı çizim yerine o resmi gösterir.

const FighterArt := preload("res://scripts/ui/fighter_art.gd")

const NIGHT := [Color(0.04, 0.05, 0.11), Color(0.16, 0.15, 0.27)]
const DAY := [Color(0.38, 0.6, 0.85), Color(0.85, 0.82, 0.68)]
const DUSK := [Color(0.18, 0.12, 0.25), Color(0.85, 0.45, 0.25)]
const BLOOD := [Color(0.08, 0.02, 0.03), Color(0.45, 0.1, 0.06)]
const MIST := [Color(0.45, 0.5, 0.55), Color(0.75, 0.78, 0.8)]

# Kişilerin görünüşü.
const UMAY := {"body_color": Color(0.55, 0.2, 0.3), "accent": Color(0.95, 0.8, 0.4), "headgear": 4}
const KUTLUG := {"body_color": Color(0.75, 0.74, 0.7), "accent": Color(0.4, 0.55, 0.75), "headgear": 1}
const KAM := {"body_color": Color(0.2, 0.3, 0.5), "accent": Color(0.95, 0.85, 0.4), "headgear": 2}
const INAL := {"body_color": Color(0.35, 0.3, 0.22), "accent": Color(0.75, 0.6, 0.3), "headgear": 5}
const TOLUN := {"body_color": Color(0.13, 0.12, 0.15), "accent": Color(0.75, 0.16, 0.1), "headgear": 3, "armor": 2}
const RAIDER := {"body_color": Color(0.1, 0.08, 0.1), "accent": Color(0.6, 0.12, 0.08), "headgear": 3}
const BEY := {"body_color": Color(0.3, 0.25, 0.2), "accent": Color(0.9, 0.75, 0.3), "headgear": 2}


static func draw_scene(ci: CanvasItem, id: String, r: Rect2, t: float, info: Dictionary) -> void:
	var kayra := {"body_color": info.get("tribe_body", Color(0.3, 0.6, 0.9)),
		"accent": info.get("tribe_acc", Color(0.9, 0.75, 0.3)), "headgear": int(info.get("tribe_headgear", 0))}
	var neutral_kayra := {"body_color": Color(0.32, 0.4, 0.5), "accent": Color(0.8, 0.7, 0.45), "headgear": -1}
	var g: float = r.position.y + r.size.y * 0.82  # yer çizgisi
	var cx: float = r.position.x + r.size.x * 0.5
	match id:
		"ozan":
			_sky(ci, r, NIGHT, t, true)
			_hills(ci, r, Color(0.09, 0.09, 0.13), Color(0.05, 0.05, 0.07))
			for i in 7:
				_tug(ci, Vector2(r.position.x + 260 + i * 200, g - 10), Color.from_hsv(float(i) / 7.0, 0.5, 0.7), t + i)
			_fire(ci, Vector2(cx, g + 10), 1.4, t)
			_person(ci, Vector2(cx - 150, g), 2.2, KUTLUG, {"sit": true})
			_kopuz(ci, Vector2(cx - 120, g - 70))
		"oba":
			_sky(ci, r, DAY, t, false)
			_hills(ci, r, Color(0.45, 0.6, 0.35), Color(0.35, 0.5, 0.28))
			for i in 4:
				_yurt(ci, Vector2(r.position.x + 220 + i * 260, g - 6 + (i % 2) * 8), 1.0 + (i % 2) * 0.2, Color(0.85, 0.8, 0.7), false, t)
			_horse(ci, Vector2(r.position.x + r.size.x - 330, g - 4), 1.3, t)
			_person(ci, Vector2(cx + 60, g), 2.4, neutral_kayra, {"face": 1.0})
			_person(ci, Vector2(cx + 190, g), 2.3, UMAY, {"face": -1.0, "bow": true})
		"baskin":
			_sky(ci, r, BLOOD, t, false)
			_hills(ci, r, Color(0.12, 0.05, 0.05), Color(0.06, 0.03, 0.03))
			for i in 4:
				_yurt(ci, Vector2(r.position.x + 240 + i * 280, g - 4), 1.1, Color(0.3, 0.22, 0.18), true, t + i)
			for i in 3:
				_person(ci, Vector2(r.position.x + 520 + i * 230, g + 6), 2.0, RAIDER, {"face": 1.0 - 2.0 * (i % 2), "sword": true})
			_tamga(ci, Vector2(cx + 380, g + 30), 22.0, Color(0.6, 0.6, 0.62))
		"usta":
			_sky(ci, r, DUSK, t, false)
			_hills(ci, r, Color(0.2, 0.15, 0.2), Color(0.1, 0.08, 0.1))
			_yurt(ci, Vector2(r.position.x + 300, g - 4), 1.0, Color(0.3, 0.22, 0.18), false, t)
			_person(ci, Vector2(cx - 120, g), 2.5, neutral_kayra, {"face": 1.0, "sword": false})
			_person(ci, Vector2(cx + 120, g), 2.4, KUTLUG, {"face": -1.0, "staff": true})
		"kilic":
			_sky(ci, r, NIGHT, t, true)
			_interior(ci, r)
			_person(ci, Vector2(cx - 140, g), 2.5, neutral_kayra, {"face": 1.0})
			_person(ci, Vector2(cx + 140, g), 2.4, INAL, {"face": -1.0})
			_pusat(ci, Vector2(cx, g - 120), 0.0, 1.4, 0.3 + 0.2 * sin(t * 2.0), 0)
		"yemin":
			_sky(ci, r, DAY, t, false)
			_hills(ci, r, Color(0.45, 0.58, 0.35), Color(0.33, 0.48, 0.26))
			_tug(ci, Vector2(cx + 260, g - 10), kayra["accent"], t)
			_tug(ci, Vector2(cx - 300, g - 10), kayra["accent"], t + 1.0)
			_person(ci, Vector2(cx + 120, g), 2.6, BEY, {"face": -1.0})
			_person(ci, Vector2(cx - 80, g), 2.3, kayra, {"face": 1.0, "kneel": true})
		"egitim":
			_sky(ci, r, DAY, t, false)
			_drum(ci, Vector2(cx, g + 40), 520.0, Color(0.55, 0.4, 0.25))
			var sway: float = sin(t * 3.0) * 8.0
			_person(ci, Vector2(cx - 130 + sway, g), 2.4, kayra, {"face": 1.0, "sword": true})
			_person(ci, Vector2(cx + 130, g), 2.4, KUTLUG, {"face": -1.0, "staff": true})
		"iz":
			_sky(ci, r, MIST, t, false)
			_hills(ci, r, Color(0.4, 0.42, 0.4), Color(0.3, 0.32, 0.3))
			_ashes(ci, Vector2(cx - 160, g + 20))
			_chain(ci, Vector2(cx + 80, g + 30))
			_person(ci, Vector2(cx + 320, g), 2.3, kayra, {"face": -1.0})
		"parlama":
			_sky(ci, r, NIGHT, t, true)
			_hills(ci, r, Color(0.09, 0.09, 0.13), Color(0.05, 0.05, 0.07))
			_fire(ci, Vector2(cx - 220, g + 10), 1.0, t)
			_pusat(ci, Vector2(cx + 80, g - 140), -0.4, 2.0, 0.5 + 0.5 * sin(t * 3.0), 3)
		"sir":
			_sky(ci, r, NIGHT, t, true)
			_interior(ci, r)
			_person(ci, Vector2(cx - 260, g), 2.3, kayra, {"face": 1.0})
			_person(ci, Vector2(cx, g), 2.3, INAL, {"face": -1.0})
			var glow: float = 0.5 + 0.5 * sin(t * 2.0)
			ci.draw_circle(Vector2(cx + 260, g - 90), 120, Color(0.4, 0.6, 1.0, 0.15 * glow))
			_person(ci, Vector2(cx + 260, g), 2.5, KAM, {"face": -1.0, "drum": true})
		"bozkurt":
			_sky(ci, r, MIST, t, false)
			_hills(ci, r, Color(0.5, 0.53, 0.55), Color(0.38, 0.4, 0.42))
			_wolf(ci, Vector2(cx + 220, g - 30), 1.6, t)
			_person(ci, Vector2(cx - 220, g), 2.3, kayra, {"face": 1.0})
			_mist(ci, r, t)
		"basbug":
			_sky(ci, r, BLOOD, t, false)
			_smoke(ci, Vector2(cx + 200, r.position.y + 170), 1.6, t)
			_person(ci, Vector2(cx + 200, r.position.y + 260), 2.6, TOLUN, {"face": -1.0})
			_hills(ci, r, Color(0.15, 0.08, 0.08), Color(0.08, 0.04, 0.04))
			_person(ci, Vector2(cx - 200, g), 2.4, kayra, {"face": 1.0, "raise": true})
			for i in 7:
				ci.draw_circle(Vector2(cx - 200 + 46 + i * 6, g - 210 - i * 10), 3.0, Color(1.0, 0.85, 0.4, 0.8))
		"kut":
			_sky(ci, r, DUSK, t, false)
			_clouds(ci, r, t)
			_drum(ci, Vector2(cx, g + 40), 620.0, Color(0.35, 0.22, 0.18))
			_person(ci, Vector2(cx - 180, g), 2.4, kayra, {"face": 1.0, "sword": true})
			_smoke(ci, Vector2(cx + 180, g - 110), 0.9, t)
			_person(ci, Vector2(cx + 180, g), 2.6, TOLUN, {"face": -1.0, "sword": true})
			_cage(ci, Vector2(r.position.x + r.size.x - 200, g - 60), UMAY)
		"zafer":
			_sky(ci, r, DUSK, t, false)
			_clouds(ci, r, t)
			_drum(ci, Vector2(cx, g + 40), 620.0, Color(0.35, 0.22, 0.18))
			_person(ci, Vector2(cx + 140, g), 2.4, TOLUN, {"face": -1.0, "kneel": true})
			_person(ci, Vector2(cx - 120, g), 2.5, kayra, {"face": 1.0, "sword": true})
		"gizli":
			_sky(ci, r, NIGHT, t, true)
			var pulse: float = 0.5 + 0.5 * sin(t * 2.5)
			ci.draw_circle(Vector2(cx, r.position.y + r.size.y * 0.45), 200 + 20 * pulse, Color(1.0, 0.8, 0.3, 0.12))
			_armor(ci, Vector2(cx + 90, r.position.y + r.size.y * 0.48), 3.0)
			_pusat(ci, Vector2(cx - 80, r.position.y + r.size.y * 0.42), 0.5, 2.4, pulse, 7)
		"son_a":
			_sky(ci, r, DAY, t, false)
			ci.draw_circle(Vector2(r.position.x + 220, g - 260), 70, Color(1.0, 0.85, 0.5, 0.9))
			_hills(ci, r, Color(0.45, 0.6, 0.35), Color(0.35, 0.5, 0.28))
			for i in 7:
				_tug(ci, Vector2(r.position.x + 200 + i * 230, g - 40), Color.from_hsv(float(i) / 7.0, 0.5, 0.75), t + i)
			_yurt(ci, Vector2(cx + 380, g - 6), 1.2, Color(0.9, 0.85, 0.75), false, t)
			_fire(ci, Vector2(cx - 300, g + 10), 1.0, t)
			_person(ci, Vector2(cx - 60, g), 2.5, kayra, {"face": 1.0})
			_person(ci, Vector2(cx + 60, g), 2.4, UMAY, {"face": -1.0})
		"son_b":
			_sky(ci, r, BLOOD, t, false)
			_smoke(ci, Vector2(cx, g - 140), 1.8, t)
			_throne(ci, Vector2(cx, g))
			var dark := kayra.duplicate()
			dark["body_color"] = Color(0.12, 0.1, 0.12)
			dark["armor"] = 2
			_person(ci, Vector2(cx, g - 20), 2.6, dark, {"face": 1.0, "sit": true})
			_person(ci, Vector2(r.position.x + 230, g), 1.6, UMAY, {"face": -1.0})
		_:
			_sky(ci, r, NIGHT, t, true)
			_hills(ci, r, Color(0.09, 0.09, 0.13), Color(0.05, 0.05, 0.07))


# ---------------------------------------------------------------- yardımcılar

static func _sky(ci: CanvasItem, r: Rect2, cols: Array, t: float, stars: bool) -> void:
	var n: int = 20
	var h: float = r.size.y / n
	for i in n:
		ci.draw_rect(Rect2(r.position.x, r.position.y + i * h, r.size.x, h + 1), Color(cols[0]).lerp(cols[1], float(i) / (n - 1)))
	if stars:
		for i in 50:
			var p := Vector2(r.position.x + fmod(i * 397.0, r.size.x), r.position.y + fmod(i * 173.0, r.size.y * 0.55))
			ci.draw_circle(p, 1.6, Color(1, 1, 1, 0.35 + 0.35 * sin(t * 1.5 + i)))
		ci.draw_circle(r.position + Vector2(r.size.x * 0.82, r.size.y * 0.18), 46, Color(0.95, 0.92, 0.8, 0.9))


static func _hills(ci: CanvasItem, r: Rect2, far_col: Color, near_col: Color) -> void:
	var far := PackedVector2Array()
	var near := PackedVector2Array()
	var y0: float = r.position.y + r.size.y * 0.72
	var y1: float = r.position.y + r.size.y * 0.84
	for x in range(0, int(r.size.x) + 1, 60):
		far.append(Vector2(r.position.x + x, y0 - 40 * sin(x * 0.004) - 18 * sin(x * 0.013)))
	far.append(r.end)
	far.append(Vector2(r.position.x, r.end.y))
	for x in range(0, int(r.size.x) + 1, 60):
		near.append(Vector2(r.position.x + x, y1 - 14 * sin(x * 0.006 + 1.0)))
	near.append(r.end)
	near.append(Vector2(r.position.x, r.end.y))
	ci.draw_colored_polygon(far, far_col)
	ci.draw_colored_polygon(near, near_col)


static func _person(ci: CanvasItem, feet: Vector2, s: float, look: Dictionary, opt: Dictionary) -> void:
	var face: float = opt.get("face", 1.0)
	var kneel: bool = opt.get("kneel", false) or opt.get("sit", false)
	var lift: float = FighterArt.BODY_LIFT
	var hand_main := Vector2(face * 12, -6 - lift)
	var hand_free := Vector2(-face * 8, 4 - lift)
	var foot_b := Vector2(-face * 7, 40)
	var foot_f := Vector2(face * 8, 40)
	if kneel:
		foot_b = Vector2(-face * 14, 38)
		foot_f = Vector2(face * 12, 30)
		feet += Vector2(0, 10 * s)
	if opt.get("raise", false):
		hand_main = Vector2(face * 6, -40 - lift)
	if opt.get("bow", false) or opt.get("staff", false) or opt.get("drum", false):
		hand_free = Vector2(face * 10, -4 - lift)
	var center := feet - Vector2(0, 40 * s)
	var xf := Transform2D(0.0, Vector2.ONE * s, 0.0, center)
	var vx: Transform2D = xf * FighterArt.vis_xf()
	ci.draw_set_transform_matrix(vx)
	if opt.get("sword", false) or opt.get("raise", false):
		var dir := Vector2(face * 0.55, -1.0).normalized() if not opt.get("raise", false) else Vector2(0, -1)
		ci.draw_line(hand_main, hand_main + dir * 48, Color(0.85, 0.87, 0.92), 3.5)
		ci.draw_line(hand_main + Vector2(-5, 2), hand_main + Vector2(5, -2), Color(0.8, 0.65, 0.3), 3.0)
	if opt.get("staff", false):
		ci.draw_line(hand_free + Vector2(0, -26), hand_free + Vector2(0, 50), Color(0.45, 0.32, 0.2), 3.0)
	if opt.get("bow", false):
		ci.draw_arc(hand_free + Vector2(face * 4, 0), 16, PI * 0.5 + (0.0 if face > 0 else PI), PI * 1.5 + (0.0 if face > 0 else PI), 12, Color(0.55, 0.38, 0.2), 2.5)
	ci.draw_set_transform_matrix(Transform2D.IDENTITY)
	FighterArt.draw_fighter(ci, {"face": face, "foot_back": foot_b, "foot_front": foot_f,
		"hand_main": hand_main, "hand_free": hand_free, "down": false, "xf": xf},
		{"body_color": look["body_color"], "accent": look["accent"], "headgear": look.get("headgear", -1),
		"armor": look.get("armor", 0)})
	if opt.get("drum", false):
		ci.draw_set_transform_matrix(vx)
		ci.draw_circle(hand_free + Vector2(face * 8, 0), 11, Color(0.75, 0.62, 0.4))
		ci.draw_arc(hand_free + Vector2(face * 8, 0), 11, 0, TAU, 16, Color(0.4, 0.25, 0.15), 2.0)
	ci.draw_set_transform_matrix(Transform2D.IDENTITY)


static func _yurt(ci: CanvasItem, base: Vector2, s: float, col: Color, burning: bool, t: float) -> void:
	var w: float = 90 * s
	var h: float = 60 * s
	ci.draw_rect(Rect2(base.x - w * 0.5, base.y - h, w, h), col)
	ci.draw_colored_polygon(PackedVector2Array([base + Vector2(-w * 0.58, -h), base + Vector2(0, -h - 45 * s),
		base + Vector2(w * 0.58, -h)]), col.darkened(0.15))
	ci.draw_rect(Rect2(base.x - 12 * s, base.y - 34 * s, 24 * s, 34 * s), col.darkened(0.55))
	ci.draw_line(base + Vector2(-w * 0.5, -h * 0.55), base + Vector2(w * 0.5, -h * 0.55), Color(0.6, 0.2, 0.15, 0.7), 4 * s)
	if burning:
		_fire(ci, base + Vector2(0, -h - 20 * s), 1.3 * s, t)
		_fire(ci, base + Vector2(-w * 0.3, -h * 0.5), 0.8 * s, t + 0.7)


static func _fire(ci: CanvasItem, p: Vector2, s: float, t: float) -> void:
	ci.draw_circle(p + Vector2(0, -10 * s), 60 * s, Color(1.0, 0.5, 0.15, 0.12))
	for i in 5:
		var k: float = float(i) / 4.0
		var fl: float = sin(t * 9.0 + i * 1.7) * 6 * s
		var hgt: float = (60 - i * 9) * s + fl
		var w: float = (26 - i * 4) * s
		var col := Color(1.0, 0.85, 0.3).lerp(Color(0.95, 0.25, 0.08), 1.0 - k)
		ci.draw_colored_polygon(PackedVector2Array([p + Vector2(-w, 0), p + Vector2(fl * 0.4, -hgt), p + Vector2(w, 0)]), col)
	ci.draw_line(p + Vector2(-24 * s, 4 * s), p + Vector2(24 * s, -2 * s), Color(0.3, 0.2, 0.12), 6 * s)


static func _tug(ci: CanvasItem, base: Vector2, col: Color, t: float) -> void:
	ci.draw_line(base, base + Vector2(0, -200), Color(0.35, 0.25, 0.15), 4.0)
	ci.draw_circle(base + Vector2(0, -204), 6, Color(0.9, 0.8, 0.4))
	var wave: float = sin(t * 2.0) * 6.0
	ci.draw_colored_polygon(PackedVector2Array([base + Vector2(2, -196), base + Vector2(70, -186 + wave),
		base + Vector2(60, -160 + wave), base + Vector2(2, -150)]), col)
	for i in 4:
		ci.draw_line(base + Vector2(0, -194), base + Vector2(-10 + i * 7, -150 + wave * 0.5), Color(0.2, 0.15, 0.1), 2.0)


static func _horse(ci: CanvasItem, p: Vector2, s: float, t: float) -> void:
	var c := Color(0.45, 0.3, 0.2)
	var b: float = sin(t * 2.0) * 2.0
	ci.draw_rect(Rect2(p.x - 50 * s, p.y - 70 * s + b, 100 * s, 36 * s), c)
	ci.draw_colored_polygon(PackedVector2Array([p + Vector2(40 * s, -66 * s + b), p + Vector2(78 * s, -104 * s + b),
		p + Vector2(92 * s, -96 * s + b), p + Vector2(58 * s, -50 * s + b)]), c)
	for x in [-42, -28, 30, 44]:
		ci.draw_line(p + Vector2(x * s, -36 * s + b), p + Vector2(x * s, 0), c.darkened(0.2), 7 * s)
	ci.draw_line(p + Vector2(-50 * s, -66 * s + b), p + Vector2(-70 * s, -30 * s + b), Color(0.2, 0.12, 0.08), 6 * s)


static func _drum(ci: CanvasItem, c: Vector2, w: float, col: Color) -> void:
	ci.draw_rect(Rect2(c.x - w * 0.5, c.y, w, 80), col.darkened(0.3))
	ci.draw_set_transform(c, 0.0, Vector2(1.0, 0.18))
	ci.draw_circle(Vector2.ZERO, w * 0.5, Color(0.85, 0.75, 0.55))
	ci.draw_arc(Vector2.ZERO, w * 0.5, 0, TAU, 48, col, 10.0)
	ci.draw_arc(Vector2.ZERO, w * 0.3, 0, TAU, 32, Color(0.6, 0.2, 0.12, 0.6), 6.0)
	ci.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


static func _pusat(ci: CanvasItem, p: Vector2, ang: float, s: float, glow: float, marks: int) -> void:
	ci.draw_set_transform(p, ang, Vector2.ONE * s)
	ci.draw_circle(Vector2(0, -20), 60, Color(1.0, 0.85, 0.4, 0.15 * glow))
	ci.draw_rect(Rect2(-4, -90, 8, 100), Color(0.75, 0.75, 0.78))
	ci.draw_colored_polygon(PackedVector2Array([Vector2(-4, -90), Vector2(0, -102), Vector2(4, -90)]), Color(0.8, 0.8, 0.84))
	ci.draw_rect(Rect2(-18, 8, 36, 6), Color(0.7, 0.55, 0.25))
	ci.draw_rect(Rect2(-3, 14, 6, 24), Color(0.35, 0.22, 0.12))
	for i in marks:
		ci.draw_line(Vector2(-2, -80 + i * 11), Vector2(2, -76 + i * 11), Color(1.0, 0.85, 0.4, 0.4 + 0.6 * glow), 2.0)
	ci.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


static func _armor(ci: CanvasItem, p: Vector2, s: float) -> void:
	ci.draw_set_transform(p, 0.0, Vector2.ONE * s)
	ci.draw_rect(Rect2(-24, -30, 48, 54), Color(0.2, 0.2, 0.24))
	for row in 5:
		for col in 4:
			ci.draw_circle(Vector2(-16 + col * 11 + (row % 2) * 5, -24 + row * 10), 5, Color(0.35, 0.35, 0.4))
	ci.draw_circle(Vector2(0, -6), 7, Color(0.75, 0.16, 0.1))
	ci.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


static func _tamga(ci: CanvasItem, p: Vector2, s: float, col: Color) -> void:
	ci.draw_arc(p, s, PI * 0.2, PI * 1.8, 16, col, 4.0)
	ci.draw_line(p + Vector2(0, -s), p + Vector2(0, s * 1.4), col, 4.0)


static func _interior(ci: CanvasItem, r: Rect2) -> void:
	var c: Vector2 = r.get_center()
	ci.draw_rect(r, Color(0.16, 0.1, 0.08))
	for i in 12:
		var a: float = PI + PI * float(i) / 11.0
		ci.draw_line(Vector2(c.x, r.position.y + 20), Vector2(c.x + cos(a) * r.size.x * 0.6, r.position.y + r.size.y * 0.5 - sin(a) * 40),
			Color(0.35, 0.22, 0.12), 6.0)
	ci.draw_rect(Rect2(r.position.x, r.position.y + r.size.y * 0.82, r.size.x, r.size.y * 0.18), Color(0.45, 0.15, 0.12))
	_fire(ci, Vector2(c.x, r.position.y + r.size.y * 0.86), 0.7, 0.0)


static func _ashes(ci: CanvasItem, p: Vector2) -> void:
	for i in 6:
		ci.draw_line(p + Vector2(-30 + i * 12, 0), p + Vector2(-20 + i * 8, -14), Color(0.15, 0.13, 0.12), 6.0)
	ci.draw_circle(p, 8, Color(0.3, 0.28, 0.27))


static func _chain(ci: CanvasItem, p: Vector2) -> void:
	for i in 5:
		ci.draw_arc(p + Vector2(i * 18, (i % 2) * 4), 9, 0, TAU, 12, Color(0.5, 0.5, 0.52), 3.0)
	ci.draw_line(p + Vector2(88, 0), p + Vector2(110, -10), Color(0.5, 0.5, 0.52), 3.0)


static func _wolf(ci: CanvasItem, p: Vector2, s: float, t: float) -> void:
	var c := Color(0.3, 0.32, 0.36)
	var b: float = sin(t * 1.5) * 2.0
	ci.draw_colored_polygon(PackedVector2Array([p + Vector2(-60, -10) * s, p + Vector2(40, -16) * s, p + Vector2(50, 10) * s,
		p + Vector2(-56, 14) * s]), c)
	ci.draw_colored_polygon(PackedVector2Array([p + Vector2(36, -18) * s, p + Vector2(70, -40 + b) * s, p + Vector2(96, -30 + b) * s,
		p + Vector2(70, -14 + b) * s, p + Vector2(50, 4) * s]), c)
	ci.draw_colored_polygon(PackedVector2Array([p + Vector2(68, -38 + b) * s, p + Vector2(74, -56 + b) * s, p + Vector2(80, -38 + b) * s]), c)
	for x in [-48, -34, 30, 42]:
		ci.draw_line(p + Vector2(x, 10) * s, p + Vector2(x, 44) * s, c.darkened(0.2), 6 * s)
	ci.draw_line(p + Vector2(-58, -4) * s, p + Vector2(-90, 14 + b) * s, c, 8 * s)
	ci.draw_circle(p + Vector2(82, -32 + b) * s, 2.5 * s, Color(1.0, 0.8, 0.3))


static func _mist(ci: CanvasItem, r: Rect2, t: float) -> void:
	for i in 6:
		var x: float = fmod(i * 360.0 + t * 20.0, r.size.x + 400) - 200
		ci.draw_circle(Vector2(r.position.x + x, r.position.y + r.size.y * (0.7 + 0.04 * (i % 3))), 160, Color(1, 1, 1, 0.08))


static func _clouds(ci: CanvasItem, r: Rect2, t: float) -> void:
	for i in 8:
		var x: float = fmod(i * 270.0 + t * 15.0, r.size.x + 300) - 150
		var y: float = r.position.y + r.size.y * (0.8 + 0.05 * (i % 3))
		for k in 3:
			ci.draw_circle(Vector2(r.position.x + x + k * 60, y - (k % 2) * 20), 70, Color(0.95, 0.85, 0.85, 0.35))


static func _smoke(ci: CanvasItem, p: Vector2, s: float, t: float) -> void:
	for i in 10:
		var a: float = t * 0.6 + i * 0.63
		var q := p + Vector2(cos(a) * 90, sin(a * 1.3) * 50) * s
		ci.draw_circle(q, (50 + 15 * sin(t + i)) * s, Color(0.05, 0.03, 0.06, 0.35))


static func _cage(ci: CanvasItem, p: Vector2, look: Dictionary) -> void:
	_person(ci, p + Vector2(0, 70), 1.6, look, {"face": -1.0})
	ci.draw_rect(Rect2(p.x - 60, p.y - 90, 120, 170), Color(0.25, 0.25, 0.28), false, 5.0)
	for i in 5:
		ci.draw_line(Vector2(p.x - 60 + i * 30, p.y - 90), Vector2(p.x - 60 + i * 30, p.y + 80), Color(0.3, 0.3, 0.33), 4.0)


static func _throne(ci: CanvasItem, p: Vector2) -> void:
	ci.draw_rect(Rect2(p.x - 90, p.y - 230, 180, 230), Color(0.15, 0.1, 0.1))
	ci.draw_rect(Rect2(p.x - 110, p.y - 60, 220, 60), Color(0.2, 0.12, 0.1))
	ci.draw_colored_polygon(PackedVector2Array([Vector2(p.x - 90, p.y - 230), Vector2(p.x, p.y - 290), Vector2(p.x + 90, p.y - 230)]),
		Color(0.4, 0.08, 0.06))


static func _kopuz(ci: CanvasItem, p: Vector2) -> void:
	ci.draw_circle(p, 18, Color(0.55, 0.35, 0.2))
	ci.draw_line(p, p + Vector2(50, -50), Color(0.45, 0.3, 0.18), 5.0)
