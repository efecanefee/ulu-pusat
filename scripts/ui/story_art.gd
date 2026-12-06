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
const DREAM := [Color(0.1, 0.1, 0.22), Color(0.42, 0.42, 0.62)]
const ICE := [Color(0.03, 0.06, 0.12), Color(0.12, 0.2, 0.32)]
const DREAM_TINT := Color(0.62, 0.62, 0.9)
const WHITE_HAIR := Color(0.92, 0.92, 0.9)
const SHADOW_SKIN := Color(0.1, 0.09, 0.12)

# Kişilerin görünüşü.
const UMAY := {"body_color": Color(0.55, 0.2, 0.3), "accent": Color(0.95, 0.8, 0.4), "headgear": 4, "hair": 2,
	"hair_color": Color(0.1, 0.06, 0.05)}
const KUTLUG := {"body_color": Color(0.75, 0.74, 0.7), "accent": Color(0.4, 0.55, 0.75), "headgear": 1, "hair": 2,
	"hair_color": Color(0.9, 0.9, 0.88), "beard": 2, "beard_color": Color(0.92, 0.92, 0.9)}
const KAM := {"body_color": Color(0.2, 0.3, 0.5), "accent": Color(0.95, 0.85, 0.4), "headgear": 2}
const INAL := {"body_color": Color(0.35, 0.3, 0.22), "accent": Color(0.75, 0.6, 0.3), "headgear": 5, "hair": 1,
	"hair_color": Color(0.5, 0.48, 0.45), "beard": 2, "beard_color": Color(0.55, 0.53, 0.5)}
const TOLUN := {"body_color": Color(0.13, 0.12, 0.15), "accent": Color(0.75, 0.16, 0.1), "headgear": 3, "armor": 2, "hair": 2,
	"hair_color": Color(0.75, 0.75, 0.73), "beard": 2, "beard_color": Color(0.75, 0.75, 0.73)}
const RAIDER := {"body_color": Color(0.1, 0.08, 0.1), "accent": Color(0.6, 0.12, 0.08), "headgear": 3}
const KUNAY := {"body_color": Color(0.25, 0.4, 0.38), "accent": Color(0.85, 0.85, 0.9), "headgear": 1, "hair": 3,
	"hair_color": Color(0.35, 0.16, 0.08)}
const BEY := {"body_color": Color(0.3, 0.25, 0.2), "accent": Color(0.9, 0.75, 0.3), "headgear": 2, "hair": 3,
	"beard": 1}


