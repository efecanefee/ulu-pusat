extends "res://scripts/world/opening/tent_things.gd"
## Çadırın içi: Bilge İnal'in çadırı (akşam, dağılmış gece, şafak) ve Kayra'nın çadırı (sabah). Kapı +Z yönünde.

const ClosedSpace := preload("res://scripts/world/closed_space.gd")

const R := 3.5                              # duvarın yarıçapı
const WALL := 1.75
const HOLE := 0.55                          # tündük
const CHEST := Vector3(1.95, 0, -0.72)

var fire: Campfire
var glow: OmniLight3D                       # sandığın aralığındaki mavi ışık (oyuncu görür, Kayra görmez)
var slit: MeshInstance3D
var chest: Node3D
var _lid: Node3D
var _shake: float = 0.0
var door: float = 0.17                       # kapı açıklığının yarısı (radyan); yıkık çadırda geniş


## mode: "aksam", "gece", "safak", "sabah"
func tent(mode: String) -> void:
	solid_floor()
	_shell(mode)
	add_child(ClosedSpace.new(R, WALL, HOLE, 2.95))        # kamera çadırın dışına taşmasın
	_carpets()
	for i in 20:                                 # duvar: yalnızca kapı açık
		var a: float = i * TAU / 20.0
		if absf(wrapf(a, -PI, PI)) > 0.2:
			solid_box(Vector3(1.2, 2.4, 0.2), Vector3(sin(a), 0, cos(a)) * (R - 0.05) + Vector3.UP * 1.2, a)
	solid_box(Vector3(2.0, 2.4, 0.2), Vector3(0, 1.2, R + 0.35))
	match mode:
		"aksam":
			gloom(Color(0.02, 0.012, 0.008), Color(0.62, 0.46, 0.36), 0.12)
			hearth(2.3)
			fire.scale = Vector3.ONE * 0.82
			fire.light.light_color = Color(1.0, 0.70, 0.44)
			fire._sh.set_shader_parameter("dip", Color(0.80, 0.27, 0.05))      # yakından bakılan alev bembeyaz patlamasın
			fire._sh.set_shader_parameter("oz", Color(0.86, 0.60, 0.26))
			for k: String in ["ahsap", "kaya", "kul", "kor"]:
				tint(fire, k, Color(0.16, 0.13, 0.12) if k == "kul" else Color(0.34, 0.27, 0.23))
			cauldron(Vector3.ZERO)
		"gece":
			gloom(Color(0.020, 0.028, 0.050), Color(0.30, 0.40, 0.62), 0.16)
			hearth(0.6)
			_beam(Vector3(0.3, 1.9, 5.2), Vector3(0, 0.2, -0.6), Color(0.52, 0.66, 1.0), 5.0, 32.0)
		"safak":
			gloom(Color(0.55, 0.42, 0.34), Color(0.52, 0.47, 0.46), 0.30)
			_beam(Vector3(0.5, 5.2, 0.5), Vector3(-0.1, 0, -0.5), Color(1.0, 0.86, 0.66), 9.0, 22.0)
		"sabah":
			gloom(Color(1.0, 0.93, 0.78), Color(0.70, 0.60, 0.50), 0.30)
			_beam(Vector3(0.2, 5.2, 0.6), Vector3(0.3, 0, -0.4), Color(1.0, 0.94, 0.80), 6.0, 24.0)
			_beam(Vector3(0.2, 2.4, 6.0), Vector3(0, 0.3, 0.6), Color(1.0, 0.92, 0.74), 6.0, 34.0)


func hearth(power: float) -> void:
	fire = Campfire.new()
	add_child(fire)
	fire.build(power, 7.0, -12.0 if power > 1.0 else -22.0)
	solid_box(Vector3(0.7, 0.5, 0.7), Vector3(0, 0.25, 0))


func _beam(from: Vector3, to: Vector3, col: Color, energy: float, angle: float) -> void:
	var l := SpotLight3D.new()
	add_child(l)
	l.look_at_from_position(from, to, Vector3.BACK if absf(from.x - to.x) + absf(from.z - to.z) < 2.0 else Vector3.UP)
	l.light_color = col
	l.light_energy = energy
	l.spot_range = 9.0
	l.spot_angle = angle
	l.shadow_enabled = true


