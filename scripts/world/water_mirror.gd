extends Node3D
## Düzlem yansıması: suyun altına yansımış ikinci bir kamera sahneyi çizer, su bu görüntüyü gösterir.
## Yalnızca su ekranda görünürken çalışır. Düşük kalitede kapalıdır (su o zaman hazır yansıma küpünü kullanır).

const Quality := preload("res://scripts/world/world_quality.gd")
const HIDDEN_LAYER := 1 << 10          # yansımada çizilmeyenler: suyun kendisi

var water: MeshInstance3D
var _view: SubViewport
var _cam: Camera3D
var _seen: VisibleOnScreenNotifier3D
var _env: Environment
var _scale: float = 0.0


func build(surface: MeshInstance3D, env: Environment) -> void:
	water = surface
	water.layers = HIDDEN_LAYER
	_view = SubViewport.new()
	_view.use_hdr_2d = true                     # parlak fenerler yansımada da parlak kalsın
	_view.msaa_3d = Viewport.MSAA_DISABLED
	_view.mesh_lod_threshold = 6.0
	_view.positional_shadow_atlas_size = 0      # lamba gölgeleri yansımada seçilmez
	_view.render_target_update_mode = SubViewport.UPDATE_DISABLED
	add_child(_view)
	_env = Environment.new()
	_env.background_mode = Environment.BG_SKY
	_env.sky = env.sky
	_env.ambient_light_source = env.ambient_light_source
	_env.ambient_light_color = env.ambient_light_color
	_env.ambient_light_energy = env.ambient_light_energy
	_env.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	_cam = Camera3D.new()
	_cam.environment = _env
	_cam.cull_mask = 0xFFFFF & ~HIDDEN_LAYER
	_cam.far = 90.0
	_view.add_child(_cam)
	_cam.current = true
	_seen = VisibleOnScreenNotifier3D.new()
	_seen.aabb = water.get_aabb().grow(0.1)
	water.add_child(_seen)
	(water.material_override as ShaderMaterial).set_shader_parameter("ayna", _view.get_texture())


func apply_quality(level: int) -> void:
	_scale = [0.0, 0.5, 0.75][clampi(level, 0, 2)] if Quality.advanced() else 0.0
	(water.material_override as ShaderMaterial).set_shader_parameter("ayna_var", _scale > 0.0)


func _process(_delta: float) -> void:
	var main: Camera3D = get_viewport().get_camera_3d()
	var h: float = water.global_position.y
	var on: bool = _scale > 0.0 and main != null and _seen.is_on_screen() and main.global_position.y > h
	_view.render_target_update_mode = SubViewport.UPDATE_ALWAYS if on else SubViewport.UPDATE_DISABLED
	if not on:
		return
	var size: Vector2i = Vector2i(get_viewport().get_visible_rect().size * _scale)
	if get_viewport() is Window:
		size = Vector2i(Vector2((get_viewport() as Window).size) * _scale)
	if _view.size != size:
		_view.size = size
	var t: Transform3D = main.global_transform.orthonormalized()
	var flip := Vector3(1, -1, 1)
	# Dikey eksen ters çevrilir: kamera sağ elli kalır, görüntü baş aşağı çıkar; su gölgelendiricisi geri çevirir.
	_cam.global_transform = Transform3D(Basis(t.basis.x * flip, -(t.basis.y * flip), t.basis.z * flip), Vector3(t.origin.x, 2.0 * h - t.origin.y, t.origin.z))
	_cam.fov = main.fov
	_cam.near = main.near
	_cam.keep_aspect = main.keep_aspect