static func draw_scene(ci: CanvasItem, id: String, r: Rect2, t: float, info: Dictionary) -> void:
	var kayra := {"body_color": info.get("tribe_body", Color(0.3, 0.6, 0.9)),
		"accent": info.get("tribe_acc", Color(0.9, 0.75, 0.3)), "headgear": int(info.get("tribe_headgear", 0)), "hair": 3,
		"hair_color": Color(0.1, 0.07, 0.05)}
	var neutral_kayra := {"body_color": Color(0.32, 0.4, 0.5), "accent": Color(0.8, 0.7, 0.45), "headgear": -1, "hair": 3,
		"hair_color": Color(0.1, 0.07, 0.05)}
	var g: float = r.position.y + r.size.y * 0.82  # yer çizgisi
	var cx: float = r.position.x + r.size.x * 0.5
	match id:
		"ozan":
			_sky(ci, r, NIGHT, t, true)
			_hills(ci, r, Color(0.09, 0.09, 0.13), Color(0.05, 0.05, 0.07))
			for i in 7:
				_tug(ci, Vector2(r.position.x + 260 + i * 200, g - 10), Color.from_hsv(float(i) / 7.0, 0.5, 0.7), t + i)
			_fire(ci, Vector2(cx, g + 10), 1.4, t)
			# Ozanın yüzü gölgede: kim olduğu sonda belli olur.
			_person(ci, Vector2(cx - 150, g), 2.2, {"body_color": Color(0.3, 0.25, 0.22), "accent": Color(0.5, 0.4, 0.3),
				"headgear": -1, "skin": SHADOW_SKIN}, {"sit": true})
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
			for i in 5:  # ocak taşlarında kazınmış izler
				var st := Vector2(cx - 230 + i * 34, g + 34 + (i % 2) * 4)
				ci.draw_circle(st, 14, Color(0.42, 0.4, 0.38))
				ci.draw_line(st + Vector2(-5, -4), st + Vector2(4, 5), Color(0.18, 0.16, 0.15), 2.0)
				ci.draw_line(st + Vector2(4, -5), st + Vector2(-1, 2), Color(0.18, 0.16, 0.15), 2.0)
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
			# Kurdun boynunda bir yay kirişi düğümü.
			var nk := Vector2(cx + 220, g - 30) + Vector2(52, -14) * 1.6
			ci.draw_arc(nk, 9, 0.3, PI - 0.3, 8, Color(0.9, 0.85, 0.7), 2.0)
			ci.draw_line(nk + Vector2(0, 8), nk + Vector2(-4, 18), Color(0.9, 0.85, 0.7), 1.5)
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
			_seal(ci, _pt(Vector2(cx + 140, g + 24), 2.4, Vector2(0, -12 - FighterArt.BODY_LIFT)), 9.0, true, 0.6)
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
		"kirik_hatira":
			_broken_memory(ci, r, t, g, cx, kayra, 0)
		"kirik_hatira_tam":
			_broken_memory(ci, r, t, g, cx, kayra, 1)
		"ruya":
			ci.draw_rect(r, Color(0.02, 0.02, 0.05))
			var pl := 0.5 + 0.5 * sin(t * 1.3)
			ci.draw_circle(Vector2(cx, g - 30), 260, Color(0.3, 0.3, 0.6, 0.06))
			_smoke(ci, Vector2(cx, g - 230), 1.1, t * 0.5)
			_person(ci, Vector2(cx + 100, g - 10), 1.6, neutral_kayra, {"face": 1.0, "rot": -PI * 0.5})
			_tamga(ci, Vector2(cx + 320, g - 180), 14.0, Color(1.0, 0.85, 0.45, 0.15 + 0.35 * pl))
			ci.draw_circle(Vector2(cx + 320, g - 180), 40, Color(1.0, 0.85, 0.45, 0.05 + 0.08 * pl))
			_dream(ci, r, t, DREAM_TINT, 0.08)
		"ruya_hatira":
			_sky(ci, r, [Color(0.5, 0.55, 0.7), Color(0.8, 0.82, 0.9)], t, false)
			_hills(ci, r, Color(0.55, 0.62, 0.6), Color(0.48, 0.56, 0.5))
			for i in 3:
				_yurt(ci, Vector2(r.position.x + 260 + i * 170, g - 70), 0.7, Color(0.8, 0.75, 0.75), false, t)
			_river(ci, r, g + 50, t)
			_person(ci, Vector2(cx + 170, g), 2.4, {"body_color": Color(0.3, 0.35, 0.45), "accent": Color(0.4, 0.55, 0.75),
				"headgear": -1}, {"face": -1.0, "staff": true, "hair": Color(0.08, 0.07, 0.07), "beard": Color(0.08, 0.07, 0.07)})
			_person(ci, Vector2(cx - 120, g), 2.3, {"body_color": Color(0.4, 0.3, 0.3), "accent": Color(0.75, 0.2, 0.15),
				"headgear": -1}, {"face": 1.0, "sword": true, "wood": true, "wound": true, "hair": Color(0.1, 0.08, 0.08)})
			_dream(ci, r, t, Color(0.85, 0.85, 1.0), 0.28)
		"ruya_yedi_boy":
			_sky(ci, r, [Color(0.15, 0.04, 0.06), Color(0.7, 0.25, 0.15)], t, false)
			ci.draw_set_transform(Vector2(cx, r.position.y + 250), 0.0, Vector2.ONE * 0.5)
			_throne(ci, Vector2.ZERO)
			ci.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
			_person(ci, Vector2(cx, r.position.y + 240), 0.9, {"body_color": Color(0.08, 0.06, 0.08), "accent": Color(0.3, 0.05, 0.05),
				"headgear": 3, "armor": 2, "skin": SHADOW_SKIN}, {"face": 1.0, "sit": true})
			_hills(ci, r, Color(0.25, 0.08, 0.06), Color(0.14, 0.05, 0.04))
			for i in 3:
				_yurt(ci, Vector2(r.position.x + 150 + i * 220, g - 20), 0.8, Color(0.35, 0.22, 0.18), true, t + i)
				_yurt(ci, Vector2(r.position.x + r.size.x - 150 - i * 220, g - 20), 0.8, Color(0.35, 0.22, 0.18), true, t + i + 0.5)
			for i in 7:  # yedi tuğ iki saf hâlinde birbirine dönük
				var left: bool = i < 3
				var bx: float = cx - 600 + i * 110.0 if left else cx + 300 + (i - 3) * 110.0
				_tug_at(ci, Vector2(bx, g + 6), Color.from_hsv(float(i) / 7.0, 0.65, 0.8), t + i, 0.25 if left else -0.25, 0.8)
			_person(ci, Vector2(cx, g + 20), 2.4, KAM, {"face": 1.0, "drum": true, "broken": true})
			_dream(ci, r, t, Color(1.0, 0.45, 0.4), 0.1)
		"yoldaki_adam":
			_sky(ci, r, MIST, t, false)
			_hills(ci, r, Color(0.48, 0.52, 0.54), Color(0.38, 0.42, 0.42))
			var hp := Vector2(cx + 280, g)
			_horse(ci, hp, 1.6, 0.0)
			_person(ci, hp + Vector2(-6, -80), 2.0, {"body_color": TOLUN["body_color"], "accent": TOLUN["accent"],
				"headgear": -1, "armor": 2, "hair": 2}, {"face": -1.0, "sit": true, "sheath": true, "hair": WHITE_HAIR, "beard": Color(0.75, 0.75, 0.72)})
			_person(ci, Vector2(cx - 260, g), 2.4, kayra, {"face": 1.0, "hilt": true, "sheath": true})
			_mist(ci, r, t)
			ci.draw_circle(Vector2(cx, g - 60), 220, Color(1, 1, 1, 0.1))
		"baskam":
			_sky(ci, r, NIGHT, t, true)
			_hills(ci, r, Color(0.09, 0.09, 0.13), Color(0.05, 0.05, 0.07))
			_kam_shadow(ci, Vector2(cx + 300, g - 40), 1.0 + 0.04 * sin(t * 7.0))
			_fire(ci, Vector2(cx, g + 10), 1.2, t)
			_person(ci, Vector2(cx + 190, g), 2.3, KUTLUG, {"face": -1.0, "sit": true, "hair": WHITE_HAIR, "beard": WHITE_HAIR})
			_person(ci, Vector2(cx - 200, g), 2.3, kayra, {"face": 1.0, "sit": true})
		"itiraf":
			_interior(ci, r)
			_person(ci, Vector2(cx + 170, g + 14), 2.2, KUTLUG, {"face": -1.0, "sit": true, "hair": WHITE_HAIR, "beard": WHITE_HAIR})
			var kf := Vector2(cx - 170, g)
			_person(ci, kf, 2.5, kayra, {"face": 1.0, "hilt": true})
			_pusat_in_hand(ci, _pt(kf, 2.5, Vector2(9, 2 - FighterArt.BODY_LIFT)), PI - 0.5, 0.7, 0.5 + 0.5 * sin(t * 2.0), 7)
		"tolun_yuzu":
			_sky(ci, r, DUSK, t, false)
			_clouds(ci, r, t)
			_drum(ci, Vector2(cx, g + 40), 620.0, Color(0.35, 0.22, 0.18))
			_smoke(ci, Vector2(cx + 140, g - 120), 0.6, t * 0.4)
			_person(ci, Vector2(cx + 140, g), 2.4, {"body_color": TOLUN["body_color"], "accent": TOLUN["accent"], "headgear": -1,
				"armor": 2, "hair": 2}, {"face": -1.0, "kneel": true, "wound": true, "hair": WHITE_HAIR, "beard": Color(0.7, 0.7, 0.68)})
			_helmet(ci, Vector2(cx + 280, g + 28), 1.6, 0.9)
			_person(ci, Vector2(cx - 140, g), 2.5, kayra, {"face": 1.0, "hilt": true})
			_pusat_in_hand(ci, _pt(Vector2(cx - 140, g), 2.5, Vector2(9, 2 - FighterArt.BODY_LIFT)), PI * 0.75, 0.75, 0.3, 7)
		"umay_karsi":
			_sky(ci, r, BLOOD, t, false)
			_clouds(ci, r, t)
			_drum(ci, Vector2(cx, g + 40), 700.0, Color(0.3, 0.18, 0.15))
			_broken_cage(ci, Vector2(cx + 420, g - 60))
			var uf := Vector2(cx + 260, g)
			_person(ci, uf, 2.4, UMAY, {"face": -1.0, "aim": true})
			var dark := kayra.duplicate()
			dark["body_color"] = Color(0.12, 0.1, 0.12)
			dark["armor"] = 2
			var kf2 := Vector2(cx - 250, g)
			_smoke(ci, _pt(kf2, 2.5, Vector2(0, -10)), 0.9, t)
			_person(ci, kf2, 2.5, dark, {"face": 1.0, "raise": true, "no_blade": true})
			var seal_p := _pt(kf2, 2.5, Vector2(0, -12 - FighterArt.BODY_LIFT))
			var pl2 := 0.5 + 0.5 * sin(t * 3.0)
			_seal(ci, seal_p, 10.0, false, pl2)
			_pusat_in_hand(ci, _pt(kf2, 2.5, Vector2(6, -40 - FighterArt.BODY_LIFT)), 0.15, 0.9, 0.6 + 0.4 * pl2, 7)
			var from := _pt(uf, 2.4, Vector2(-30, -15 - FighterArt.BODY_LIFT))
			for k in 14:  # nişan çizgisi: ok mühre bakıyor
				var a: Vector2 = from.lerp(seal_p, float(k) / 14.0)
				var b: Vector2 = from.lerp(seal_p, (float(k) + 0.45) / 14.0)
				ci.draw_line(a, b, Color(1.0, 0.9, 0.6, 0.25), 2.0)
		"ozan_kayra":
			_sky(ci, r, NIGHT, t, true)
			_hills(ci, r, Color(0.09, 0.09, 0.13), Color(0.05, 0.05, 0.07))
			for i in 7:
				_tug(ci, Vector2(r.position.x + 260 + i * 200, g - 10), Color.from_hsv(float(i) / 7.0, 0.5, 0.7), t + i)
			_fire(ci, Vector2(cx, g + 10), 1.4, t)
			_person(ci, Vector2(cx - 170, g), 2.3, kayra, {"face": 1.0, "sit": true, "hair": WHITE_HAIR, "beard": WHITE_HAIR})
			_kopuz(ci, Vector2(cx - 140, g - 74))
			var kids := [Color(0.6, 0.3, 0.25), Color(0.3, 0.45, 0.6), Color(0.5, 0.5, 0.3)]
			for i in 3:
				_person(ci, Vector2(cx + 140 + i * 90, g + 6), 1.3, {"body_color": kids[i], "accent": Color(0.9, 0.8, 0.5),
					"headgear": -1}, {"face": -1.0, "sit": true, "hair": Color(0.15, 0.1, 0.08)})
		"ozan_umay":
			_sky(ci, r, NIGHT, t, true)
			_hills(ci, r, Color(0.08, 0.08, 0.12), Color(0.04, 0.04, 0.06))
			_fire(ci, Vector2(cx, g + 10), 0.9, t)
			_person(ci, Vector2(cx - 160, g), 2.3, UMAY, {"face": 1.0, "sit": true, "hair": WHITE_HAIR})
			_kopuz(ci, Vector2(cx - 130, g - 74))
			_bow_ground(ci, Vector2(cx + 170, g + 34), 1.4)
			ci.draw_rect(r, Color(0.05, 0.05, 0.12, 0.25))
		"muhur_parlar":
			_sky(ci, r, ICE, t, false)
			_ice_cave(ci, r, t)
			var sp := Vector2(cx, g - 40)
			var pl3 := 0.5 + 0.5 * sin(t * 1.2)
			ci.draw_arc(sp + Vector2(0, -60), 120, 0, TAU, 48, Color(0.6, 0.8, 1.0, 0.25), 3.0)
			for i in 12:
				var a: float = TAU * float(i) / 12.0 + t * 0.1
				ci.draw_line(sp + Vector2(0, -60) + Vector2(cos(a), sin(a)) * 112, sp + Vector2(0, -60) + Vector2(cos(a), sin(a)) * 128,
					Color(0.7, 0.85, 1.0, 0.35), 3.0)
			_pusat(ci, sp + Vector2(0, -150), PI, 1.6, 0.15, 0)
			ci.draw_colored_polygon(PackedVector2Array([sp + Vector2(-170, 30), sp + Vector2(-120, -30), sp + Vector2(110, -36),
				sp + Vector2(180, 30), sp + Vector2(160, 80), sp + Vector2(-160, 80)]), Color(0.22, 0.26, 0.32))
			ci.draw_line(sp + Vector2(-120, -30), sp + Vector2(110, -36), Color(0.55, 0.65, 0.75), 3.0)
			ci.draw_circle(sp + Vector2(0, -210), 30, Color(1.0, 0.85, 0.45, 0.06 + 0.1 * pl3))
			_tamga(ci, sp + Vector2(0, -210), 9.0, Color(1.0, 0.85, 0.45, 0.2 + 0.5 * pl3))
		"kirik_hatira_kunay":
			_broken_memory(ci, r, t, g, cx, kayra, 2)
		"tamga_iade":
			_sky(ci, r, DUSK, t, false)
			_clouds(ci, r, t)
			_drum(ci, Vector2(cx, g + 40), 760.0, Color(0.35, 0.22, 0.18))
			for i in 7:
				var side: float = -1.0 if i < 4 else 1.0
				var bx: float = cx - 620 + i * 120.0 if i < 4 else cx + 260 + (i - 4) * 120.0
				var bf := Vector2(bx, g - 10 + (i % 2) * 12)
				var bl := BEY.duplicate()
				bl["body_color"] = Color.from_hsv(float(i) / 7.0, 0.35, 0.45)
				bl["headgear"] = i % 7
				_person(ci, bf, 1.9, bl, {"face": -side})
				var palm := _pt(bf, 1.9, Vector2(-side * 12, -6 - FighterArt.BODY_LIFT))
				var pl4 := 0.5 + 0.5 * sin(t * 2.0 + i)
				ci.draw_circle(palm, 16, Color(1.0, 0.85, 0.45, 0.12 + 0.12 * pl4))
				_tamga(ci, palm + Vector2(0, -6), 6.0, Color(1.0, 0.85, 0.45, 0.6 + 0.4 * pl4))
			var kf3 := Vector2(cx - 20, g + 10)
			_person(ci, kf3, 2.4, kayra, {"face": 1.0, "kneel": true})
			_pusat(ci, _pt(kf3 + Vector2(0, 24), 2.4, Vector2(14, 14 - FighterArt.BODY_LIFT)), PI * 0.5, 0.8, 0.1, 0)
		"ozan_bos":
			_sky(ci, r, NIGHT, t, true)
			_hills(ci, r, Color(0.09, 0.09, 0.13), Color(0.05, 0.05, 0.07))
			for i in 7:
				_tug(ci, Vector2(r.position.x + 260 + i * 200, g - 10), Color.from_hsv(float(i) / 7.0, 0.5, 0.7), t + i)
			_fire(ci, Vector2(cx, g + 10), 1.1, t)
			ci.draw_set_transform(Vector2(cx - 170, g + 34), -1.3, Vector2.ONE)
			_kopuz(ci, Vector2.ZERO)
			ci.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
			ci.draw_colored_polygon(PackedVector2Array([Vector2(cx - 230, g + 40), Vector2(cx - 210, g + 20),
				Vector2(cx - 130, g + 20), Vector2(cx - 110, g + 40)]), Color(0.3, 0.2, 0.15))  # boş minder
		"yeni_uyuyan":
			_interior(ci, r)
			ci.draw_rect(r, Color(0.02, 0.02, 0.08, 0.45))
			var bed := Vector2(cx - 40, g + 30)
			ci.draw_rect(Rect2(bed.x - 220, bed.y - 20, 380, 30), Color(0.45, 0.3, 0.25))
			_person(ci, Vector2(cx + 90, g + 8), 1.9, {"body_color": Color(0.35, 0.38, 0.45), "accent": Color(0.7, 0.6, 0.4),
				"headgear": -1}, {"face": 1.0, "rot": -PI * 0.5, "hair": Color(0.15, 0.1, 0.08)})
			var stn := Vector2(cx + 280, g + 30)
			ci.draw_colored_polygon(PackedVector2Array([stn + Vector2(-40, 10), stn + Vector2(-34, -40), stn + Vector2(10, -56),
				stn + Vector2(38, -30), stn + Vector2(42, 10)]), Color(0.38, 0.37, 0.36))
			var pl5 := 0.5 + 0.5 * sin(t * 1.4)
			ci.draw_circle(stn + Vector2(2, -22), 26, Color(1.0, 0.85, 0.45, 0.05 + 0.08 * pl5))
			_tamga(ci, stn + Vector2(2, -24), 9.0, Color(1.0, 0.85, 0.45, 0.25 + 0.4 * pl5))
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
	if opt.get("hilt", false):
		hand_main = Vector2(face * 9, 2 - lift)
	if opt.get("aim", false):
		hand_free = Vector2(face * 17, -15 - lift)
		hand_main = Vector2(face * 3, -14 - lift)
	var rot: float = opt.get("rot", 0.0)
	var center := feet + Vector2(0, -40 * s).rotated(rot)
	var xf := Transform2D(rot, Vector2.ONE * s, 0.0, center)
	var vx: Transform2D = xf * FighterArt.vis_xf()
	ci.draw_set_transform_matrix(vx)
	if opt.get("sheath", false):
		ci.draw_line(Vector2(face * 6, 4 - lift), Vector2(-face * 10, 30 - lift), Color(0.3, 0.2, 0.12), 4.0)
	if (opt.get("sword", false) or opt.get("raise", false)) and not opt.get("no_blade", false):
		var dir := Vector2(face * 0.55, -1.0).normalized() if not opt.get("raise", false) else Vector2(0, -1)
		var blade := Color(0.55, 0.38, 0.2) if opt.get("wood", false) else Color(0.85, 0.87, 0.92)
		ci.draw_line(hand_main, hand_main + dir * 48, blade, 3.5)
		ci.draw_line(hand_main + Vector2(-5, 2), hand_main + Vector2(5, -2), Color(0.8, 0.65, 0.3), 3.0)
	if opt.get("staff", false):
		ci.draw_line(hand_free + Vector2(0, -26), hand_free + Vector2(0, 50), Color(0.45, 0.32, 0.2), 3.0)
	if opt.get("aim", false):
		var bc := hand_free + Vector2(face * 2, 0)
		var tip_a := bc + Vector2(-face * 6, -18)
		var tip_b := bc + Vector2(-face * 6, 18)
		ci.draw_polyline(PackedVector2Array([tip_a, bc + Vector2(face * 4, -8), bc + Vector2(face * 5, 0),
			bc + Vector2(face * 4, 8), tip_b]), Color(0.55, 0.38, 0.2), 2.5)
		ci.draw_polyline(PackedVector2Array([tip_a, hand_main, tip_b]), Color(0.9, 0.88, 0.8), 1.0)
		ci.draw_line(hand_main, hand_free + Vector2(face * 14, 0), Color(0.8, 0.7, 0.5), 1.6)
		ci.draw_colored_polygon(PackedVector2Array([hand_free + Vector2(face * 18, 0), hand_free + Vector2(face * 13, -3),
			hand_free + Vector2(face * 13, 3)]), Color(0.8, 0.8, 0.85))
	elif opt.get("bow", false):
		ci.draw_arc(hand_free + Vector2(face * 4, 0), 16, PI * 0.5 + (0.0 if face > 0 else PI), PI * 1.5 + (0.0 if face > 0 else PI), 12, Color(0.55, 0.38, 0.2), 2.5)
	ci.draw_set_transform_matrix(Transform2D.IDENTITY)
	FighterArt.draw_fighter(ci, {"face": face, "foot_back": foot_b, "foot_front": foot_f,
		"hand_main": hand_main, "hand_free": hand_free, "down": false, "xf": xf},
		{"body_color": look["body_color"], "accent": look["accent"], "headgear": look.get("headgear", -1),
		"armor": look.get("armor", 0), "skin": look.get("skin", FighterArt.DEFAULT_SKIN),
		"hair": look.get("hair", 1 if opt.has("hair") else 0), "hair_color": opt.get("hair", look.get("hair_color", Color(0.12, 0.09, 0.07))),
		"beard": 2 if opt.has("beard") else int(look.get("beard", 0)), "beard_color": opt.get("beard", look.get("beard_color", Color(0.12, 0.09, 0.07)))})
	ci.draw_set_transform_matrix(vx)
	if opt.get("wound", false):
		ci.draw_circle(hand_main, 3.2, Color(0.75, 0.05, 0.05))
		ci.draw_line(hand_main + Vector2(-4, -3), hand_main + Vector2(4, 3), Color(0.4, 0.02, 0.02), 1.6)
	if opt.get("drum", false):
		var dc := hand_free + Vector2(face * 8, 0)
		ci.draw_circle(dc, 11, Color(0.75, 0.62, 0.4))
		ci.draw_arc(dc, 11, 0, TAU, 16, Color(0.4, 0.25, 0.15), 2.0)
		if opt.get("broken", false):
			ci.draw_polyline(PackedVector2Array([dc + Vector2(-9, -6), dc + Vector2(-2, -1), dc + Vector2(1, 4),
				dc + Vector2(8, 7)]), Color(0.15, 0.08, 0.05), 2.2)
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