## Keçe kabuk, ağaç kafes, çatı sırıkları ve kapı.
func _shell(mode: String) -> void:
	var felt: StandardMaterial3D = _mat("kece", Vector3(6, 2, 1), Color(0.78, 0.66, 0.54) if mode == "sabah" else Color(0.42, 0.39, 0.35))
	felt.normal_scale = 0.3
	felt.cull_mode = BaseMaterial3D.CULL_DISABLED
	var wood: StandardMaterial3D = _mat("ahsap", Vector3(1, 2, 1), Color(0.8, 0.6, 0.5) if mode == "sabah" else Color(0.52, 0.38, 0.30))
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n: int = 48
	for i in n:
		var a: float = i * TAU / n
		var b: float = (i + 1) * TAU / n
		var mid: float = wrapf((a + b) * 0.5, -PI, PI)
		if absf(mid) > door:
			_quad(st, a, b, R, 0.0, R, WALL)
		_quad(st, a, b, R, WALL, HOLE, 2.95)
	st.generate_normals()
	st.generate_tangents()
	_mesh(st.commit(), felt, Vector3.ZERO)
	for i in 28:                                 # çatı sırıkları
		var o: Vector3 = Vector3(sin(i * TAU / 28.0), 0, cos(i * TAU / 28.0))
		_rod(self, o * (R - 0.05) + Vector3.UP * (WALL - 0.03), o * HOLE + Vector3.UP * 2.90, 0.028, 0.022, wood)
	for i in 60:                                 # kafes duvar
		var a: float = i * TAU / 60.0
		if absf(wrapf(a, -PI, PI)) < door + 0.19:
			continue
		for s in [-1.0, 1.0]:
			var b: float = a + s * 0.30
			_rod(self, Vector3(sin(a), 0, cos(a)) * (R - 0.07) + Vector3.UP * 0.05, Vector3(sin(b), 0, cos(b)) * (R - 0.07) + Vector3.UP * (WALL - 0.12), 0.014, 0.014, wood)
	var ring := TorusMesh.new()
	ring.inner_radius = HOLE - 0.05
	ring.outer_radius = HOLE + 0.05
	_mesh(ring, wood, Vector3(0, 2.94, 0))
	_rod(self, Vector3(-HOLE, 2.95, 0), Vector3(HOLE, 2.95, 0), 0.025, 0.025, wood)
	_rod(self, Vector3(0, 2.95, -HOLE), Vector3(0, 2.95, HOLE), 0.025, 0.025, wood)
	var half: float = sin(door) * R + 0.03
	for x in [-half, half]:
		_rod(self, Vector3(x, 0, R - 0.05), Vector3(x, 1.72, R - 0.05), 0.06, 0.06, wood)
	_rod(self, Vector3(-half - 0.08, 1.72, R - 0.05), Vector3(half + 0.08, 1.72, R - 0.05), 0.06, 0.06, wood)


func _quad(st: SurfaceTool, a: float, b: float, r0: float, y0: float, r1: float, y1: float) -> void:
	var p: Array = [Vector3(sin(a) * r0, y0, cos(a) * r0), Vector3(sin(b) * r0, y0, cos(b) * r0), Vector3(sin(a) * r1, y1, cos(a) * r1), Vector3(sin(b) * r1, y1, cos(b) * r1)]
	var u: Array = [Vector2(a / TAU, y0 * 0.3), Vector2(b / TAU, y0 * 0.3), Vector2(a / TAU, y1 * 0.3 + 0.2), Vector2(b / TAU, y1 * 0.3 + 0.2)]
	for q in [0, 1, 2, 1, 3, 2]:
		st.set_uv(u[q])
		st.add_vertex(p[q])


