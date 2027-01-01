extends Node
## Aşama 5 otomatik testi: rakip yapay zekâsı.
## Kontroller: yapay zekâ uzaktaki rakibe yaklaşır, vurur (denge hasarı verir),
## karşı taraf savururken en az bir kez savunmaya geçer, maç boyunca kararlı kalır.
## Yapay zekâ yalnızca girdileri doldurur; fizik oyuncuyla aynıdır.
##
## Editörden: bu sahneyi aç → F6 (~20 sn). Komut satırı:
## godot --headless --fixed-fps 60 --path <ULU_PUSAT> res://tests/gameplay/ai_test.tscn

const Trampoline := preload("res://scripts/physics/trampoline_system.gd")
const CharacterPhysics := preload("res://scripts/character/character_physics.gd")
const CombatSystem := preload("res://scripts/combat/combat_system.gd")
const EnemyAI := preload("res://scripts/ai/enemy_ai.gd")
const ArenaScene := preload("res://scenes/arena/arena.tscn")
const FighterScene := preload("res://scenes/characters/fighter.tscn")
const SwordScene := preload("res://scenes/combat/sword.tscn")

var _failures := PackedStringArray()
var _unstable: bool = false


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	print("\n=== ULU PUSAT — Aşama 5 yapay zekâ testi ===")
	var arena: Node2D = ArenaScene.instantiate()
	add_child(arena)
	var tramp: Trampoline = arena.get_node("Trampoline")
	var surface_y: float = tramp.get_surface_y()

	var dummy: CharacterPhysics = _spawn(Vector2(500, surface_y - 60.0), surface_y, arena)
	var bot: CharacterPhysics = _spawn(Vector2(1400, surface_y - 60.0), surface_y, arena)
	var ai: EnemyAI = EnemyAI.new()
	bot.add_child(ai)
	ai.attack_cooldown = 0.6
	var combat: CombatSystem = CombatSystem.new()
	add_child(combat)
	var hits: Array[int] = [0]
	combat.hit_landed.connect(func(a: Node2D, _t: Node2D, _d: float, _p: Vector2, _s: float) -> void:
		if a == bot:
			hits[0] += 1)

	# 1) Yaklaşma ve vurma.
	var start_dist: float = absf(bot.global_position.x - dummy.global_position.x)
	var min_dist: float = start_dist
	for i in int((8 * 60) * Engine.physics_ticks_per_second / 60.0):
		await _step(bot, dummy)
		min_dist = minf(min_dist, absf(bot.global_position.x - dummy.global_position.x))
		if hits[0] > 0 and i > 120:
			break
	print("Yaklaşma: mesafe %.0f → en az %.0f px, yapay zekânın vuruşu: %d" % [start_dist, min_dist, hits[0]])
	_expect(min_dist < ai.attack_range + 40.0, "Yapay zekâ rakibe yaklaşmadı")
	_expect(hits[0] >= 1, "Yapay zekâ 8 sn içinde hiç vuramadı")

	# 2) Savunma: kukla art arda savurur, yapay zekâ en az bir kez savunmalı.
	ai.block_chance = 1.0
	var guarded: bool = false
	for i in int((6 * 60) * Engine.physics_ticks_per_second / 60.0):
		if i % 50 == 0:
			dummy.swing_pressed = true
		await _step(bot, dummy)
		if bot.guard_held:
			guarded = true
	print("Savunma: %s" % ("görüldü" if guarded else "görülmedi"))
	_expect(guarded, "Yapay zekâ karşı savuruşta hiç savunmaya geçmedi")

	# 3) Kapatılınca hareketsiz kalır.
	ai.enabled = false
	await _step(bot, dummy)
	_expect(bot.move_input == 0.0 and not bot.swing_held and not bot.guard_held, "Kapalı yapay zekâ girdi vermeye devam etti")

	_expect(not _unstable, "Kararlılık: NaN ya da arena dışına çıkma")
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


func _step(a: CharacterPhysics, b: CharacterPhysics) -> void:
	await get_tree().physics_frame
	for f in [a, b]:
		var p: Vector2 = f.global_position
		if not p.is_finite() or p.x < 0.0 or p.x > 1920.0 or p.y < -100.0 or p.y > 1200.0:
			_unstable = true


func _expect(ok: bool, message: String) -> void:
	if not ok:
		_failures.append(message)