# ---------------------------------------------------------------- yeni sahne yardımcıları (hikâye v1.0)

## Bir kişinin çizim uzayındaki noktasının (q) ekrandaki yeri. Diz çöken/oturanlarda feet'e 10*s ekle.
static func _pt(feet: Vector2, s: float, q: Vector2, rot: float = 0.0) -> Vector2:
	var center := feet + Vector2(0, -40 * s).rotated(rot)
	return center + (FighterArt.vis(q) * s).rotated(rot)


## Rüya/hatıra tonu: soluk renk, dalgalı çizgiler, kenar karartması.
static func _dream(ci: CanvasItem, r: Rect2, t: float, tint: Color, strength: float) -> void:
	ci.draw_rect(r, Color(tint.r, tint.g, tint.b, strength))
	for i in 8:
		var pts := PackedVector2Array()
		var y0: float = r.position.y + r.size.y * (float(i) + 0.5) / 8.0
		for x in range(0, int(r.size.x) + 1, 40):
			pts.append(Vector2(r.position.x + x, y0 + sin(x * 0.008 + t * 1.1 + i * 1.3) * 10.0))
		ci.draw_polyline(pts, Color(1, 1, 1, 0.05), 3.0)
	for k in 10:
		var a: float = 0.4 * pow(1.0 - float(k) / 10.0, 2.0)
		ci.draw_rect(r.grow(-k * 18.0 - 9.0), Color(0.02, 0.02, 0.06, a), false, 18.0)


