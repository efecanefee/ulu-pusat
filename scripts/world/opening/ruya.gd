extends "res://scripts/world/opening/tent_things.gd"
## 2. Bu kez: karanlıkta Pusat kısaca parlar ve söner; uzun sessizlik; sonra sahibi belli olmayan söz.

const Pusat := preload("res://scripts/world/pusat_model.gd")

const QUIET := 4.0

var blade: Pusat
var _lamp: OmniLight3D


func build() -> void:
	gloom(Color(0.004, 0.004, 0.007), Color(0.2, 0.2, 0.3), 0.05)
	blade = Pusat.new()
	blade.position = Vector3(0, 1.36, 0)
	add_child(blade)
	blade.build()
	_lamp = OmniLight3D.new()
	_lamp.light_color = Color(1.0, 0.72, 0.38)
	_lamp.position = Vector3(0.3, 1.3, 0.8)
	_lamp.omni_range = 3.0
	add_child(_lamp)
	smoke(Vector3(0, 0.3, -0.8), 1.6, Color(0.10, 0.10, 0.14, 0.35), 0.5, 40)
	shot(Vector3(0.25, 1.16, 1.75), Vector3(0, 1.03, 0), 40.0)
	shine(0.0)


func shine(k: float) -> void:
	blade.shine(k)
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
