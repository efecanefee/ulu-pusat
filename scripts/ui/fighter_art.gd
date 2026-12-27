extends RefCounted

const _SwordPaint := preload("res://scripts/combat/sword_paint.gd")
## Savaşçının geçici çizimi: baş, gövde, iki kol, iki bacak (yalnızca görünüş).
## Fizik tek gövdedir (40x80 dikdörtgen); kol ve bacaklar bu kutunun içinde çizilir ve
## ters kinematik (iki kemik) ile istenen el/ayak noktasına uzanır. Aşama 9'da gerçek çizimler gelecek.
##
## pose sözlüğü (gövdenin yerel koordinatlarında, y aşağı):
##   face: +1 sağa / -1 sola bakar   foot_back, foot_front: ayak noktaları
##   hand_main: kılıcı tutan el   hand_free: boştaki el   down: yere yığıldı mı
## look sözlüğü: body_color, accent, headgear (-1 = başlık yok), skin

const TribeArt := preload("res://scripts/ui/tribe_art.gd")
const FighterSprites := preload("res://scripts/character/fighter_sprites.gd")

## Gövde ve baş bu kadar yukarıda çizilir; bacaklar o kadar uzar (ayaklar yine kutunun altında).
const BODY_LIFT := 10.0
const HIP_Y := 10.0 - BODY_LIFT
const SHOULDER_Y := -13.0 - BODY_LIFT
const SHOULDER_X := 2.0    # yandan görünüş: iki omuz gövdenin ortasında, biri öne biri arkaya az kaymış
const LEG_LEN := 21.0      # üst ve alt bacak
const ARM_LEN := 16.0      # üst kol ve ön kol
const LIMB_W := 7.0
## Başın merkezi (yükseltilmiş). HEAD_C0: gövde çiziminin kendi (yükseltilmemiş) koordinatında.
const HEAD_C0 := Vector2(0, -32)
const HEAD_C := Vector2(0, -32 - BODY_LIFT)
const HEAD_R := 11.0
const DEFAULT_SKIN := Color(0.92, 0.76, 0.60)
## Çizim büyütmesi: figür fizik kutusundan (40x80) büyük çizilir; ayaklar kutunun altında kalır,
## baş kutunun üstüne taşar. Fizik değişmez.
const VIS_SCALE := 1.3
const FOOT_Y := 40.0
## draw_fighter sırasında kol/bacak resimlerinin dönüşümü.
static var _cur_xf: Transform2D = Transform2D.IDENTITY
## Çizilen savaşçının zırhı (kol/bacak zırhı için _leg/_arm okur).
static var _cur_armor: int = 0


## Çizim uzayındaki (ölçeksiz) noktayı gövdenin gerçek yerel koordinatına çevirir.
static func vis(p: Vector2) -> Vector2:
	return Vector2(p.x * VIS_SCALE, FOOT_Y + (p.y - FOOT_Y) * VIS_SCALE)


## vis'in tersi.
static func unvis(p: Vector2) -> Vector2:
	return Vector2(p.x / VIS_SCALE, FOOT_Y + (p.y - FOOT_Y) / VIS_SCALE)


static func vis_xf() -> Transform2D:
	return Transform2D(0.0, Vector2.ONE * VIS_SCALE, 0.0, Vector2(0.0, FOOT_Y - FOOT_Y * VIS_SCALE))


## İki kemikli uzanma: [eklem (diz/dirsek), uç] döndürür. bend: eklemin hangi yöne kıvrılacağı.
static func ik(root: Vector2, target: Vector2, l1: float, l2: float, bend: Vector2) -> Array[Vector2]:
	var to: Vector2 = target - root
	var d: float = clampf(to.length(), 0.001, l1 + l2 - 0.001)
	var along: Vector2 = to.normalized() if to.length() > 0.001 else Vector2.DOWN
	var x: float = (l1 * l1 - l2 * l2 + d * d) / (2.0 * d)
	var hgt: float = sqrt(maxf(l1 * l1 - x * x, 0.0))
	var perp := Vector2(-along.y, along.x)
	if perp.dot(bend) < 0.0:
		perp = -perp
	var joint: Vector2 = root + along * x + perp * hgt
	return [joint, root + along * d]


