extends Node
## Aşama 2 otomatik testi: karakter hareketi.
## Klavye kullanılmaz; karakterin kontrol girdileri (move_input, jump_pressed, dive_held)
## doğrudan doldurulur. Yapay zekâ da ileride aynı yolu kullanacak.
##
## Editörden: bu sahneyi aç → F6. Sonuç Çıktı panelinde, ~15 sn sürer.
## Komut satırı: godot --headless --fixed-fps 60 --path <ULU_PUSAT> res://tests/gameplay/movement_test.tscn

const Trampoline := preload("res://scripts/physics/trampoline_system.gd")
const CharacterPhysics := preload("res://scripts/character/character_physics.gd")
const ArenaScene := preload("res://scenes/arena/arena.tscn")
const FighterScene := preload("res://scenes/characters/fighter.tscn")

var _failures := PackedStringArray()
var _tramp: Trampoline
var _fighter: CharacterPhysics
var _surface_y: float = 0.0
var _unstable: bool = false


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	print("\n=== ULU PUSAT — Aşama 2 hareket testi ===")
	var arena: Node2D = ArenaScene.instantiate()
	add_child(arena)
	_tramp = arena.get_node("Trampoline")
	_tramp.mode = Trampoline.Mode.SPRING
	_surface_y = _tramp.get_surface_y()
	_fighter = FighterScene.instantiate()
	_fighter.position = Vector2(700, _surface_y - 60.0)
	arena.add_child(_fighter)
	_fighter.surface_y = _surface_y

	# 1) Durulma: karakter trambolinde dik ve dengede durmalı.
	await _wait(1.5)
	_expect(_fighter.is_grounded, "Durulma: karakter yerde değil")
	_expect(_fighter.is_balanced, "Durulma: karakter dengede değil")
	_expect(absf(rad_to_deg(_fighter.get_tilt())) < 10.0,
		"Durulma: karakter dik değil (eğim %.0f°)" % rad_to_deg(_fighter.get_tilt()))

	# 2) Yatay hareket ve durma.
	var x0: float = _fighter.global_position.x
	_fighter.move_input = 1.0
	await _wait(1.0)
	var moved: float = _fighter.global_position.x - x0
	var vx: float = _fighter.linear_velocity.x
	print("Yürüme: 1 sn'de %.0f px, hız %.0f px/s" % [moved, vx])
	_expect(moved > 100.0, "Yürüme: karakter yeterince ilerlemedi (%.0f px)" % moved)
	_expect(vx <= _fighter.max_ground_speed * 1.15, "Yürüme: hız sınırı aşıldı (%.0f px/s)" % vx)
	_fighter.move_input = 0.0
	await _wait(1.0)
	print("Durma: tuş bırakıldıktan 1 sn sonra hız %.0f px/s" % _fighter.linear_velocity.x)
	_expect(absf(_fighter.linear_velocity.x) < 60.0, "Durma: karakter yavaşlamadı")

	# 3) Zıplama.
	await _wait(0.5)
	# Tepe, karakterin durduğu yerden (trambolin çökmesi dahil) ölçülür; W kısa basılır.
	var stand_y: float = _fighter.get_bottom_y()
	_fighter.jump_pressed = true
	var apex: float = 0.0
	for i in int((90) * Engine.physics_ticks_per_second / 60.0):
		await get_tree().physics_frame
		if i == 2:
			_fighter.jump_pressed = false
		_check_finite()
		apex = maxf(apex, stand_y - _fighter.get_bottom_y())
	print("Zıplama: tepe %.0f px (duruş çökmesi %.0f px)" % [apex, stand_y - _surface_y])
	# Zıplama yüksekliği Efecan onaylı his; limb sürüklemesiyle ~95 px. Sabitler değişmesin.
	_expect(apex > 80.0, "Zıplama: karakter yeterince yükselmedi (%.0f px)" % apex)
	_expect(apex < 760.0, "Zıplama: karakter tavana kadar çıktı (%.0f px)" % apex)

	# 4) Havada dönüş: havadayken D tuşu karakteri saat yönünde döndürmeli.
	_fighter.request_teleport(Transform2D(0.0, Vector2(960, _surface_y - 450.0)))
	await _wait(0.1)
	_fighter.move_input = 1.0
	await _wait(0.4)
	var spin: float = _fighter.angular_velocity
	_fighter.move_input = 0.0
	print("Havada dönüş: 0.4 sn sonra %.1f rad/s" % spin)
	_expect(spin > 2.0, "Havada dönüş: karakter dönmedi (%.1f rad/s)" % spin)

	# 5) Devrilme ve boşta kendiliğinden doğrulma.
	_fighter.request_teleport(Transform2D(PI * 0.5, Vector2(960, _surface_y - 25.0)))
	await _wait(0.2)
	_expect(not _fighter.is_balanced, "Devrilme: yan yatan karakter devrik sayılmadı")
	var still_down: bool = not _fighter.is_balanced
	var recovered_after: float = -1.0
	for i in int((240) * Engine.physics_ticks_per_second / 60.0):
		await get_tree().physics_frame
		_check_finite()
		if _fighter.is_balanced:
			recovered_after = float(i) / Engine.physics_ticks_per_second
			break
	print("Doğrulma: %s" % ("%.2f sn" % recovered_after if recovered_after >= 0.0 else "olmadı"))
	_expect(not still_down or recovered_after >= 0.0, "Doğrulma: boşta 4 sn içinde ayağa kalkamadı")

	# 6) Dalış (S): aynı yükseklikten S basılı düşen karakter daha yükseğe sekmeli.
	var plain_apex: float = await _drop_apex(false)
	var dive_apex: float = await _drop_apex(true)
	print("Dalış: S'siz tepe %.0f px, S'li tepe %.0f px" % [plain_apex, dive_apex])
	_expect(dive_apex > plain_apex + 30.0, "Dalış: S ile daha yükseğe sekmedi")
	_expect(dive_apex < 790.0, "Dalış: karakter tavana çarptı")

	# 7) Kafa üstü düşme: ters (180°) bırakılan karakter ayakları üstüne inmeli.
	_fighter.request_teleport(Transform2D(PI, Vector2(960, _surface_y - 300.0)))
	await _wait(0.1)
	var worst_on_ground: float = 0.0
	var landed_ground_frames: int = 0
	for i in int((120) * Engine.physics_ticks_per_second / 60.0):
		await get_tree().physics_frame
		_check_finite()
		if _fighter.is_grounded:
			landed_ground_frames += 1
			if landed_ground_frames > 12:  # temasın ilk ~0.2 sn'sinden sonra
				worst_on_ground = maxf(worst_on_ground, absf(rad_to_deg(_fighter.get_tilt())))
	print("Kafa üstü: yere indikten sonra en büyük eğim %.0f°" % worst_on_ground)
	_expect(worst_on_ground < 110.0, "Kafa üstü: karakter ters kaldı (%.0f°)" % worst_on_ground)

	_expect(not _unstable, "Kararlılık: NaN ya da arena dışına çıkma")

	print("")
	if _failures.is_empty():
		print("SONUÇ: TÜM KONTROLLER GEÇTİ")
	else:
		print("SONUÇ: %d KONTROL BAŞARISIZ" % _failures.size())
		for f in _failures:
			print("  - " + f)
	get_tree().quit(0 if _failures.is_empty() else 1)