## Açılış hatırası: bulutların üstünde Kut Arenası, devrik yedi tuğ, kara dumandan doğan zırhlı ve önünde bir kadın.
## mode 0 = rüya (yüzsüz), 1 = gerçek renkler (Kayra ve Umay), 2 = Künay ve genç Kara Tolun (rüya tonu).
static func _broken_memory(ci: CanvasItem, r: Rect2, t: float, g: float, cx: float, kayra: Dictionary, mode: int) -> void:
	var full: bool = mode == 1
	_sky(ci, r, DUSK if full else DREAM, t, false)
	_clouds(ci, r, t)
	_drum(ci, Vector2(cx, g + 40), 700.0, Color(0.35, 0.22, 0.18))
	for i in 7:
		var side: float = -1.0 if i < 4 else 1.0
		var bx: float = cx - 330 + i * 110 if i < 4 else cx + 120 + (i - 4) * 110
		_tug_at(ci, Vector2(bx, g + 40), Color.from_hsv(float(i) / 7.0, 0.45, 0.6).darkened(0.2), 0.0, side * (1.15 + 0.08 * (i % 3)), 0.7)
	var af := Vector2(cx + 170, g)
	_smoke(ci, _pt(af, 2.6, Vector2(0, -10)), 1.2, t)
	var look := {"body_color": Color(0.1, 0.09, 0.11), "accent": Color(0.6, 0.1, 0.08), "headgear": 3, "armor": 2, "skin": SHADOW_SKIN}
	if full:  # gerçek renkler: zırhlı Kayra'dır
		look = kayra.duplicate()
		look["body_color"] = Color(0.12, 0.1, 0.12)
		look["armor"] = 2
	var aopt := {"face": -1.0, "raise": true, "no_blade": true}
	if mode == 2:  # genç Kara Tolun: miğfersiz, kara saçlı
		look["headgear"] = -1
		look["skin"] = FighterArt.DEFAULT_SKIN
		aopt["hair"] = Color(0.08, 0.07, 0.07)
	_person(ci, af, 2.6, look, aopt)
	_pusat_in_hand(ci, _pt(af, 2.6, Vector2(-6, -40 - FighterArt.BODY_LIFT)), -0.15, 0.9, 0.6 + 0.4 * sin(t * 3.0), 7)
	var uf := Vector2(cx - 120, g)
	if mode == 2:
		_person(ci, uf, 2.4, KUNAY, {"face": 1.0})
		_dream(ci, r, t, DREAM_TINT, 0.12)
	elif full:
		_person(ci, uf, 2.4, UMAY, {"face": 1.0})
		_bow_ground(ci, uf + Vector2(-70, 30), 1.3)
	else:  # yüzü hiç görünmez
		var u := UMAY.duplicate()
		u["skin"] = SHADOW_SKIN
		_person(ci, uf, 2.4, u, {"face": 1.0})
		_dream(ci, r, t, DREAM_TINT, 0.12)