static func draw_fighter(ci: CanvasItem, pose: Dictionary, look: Dictionary) -> void:
	var face: float = pose.get("face", 1.0)
	var body: Color = look.get("body_color", Color(0.3, 0.6, 0.9))
	var acc: Color = look.get("accent", Color(0.9, 0.75, 0.3))
	var skin: Color = look.get("skin", DEFAULT_SKIN)
	var headgear: int = look.get("headgear", -1)
	var down: bool = pose.get("down", false)
	var base: Transform2D = pose.get("xf", Transform2D.IDENTITY)
	var drawn: Transform2D = base * vis_xf()
	_cur_xf = drawn
	ci.draw_set_transform_matrix(drawn)
	var cloth: Color = body.darkened(0.25)
	var cloth_back: Color = body.darkened(0.45)
	var boot := Color(0.17, 0.13, 0.11)

	var hip_back := Vector2(-face * 4.0, HIP_Y)
	var hip_front := Vector2(face * 4.0, HIP_Y)
	var sh_free := Vector2(-face * SHOULDER_X, SHOULDER_Y)
	var sh_main := Vector2(face * SHOULDER_X, SHOULDER_Y)
	var knee_dir := Vector2(face, 0.0)

	var limbs: bool = not pose.get("no_limbs", false)
	_cur_armor = int(look.get("armor", 0))
	var sp: Dictionary = FighterSprites.get_set(String(look.get("sprite_id", "")))
	var tint: Color = look.get("sprite_tint", Color.WHITE)
	var back_tint: Color = tint * Color(0.75, 0.75, 0.75)
	FighterSprites.gear_tint = tint
	# Gövde ve baş BODY_LIFT kadar yukarıda çizilir (uzun bacaklar için).
	var up: Transform2D = drawn * Transform2D(0.0, Vector2(0.0, -BODY_LIFT))
	# Arkadaki bacak ve boştaki kol (koyu, gövdenin arkasında). Öndeki bacak da gövdenin arkasında:
	# uyluk beline kadar çıkıp karnı örtmesin, bel, kemer ve etek görünsün (Efecan, 2.2).
	if limbs:
		_leg(ci, hip_back, pose.get("foot_back", Vector2(-7, 40)), knee_dir, cloth_back, boot, sp, face, back_tint)
		_leg(ci, hip_front, pose.get("foot_front", Vector2(7, 40)), knee_dir, cloth, boot, sp, face, tint)
	if limbs:
		_arm(ci, sh_free, pose.get("hand_free", Vector2(-face * 8, 4 - BODY_LIFT)), Vector2(-face * 0.3, 1.0), cloth_back, skin, sp, face, back_tint)

	# Gövde.
	ci.draw_set_transform_matrix(up)
	if not sp.is_empty():
		FighterSprites.gear_tint = tint
		FighterSprites.living = {"breath": float(pose.get("breath", 0.0)), "sway": pose.get("sway", Vector2.ZERO)}
		FighterSprites.draw_body(ci, up, sp, face, HEAD_C0, look.get("sprite_tint", Color.WHITE), down, _cur_armor)
		FighterSprites.draw_gear(ci, up, sp, face, HEAD_C0, _cur_armor, int(look.get("helmet", -1)), down)
		FighterSprites.living = {}
	else:
		_draw_code_body(ci, look, face, body, acc, skin, headgear, down, up)
	ci.draw_set_transform_matrix(drawn)

	# Kılıç kolu.
	if not limbs:
		ci.draw_set_transform_matrix(base)
		return
	_arm(ci, sh_main, pose.get("hand_main", Vector2(face * 12, -6 - BODY_LIFT)), Vector2(face * 0.2, 1.0), cloth, skin, sp, face, tint)
	ci.draw_set_transform_matrix(base)



