extends "res://scripts/world/opening/opening_scene.gd"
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
	var b := BoxMesh.new()
	b.size = Vector3(0.055, 1.0, 0.012)
	blade.add_child(_mesh(b, _mat_b, Vector3(0, -0.1, 0), false))
	var guard := BoxMesh.new()
	guard.size = Vector3(0.26, 0.035, 0.05)
	blade.add_child(_mesh(guard, _mat("altin"), Vector3(0, 0.42, 0), false))
	_rod(blade, Vector3(0, 0.42, 0), Vector3(0, 0.62, 0), 0.017, 0.015, _mat("deri"))
	var eagle := PrismMesh.new()                    # kartal başı kabza (kaba)
	eagle.size = Vector3(0.09, 0.07, 0.04)
	blade.add_child(_mesh(eagle, _mat("altin"), Vector3(0.015, 0.65, 0), false))
	_lamp = OmniLight3D.new()
	_lamp.light_color = Color(1.0, 0.72, 0.38)
	_lamp.position = Vector3(0.3, 1.3, 0.8)
	_lamp.omni_range = 3.0
	add_child(_lamp)
	smoke(Vector3(0, 0.3, -0.8), 1.6, Color(0.10, 0.10, 0.14, 0.35), 0.5, 40)
	shot(Vector3(0, 1.1, 2.3), Vector3(0, 1.02, 0), 40.0)
	shine(0.0)


func shine(k: float) -> void:
	_mat_b.emission_energy_multiplier = 2.2 * k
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
