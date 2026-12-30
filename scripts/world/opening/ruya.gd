extends "res://scripts/world/opening/tent_things.gd"
## 2. Bu kez: karanlıkta Pusat kısaca parlar ve söner; uzun sessizlik; sonra sahibi belli olmayan söz.

const QUIET := 4.0

var blade: Node3D
var _mat_b: StandardMaterial3D
var _lamp: OmniLight3D


func build() -> void:
	gloom(Color(0.004, 0.004, 0.007), Color(0.2, 0.2, 0.3), 0.05)
	blade = Node3D.new()
	blade.position = Vector3(0, 1.0, 0)
	blade.rotation.z = 0.12
	add_child(blade)
	_mat_b = plain(Color(1.0, 0.74, 0.34), 0.3, 1.0)
	for s: float in [-1.0, 1.0]:                        # hafif eğri, ortası sırtlı namlu; ucu aşağıda
		_sheet(func(u: float, v: float) -> Vector3:
			var w: float = 0.030 * (1.0 - 0.95 * smoothstep(0.86, 1.0, v))
			var x: float = (u - 0.5) * 2.0
			return Vector3(x * w - 0.075 * v * v, 0.40 - 1.02 * v, s * 0.0065 * (1.0 - absf(x)) * (1.0 - 0.6 * v)), 8, 30, _mat_b, Vector2.ONE, blade).set_meta("namlu", true)
	_rod(blade, Vector3(-0.125, 0.41, 0), Vector3(0.125, 0.41, 0), 0.016, 0.016, _mat("altin"))
	for s: float in [-1.0, 1.0]:
		_rod(blade, Vector3(s * 0.12, 0.41, 0), Vector3(s * 0.155, 0.385, 0), 0.019, 0.006, _mat("altin"))
	_rod(blade, Vector3(0, 0.42, 0), Vector3(0.008, 0.60, 0), 0.017, 0.015, _mat("deri"))
	_lathe([Vector2(0.016, 0), Vector2(0.026, 0.02), Vector2(0.030, 0.045), Vector2(0.022, 0.07), Vector2(0.001, 0.082)], _mat("altin"), Vector3(0.008, 0.59, 0), blade, 14)     # kartal başı
	_rod(blade, Vector3(0.028, 0.64, 0), Vector3(0.070, 0.618, 0), 0.016, 0.002, _mat("altin"))
	_lamp = OmniLight3D.new()
	_lamp.light_color = Color(1.0, 0.72, 0.38)
	_lamp.position = Vector3(0.3, 1.3, 0.8)
	_lamp.omni_range = 3.0
	add_child(_lamp)
	smoke(Vector3(0, 0.3, -0.8), 1.6, Color(0.10, 0.10, 0.14, 0.35), 0.5, 40)
	shot(Vector3(0, 1.1, 2.3), Vector3(0, 1.02, 0), 40.0)
	shine(0.0)


func shine(k: float) -> void:
	for m: Node in blade.get_children():
		if m.has_meta("namlu"):
			(m.material_override as StandardMaterial3D).emission_energy_multiplier = 2.2 * k
	_lamp.light_energy = 2.2 * k
	blade.visible = k > 0.01


func play() -> void:
	d.hud.black(0.0)
	tell(0, false)
	var t0: float = t
	while t - t0 < 4.6:
		shine(smoothstep(0.4, 1.8, t - t0) * (1.0 - smoothstep(2.8, 4.5, t - t0)))
		await tick
	shine(0.0)
	d.hud.black(1.0)
	await tell(1)
	await wait(QUIET)
	for i in range(2, steps.size()):
		await tell(i)
		await wait(0.5)
	await wait(0.6)
