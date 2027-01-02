extends Node3D
## Dar geçitteki kuru çalı seti: yolun iki yanında öbek, ortasında atın üstünden geçtiği alçak dallar.
## Aziz meşalesini sürünce yan yana tutuşur ve geçidi ateşle kapatır.

const Kit := preload("res://scripts/world/world_kit.gd")
const Campfire := preload("res://scripts/world/campfire.gd")
const RoadMap := preload("res://scripts/world/road_map.gd")
const WIDE := 8.4                  # yolun ortasından iki yana
const COUNT := 15
const OPEN := 4.3                  # bundan içerisi alçak dallar: at üstünden geçer

var map: RoadMap
var s: float
var lit: int = 0                   # tutuşan öbek sayısı
var _spots: Array = []             # [yan, yer, yükseklik]
var _flames: Array = []            # öbek başına alevler
var _age: Array = []
var _lights: Array[OmniLight3D] = []
var _smoke: GPUParticles3D
var _spark: GPUParticles3D
var _sound: AudioStreamPlayer3D
var _mat: ShaderMaterial
var _t: float = 0.0


func build(road: RoadMap, at_s: float, puff: QuadMesh) -> void:
	map = road
	s = at_s
	var rng := RandomNumberGenerator.new()
	rng.seed = 8
	for i in COUNT:
		var l: float = lerpf(-WIDE, WIDE, i / float(COUNT - 1))
		var low: bool = absf(l) < OPEN
		_spots.append([l, map.point(s + rng.randf_range(-0.25, 0.25), l), 0.26 if low else rng.randf_range(1.0, 1.35)])
	_twigs(rng)
	_rocks(rng)
	_mat = ShaderMaterial.new()
	_mat.shader = preload("res://assets/world/shaders/alev.gdshader")
	_mat.set_shader_parameter("kareler", load(Kit.TEX % "alev_kare"))
	for i in COUNT:
		var mine: Array = []
		for k in 2:
			var q := QuadMesh.new()
			q.size = Vector2(1.75, 2.5) * (1.0 if k == 0 else 0.72)
			var m := MeshInstance3D.new()
			m.mesh = q
			m.material_override = _mat
			m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			m.set_instance_shader_parameter("sira", i * 2.3 + k * 5.1)
			m.position = _spots[i][1] + Vector3(rng.randf_range(-0.3, 0.3), 0.0, (k - 0.5) * 0.7)
			m.visible = false
			add_child(m)
			mine.append([m, q.size.y, rng.randf_range(0.8, 1.2)])
		_flames.append(mine)
		_age.append(-1.0)
	for l: float in [-4.6, 4.6]:
		var o := OmniLight3D.new()
		o.position = map.point(s, l) + Vector3.UP * 1.5
		o.light_color = Color(1.0, 0.52, 0.20)
		o.omni_range = 17.0
		o.light_energy = 0.0
		o.light_volumetric_fog_energy = 1.6
		o.visible = false
		add_child(o)
		_lights.append(o)
	_smoke = _rising(puff, 46, 3.4, Vector3(2.2, 2.6, 0.6), Color(0.17, 0.13, 0.11), Vector2(1.6, 4.2))
	var dot := QuadMesh.new()
	dot.size = Vector2.ONE * 0.05
	var sm := StandardMaterial3D.new()
	sm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	sm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	sm.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	sm.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	sm.vertex_color_use_as_albedo = true
	sm.albedo_texture = Kit.soft_dot()
	dot.material = sm
	_spark = _rising(dot, 70, 1.5, Vector3(3.0, 3.4, 0.4), Color(4.0, 1.9, 0.6), Vector2(0.5, 1.4))
	_sound = AudioStreamPlayer3D.new()
	_sound.stream = Campfire.looped("ates")
	_sound.position = map.point(s, 0.0) + Vector3.UP
	_sound.unit_size = 9.0
	_sound.max_distance = 70.0
	_sound.volume_db = 2.0
	if AudioServer.get_bus_index("SFX") != -1:
		_sound.bus = "SFX"
	add_child(_sound)


## İnce kuru dallardan örülmüş öbekler.
func _twigs(rng: RandomNumberGenerator) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for e: Array in _spots:
		var tall: float = e[2]
		for i in (70 if tall < 0.5 else 190):
			var a: float = rng.randf() * TAU
			var far: float = sqrt(rng.randf())
			var root: Vector3 = e[1] + Vector3(cos(a) * 0.72, 0, sin(a) * 0.62) * far
			root.y = map.height(root.x, -root.z) + rng.randf() * tall * 0.55 * (1.0 - far * 0.6)
			var f: float = rng.randf() * TAU
			var go := Vector3(cos(f), rng.randf_range(0.05, 1.2) * minf(1.0, tall + 0.15), sin(f)).normalized()
			var long: float = rng.randf_range(0.35, 0.95)
			var bend := Vector3(rng.randf_range(-1, 1), rng.randf_range(-0.4, 0.8) * minf(1.0, tall), rng.randf_range(-1, 1)) * 0.22
			var c: float = rng.randf_range(0.65, 1.25)
			st.set_color(Color(c, c * rng.randf_range(0.9, 1.0), c * 0.86))
			_twig(st, root, root + go * long * 0.5 + bend * 0.5, root + go * long, rng.randf_range(0.005, 0.014))
	st.index()
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.36, 0.25, 0.15)
	m.vertex_color_use_as_albedo = true
	m.roughness = 1.0
	m.metallic_specular = 0.15
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = m
	mi.visibility_range_end = 120.0
	add_child(mi)