static func _tug_at(ci: CanvasItem, base: Vector2, col: Color, t: float, ang: float, s: float) -> void:
	ci.draw_set_transform(base, ang, Vector2.ONE * s)
	_tug(ci, Vector2.ZERO, col, t)
	ci.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


## Pusat'ı kabzası el noktasına gelecek şekilde çizer (ang 0 = namlu yukarı).
static func _pusat_in_hand(ci: CanvasItem, hand: Vector2, ang: float, s: float, glow: float, marks: int) -> void:
	_pusat(ci, hand - (Vector2(0, 24) * s).rotated(ang), ang, s, glow, marks)


static func _seal(ci: CanvasItem, p: Vector2, rad: float, cracked: bool, glow: float) -> void:
	ci.draw_circle(p, rad * 2.2, Color(1.0, 0.3, 0.15, 0.12 * glow))
	ci.draw_circle(p, rad, Color(0.7, 0.12, 0.08))
	ci.draw_arc(p, rad, 0, TAU, 16, Color(0.95, 0.75, 0.35), 2.0)
	ci.draw_line(p + Vector2(-rad * 0.4, -rad * 0.6), p + Vector2(rad * 0.4, rad * 0.6), Color(0.95, 0.75, 0.35), 1.5)
	if cracked:
		ci.draw_polyline(PackedVector2Array([p + Vector2(-rad, -rad * 0.2), p + Vector2(-rad * 0.2, rad * 0.1),
			p + Vector2(rad * 0.1, -rad * 0.5), p + Vector2(rad, rad * 0.4)]), Color(0.05, 0.02, 0.02), 2.0)