## Kodla çizilen gövde ve baş (boyalı resim yoksa).
static func _draw_code_body(ci: CanvasItem, look: Dictionary, face: float, body: Color, acc: Color, skin: Color,
		headgear: int, down: bool, up: Transform2D) -> void:
	# Omuzlar geniş, bel hafif dar gövde; ışık önden-yukarıdan gelir.
	var torso_poly := PackedVector2Array([Vector2(-15, -14), Vector2(-12, -18), Vector2(12, -18), Vector2(15, -14),
		Vector2(13, 12), Vector2(-13, 12)])
	ci.draw_colored_polygon(torso_poly, body)
	ci.draw_colored_polygon(PackedVector2Array([Vector2(-face * 15, -14), Vector2(-face * 12, -18), Vector2(-face * 5, -18),
		Vector2(-face * 6, 12), Vector2(-face * 13, 12)]), body.darkened(0.22))  # arka yan gölge
	ci.draw_colored_polygon(PackedVector2Array([Vector2(-12, -18), Vector2(12, -18), Vector2(14, -13), Vector2(-14, -13)]),
		body.lightened(0.28))
	ci.draw_line(Vector2(face * 2, -10), Vector2(face * 2, 6), body.darkened(0.3), 1.2)  # kaftan yakası
	ci.draw_line(Vector2(face * 2, -16), Vector2(face * 8, -10), body.darkened(0.3), 1.2)
	ci.draw_polyline(torso_poly + PackedVector2Array([torso_poly[0]]), body.darkened(0.55), 2.0)
	match int(look.get("armor", 0)):
		1:  # Hafif deri zırh: kahverengi yelek ve çapraz kayışlar.
			var leather := Color(0.55, 0.38, 0.22)
			ci.draw_rect(Rect2(-13, -15, 26, 21), leather)
			ci.draw_line(Vector2(-13, -15), Vector2(13, 6), leather.darkened(0.4), 2.0)
			ci.draw_line(Vector2(13, -15), Vector2(-13, 6), leather.darkened(0.4), 2.0)
		2:  # Ağır pullu zırh: sıra sıra metal pullar.
			var scale_col := Color(0.62, 0.6, 0.58)
			for row in 5:
				for col in 4:
					var c := Vector2(-10 + col * 6.5 + (row % 2) * 3, -13 + row * 4.5)
					ci.draw_circle(c, 3.2, scale_col)
					ci.draw_arc(c, 3.2, 0.0, PI, 6, scale_col.darkened(0.45), 1.0)
	ci.draw_rect(Rect2(-14, 6, 28, 4), acc.darkened(0.3))  # kemer
	if headgear >= 0:
		ci.draw_line(Vector2(-14, -15), Vector2(14, 5), acc, 4.0)  # kavim kuşağı

	# Saç ve sakal (look: "hair" 0 yok/1 kısa/2 uzun/3 örgü, "hair_color", "beard" 0/1 bıyık/2 sakal, "beard_color").
	var hair: int = int(look.get("hair", 1))
	var hair_col: Color = look.get("hair_color", Color(0.12, 0.09, 0.07))
	var sway: float = sin(Time.get_ticks_msec() * 0.003) * 1.2
	if hair == 2:  # uzun saç: başın arkasından omuzların altına iner (başın arkasında kalır)
		var hp := PackedVector2Array([HEAD_C0 + Vector2(-face * 2, -11), HEAD_C0 + Vector2(-face * 11, -6),
			HEAD_C0 + Vector2(-face * 14, 6), Vector2(-face * (15 + sway), -2), Vector2(-face * (11 + sway), 2),
			Vector2(-face * 5, -6), HEAD_C0 + Vector2(-face * 2, 4)])
		ci.draw_colored_polygon(hp, hair_col)
		ci.draw_polyline(hp + PackedVector2Array([hp[0]]), hair_col.darkened(0.45), 1.2)
		ci.draw_line(HEAD_C0 + Vector2(-face * 9, -2), Vector2(-face * (12 + sway), -3), hair_col.lightened(0.2), 1.0)
	elif hair == 3:  # örgü: başın arkasından sallanan tek örgü
		var prev := HEAD_C0 + Vector2(-face * 9, 2)
		for i in 5:
			var q := HEAD_C0 + Vector2(-face * (11 + i * 1.2 + sway * i * 0.4), 6 + i * 5.0)
			ci.draw_circle(q, 3.0 - i * 0.25, hair_col)
			ci.draw_arc(q, 3.0 - i * 0.25, 0.0, TAU, 8, hair_col.darkened(0.45), 1.0)
			prev = q
		ci.draw_line(prev + Vector2(-2, 3), prev + Vector2(2, 3), acc, 2.0)  # örgü bağı

	# Baş.
	ci.draw_rect(Rect2(-3.5, -20, 7, 5), skin.darkened(0.2))  # boyun
	ci.draw_circle(HEAD_C0, HEAD_R + 1.0, skin.darkened(0.55))
	ci.draw_circle(HEAD_C0, HEAD_R, skin)
	# Başın arka yarısında yumuşak gölge, yüzde burun ve kulak.
	ci.draw_arc(HEAD_C0 + Vector2(face * 1.5, 0), HEAD_R - 2.5, PI * 0.5 + (0.0 if face > 0 else PI),
		PI * 1.5 + (0.0 if face > 0 else PI), 10, skin.darkened(0.14), 4.0)
	ci.draw_colored_polygon(PackedVector2Array([HEAD_C0 + Vector2(face * 10.5, -2), HEAD_C0 + Vector2(face * 13.5, 2.5),
		HEAD_C0 + Vector2(face * 10.5, 3.5)]), skin.darkened(0.06))
	ci.draw_circle(HEAD_C0 + Vector2(-face * 2.5, 1.5), 2.4, skin.darkened(0.2))
	ci.draw_line(HEAD_C0 + Vector2(face * 5, 6.5), HEAD_C0 + Vector2(face * 8.5, 6), skin.darkened(0.45), 1.2)
	if hair >= 1:  # saç tepesi ve kâkül (başlık varsa üstü kapanır)
		ci.draw_arc(HEAD_C0 + Vector2(-face * 0.5, 0.5), HEAD_R - 1.0, PI * 1.02, TAU * 0.99, 14, hair_col, 5.0)
		ci.draw_colored_polygon(PackedVector2Array([HEAD_C0 + Vector2(-face * 10, -3), HEAD_C0 + Vector2(-face * 11, 5),
			HEAD_C0 + Vector2(-face * 6, 1), HEAD_C0 + Vector2(-face * 4, -8)]), hair_col)
		if hair == 2:  # yüzün yanına düşen tutam
			ci.draw_line(HEAD_C0 + Vector2(face * 4, -10), HEAD_C0 + Vector2(face * 3, 4), hair_col, 2.5)
	var beard: int = int(look.get("beard", 0))
	var beard_col: Color = look.get("beard_color", hair_col)
	if beard == 1:  # bıyık: iki yana sarkan
		ci.draw_polyline(PackedVector2Array([HEAD_C0 + Vector2(face * 2, 7.5), HEAD_C0 + Vector2(face * 7, 4.5),
			HEAD_C0 + Vector2(face * 11, 8)]), beard_col, 2.2)
	elif beard == 2:  # sakal
		ci.draw_colored_polygon(PackedVector2Array([HEAD_C0 + Vector2(-face * 3, 3), HEAD_C0 + Vector2(face * 2, 5),
			HEAD_C0 + Vector2(face * 7, 4.5), HEAD_C0 + Vector2(face * 11, 6), HEAD_C0 + Vector2(face * 7, 15),
			HEAD_C0 + Vector2(face * 1, 15), HEAD_C0 + Vector2(-face * 3, 9)]), beard_col)
	if headgear >= 0:
		# Başlıklar 40 px'lik eski kutuya göre çizildi: başa oturacak şekilde daralt.
		ci.draw_set_transform_matrix(up * Transform2D(0.0, Vector2(0.6, 0.7), 0.0, Vector2(0, -11)))
		TribeArt.draw_gear(ci, Vector2(20, 40), face, headgear, acc, body, false)
		ci.draw_set_transform_matrix(up)
	var eye := Vector2(face * 5.0, -29.0)
	var ink := Color(0.05, 0.05, 0.08)
	if down:
		ci.draw_line(eye + Vector2(-4, -4), eye + Vector2(4, 4), ink, 2.2)
		ci.draw_line(eye + Vector2(-4, 4), eye + Vector2(4, -4), ink, 2.2)
	else:
		ci.draw_circle(eye, 2.6, Color(0.95, 0.93, 0.88))
		ci.draw_circle(eye + Vector2(face * 0.8, 0.2), 1.7, ink)
		ci.draw_line(eye + Vector2(-face * 3, -4.2), eye + Vector2(face * 3, -3.4), ink, 1.6)  # kaş