func _carpets() -> void:
	var c := CylinderMesh.new()
	c.top_radius = R + 0.25
	c.bottom_radius = R + 0.25
	c.height = 0.02
	c.rings = 1
	_mesh(c, _mat("toprak", Vector3(4, 4, 1), Color(0.45, 0.40, 0.36)), Vector3(0, -0.011, 0))
	var tone := Color(0.62, 0.54, 0.48)
	for k in [["hali_kirmizi", 0.1, -1.75, 2.1, 3.2, PI * 0.5], ["hali_mavi", 0.35, 1.85, 1.7, 2.5, 0.05], ["hali_kirmizi", -2.05, 0.35, 1.35, 2.3, 0.1], ["hali_mavi", 1.55, 0.85, 1.4, 2.2, -0.30]]:
		var at := Vector3(k[1], 0.004 + k[3] * 0.002, k[2])
		var size := Vector2(k[3], k[4])
		var turn := Basis(Vector3.UP, k[5])
		_sheet(func(u: float, v: float) -> Vector3:              # kenarları hafif kıvrık, düz durmayan kilim
			var p := Vector3((u - 0.5) * size.x, 0, (v - 0.5) * size.y)
			var wave: float = 0.006 + 0.006 * sin(p.x * 5.0 + p.z * 3.0) + 0.010 * pow(absf(u * 2.0 - 1.0), 6.0)
			return at + turn * (p + Vector3.UP * wave), 18, 24, _mat(k[0], Vector3.ONE, tone))
	pelt(Vector3(0.75, 0.02, -1.25), Vector2(1.5, 1.15), 0.4, Color(0.50, 0.42, 0.36))


## Bekçinin sandığı: demir kuşaklı, üstü keçe örtülü.
func keeper_chest(at: Vector3 = CHEST, yaw: float = -0.95) -> void:
	chest = Node3D.new()
	chest.position = at
	chest.rotation.y = yaw
	add_child(chest)
	var wood: StandardMaterial3D = _mat("ahsap", Vector3(1, 2, 1), Color(0.44, 0.32, 0.25))
	var iron: StandardMaterial3D = _mat("demir", Vector3.ONE, Color(0.36, 0.33, 0.31))
	for k in 4:                                          # gövde: yatık tahtalar
		var plank := BoxMesh.new()
		plank.size = Vector3(1.22 - 0.004 * (k % 2), 0.142, 0.64 - 0.006 * (k % 2))
		chest.add_child(_mesh(plank, wood, Vector3(0, 0.075 + k * 0.145, 0), false))
	_lid = Node3D.new()                                  # bombeli kapak, arka kenardan açılır
	_lid.position = Vector3(0, 0.60, -0.32)
	chest.add_child(_lid)
	var vault := func(u: float, v: float, grow: float) -> Vector3:
		var a: float = PI * v
		return Vector3((u - 0.5) * (1.24 + grow), sin(a) * (0.17 + grow) + 0.012, 0.32 - cos(a) * (0.33 + grow))
	_sheet(func(u: float, v: float) -> Vector3: return vault.call(u, v, 0.0), 6, 16, wood, Vector2(2, 1), _lid)
	for x in [0.0, 1.0]:                                 # kapağın yan yüzleri
		_sheet(func(u: float, v: float) -> Vector3: return vault.call(x, v, 0.0) * Vector3(1, 1.0 - u, 1), 2, 16, wood, Vector2(1, 1), _lid)
	for x in [-0.56, -0.28, 0.0, 0.28, 0.56]:            # demir kuşaklar ve perçinler
		var band := BoxMesh.new()
		band.size = Vector3(0.045, 0.59, 0.655)
		chest.add_child(_mesh(band, iron, Vector3(x, 0.295, 0), false))
		for y in [0.05, 0.16, 0.27, 0.38, 0.49]:
			var s := SphereMesh.new()
			s.radius = 0.011
			s.height = 0.016
			chest.add_child(_mesh(s, iron, Vector3(x, y, 0.33), false))
	for y in [0.03, 0.565]:
		var rim := BoxMesh.new()
		rim.size = Vector3(1.245, 0.035, 0.66)
		chest.add_child(_mesh(rim, iron, Vector3(0, y, 0), false))
	for x in [-0.63, 0.63]:                              # yan halkalar
		var ring := TorusMesh.new()
		ring.inner_radius = 0.045
		ring.outer_radius = 0.060
		var mi: MeshInstance3D = _mesh(ring, iron, Vector3(x, 0.30, 0), false)
		mi.rotation.z = PI * 0.5 + 0.12 * signf(x)
		chest.add_child(mi)
	var hasp := BoxMesh.new()
	hasp.size = Vector3(0.07, 0.15, 0.012)
	chest.add_child(_mesh(hasp, iron, Vector3(-0.14, 0.50, 0.336), false))
	# keçe örtü: kapağın üstüne serili, önden ve yandan sarkar
	_sheet(func(u: float, v: float) -> Vector3:
		var p: Vector3 = vault.call(0.10 + 0.88 * u, 0.02 + 0.90 * v, 0.022)
		p.y += 0.010 * sin(u * 17.0 + v * 6.0) + 0.006 * sin(u * 39.0)
		p.y += 0.012 * sin(u * 23.0) * smoothstep(0.85, 1.0, v)      # ön kenar düz durmaz
		return p, 40, 30, _mat("hali_kirmizi", Vector3.ONE, Color(0.72, 0.62, 0.55)), Vector2(1, 0.8), _lid)
	var red: StandardMaterial3D = _mat("kumas_kirmizi", Vector3.ONE, Color(0.7, 0.6, 0.55))
	var cream: StandardMaterial3D = _mat("kumas_krem", Vector3.ONE, Color(0.62, 0.55, 0.47))
	for x in [-0.50, -0.30, 0.34, 0.56]:
		tassel(_lid, Vector3(x, 0.065, 0.672), 0.24 if absf(x) > 0.4 else 0.17, red, cream)
	_lid.rotation.x = 0.0
	var line := QuadMesh.new()                           # aralıktan sızan ince ışık: ortası parlak, uçları söner
	line.size = Vector2(0.86, 0.075)
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.albedo_texture = Kit.soft_dot()
	slit = _mesh(line, m, Vector3(-0.04, 0.603, 0.338), false)
	slit.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var core: MeshInstance3D = _mesh(line, m, Vector3(0, 0, 0.001), false)
	core.scale = Vector3(0.75, 0.20, 1)
	core.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	slit.add_child(core)
	var gap := BoxMesh.new()                             # aralığın karanlık içi
	gap.size = Vector3(1.18, 0.06, 0.02)
	chest.add_child(_mesh(gap, plain(Color(0.01, 0.01, 0.012)), Vector3(0, 0.60, 0.30), false))
	chest.add_child(slit)
	glow = OmniLight3D.new()
	glow.position = Vector3(0.05, 0.6, 0.45)
	glow.light_color = Color(0.40, 0.68, 1.0)
	glow.omni_range = 1.6
	chest.add_child(glow)
	blue(0.0)
	solid_box(Vector3(1.3, 1.0, 0.75), at + Vector3.UP * 0.5, yaw)