static func _bow_ground(ci: CanvasItem, p: Vector2, s: float) -> void:
	ci.draw_arc(p, 34 * s, PI + 0.35, TAU - 0.35, 16, Color(0.55, 0.38, 0.2), 4.0 * s)
	ci.draw_line(p + Vector2(cos(PI + 0.35), sin(PI + 0.35)) * 34 * s, p + Vector2(cos(TAU - 0.35), sin(TAU - 0.35)) * 34 * s,
		Color(0.85, 0.82, 0.75), 1.2)


static func _helmet(ci: CanvasItem, p: Vector2, s: float, ang: float) -> void:
	ci.draw_set_transform(p, ang, Vector2.ONE * s)
	ci.draw_circle(Vector2.ZERO, 14, Color(0.2, 0.2, 0.24))
	ci.draw_rect(Rect2(-16, 0, 32, 8), Color(0.15, 0.15, 0.18))
	ci.draw_rect(Rect2(-6, 4, 12, 10), Color(0.12, 0.12, 0.14))
	ci.draw_line(Vector2(0, -14), Vector2(-6, -26), Color(0.75, 0.16, 0.1), 4.0)
	ci.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


static func _river(ci: CanvasItem, r: Rect2, y: float, t: float) -> void:
	ci.draw_rect(Rect2(r.position.x, y, r.size.x, r.end.y - y), Color(0.45, 0.6, 0.8))
	for i in 6:
		var x: float = fmod(i * 330.0 + t * 30.0, r.size.x)
		ci.draw_line(Vector2(r.position.x + x, y + 20 + (i % 3) * 22), Vector2(r.position.x + x + 80, y + 20 + (i % 3) * 22),
			Color(0.85, 0.92, 1.0, 0.6), 2.0)