## Karakteri 300 px yükseklikten bırakır, ilk sekmeden sonraki tepe yüksekliğini döndürür.
func _drop_apex(dive: bool) -> float:
	_fighter.request_teleport(Transform2D(0.0, Vector2(960, _surface_y - 340.0)))
	await _wait(0.1)
	_fighter.dive_held = dive
	var bounced: bool = false
	var apex: float = 0.0
	for i in int((150) * Engine.physics_ticks_per_second / 60.0):
		await get_tree().physics_frame
		_check_finite()
		var h: float = _surface_y - _fighter.get_bottom_y()
		if not bounced:
			if _fighter.linear_velocity.y < -50.0 and h < 50.0:
				bounced = true
				_fighter.dive_held = false
		else:
			apex = maxf(apex, h)
	_fighter.dive_held = false
	return apex


func _wait(seconds: float) -> void:
	for i in int(seconds * Engine.physics_ticks_per_second):
		await get_tree().physics_frame
		_check_finite()


func _check_finite() -> void:
	var p: Vector2 = _fighter.global_position
	if not p.is_finite() or p.x < 0.0 or p.x > 1920.0 or p.y < -100.0 or p.y > 1200.0:
		_unstable = true


func _expect(ok: bool, message: String) -> void:
	if not ok:
		_failures.append(message)