static func _leg(ci: CanvasItem, hip: Vector2, foot: Vector2, bend: Vector2, col: Color, boot: Color,
		sp: Dictionary = {}, face: float = 1.0, tint: Color = Color.WHITE) -> void:
	var j: Array[Vector2] = ik(hip, foot, LEG_LEN, LEG_LEN, bend)
	if not sp.is_empty():
		var xf: Transform2D = _cur_xf
		FighterSprites.draw_limb(ci, xf, FighterSprites.worn("thigh", sp["thigh"], _cur_armor), hip, j[0], face, false, tint,
			FighterSprites.worn_wmul("thigh", sp["thigh"], _cur_armor))
		FighterSprites.gear_tint = tint
		FighterSprites.draw_limb_gear(ci, xf, "thigh", hip, j[0], _cur_armor, face)
		FighterSprites.draw_limb(ci, xf, FighterSprites.worn("shin", sp["shin"], _cur_armor), j[0], j[1], face, true,
			tint, FighterSprites.worn_wmul("shin", sp["shin"], _cur_armor))
		FighterSprites.draw_limb_gear(ci, xf, "shin", j[0], j[1], _cur_armor, face)
		return
	_limb_ink(ci, [hip, j[0], j[1]], col, LIMB_W, 4.5)
	ci.draw_line(hip, j[0], col, LIMB_W)
	ci.draw_line(j[0], j[1], col, LIMB_W - 1.0)
	ci.draw_circle(j[0], (LIMB_W - 1.0) * 0.5, col)
	ci.draw_circle(hip, LIMB_W * 0.5, col)
	ci.draw_circle(j[1], 4.5, boot)


