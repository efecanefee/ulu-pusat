extends Node3D
## Yanan ateş: odunlar, alev, kıvılcım, duman, titreyen ışık ve çıtırtı.

const Kit := preload("res://scripts/world/world_kit.gd")

var light: OmniLight3D
var power: float = 3.2
var lit: float = 1.0               # 1 yanıyor .. 0 söndü
var _spark: GPUParticles3D
var _sound: AudioStreamPlayer3D
var _t: float = randf() * 50.0
var _sh: ShaderMaterial
var _haunt: float = 0.0
var _flames: Array[MeshInstance3D] = []
var _coals: Array[ShaderMaterial] = []


func build(strength: float = 3.2, reach: float = 9.0, sound_db: float = -8.0) -> void:
	power = strength
	var bed: Node3D = Kit.make("yol/kamp_atesi")
	add_child(bed)
	_bed(bed)
	var sh := ShaderMaterial.new()
	sh.shader = preload("res://assets/world/shaders/alev.gdshader")
	sh.set_shader_parameter("kareler", load(Kit.TEX % "alev_kare"))
	_sh = sh
	for i in 3:
		var mi := MeshInstance3D.new()
		var q := QuadMesh.new()
		q.size = Vector2(1.10, 1.22) * [1.0, 0.70, 0.58][i]
		mi.mesh = q
		mi.position = [Vector3(0, 0.63, 0), Vector3(0.15, 0.46, 0.10), Vector3(-0.16, 0.39, 0.06)][i]
		mi.material_override = sh
		mi.set_instance_shader_parameter("sira", float(i) * 3.7)
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(mi)
		_flames.append(mi)
	_spark = _sparks()
	add_child(_spark)
	light = OmniLight3D.new()
	light.position = Vector3(0, 0.75, 0)
	light.light_color = Color(1.0, 0.55, 0.24)
	light.light_energy = power
	light.omni_range = reach
	light.omni_attenuation = 1.1
	light.light_size = 0.2
	light.shadow_enabled = true
	light.shadow_bias = 0.06
	light.set_meta("golge", true)
	add_child(light)
	var a := AudioStreamPlayer3D.new()
	a.stream = looped("ates")
	a.unit_size = 3.0
	a.max_distance = 18.0
	a.volume_db = sound_db
	if AudioServer.get_bus_index("SFX") != -1:
		a.bus = "SFX"
	a.autoplay = true
	add_child(a)
	_sound = a


## Taş, odun, kor ve külün her biri ateşe uzaklığına göre islenir, kömürleşir, parlar.
func _bed(n: Node3D) -> void:
	for mi: MeshInstance3D in n.find_children("*", "MeshInstance3D", true, false):
		for i in mi.mesh.get_surface_count():
			var was: BaseMaterial3D = mi.get_active_material(i) as BaseMaterial3D
			if not was:
				continue
			var kind: int = ["kaya", "ahsap", "kor", "kul"].find(mi.mesh.surface_get_material(i).resource_name)
			if kind < 0:
				kind = mini(i, 3)
			var m := ShaderMaterial.new()
			m.shader = preload("res://assets/world/shaders/ates_yatagi.gdshader")
			m.set_shader_parameter("doku", was.albedo_texture)
			m.set_shader_parameter("kabartma", was.normal_texture)
			m.set_shader_parameter("renk", Vector3(was.albedo_color.r, was.albedo_color.g, was.albedo_color.b))
			m.set_shader_parameter("olcek", was.uv1_scale.x)
			m.set_shader_parameter("tur", float(kind))
			mi.set_surface_override_material(i, m)
			m.set_shader_parameter("sicak", 1.0)      # başlangıcı yazılmazsa sönerken değişmez
			_coals.append(m)


## Üstüne kum atılınca söner; geriye kor ve duman kalır.
func douse(time: float = 0.9) -> void:
	_spark.emitting = false
	_puff(Color(0.62, 0.50, 0.36, 0.55), 30, 0.7, Vector3(0, -2.2, 0), 1.5, 0.28, true)
	_puff(Color(0.42, 0.42, 0.46, 0.22), 14, 4.0, Vector3(0.1, 0.25, 0), 0.5, 0.55, false)
	var tw := create_tween().set_parallel()
	tw.tween_property(self, "lit", 0.0, time)
	tw.tween_property(_sound, "volume_db", -60.0, time)
	for f: MeshInstance3D in _flames:
		tw.tween_property(f, "scale", Vector3(0.3, 0.02, 0.3), time)
	for m: ShaderMaterial in _coals:
		tw.tween_property(m, "shader_parameter/sicak", 0.14, time)
	tw.chain().tween_callback(func() -> void:
		_sound.stop()
		for f: MeshInstance3D in _flames:
			f.visible = false)


