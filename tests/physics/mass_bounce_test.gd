extends Node
## Aşama 1 otomatik testi: kütle ve sekme.
##
## Her trambolin modelinde 60, 120 ve 200 kg'lık bir gövdeyi aynı yükseklikten bırakır,
## SIM_SECONDS boyunca simüle eder ve şunları ölçer:
##   - ilk sekmeden sonraki tepe yüksekliği,
##   - trambolinde en fazla ne kadar çöktüğü,
##   - sayısal kararlılık (NaN yok, sert tabanı delip geçmiyor, arenadan kaçmıyor).
## Sonuçları tablo olarak yazdırır; bir kontrol başarısız olursa çıkış kodu 1 olur.
##
## Çalıştırma (Godot klasöründe):
##   godot --headless --path <ULU_PUSAT klasörü> res://tests/physics/mass_bounce_test.tscn
## Editörden: bu sahneyi açıp F6 (Geçerli sahneyi çalıştır). Sonuç "Çıktı" panelinde.

const Trampoline := preload("res://scripts/physics/trampoline_system.gd")
const TestBody := preload("res://scripts/physics/test_body.gd")
const ArenaScene := preload("res://scenes/arena/arena.tscn")
const BodyScene := preload("res://scenes/characters/test_body.tscn")

const MASSES: Array[float] = [60.0, 120.0, 200.0]
## Gövdenin alt ucunun yüzeyden yüksekliği (piksel).
const DROP_HEIGHT: float = 360.0
const SIM_SECONDS: float = 4.0

var _failures: PackedStringArray = PackedStringArray()


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	print("\n=== ULU PUSAT — Aşama 1 kütle ve sekme testi ===")
	print("Bırakma yüksekliği: %.0f px, süre: %.1f sn, fizik: %d Hz\n" % [
		DROP_HEIGHT, SIM_SECONDS, Engine.physics_ticks_per_second])
	print("%-8s %8s %12s %12s %10s %8s" % ["Model", "Kütle", "İlk tepe", "En derin", "Sekme", "Kararlı"])

	var by_mode: Dictionary = {}
	for mode: Trampoline.Mode in [Trampoline.Mode.RESTITUTION, Trampoline.Mode.SPRING]:
		var rows: Array[Dictionary] = []
		for m in MASSES:
			var r: Dictionary = await _simulate(mode, m)
			rows.append(r)
			print("%-8s %6.0f kg %9.0f px %9.0f px %10d %8s" % [
				"Sekme" if mode == Trampoline.Mode.RESTITUTION else "Yay",
				m, r.first_apex, r.max_sink, r.bounces, "evet" if r.stable else "HAYIR"])
		by_mode[mode] = rows

	_check(by_mode)

	print("")
	if _failures.is_empty():
		print("SONUÇ: TÜM KONTROLLER GEÇTİ")
	else:
		print("SONUÇ: %d KONTROL BAŞARISIZ" % _failures.size())
		for f in _failures:
			print("  - " + f)
	get_tree().quit(0 if _failures.is_empty() else 1)


func _simulate(mode: Trampoline.Mode, mass: float) -> Dictionary:
	var arena: Node2D = ArenaScene.instantiate()
	add_child(arena)
	var tramp: Trampoline = arena.get_node("Trampoline")
	tramp.mode = mode
	var surface_y: float = tramp.get_surface_y()

	var body: TestBody = BodyScene.instantiate()
	body.mass = mass
	body.position = Vector2(tramp.global_position.x, surface_y - DROP_HEIGHT - body.size.y * 0.5)
	arena.add_child(body)
	body.surface_y = surface_y

	var floor_y: float = surface_y + tramp.max_depth
	var stable: bool = true
	var frames: int = int(SIM_SECONDS * Engine.physics_ticks_per_second)
	for i in frames:
		await get_tree().physics_frame
		var pos: Vector2 = body.global_position
		if not pos.is_finite():
			stable = false
			break
		# Sert tabanı delip geçme veya arenadan kaçma.
		if body.get_bottom_y() > floor_y + 5.0 or pos.y < -100.0 or pos.x < 0.0 or pos.x > 1920.0:
			stable = false

	var result: Dictionary = {
		"mass": mass,
		"first_apex": body.get_first_apex(),
		"max_sink": maxf(body.max_sink_depth, 0.0),
		"bounces": body.bounce_count,
		"stable": stable,
	}
	arena.queue_free()
	await get_tree().physics_frame
	await get_tree().physics_frame
	return result


func _check(by_mode: Dictionary) -> void:
	for mode: int in by_mode:
		var model_name: String = "Sekme" if mode == Trampoline.Mode.RESTITUTION else "Yay"
		for r: Dictionary in by_mode[mode]:
			if not r.stable:
				_failures.append("%s / %.0f kg: kararsız (NaN, delip geçme ya da kaçma)" % [model_name, r.mass])
			if r.bounces < 1 or r.first_apex < DROP_HEIGHT * 0.2:
				_failures.append("%s / %.0f kg: yeterince sekmedi (ilk tepe %.0f px)" % [model_name, r.mass, r.first_apex])

	# Sekme modeli: sonsuz kütleli zeminde tepe yüksekliği kütleden bağımsız olmalı (GDD §10).
	var rest: Array = by_mode[Trampoline.Mode.RESTITUTION]
	var lo: float = INF
	var hi: float = -INF
	for r: Dictionary in rest:
		lo = minf(lo, r.first_apex)
		hi = maxf(hi, r.first_apex)
	if hi > 0.0 and (hi - lo) / hi > 0.10:
		_failures.append("Sekme modeli: tepe yükseklikleri kütleye göre %%%.0f farklı (beklenen < %%10)" % [(hi - lo) / hi * 100.0])

	# Yay modeli: ağır gövde daha derine çökmeli.
	var spring: Array = by_mode[Trampoline.Mode.SPRING]
	for i in range(1, spring.size()):
		if spring[i].max_sink <= spring[i - 1].max_sink:
			_failures.append("Yay modeli: %.0f kg, %.0f kg'dan daha derine çökmedi" % [spring[i].mass, spring[i - 1].mass])