static func _arm(ci: CanvasItem, shoulder: Vector2, hand: Vector2, bend: Vector2, col: Color, skin: Color,
		sp: Dictionary = {}, face: float = 1.0, tint: Color = Color.WHITE) -> void:
	var j: Array[Vector2] = ik(shoulder, hand, ARM_LEN, ARM_LEN, bend)
	if not sp.is_empty():
		FighterSprites.draw_limb(ci, _cur_xf, FighterSprites.worn("upper_arm", sp["upper_arm"], _cur_armor), shoulder, j[0], face,
			false, tint, FighterSprites.worn_wmul("upper_arm", sp["upper_arm"], _cur_armor))
		FighterSprites.gear_tint = tint
		FighterSprites.draw_limb_gear(ci, _cur_xf, "upper_arm", shoulder, j[0], _cur_armor, face)
		FighterSprites.draw_limb(ci, _cur_xf, FighterSprites.worn("forearm", sp["forearm"], _cur_armor), j[0], j[1], face,
			true, tint, FighterSprites.worn_wmul("forearm", sp["forearm"], _cur_armor))
		FighterSprites.draw_limb_gear(ci, _cur_xf, "forearm", j[0], j[1], _cur_armor, face)
		return
	_limb_ink(ci, [shoulder, j[0], j[1]], col, LIMB_W - 1.0, 3.5)
	ci.draw_line(shoulder, j[0], col, LIMB_W - 1.0)
	ci.draw_line(j[0], j[1], col, LIMB_W - 2.0)
	ci.draw_circle(j[0], (LIMB_W - 2.0) * 0.5, col)
	ci.draw_circle(shoulder, (LIMB_W - 1.0) * 0.5, col)
	ci.draw_circle(j[1], 3.5, skin)


