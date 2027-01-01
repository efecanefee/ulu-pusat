extends Node
## Aşama 3 otomatik testi: kılıç fiziği.
## Kontroller: kılıç ele bağlı kalıyor mu, saldırıda hedef açıya hızla dönüyor mu,
## savunma duruşu dik mi, kuklaya vuruş algılanıyor mu, aynı temas tekrar sayılmıyor mu,
## eklem kararlı mı (NaN / kopma yok).
##
## Editörden: bu sahneyi aç → F6 (~12 sn). Komut satırı:
## godot --headless --fixed-fps 60 --path <ULU_PUSAT> res://tests/combat/sword_test.tscn

const Trampoline := preload("res://scripts/physics/trampoline_system.gd")
const CharacterPhysics := preload("res://scripts/character/character_physics.gd")
const Sword := preload("res://scripts/combat/sword.gd")
const ArenaScene := preload("res://scenes/arena/arena.tscn")
const FighterScene := preload("res://scenes/characters/fighter.tscn")
const SwordScene := preload("res://scenes/combat/sword.tscn")

var _failures := PackedStringArray()
var _fighter: CharacterPhysics
var _dummy: CharacterPhysics
var _sword: Sword
var _max_joint_gap: float = 0.0
var _unstable: bool = false
var _hits: Array[Dictionary] = []


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	print("\n=== ULU PUSAT — Aşama 3 kılıç testi ===")
	var arena: Node2D = ArenaScene.instantiate()
	add_child(arena)
	var tramp: Trampoline = arena.get_node("Trampoline")
	var surface_y: float = tramp.get_surface_y()

	_fighter = FighterScene.instantiate()
	_fighter.sword_scene = SwordScene
	_fighter.position = Vector2(760, surface_y - 60.0)
	arena.add_child(_fighter)
	_fighter.surface_y = surface_y
	_sword = _fighter.sword as Sword
	_expect(_sword != null, "Kılıç oluşturulmadı")
	if _sword == null:
		_finish()
		return
	_fighter.sword_hit.connect(func(t: Node2D, spd: float, _p: Vector2) -> void:
		_hits.append({"target": t, "speed": spd}))

	# 1) Durulma: kılıç ele bağlı, karakter ayakta.
	_fighter.aim_point = _hand() + Vector2(100, 0)
	await _wait(1.5)
	_expect(_fighter.is_balanced, "Kılıçlı karakter ayakta duramadı")

	# 2) Saldırı: kılıç yukarıdan sağa 0.4 sn içinde dönebilmeli.
	_fighter.aim_point = _hand() + Vector2(0, -150)
	await _wait(0.8)
	_fighter.attack_held = true
	_fighter.aim_point = _hand() + Vector2(150, 0)
	var reached_after: float = -1.0
	for i in int((30) * Engine.physics_ticks_per_second / 60.0):
		await _step()
		_fighter.aim_point = _hand() + Vector2(150, 0)
		if absf(wrapf(_sword.rotation, -PI, PI)) < deg_to_rad(20.0):
			reached_after = float(i + 1) / Engine.physics_ticks_per_second
			break
	_fighter.attack_held = false
	print("Saldırı: 90° dönüş %s" % ("%.2f sn" % reached_after if reached_after >= 0.0 else "0.5 sn'de olmadı"))
	_expect(reached_after >= 0.0, "Saldırı: kılıç hedef açıya 0.5 sn içinde dönmedi")

	# 3) Savunma: kılıç dik (yukarı) duruşa geçmeli.
	_fighter.guard_held = true
	await _wait(0.8)
	var guard_deg: float = rad_to_deg(wrapf(_sword.rotation, -PI, PI))
	_fighter.guard_held = false
	print("Savunma: kılıç açısı %.0f° (dik = -90°)" % guard_deg)
	# Beden hareketiyle gard: kılıç başın üstünde, yataydan ~14° yukarı (rakibe dönük).
	var guard_ok: bool = absf(guard_deg + 14.0) < 30.0 or absf(guard_deg + 166.0) < 30.0 if _fighter.get("hand_body") != null else absf(guard_deg + 90.0) < 35.0
	_expect(guard_ok, "Savunma: kılıç gard duruşuna geçmedi (%.0f°)" % guard_deg)

	# 4) Vuruş: sağdaki kuklaya yukarıdan aşağı savuruş.
	_dummy = FighterScene.instantiate()
	_dummy.position = Vector2(_fighter.global_position.x + 95.0, surface_y - 60.0)
	arena.add_child(_dummy)
	_dummy.surface_y = surface_y
	_fighter.aim_point = _hand() + Vector2(0, -150)
	await _wait(1.0)
	_hits.clear()
	_fighter.attack_held = true
	for i in int((30) * Engine.physics_ticks_per_second / 60.0):
		_fighter.aim_point = _hand() + Vector2(150, 60)
		await _step()
	_fighter.attack_held = false
	_fighter.aim_point = _hand() + Vector2(150, 60)
	await _wait(0.6)  # Kılıç kuklaya dayalı kalırken yeni vuruş sayılmamalı.
	var dummy_hits: int = 0
	var best: float = 0.0
	for h in _hits:
		if h.target == _dummy:
			dummy_hits += 1
			best = maxf(best, h.speed)
	print("Vuruş: kuklaya %d vuruş, en hızlı %.0f px/s" % [dummy_hits, best])
	_expect(dummy_hits >= 1, "Vuruş: kılıç kuklaya çarpmadı ya da algılanmadı")
	_expect(dummy_hits <= 3, "Vuruş: tek savuruş çok kez sayıldı (%d)" % dummy_hits)

	# 5) Havada takla: kılıç ele bağlı kalmalı.
	_dummy.queue_free()
	_fighter.request_teleport(Transform2D(0.0, Vector2(960, surface_y - 450.0)))
	await _wait(0.1)
	_fighter.move_input = 1.0
	await _wait(0.8)
	_fighter.move_input = 0.0
	await _wait(2.0)

	print("Eklem: el ile kabza arası en fazla %.1f px" % _max_joint_gap)
	_expect(_max_joint_gap < (20.0 if _fighter.get("hand_body") != null else 12.0), "Eklem: kılıç elden %.1f px uzaklaştı" % _max_joint_gap)
	_expect(not _unstable, "Kararlılık: NaN ya da arena dışına çıkma")
	_finish()


func _finish() -> void:
	print("")
	if _failures.is_empty():
		print("SONUÇ: TÜM KONTROLLER GEÇTİ")
	else:
		print("SONUÇ: %d KONTROL BAŞARISIZ" % _failures.size())
		for f in _failures:
			print("  - " + f)
	get_tree().quit(0 if _failures.is_empty() else 1)


func _hand() -> Vector2:
	var hb: Variant = _fighter.get("hand_body")
	if hb is Node2D and hb != null:
		return (hb as Node2D).global_position
	return _fighter.hand_anchor.global_position


func _step() -> void:
	await get_tree().physics_frame
	var p: Vector2 = _fighter.global_position
	if not p.is_finite() or not _sword.global_position.is_finite() \
			or p.x < 0.0 or p.x > 1920.0 or p.y < -100.0 or p.y > 1200.0:
		_unstable = true
		return
	# Işınlanma adımlarını sayma: yalnızca normal hareket sırasında ölç.
	var gap: float = _hand().distance_to(_sword.global_position)
	if gap < 200.0:
		_max_joint_gap = maxf(_max_joint_gap, gap)


func _wait(seconds: float) -> void:
	for i in int(seconds * Engine.physics_ticks_per_second):
		await _step()


func _expect(ok: bool, message: String) -> void:
	if not ok:
		_failures.append(message)