func _twig(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, r: float) -> void:
	var pts: Array = [a, b, c]
	var go: Vector3 = (c - a).normalized()
	var x: Vector3 = go.cross(Vector3.UP if absf(go.y) < 0.9 else Vector3.RIGHT).normalized()
	var y: Vector3 = go.cross(x)
	for k in 2:
		for j in 3:
			var o0: Vector3 = x * cos(j * TAU / 3.0) + y * sin(j * TAU / 3.0)
			var o1: Vector3 = x * cos((j + 1) * TAU / 3.0) + y * sin((j + 1) * TAU / 3.0)
			var r0: float = r * (1.0 - 0.45 * k)
			var r1: float = r * (0.55 - 0.45 * k)
			for v: Array in [[pts[k] + o0 * r0, o0], [pts[k] + o1 * r0, o1], [pts[k + 1] + o1 * r1, o1], [pts[k] + o0 * r0, o0], [pts[k + 1] + o1 * r1, o1], [pts[k + 1] + o0 * r1, o0]]:
				st.set_normal(v[1])
				st.add_vertex(v[0])


## Geçidi daraltan kayalar: atlılar ateşin çevresinden dolanamaz.
func _rocks(rng: RandomNumberGenerator) -> void:
	for side: float in [-1.0, 1.0]:
		for e: Array in [[-9.0, 8.8, 0.9], [-3.5, 10.4, 1.5], [1.8, 10.2, 1.35], [7.5, 9.6, 1.1], [-6.0, 14.0, 1.7], [2.5, 15.0, 1.9], [11.0, 12.0, 1.2], [-13.0, 11.0, 0.8]]:
			var n: Node3D = Kit.make("yol/kaya_3" if e[2] > 1.3 else "yol/kaya_1")
			var p: Vector3 = map.point(s + e[0], side * (e[1] + rng.randf_range(0.0, 0.6)))
			n.position = p - Vector3.UP * 0.5
			n.rotation.y = rng.randf() * TAU
			n.scale = Vector3.ONE * e[2]
			add_child(n)


func _rising(mesh: QuadMesh, amount: int, life: float, pull: Vector3, col: Color, size: Vector2) -> GPUParticles3D:
	var p := GPUParticles3D.new()
	p.amount = amount
	p.lifetime = life
	p.local_coords = false
	p.emitting = false
	p.position = map.point(s, 0.0) + Vector3.UP * 1.2
	p.visibility_aabb = AABB(Vector3(-14, -2, -8), Vector3(40, 22, 20))
	var m := ParticleProcessMaterial.new()
	m.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	m.emission_box_extents = Vector3(WIDE, 0.5, 0.4)
	m.direction = Vector3(0.5, 1.0, 0.0)
	m.spread = 16.0
	m.initial_velocity_min = 1.2
	m.initial_velocity_max = 2.8
	m.gravity = pull
	m.turbulence_enabled = true
	m.turbulence_noise_strength = 1.2
	m.scale_min = size.x
	m.scale_max = size.y
	m.color = col
	var g := Gradient.new()
	g.offsets = PackedFloat32Array([0.0, 0.18, 1.0])
	g.colors = PackedColorArray([Color(1, 1, 1, 0), Color(1, 1, 1, 0.9), Color(1, 1, 1, 0)])
	var t := GradientTexture1D.new()
	t.gradient = g
	m.color_ramp = t
	p.process_material = m
	p.draw_pass_1 = mesh
	add_child(p)
	return p


## Meşale bu yana uzaklıktan geçti: oradaki öbek tutuşur.
func touch(lat: float) -> void:
	for i in COUNT:
		if _age[i] < 0.0 and _spots[i][0] <= lat:
			_age[i] = 0.0
			lit += 1
	if lit > 0 and not _smoke.emitting:
		_smoke.emitting = true
		_spark.emitting = true
		_sound.play()
		for l in _lights:
			l.visible = true


func burning() -> bool:
	return lit >= COUNT


func douse() -> void:
	lit = 0
	_smoke.emitting = false
	_spark.emitting = false
	_sound.stop()
	for i in COUNT:
		_age[i] = -1.0
		for f: Array in _flames[i]:
			f[0].visible = false
	for l in _lights:
		l.visible = false


func _process(delta: float) -> void:
	if lit == 0:
		return
	_t += delta
	var all: float = 0.0
	for i in COUNT:
		if _age[i] < 0.0:
			continue
		_age[i] += delta
		var k: float = smoothstep(0.0, 0.9, _age[i])
		all += k
		for f: Array in _flames[i]:
			var m: MeshInstance3D = f[0]
			var h: float = k * f[2] * (0.92 + 0.08 * sin(_t * 5.0 + i * 1.7))
			m.visible = true
			m.scale = Vector3(lerpf(0.5, 1.0, k), maxf(h, 0.02), 1.0)
			m.position.y = _spots[i][1].y + f[1] * 0.5 * maxf(h, 0.02) - 0.05
	for i in _lights.size():
		_lights[i].light_energy = 5.5 * all / COUNT * (1.0 + 0.12 * sin(_t * 9.0 + i * 2.0) + 0.08 * sin(_t * 16.0 + i))