## Uzvun arkasına koyu kenar çizgisi (Aşama 9).
static func _limb_ink(ci: CanvasItem, pts: Array, col: Color, w: float, end_r: float) -> void:
	var ink: Color = col.darkened(0.6)
	ci.draw_line(pts[0], pts[1], ink, w + 2.4)
	ci.draw_line(pts[1], pts[2], ink, w + 1.4)
	ci.draw_circle(pts[1], w * 0.5 + 1.0, ink)
	ci.draw_circle(pts[2], end_r + 1.2, ink)


## Seçim ekranı için dik duran figür (kılıcı önde tutar).
## Büyük çizildiğinden kontur ekranda ~1.5 piksele indirilir (kalın siyah kenar "kesik parça" gibi duruyordu).
## Menü duruşları (kavim seçimi her boya kendi duruşunu verir):
## [ön el, arka el, arka ayak, ön ayak, kılıç yönü]. 0 = teçhizat ekranındaki varsayılan duruş.
const MENU_POSES := [
	[Vector2(15, -4), Vector2(16, 0), Vector2(-13, 40), Vector2(12, 40), Vector2(0.56, -0.83)],   # 0 kılıç önde, yukarı
	[Vector2(14, 4), Vector2(15, 2), Vector2(-15, 40), Vector2(14, 40), Vector2(0.55, 0.83)],    # 1 kılıç aşağıda, sakin bekleyiş
	[Vector2(13, -2), Vector2(9, 1), Vector2(-17, 40), Vector2(15, 40), Vector2(0.42, -0.91)],  # 2 iki elle tutuş, geniş duruş
	[Vector2(17, -10), Vector2(15, -3), Vector2(-18, 40), Vector2(16, 40), Vector2(0.94, -0.33)],  # 3 kılıç ileri uzanmış, saldırıya hazır
	[Vector2(12, 0), Vector2(15, 3), Vector2(-11, 40), Vector2(10, 40), Vector2(0.17, -0.98)],   # 4 kılıç dik, selam
]


static func draw_figure(ci: CanvasItem, center: Vector2, scale_f: float, headgear: int, acc: Color, body_color: Color,
		armor: int = 0, hilt: int = 0, sprite_id: String = "", helmet: int = -1, pose_id: int = 0) -> void:
	ci.draw_set_transform(center, 0.0, Vector2.ONE * scale_f)
	FighterSprites.outline_mul = clampf(1.15 / (scale_f * VIS_SCALE), 0.1, 1.0)
	var mp: Array = MENU_POSES[clampi(pose_id, 0, MENU_POSES.size() - 1)]
	var hand: Vector2 = (mp[0] as Vector2) - Vector2(0, BODY_LIFT)
	var pose := {
		"face": 1.0, "foot_back": mp[2], "foot_front": mp[3],
		"hand_main": hand, "hand_free": (mp[1] as Vector2) - Vector2(0, BODY_LIFT), "down": false,
		"xf": Transform2D(0.0, Vector2.ONE * scale_f, 0.0, center),
	}
	# Kılıç, boyalı yumruğun içinden geçer: yumruk ön kol resminin ucunda, el noktasının biraz ötesindedir.
	var j: Array[Vector2] = ik(Vector2(SHOULDER_X, SHOULDER_Y), hand, ARM_LEN, ARM_LEN, Vector2(0.2, 1.0))
	var grip: Vector2 = hand + (hand - j[0]).normalized() * ARM_LEN * 0.16
	var sd: Vector2 = (mp[4] as Vector2).normalized()
	ci.draw_set_transform_matrix(Transform2D(0.0, Vector2.ONE * scale_f, 0.0, center) * vis_xf())
	draw_menu_sword(ci, grip + sd * 3.2, sd, 48.0, hilt)
	draw_fighter(ci, pose, {"body_color": body_color, "accent": acc, "headgear": headgear, "armor": armor,
		"sprite_id": sprite_id, "helmet": helmet})
	FighterSprites.outline_mul = 1.0
	ci.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


