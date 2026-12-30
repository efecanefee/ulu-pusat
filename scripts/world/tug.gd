extends "res://scripts/world/spear.gd"
## Emir'in taşıdığı tuğ: yedi boyun ortak sancağı. Uzun sapın tepesinde her boyun bağladığı bir tutam at kılı sarkar.
## Reis kılları kesmiştir: tuğ önce çıplaktır, kazanılan her boyda bir tutam eklenir (0-7).

const COATS := [Color(0.70, 0.64, 0.55), Color(0.10, 0.08, 0.075), Color(0.42, 0.20, 0.09), Color(0.52, 0.36, 0.18), Color(0.26, 0.15, 0.09), Color(0.36, 0.34, 0.33), Color(0.60, 0.47, 0.28)]


func raise(tufts: int, height: float = 2.75) -> void:
	_rod(0.0185, 0.0150, height, height * 0.5, "ahsap")
	_rod(0.0165, 0.0195, 0.09, 0.045, "deri_koyu")
	_rod(0.0205, 0.0205, 0.20, height * 0.46, "deri_koyu")          # el yeri
	_rod(0.0250, 0.0190, 0.030, height - 0.07, "ahsap")             # tepedeki yontma başlık
	_rod(0.0070, 0.0230, 0.055, height - 0.028, "ahsap")
	for i in 7:                                                      # yedi boyun yedi bağı: kıl kesilse de bağ durur
		_rod(0.0185, 0.0185, 0.014, height - 0.13 - i * 0.075, "deri_koyu")
	for i in clampi(tufts, 0, 7):
		_tuft(height - 0.13 - i * 0.075, COATS[i], 11 + i)


## Tek boyun tutamı: sapı saran, aşağı sarkan uzun kuyruk kılı.
func _tuft(top: float, coat: Color, seed_no: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_no
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	const STEPS := 7
	const LOCKS := 40
	var base: int = 0
	for i in LOCKS:
		var a: float = TAU * i / LOCKS * 3.0 + rng.randf() * 0.4
		var out := Vector3(sin(a), 0.0, cos(a))
		var across := Vector3(cos(a), 0.0, -sin(a))
		var long: float = rng.randf_range(0.30, 0.50)
		var flare: float = rng.randf_range(0.02, 0.085)
		var wide: float = rng.randf_range(0.018, 0.034)
		var col: int = rng.randi() % 8
		for k in STEPS + 1:
			var t: float = float(k) / STEPS
			var p: Vector3 = Vector3(0, top - long * t, 0) + out * (0.019 + 0.034 * sin(PI * minf(1.0, t * 1.5)) + flare * t) + across * 0.012 * sin(t * 5.0 + i)
			for side: float in [-1.0, 1.0]:
				st.set_normal((out + across * side * 0.4).normalized())
				st.set_tangent(Plane(across, 1))
				st.set_uv(Vector2((col + 0.5 + side * 0.47) / 8.0, t))
				st.add_vertex(p + across * side * wide * 0.5 * (1.0 - 0.45 * t))
			if k > 0:
				var q: int = base + k * 2
				for j: int in [q - 2, q - 1, q + 1, q - 2, q + 1, q]:
					st.add_index(j)
		base += (STEPS + 1) * 2
	var mi: MeshInstance3D = _mesh(st.commit(), "puskul")
	_manes.append(mi)
	var m: ShaderMaterial = Kit.material("puskul").duplicate()
	m.set_shader_parameter("renk", coat)
	if m.next_pass:
		m.next_pass = m.next_pass.duplicate()
		m.next_pass.set_shader_parameter("renk", coat)
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
