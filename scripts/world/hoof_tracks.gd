extends Node3D
## Atların yere bıraktığı izler ve nal vurunca kalkan kum. Her toynak ayrı izlenir: yere değdiği anda iz, toz ve dörtnalda kum taneleri çıkar.
## İzler sabit sayıdadır; yeni iz en eskisinin yerine geçer.

const RoadMap := preload("res://scripts/world/road_map.gd")
const Horse := preload("res://scripts/world/horse_body.gd")
const HOOVES := ["f_hoof_L", "f_hoof_R", "r_hoof_L", "r_hoof_R"]
const COUNT := [160, 420, 800]           # iz sayısı: Düşük, Orta, Yüksek
const LIFE := 45.0
const SIZE := 0.33
const DOWN := 0.115                      # toynak bu yüksekliğin altındaysa yerdedir

var map: RoadMap
var _herd: Array = []                    # [Horse, iskelet, kemikler, yerde mi]
var _prints: MultiMesh
var _mat: ShaderMaterial
var _dust: GPUParticles3D
var _grit: GPUParticles3D
var _cloud: StandardMaterial3D
var _next: int = 0
var _t: float = 0.0
var _level: int = 1


func build(road: RoadMap, dust_mesh: Mesh) -> void:
	map = road
	_mat = ShaderMaterial.new()
	_mat.shader = preload("res://assets/world/shaders/iz.gdshader")
	_mat.set_shader_parameter("iz", load("res://assets/world/tex/nal_izi.webp"))
	var q := QuadMesh.new()
	q.size = Vector2.ONE * SIZE
	q.orientation = PlaneMesh.FACE_Y
	_prints = MultiMesh.new()
	_prints.transform_format = MultiMesh.TRANSFORM_3D
	_prints.use_custom_data = true
	_prints.mesh = q
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = _prints
	mi.material_override = _mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.custom_aabb = AABB(Vector3(-200, -60, -1100), Vector3(400, 120, 1200))
	add_child(mi)
	_cloud = (dust_mesh as QuadMesh).material
	_cloud.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED      # gölgede mavileşmesin; rengini tint() verir
	_dust = _emitter(480, 1.6, dust_mesh)
	var d: ParticleProcessMaterial = _dust.process_material
	d.gravity = Vector3(0.25, 0.12, 0.0)
	d.damping_min = 1.2
	d.damping_max = 2.2
	d.scale_min = 0.5
	d.scale_max = 1.25
	var grow := CurveTexture.new()
	var c := Curve.new()
	c.add_point(Vector2(0, 0.35))
	c.add_point(Vector2(1, 1.0))
	grow.curve = c
	d.scale_curve = grow
	var grain := QuadMesh.new()
	grain.size = Vector2.ONE * 0.017
	var gm := StandardMaterial3D.new()
	gm.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	gm.vertex_color_use_as_albedo = true
	gm.roughness = 1.0
	grain.material = gm
	_grit = _emitter(320, 0.75, grain)
	var g: ParticleProcessMaterial = _grit.process_material
	g.color = Color(0.46, 0.31, 0.19)
	g.gravity = Vector3(0, -8.5, 0)
	g.scale_min = 0.45
	g.scale_max = 1.5
	set_level(1)


## Taneleri biz tek tek atarız; yayıcı kendi kendine üretmez.
func _emitter(amount: int, life: float, mesh: Mesh) -> GPUParticles3D:
	var p := GPUParticles3D.new()
	p.amount = amount
	p.lifetime = life
	p.local_coords = false
	p.emitting = false
	p.custom_aabb = AABB(Vector3(-200, -60, -1100), Vector3(400, 120, 1200))
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var pm := ParticleProcessMaterial.new()
	var gr := Gradient.new()
	gr.offsets = PackedFloat32Array([0.0, 0.12, 0.5, 1.0])
	gr.colors = PackedColorArray([Color(1, 1, 1, 0), Color(1, 1, 1, 1), Color(1, 1, 1, 0.55), Color(1, 1, 1, 0)])
	var t := GradientTexture1D.new()
	t.gradient = gr
	pm.color_ramp = t
	p.process_material = pm
	p.draw_pass_1 = mesh
	add_child(p)
	return p


