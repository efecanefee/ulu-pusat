extends "res://scripts/world/pusat_model.gd"
## Yanan çadırın iskeleti: çapraz kafes duvar, kapı çatısı, tepe çemberine çıkan uyluk ağaçları, asılı kalmış keçe parçaları ve alevler.
## fall: 0 ayakta .. 1 çökmüş.

const FLAME := preload("res://assets/world/shaders/alev.gdshader")
const WOOD := preload("res://assets/world/shaders/kozlu_ahsap.gdshader")

static var _fire: ShaderMaterial

var flames: Array[MeshInstance3D] = []


static func fire() -> ShaderMaterial:
	if _fire == null:
		_fire = ShaderMaterial.new()
		_fire.shader = FLAME
		_fire.set_shader_parameter("kareler", load("res://assets/world/tex/alev_kare.webp"))
	return _fire


static func forget() -> void:
	_fire = null


func flame(at: Vector3, size: Vector2, turn: float) -> MeshInstance3D:
	var q := QuadMesh.new()
	q.size = size
	var mi := MeshInstance3D.new()
	mi.mesh = q
	mi.material_override = fire()
	mi.position = at + Vector3.UP * size.y * 0.5
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.set_instance_shader_parameter("sira", turn)
	add_child(mi)
	flames.append(mi)
	return mi


## burning: alev sayısı (0 = yalnızca kor).
func skeleton(r: float, seed_no: int, fall: float, burning: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_no
	var wood := ShaderMaterial.new()
	wood.shader = WOOD
	var tall: float = 1.62
	var n: int = 44
	var gone := func(a: float) -> float: return clampf(1.0 - fall * (0.75 + 0.9 * sin(a * 2.0 + seed_no) + 0.45 * sin(a * 5.0 + seed_no * 2.0)), 0.06, 1.0)      # kafesin o yandaki boyu
	for dir: float in [-1.0, 1.0]:                           # çapraz çıtalar
		for i in n:
			var a0: float = i * TAU / n
			if absf(wrapf(a0, -PI, PI)) < 0.17:
				continue
			var was := Vector3.INF
			for k in 7:
				var f: float = k / 6.0
				var a: float = a0 + dir * f * 0.62
				if absf(wrapf(a, -PI, PI)) < 0.17 or f > (gone.call(a) as float) + rng.randf_range(-0.08, 0.05):
					break
				var rr: float = r + 0.012 * dir - 0.25 * fall * f * f
				var p := Vector3(sin(a) * rr, f * tall, cos(a) * rr)
				if was != Vector3.INF:
					_wire(was, p, 0.017, wood)
				was = p
	for s: float in [-1.0, 1.0]:                             # kapı
		_wire(Vector3(s * 0.50, 0, r), Vector3(s * 0.50, 1.62 - 0.5 * fall * (s + 1.0), r), 0.05, wood)
	if fall < 0.6:
		_wire(Vector3(-0.58, 1.60, r), Vector3(0.58, 1.60, r), 0.05, wood)
	var hub := Vector3(0.3 * fall, 2.95 - 1.9 * fall, -0.5 * fall)
	for i in 30:                                            # uyluk ağaçları
		if rng.randf() < 0.15 + 0.45 * fall:
			continue
		var a: float = i * TAU / 30.0
		var from := Vector3(sin(a) * r, tall * (gone.call(a) as float), cos(a) * r)
		var to: Vector3 = hub + Vector3(sin(a), 0, cos(a)) * 0.45
		if rng.randf() < 0.25:                                # yanıp kopmuş
			to = from.lerp(to, rng.randf_range(0.3, 0.7))
		_wire(from, to, 0.026, wood)
	for i in 20:                                            # tepe çemberi
		var a: float = i * TAU / 20.0
		var b: float = (i + 1) * TAU / 20.0
		_wire(hub + Vector3(sin(a), 0, cos(a)) * 0.45, hub + Vector3(sin(b), 0, cos(b)) * 0.45, 0.035, wood)
	var felt: StandardMaterial3D = _tint("kece_kara", Color(0.10, 0.085, 0.08), 3.0)
	felt.cull_mode = BaseMaterial3D.CULL_DISABLED
	for i in 7:                                             # sarkan yanık keçe
		var a0: float = rng.randf() * TAU
		if absf(wrapf(a0, -PI, PI)) < 0.45 or (gone.call(a0) as float) < 0.6:
			continue
		var wide: float = rng.randf_range(0.25, 0.6)
		var low: float = rng.randf_range(0.4, 1.3)
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for j in 9:
			for k in 9:
				var u: float = k / 8.0 - 0.5
				var v: float = j / 8.0
				var a: float = a0 + u * wide * (1.0 - 0.3 * v)
				var rr: float = r + 0.05 + 0.03 * sin(u * 14.0 + i)
				st.set_uv(Vector2(u, v))
				st.add_vertex(Vector3(sin(a) * rr, tall + 0.05 - v * low * (1.0 - 0.35 * absf(sin(u * 11.0 + i * 2.0))), cos(a) * rr))
		for j in 8:
			for k in 8:
				var q: int = j * 9 + k
				for x: int in [q, q + 1, q + 9, q + 1, q + 10, q + 9]:
					st.add_index(x)
		st.generate_normals()
		st.generate_tangents()
		_put(st.commit(), felt)
	_join()
	for i in burning:                                       # alevler duvar boyunca ve tepede
		var a: float = (i + rng.randf_range(-0.3, 0.3)) * TAU / burning
		var big: float = rng.randf_range(0.8, 1.5)
		var top: bool = i % 3 == 2
		flame(Vector3(sin(a), 0, cos(a)) * r * (0.55 if top else 0.97) + Vector3.UP * ((1.3 - fall) if top else 0.0), Vector2(1.5, 2.3) * big, float(i + seed_no))