func _puff(col: Color, amount: int, life: float, pull: Vector3, push: float, wide: float, once: bool) -> void:
	var p := GPUParticles3D.new()
	p.amount = amount
	p.lifetime = life
	p.one_shot = once
	p.explosiveness = 0.85 if once else 0.0
	p.position.y = 0.3
	p.visibility_aabb = AABB(Vector3(-2, -1, -2), Vector3(4, 5, 4))
	var m := ParticleProcessMaterial.new()
	m.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	m.emission_sphere_radius = 0.22
	m.direction = Vector3.UP
	m.spread = 60.0 if once else 14.0
	m.gravity = pull
	m.initial_velocity_min = push * 0.5
	m.initial_velocity_max = push
	m.scale_min = 0.6
	m.scale_max = 1.5
	var g := Gradient.new()
	g.set_color(0, col)
	g.set_color(1, Color(col, 0.0))
	var gt := GradientTexture1D.new()
	gt.gradient = g
	m.color_ramp = gt
	p.process_material = m
	var q := QuadMesh.new()
	q.size = Vector2.ONE * wide
	var mat := StandardMaterial3D.new()
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	mat.vertex_color_use_as_albedo = true
	mat.albedo_texture = Kit.soft_dot()
	q.material = mat
	p.draw_pass_1 = q
	add_child(p)
	p.emitting = true


## Döngülü ses: .import ayarına güvenmez.
static func looped(sound: String) -> AudioStreamWAV:
	var w: AudioStreamWAV = (load("res://assets/audio/sfx/%s.wav" % sound) as AudioStreamWAV).duplicate()
	w.loop_mode = AudioStreamWAV.LOOP_FORWARD
	w.loop_begin = 0
	w.loop_end = int(w.get_length() * w.mix_rate) - 4
	return w


func _sparks() -> GPUParticles3D:
	var p := GPUParticles3D.new()
	p.amount = 26
	p.lifetime = 1.9
	p.position.y = 0.35
	p.visibility_aabb = AABB(Vector3(-2, -0.5, -2), Vector3(4, 5, 4))
	var m := ParticleProcessMaterial.new()
	m.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	m.emission_sphere_radius = 0.2
	m.direction = Vector3.UP
	m.spread = 22.0
	m.gravity = Vector3(0.15, 0.9, 0)
	m.initial_velocity_min = 0.5
	m.initial_velocity_max = 1.5
	m.turbulence_enabled = true
	m.turbulence_noise_strength = 1.1
	m.scale_min = 0.5
	var g := Gradient.new()
	g.set_color(0, Color(1.0, 0.75, 0.35, 1.0))
	g.set_color(1, Color(1.0, 0.15, 0.02, 0.0))
	var gt := GradientTexture1D.new()
	gt.gradient = g
	m.color_ramp = gt
	p.process_material = m
	var q := QuadMesh.new()
	q.size = Vector2(0.022, 0.022)
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	mat.vertex_color_use_as_albedo = true
	mat.albedo_color = Color(4.0, 3.0, 2.0)
	mat.albedo_texture = Kit.soft_dot()
	q.material = mat
	p.draw_pass_1 = q
	return p


## Alevi maviye çevirir (0 = olağan ateş, 1 = hatıra).
func haunt(k: float) -> void:
	_haunt = k
	_sh.set_shader_parameter("dip", Color(1.0, 0.35, 0.05).lerp(Color(0.05, 0.22, 1.0), k))
	_sh.set_shader_parameter("oz", Color(1.0, 0.82, 0.42).lerp(Color(0.45, 0.80, 1.0), k))
	light.light_color = Color(1.0, 0.55, 0.24).lerp(Color(0.30, 0.52, 1.0), k)
	for m: ShaderMaterial in _coals:
		m.set_shader_parameter("kor_rengi", Color(1.0, 0.28, 0.05).lerp(Color(0.08, 0.30, 1.0), k))


func _process(delta: float) -> void:
	_t += delta
	light.light_energy = power * maxf(lit, 0.035) * (1.0 + 0.10 * sin(_t * 9.1) + 0.07 * sin(_t * 15.7 + 1.0) + 0.05 * sin(_t * 27.0))
	light.position = Vector3(0.03 * sin(_t * 7.0), 0.75 + 0.03 * sin(_t * 11.0), 0.03 * cos(_t * 8.0))