func set_level(level: int) -> void:
	_level = clampi(level, 0, 2)
	_prints.instance_count = COUNT[_level]
	for i in _prints.instance_count:
		_prints.set_instance_transform(i, Transform3D(Basis(), Vector3(0, -50, 0)))
		_prints.set_instance_custom_data(i, Color(-1000.0, 0, 1, 0))
	_next = 0


## Tozun rengi: havanın ışığına göre değişir.
func tint(c: Color) -> void:
	_cloud.albedo_color = c


func follow(h: Horse) -> void:
	var sk: Skeleton3D = h.find_children("*", "Skeleton3D", true, false)[0]
	var bones: Array = HOOVES.map(func(b: String) -> int: return sk.find_bone(b))
	_herd.append([h, sk, bones, [true, true, true, true]])


func _process(delta: float) -> void:
	_t += delta
	_mat.set_shader_parameter("simdi", _t)
	var cam: Camera3D = get_viewport().get_camera_3d()
	if cam == null:
		return
	for e: Array in _herd:
		var h: Horse = e[0]
		if not h.is_visible_in_tree() or h.speed < 0.3 or h.global_position.distance_squared_to(cam.global_position) > 1100.0:
			continue
		var sk: Skeleton3D = e[1]
		var to_horse: Transform3D = h.global_transform.affine_inverse() * sk.global_transform
		for i in 4:
			var p: Vector3 = to_horse * sk.get_bone_global_pose(e[2][i]).origin
			var low: bool = p.y < DOWN
			if low and not e[3][i]:
				_step(h, h.global_transform * p, i)
			e[3][i] = low or (e[3][i] and p.y < DOWN + 0.02)


## Bir toynak yere değdi.
func _step(h: Horse, p: Vector3, hoof: int) -> void:
	var g: Array = map.ground(p.x, -p.z)
	var n: Vector3 = g[1]
	var ahead: Vector3 = h.global_basis.z.rotated(Vector3.UP, randf_range(-0.16, 0.16))
	var x: Vector3 = n.cross(-ahead).normalized()
	var spot := Vector3(p.x, g[0], p.z)
	var fast: float = clampf((h.speed - 1.5) / 9.0, 0.0, 1.0)
	var b := Basis(x, n, x.cross(n)).scaled(Vector3.ONE * (1.0 if hoof < 2 else 0.92) * randf_range(0.94, 1.08))
	_prints.set_instance_transform(_next, Transform3D(b, spot + n * 0.018))
	_prints.set_instance_custom_data(_next, Color(_t, randf_range(0.75, 1.0), LIFE, 0))
	_next = (_next + 1) % _prints.instance_count
	for i in int([1, 3, 5][_level] * (0.5 + 1.0 * fast) + randf()):
		var v: Vector3 = -ahead * randf_range(0.2, 1.3) * (0.4 + fast) + x * randf_range(-0.7, 0.7) + Vector3.UP * randf_range(0.25, 1.0) * (0.4 + fast)
		_dust.emit_particle(Transform3D(Basis(), spot + Vector3.UP * 0.06), v + ahead * h.speed * 0.12, Color(), Color(), GPUParticles3D.EMIT_FLAG_POSITION | GPUParticles3D.EMIT_FLAG_VELOCITY)
	if h.speed < 4.0:
		return
	for i in int([0, 3, 6][_level] * (0.5 + fast)):
		var v: Vector3 = -ahead * randf_range(0.4, 2.6) * fast + x * randf_range(-1.0, 1.0) + Vector3.UP * randf_range(0.9, 2.7) * (0.45 + 0.55 * fast)
		_grit.emit_particle(Transform3D(Basis(), spot + Vector3.UP * 0.03), v, Color(), Color(), GPUParticles3D.EMIT_FLAG_POSITION | GPUParticles3D.EMIT_FLAG_VELOCITY)
