extends Node
## Aşama 4 otomatik testi: dövüş kuralları.
## Kontroller: yavaş dokunuş hasar vermez, hızlı vuruş verir, savunma hasarı azaltır,
## aynı çift kısa sürede tekrar sayılmaz, denge çubuğu bitince yığılma ve puan,
## yerdekine vurmak puan getirmez, yığılma bitince ayağa kalkma, 10 puanda maç sonu,
## gerçek bir Space savuruşu rakibin denge çubuğunu azaltır.
##
## Editörden: bu sahneyi aç → F6 (~15 sn). Komut satırı:
## godot --headless --fixed-fps 60 --path <ULU_PUSAT> res://tests/combat/combat_test.tscn

const Trampoline := preload("res://scripts/physics/trampoline_system.gd")
const CharacterPhysics := preload("res://scripts/character/character_physics.gd")
const CombatSystem := preload("res://scripts/combat/combat_system.gd")
const ArenaScene := preload("res://scenes/arena/arena.tscn")
const FighterScene := preload("res://scenes/characters/fighter.tscn")
const SwordScene := preload("res://scenes/combat/sword.tscn")

var _failures := PackedStringArray()
var _a: CharacterPhysics
var _b: CharacterPhysics
var _combat: CombatSystem
var _winner: Node2D = null


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	print("\n=== ULU PUSAT — Aşama 4 dövüş testi ===")
	var arena: Node2D = ArenaScene.instantiate()
	add_child(arena)
	var tramp: Trampoline = arena.get_node("Trampoline")
	var surface_y: float = tramp.get_surface_y()

	_a = _spawn(Vector2(760, surface_y - 60.0), surface_y, arena)
	_b = _spawn(Vector2(860, surface_y - 60.0), surface_y, arena)
	# Kılıçlar yukarı baksın: başlangıçta birbirlerine dürtmesinler.
	_a.aim_point = _a.global_position + Vector2(0, -300)
	_b.aim_point = _b.global_position + Vector2(0, -300)
	_combat = CombatSystem.new()
	_combat.score_mode = CombatSystem.ScoreMode.KNOCKDOWNS  # Bu test denge çubuğu biçimini sınar.
	add_child(_combat)
	await _wait(0.5)  # CombatSystem savaşçıları bulsun, herkes dursun.
	_combat.match_over.connect(func(w: Node2D) -> void: _winner = w)
	_expect(_combat.get_score(_a) == 0 and _combat.get_score(_b) == 0, "Başlangıç puanları 0 değil")

	# 100 px aralıkta doğuşta kılıçlar gard açısına dönerken uçları karşıdakine değebilir:
	# bu yerleşme testin konusu değil, dengeler sıfırlanır.
	_a.poise = _a.max_poise
	_b.poise = _b.max_poise
	var p: Vector2 = _b.global_position

	# 1) Yavaş dokunuş hasar vermez.
	_hit(100.0)
	_expect(is_equal_approx(_b.poise, _b.max_poise), "Yavaş dokunuş hasar verdi")

	# 2) Hızlı vuruş hasar verir; aynı çift 0.3 sn içinde tekrar sayılmaz.
	_hit(1200.0)
	var after_one: float = _b.poise
	_hit(1200.0)
	print("Hızlı vuruş: denge %.0f → %.0f (hemen ikinci vuruş: %.0f)" % [_b.max_poise, after_one, _b.poise])
	_expect(after_one < _b.max_poise - 30.0, "Hızlı vuruş yeterli hasar vermedi")
	_expect(is_equal_approx(_b.poise, after_one), "Aynı vuruş kısa sürede iki kez sayıldı")

	# 3) Savunma hasarı azaltır.
	await _wait(0.4)
	_b.guard_held = true
	var before_guard: float = _b.poise
	_hit(1200.0)
	var guarded: float = before_guard - _b.poise
	_b.guard_held = false
	print("Savunmada hasar: %.0f" % guarded)
	# 2027-01-01: savunma vuruşu tamamen durdurur (hasar 0).
	_expect(guarded < 1.0, "Savunma hasarı durdurmadı (%.0f)" % guarded)

	# 4) Denge çubuğu bitince yığılma ve puan.
	for i in 6:
		await _wait(0.35)
		_hit(1200.0)
		if _b.is_down():
			break
	_expect(_b.is_down(), "Denge çubuğu bitince yığılmadı")
	_expect(_combat.get_score(_a) == 1, "Yığılmada puan verilmedi (%d)" % _combat.get_score(_a))

	# 5) Yerdekine vurmak puan getirmez.
	await _wait(0.35)
	_hit(1200.0)
	_expect(_combat.get_score(_a) == 1, "Yerdeki rakibe vurmak puan getirdi")

	# 6) Yığılma bitince ayağa kalkar, denge çubuğu dolar.
	await _wait(_b.knockdown_time + 0.3)
	_expect(not _b.is_down(), "Yığılma süresi bitince kalkmadı")
	_expect(is_equal_approx(_b.poise, _b.max_poise), "Kalkınca denge çubuğu dolmadı")

	# 7) 10 düşürmede maç biter.
	_b.knockdown_time = 0.05
	var guard_loop: int = 0
	while _winner == null and guard_loop < 200:
		guard_loop += 1
		await _wait(0.35)
		_hit(1200.0)
	print("Maç sonu: puan %d, kazanan %s" % [_combat.get_score(_a), "oyuncu" if _winner == _a else str(_winner)])
	_expect(_winner == _a, "Maç bitmedi ya da yanlış kazanan")
	_expect(_combat.get_score(_a) == _combat.knockdowns_to_win, "Maç %d puanda bitmedi" % _combat.knockdowns_to_win)

	# 8) Yeni maç: puanlar sıfırlanır.
	_combat.restart_match()
	_expect(_combat.get_score(_a) == 0 and not _combat.is_match_over(), "Yeni maçta puanlar sıfırlanmadı")

	# 9) Gerçek savuruş: Space ile rakibin denge çubuğu azalmalı.
	_b.knockdown_time = 1.5
	_a.request_teleport(Transform2D(0.0, Vector2(760, surface_y - 45.0)))
	_b.request_teleport(Transform2D(0.0, Vector2(855, surface_y - 45.0)))
	await _wait(1.0)
	var before_swing: float = _b.poise
	# Oyuncu gibi kısa bas-bırak; fizik her seferinde birebir aynı değil, 3 deneme hakkı.
	var tries: int = 0
	while tries < 3 and _b.poise >= before_swing and not _b.is_down():
		tries += 1
		_a.swing_pressed = true
		await _wait(0.05)
		_a.swing_pressed = false
		await _wait(0.9)
	print("Gerçek savuruş: rakibin dengesi %.0f → %.0f (%d deneme)" % [before_swing, _b.poise, tries])
	_expect(_b.poise < before_swing or _b.is_down(), "Space savuruşu rakibe hasar vermedi")

	print("")
	if _failures.is_empty():
		print("SONUÇ: TÜM KONTROLLER GEÇTİ")
	else:
		print("SONUÇ: %d KONTROL BAŞARISIZ" % _failures.size())
		for f in _failures:
			print("  - " + f)
	get_tree().quit(0 if _failures.is_empty() else 1)


func _spawn(pos: Vector2, surface_y: float, parent: Node) -> CharacterPhysics:
	var f: CharacterPhysics = FighterScene.instantiate()
	f.sword_scene = SwordScene
	f.position = pos
	parent.add_child(f)
	f.surface_y = surface_y
	return f


## Saldıranın (A) kılıcı B'ye bu hızla çarpmış gibi davranır.
func _hit(speed: float) -> void:
	_a.sword_hit.emit(_b, speed, _b.global_position)


func _wait(seconds: float) -> void:
	for i in int(seconds * Engine.physics_ticks_per_second):
		await get_tree().physics_frame


func _expect(ok: bool, message: String) -> void:
	if not ok:
		_failures.append(message)
