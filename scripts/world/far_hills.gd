extends MeshInstance3D
## Ufuktaki sıradağlar. Biçim, kendi kendini büken gürültüyle (domain warping) kurulur: düz koniler yerine kıvrılan sırtlar,
## yarıklar ve yamaçlar. Oyuncunun çevresinde halka olarak durur, gölge düşürmez.

const AROUND := 360
const DEEP := 22


func build(near: float, far: float, tall: float, seed_no: int = 7) -> void:
	var warp := FastNoiseLite.new()
	warp.seed = seed_no
	warp.frequency = 1.0
	warp.fractal_octaves = 3
	var ridge := FastNoiseLite.new()
	ridge.seed = seed_no + 5
	ridge.frequency = 1.0
	ridge.noise_type = FastNoiseLite.TYPE_PERLIN
	ridge.fractal_type = FastNoiseLite.FRACTAL_RIDGED
	ridge.fractal_octaves = 5
	ridge.fractal_gain = 0.48
	var p := PackedVector3Array()
	var high := PackedFloat32Array()
	for i in AROUND + 1:
		var a: float = TAU * (i % AROUND) / AROUND
		for k in DEEP + 1:
			var t: float = float(k) / DEEP
			var r: float = lerpf(near, far, t)
			var q := Vector2(sin(a), cos(a)) * (3.0 + 2.2 * t)
			var w := Vector2(warp.get_noise_2d(q.x * 0.55, q.y * 0.55), warp.get_noise_2d(q.x * 0.55 + 31.7, q.y * 0.55 - 12.3))
			var w2 := Vector2(warp.get_noise_2d((q.x + w.x * 2.4) * 1.1 + 7.0, (q.y + w.y * 2.4) * 1.1), warp.get_noise_2d((q.x + w.x * 2.4) * 1.1, (q.y + w.y * 2.4) * 1.1 + 19.0))
			var f: Vector2 = q + w * 1.1 + w2 * 0.55
			var h: float = 0.5 + 0.5 * ridge.get_noise_2d(f.x * 0.95, f.y * 0.95)
			var mass: float = 0.35 + 0.65 * smoothstep(-0.45, 0.55, warp.get_noise_2d(q.x * 0.33 + 60.0, q.y * 0.33))
			h = pow(h, 1.6) * mass * smoothstep(0.0, 0.62, t)
			high.append(h)
			p.append(Vector3(sin(a) * r, h * tall - 2.0, cos(a) * r))
	var row: int = DEEP + 1
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in AROUND + 1:
		for k in row:
			var n0: int = i * row + k
			var side: Vector3 = p[mini(i + 1, AROUND) * row + k] - p[maxi(i - 1, 0) * row + k]
			var deep: Vector3 = p[i * row + mini(k + 1, DEEP)] - p[i * row + maxi(k - 1, 0)]
			var n: Vector3 = side.cross(deep).normalized()
			if n.y < 0.0:
				n = -n
			st.set_normal(n)
			st.set_color(Color(0.5 + 0.5 * warp.get_noise_3dv(p[n0] * 0.06), 0, 0))
			st.set_uv2(Vector2(high[n0], 1.0 - n.y))
			st.add_vertex(p[n0])
	for i in AROUND:
		for k in DEEP:
			var a0: int = i * row + k
			for j: int in [a0, a0 + 1, a0 + row, a0 + row, a0 + 1, a0 + row + 1]:
				st.add_index(j)
	mesh = st.commit()
	var m := ShaderMaterial.new()
	m.shader = preload("res://assets/world/shaders/uzak_dag.gdshader")
	material_override = m
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