## Ateşin vurduğu dev gölge: kam davulu ve kam başlığı.
static func _kam_shadow(ci: CanvasItem, p: Vector2, s: float) -> void:
	var c := Color(0.0, 0.0, 0.02, 0.5)
	ci.draw_colored_polygon(PackedVector2Array([p + Vector2(-90, 40) * s, p + Vector2(-60, -170) * s,
		p + Vector2(60, -170) * s, p + Vector2(90, 40) * s]), c)
	ci.draw_circle(p + Vector2(0, -215) * s, 50 * s, c)
	for i in 7:  # tüylü kam başlığı
		var a: float = PI + PI * (float(i) + 0.5) / 7.0
		ci.draw_colored_polygon(PackedVector2Array([p + (Vector2(0, -225) + Vector2(cos(a), sin(a)) * 40) * s - Vector2(10, 0) * s,
			p + (Vector2(0, -225) + Vector2(cos(a), sin(a)) * 110) * s,
			p + (Vector2(0, -225) + Vector2(cos(a), sin(a)) * 40) * s + Vector2(10, 0) * s]), c)
	ci.draw_set_transform(p + Vector2(-150, -110) * s, 0.0, Vector2(0.75, 1.0) * s)
	ci.draw_circle(Vector2.ZERO, 120, c)
	ci.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


