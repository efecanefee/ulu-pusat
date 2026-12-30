extends "res://scripts/world/opening/opening_scene.gd"
## Çadırın içi: Bilge İnal'in çadırı (akşam, dağılmış gece, şafak) ve Kayra'nın çadırı (sabah). Kapı +Z yönünde.

const R := 3.5                              # duvarın yarıçapı
const WALL := 1.75
const HOLE := 0.55                          # tündük
const CHEST := Vector3(2.15, 0, -0.75)

var fire: Campfire
var glow: OmniLight3D                       # sandığın aralığındaki mavi ışık (oyuncu görür, Kayra görmez)
var slit: MeshInstance3D
var chest: Node3D
var _shake: float = 0.0


## mode: "aksam", "gece", "safak", "sabah"
func tent(mode: String) -> void:
	solid_floor()
	_shell(mode)
	_carpets()
	for i in 20:                                 # duvar: yalnızca kapı açık
		var a: float = i * TAU / 20.0
		if absf(wrapf(a, -PI, PI)) > 0.2:
			solid_box(Vector3(1.2, 2.4, 0.2), Vector3(sin(a), 0, cos(a)) * (R - 0.05) + Vector3.UP * 1.2, a)
	solid_box(Vector3(2.0, 2.4, 0.2), Vector3(0, 1.2, R + 0.35))
	match mode:
		"aksam":
			gloom(Color(0.16, 0.09, 0.05), Color(0.60, 0.36, 0.22), 0.10)
			hearth(3.4)
		"gece":
			gloom(Color(0.020, 0.028, 0.050), Color(0.30, 0.40, 0.62), 0.16)
			hearth(0.6)
			_beam(Vector3(0.3, 1.9, 5.2), Vector3(0, 0.2, -0.6), Color(0.52, 0.66, 1.0), 5.0, 32.0)
		"safak":
			gloom(Color(0.55, 0.42, 0.34), Color(0.50, 0.44, 0.44), 0.16)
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
func _shell(_mode: String) -> void:
	var felt: StandardMaterial3D = _mat("kece", Vector3(6, 2, 1), Color(1.1, 0.95, 0.8))
	felt.cull_mode = BaseMaterial3D.CULL_DISABLED
	var wood: StandardMaterial3D = _mat("ahsap", Vector3(1, 2, 1), Color(0.8, 0.6, 0.5))
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n: int = 48
	for i in n:
		var a: float = i * TAU / n
		var b: float = (i + 1) * TAU / n
		var mid: float = wrapf((a + b) * 0.5, -PI, PI)
		if absf(mid) > 0.17:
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
		if absf(wrapf(a, -PI, PI)) < 0.36:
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
	for x in [-0.62, 0.62]:
		_rod(self, Vector3(x, 0, R - 0.05), Vector3(x, 1.72, R - 0.05), 0.06, 0.06, wood)
	_rod(self, Vector3(-0.7, 1.72, R - 0.05), Vector3(0.7, 1.72, R - 0.05), 0.06, 0.06, wood)


func _quad(st: SurfaceTool, a: float, b: float, r0: float, y0: float, r1: float, y1: float) -> void:
	var p: Array = [Vector3(sin(a) * r0, y0, cos(a) * r0), Vector3(sin(b) * r0, y0, cos(b) * r0), Vector3(sin(a) * r1, y1, cos(a) * r1), Vector3(sin(b) * r1, y1, cos(b) * r1)]
	var u: Array = [Vector2(a / TAU, y0 * 0.3), Vector2(b / TAU, y0 * 0.3), Vector2(a / TAU, y1 * 0.3 + 0.2), Vector2(b / TAU, y1 * 0.3 + 0.2)]
	for q in [0, 1, 2, 1, 3, 2]:
		st.set_uv(u[q])
		st.add_vertex(p[q])


func _carpets() -> void:
	var c := CylinderMesh.new()
	c.top_radius = R
	c.bottom_radius = R
	c.height = 0.02
	c.rings = 1
	_mesh(c, _mat("toprak", Vector3(4, 4, 1)), Vector3(0, -0.011, 0))
	for k in [["hali_kirmizi", 0.0, -1.5, 3.6, 2.0, 0.0], ["hali_mavi", 0.2, 1.7, 2.0, 2.4, 0.05], ["hali_kirmizi", -2.0, 0.2, 1.5, 2.4, 0.1], ["hali_kirmizi", 1.9, 0.6, 1.4, 2.2, -0.12]]:
		box(Vector3(k[3], 0.02, k[4]), Vector3(k[1], 0.005 + absf(k[5]) * 0.05, k[2]), _mat(k[0], Vector3(1.5, 1.5, 1)), k[5])


## Bekçinin sandığı: demir kuşaklı, üstü keçe örtülü.
func keeper_chest(at: Vector3 = CHEST, yaw: float = -0.95) -> void:
	chest = Node3D.new()
	chest.position = at
	chest.rotation.y = yaw
	add_child(chest)
	var wood: StandardMaterial3D = _mat("ahsap", Vector3(1, 2, 1), Color(0.62, 0.45, 0.36))
	var iron: StandardMaterial3D = _mat("demir")
	var lid := BoxMesh.new()
	lid.size = Vector3(1.24, 0.12, 0.66)
	var body := BoxMesh.new()
	body.size = Vector3(1.2, 0.56, 0.62)
	chest.add_child(_mesh(body, wood, Vector3(0, 0.28, 0), false))
	chest.add_child(_mesh(lid, wood, Vector3(0, 0.645, 0), false))
	for x in [-0.42, 0.0, 0.42]:
		var b := BoxMesh.new()
		b.size = Vector3(0.05, 0.72, 0.68)
		chest.add_child(_mesh(b, iron, Vector3(x, 0.36, 0), false))
	var cloth := BoxMesh.new()
	cloth.size = Vector3(1.05, 0.03, 0.78)
	chest.add_child(_mesh(cloth, _mat("hali_kirmizi", Vector3(1, 1, 1)), Vector3(-0.06, 0.72, 0), false))
	var line := BoxMesh.new()
	line.size = Vector3(0.62, 0.012, 0.01)
	slit = _mesh(line, plain(Color(0.45, 0.75, 1.0), 1.0, 6.0), Vector3(0.05, 0.572, 0.312), false)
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
	(slit.material_override as StandardMaterial3D).emission_energy_multiplier = 6.0 * k
	glow.visible = k > 0.01
	glow.light_energy = 1.1 * k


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