func blue(k: float) -> void:
	slit.visible = k > 0.01
	(slit.material_override as StandardMaterial3D).albedo_color = Color(0.16, 0.42, 1.0) * 1.5 * k
	glow.visible = k > 0.01
	glow.light_energy = 0.7 * k
	_lid.rotation.x = -0.045 * k                          # kapak parmak kadar aralanır


## Sandığın içinden demir tıkırtısı.
func rattle() -> void:
	_shake = 0.55
	sfx("parry_1", -14.0, 0.62)
	get_tree().create_timer(0.22).timeout.connect(func() -> void: sfx("parry_2", -18.0, 0.55))


func live(dt: float) -> void:
	if chest:
		_shake = maxf(0.0, _shake - dt)
		chest.rotation.z = 0.012 * sin(t * 71.0) * smoothstep(0.0, 0.2, _shake)
		chest.position.y = 0.006 * absf(sin(t * 53.0)) * smoothstep(0.0, 0.2, _shake)


## Baskından kalan dağınıklık.
func wreck(cleared: bool) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	for i in 26:
		var a: float = rng.randf() * TAU
		var r: float = rng.randf_range(1.9 if cleared else 1.0, 3.1)
		var p := Vector3(sin(a) * r, 0.05, cos(a) * r)
		if absf(p.x) < 0.8 and p.z > 0.0:              # yürüyüş yolu açık
			continue
		box(Vector3(rng.randf_range(0.1, 0.5), rng.randf_range(0.04, 0.12), rng.randf_range(0.08, 0.3)), p, _mat(["ahsap", "deri", "kece_kara", "kumas_kirmizi"][i % 4]), rng.randf() * TAU)