static func _broken_cage(ci: CanvasItem, p: Vector2) -> void:
	var col := Color(0.3, 0.3, 0.33)
	ci.draw_rect(Rect2(p.x - 60, p.y - 90, 120, 170), Color(0.25, 0.25, 0.28), false, 5.0)
	for i in [2, 3, 4]:
		ci.draw_line(Vector2(p.x - 60 + i * 30, p.y - 90), Vector2(p.x - 60 + i * 30, p.y + 80), col, 4.0)
	# Açık kalmış kapı (sol yan, menteşeden dışarı dönmüş) ve kırık parmaklık.
	ci.draw_rect(Rect2(p.x - 150, p.y - 84, 90, 160), col, false, 4.0)
	ci.draw_line(Vector2(p.x - 120, p.y - 84), Vector2(p.x - 120, p.y + 76), col, 3.0)
	ci.draw_line(Vector2(p.x - 90, p.y - 84), Vector2(p.x - 90, p.y + 76), col, 3.0)
	ci.draw_line(Vector2(p.x - 30, p.y + 80), Vector2(p.x - 10, p.y + 40), col, 4.0)


static func _ice_cave(ci: CanvasItem, r: Rect2, t: float) -> void:
	var wall := Color(0.55, 0.7, 0.85)
	var deep := Color(0.25, 0.38, 0.55)
	var left := PackedVector2Array([r.position, Vector2(r.position.x + 520, r.position.y), Vector2(r.position.x + 420, r.position.y + 200),
		Vector2(r.position.x + 480, r.position.y + 380), Vector2(r.position.x + 380, r.end.y), Vector2(r.position.x, r.end.y)])
	var right := PackedVector2Array([Vector2(r.end.x, r.position.y), Vector2(r.end.x - 520, r.position.y),
		Vector2(r.end.x - 440, r.position.y + 230), Vector2(r.end.x - 500, r.position.y + 400), Vector2(r.end.x - 400, r.end.y), r.end])
	ci.draw_colored_polygon(left, deep)
	ci.draw_colored_polygon(right, deep)
	ci.draw_polyline(left, wall, 6.0)
	ci.draw_polyline(right, wall, 6.0)
	ci.draw_rect(Rect2(r.position.x, r.position.y + r.size.y * 0.86, r.size.x, r.size.y * 0.14), Color(0.7, 0.8, 0.9))
	for i in 14:  # buz sarkıtları
		var x: float = r.position.x + 300 + i * 95
		var h: float = 40 + fmod(i * 37.0, 70.0)
		ci.draw_colored_polygon(PackedVector2Array([Vector2(x - 14, r.position.y), Vector2(x, r.position.y + h),
			Vector2(x + 14, r.position.y)]), wall.lightened(0.2))
	for i in 20:  # süzülen buz tozu
		var px: float = r.position.x + fmod(i * 211.0 + t * 12.0, r.size.x)
		var py: float = r.position.y + fmod(i * 97.0 + t * 25.0, r.size.y)
		ci.draw_circle(Vector2(px, py), 2.0, Color(0.9, 0.95, 1.0, 0.5))