## Menüdeki kılıç: çelik ağız (iki yüzü farklı ışık alan, ortada oluk), altın balçak, deri sapı, topuz.
static func draw_menu_sword(ci: CanvasItem, grip: Vector2, dir_in: Vector2, length: float, hilt: int) -> void:
	if _SwordPaint.draw(ci, hilt, grip, dir_in, length, 1.2):
		return
	var dir: Vector2 = dir_in.normalized()
	var n := Vector2(-dir.y, dir.x)
	var base: Vector2 = grip + dir * 3.0
	var tip: Vector2 = grip + dir * length
	var shoulder: Vector2 = grip + dir * (length - 7.0)
	var hw := 2.3
	var ink := Color(0.06, 0.05, 0.05, 0.9)
	# Kontur.
	ci.draw_colored_polygon(PackedVector2Array([base + n * (hw + 0.6), shoulder + n * (hw * 0.8 + 0.6), tip + dir * 0.8,
		shoulder - n * (hw * 0.8 + 0.6), base - n * (hw + 0.6)]), ink)
	# Işık alan yüz ve gölgedeki yüz.
	var lit_a := Color(0.93, 0.95, 0.98)
	var lit_b := Color(0.62, 0.66, 0.72)
	var dark_a := Color(0.5, 0.53, 0.58)
	var dark_b := Color(0.26, 0.28, 0.32)
	ci.draw_polygon(PackedVector2Array([base + n * hw, shoulder + n * hw * 0.8, tip, base]),
		PackedColorArray([lit_b, lit_a, lit_a, lit_b]))
	ci.draw_polygon(PackedVector2Array([base, tip, shoulder - n * hw * 0.8, base - n * hw]),
		PackedColorArray([dark_b, dark_a, dark_a, dark_b]))
	# Yumuşak (kenar yumuşatmalı) kontur: çokgen kenarları tırtıklı görünmesin.
	ci.draw_polyline(PackedVector2Array([base + n * hw, shoulder + n * hw * 0.8, tip, shoulder - n * hw * 0.8, base - n * hw]),
		Color(0.08, 0.08, 0.1, 0.9), 0.5, true)
	# Oluk ve keskin kenar parıltısı.
	ci.draw_line(base + dir * 2.0, shoulder - dir * 4.0, Color(0.2, 0.22, 0.26, 0.8), 0.7)
	ci.draw_line(base + n * hw * 0.95 + dir * 2.0, shoulder + n * hw * 0.8, Color(1, 1, 1, 0.55), 0.45)
	# Balçak.
	var gold := Color(0.86, 0.66, 0.28) if hilt != 2 else Color(0.62, 0.63, 0.68)
	var gold_dark := gold.darkened(0.45)
	var gw: float = 4.6 if hilt == 2 else (3.4 if hilt == 1 else 3.9)
	ci.draw_line(grip + n * (gw + 0.6), grip - n * (gw + 0.6), ink, 3.6, true)
	ci.draw_line(grip + n * gw, grip - n * gw, gold_dark, 2.6, true)
	ci.draw_line(grip + n * gw + dir * 0.5, grip - n * gw + dir * 0.5, gold, 1.3, true)
	ci.draw_circle(grip + n * gw, 1.5, gold)
	ci.draw_circle(grip - n * gw, 1.5, gold)
	# Sap (deri sargı) ve topuz.
	var grip_end: Vector2 = grip - dir * 9.0
	var wrap := Color(0.36, 0.22, 0.12) if hilt != 1 else Color(0.22, 0.42, 0.36)
	ci.draw_line(grip - dir * 0.8, grip_end, ink, 3.6, true)
	ci.draw_line(grip - dir * 0.8, grip_end, wrap, 2.4, true)
	for i in 4:
		var q: Vector2 = grip - dir * (2.0 + i * 2.0)
		ci.draw_line(q + n * 1.2, q - n * 1.2 - dir * 0.8, wrap.darkened(0.4), 0.6)
	ci.draw_circle(grip_end - dir * 1.2, 2.6 if hilt == 2 else 2.0, ink)
	ci.draw_circle(grip_end - dir * 1.2, 2.0 if hilt == 2 else 1.5, gold)
	ci.draw_circle(grip_end - dir * 1.6 + n * 0.5, 0.6, Color(1, 0.95, 0.8, 0.8))
