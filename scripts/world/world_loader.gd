extends CanvasLayer
## 3D bölüme geçerken yükleme ekranı. Dosyalar arkada okunur; perde, yeni sahne birkaç kare çizilince açılır.
## (İlk açılışta ekran kartı gölgelendiricileri hazırlar: uzun süren kısım odur ve bu ekranın altında kalır.)
## Sahnenin kurulurken okuyacağı dosyalar da önceden, arkada okunur (data/world/onden_yukle.json; listeyi tests/auto/onden_yukle.gd yazar).
## Sahnede warm_views() varsa dönen yerlere ([göz, hedef]) perde kalkmadan birer kez bakılır: oyun sırasında ilk görünüşte takılma olmaz.

const UiStyle := preload("res://scripts/ui/ui_style.gd")

const AHEAD := "res://data/world/onden_yukle.json"

var _path: String
var _held: Array = []                        # önceden okunan dosyalar: sahne kurulana kadar bellekte kalır
var _box: Control
var _dots: Label
var _title: String
var _t: float = 0.0


static func open(tree: SceneTree, path: String, title: String) -> void:
	if tree.root.has_node("WorldLoader"):
		return
	var l: CanvasLayer = (load("res://scripts/world/world_loader.gd") as GDScript).new()
	l.name = "WorldLoader"
	l._path = path
	l._title = title
	tree.root.add_child(l)


func _ready() -> void:
	layer = 100
	process_mode = Node.PROCESS_MODE_ALWAYS
	_box = Control.new()
	_box.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_box)
	var bg := TextureRect.new()
	bg.texture = load("res://assets/ui/kapak_bg.jpg")
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bg.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	bg.modulate = Color(0.45, 0.42, 0.4)
	_box.add_child(bg)
	_dots = _line(500.0, 54, Color(1.0, 0.86, 0.5))
	_dots.text = tr(_title)
	_line(590.0, 28, Color(0.9, 0.86, 0.78)).text = tr("İlk açılış biraz sürebilir.")
	_load()


func _line(y: float, font: int, col: Color) -> Label:
	var l := Label.new()
	l.position = Vector2(260, y)
	l.size = Vector2(1400, 70)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.add_theme_font_size_override("font_size", font)
	l.add_theme_color_override("font_color", col)
	UiStyle.outline(l)
	_box.add_child(l)
	return l


func _process(delta: float) -> void:
	_t += delta
	_dots.text = tr(_title) + ".".repeat(int(_t * 2.0) % 4)


func _load() -> void:
	for i in 3:
		await get_tree().process_frame           # yazı ekrana gelsin
	ResourceLoader.load_threaded_request(_path)
	while ResourceLoader.load_threaded_get_status(_path) == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
		await get_tree().process_frame
	var scene: PackedScene = ResourceLoader.load_threaded_get(_path)
	if scene == null:
		push_error("Sahne yüklenemedi: " + _path)
		queue_free()
		return
	await _read_ahead()
	name = "WorldLoaderKapanan"                  # perde açılırken yeni bir bölüm istenirse geri çevrilmesin
	get_tree().change_scene_to_packed(scene)
	for i in 6:
		await get_tree().process_frame
	_held.clear()
	await _warm(get_tree().current_scene)
	var tw := create_tween()
	tw.tween_property(_box, "modulate:a", 0.0, 0.5)
	tw.tween_callback(queue_free)


func _read_ahead() -> void:
	if not FileAccess.file_exists(AHEAD):
		return
	var table: Variant = JSON.parse_string(FileAccess.get_file_as_string(AHEAD))
	var files: Array = (table as Dictionary).get(_path, []) if table is Dictionary else []
	files = files.filter(func(f: String) -> bool: return ResourceLoader.exists(f) and ResourceLoader.load_threaded_request(f) == OK)
	for f: String in files:
		while ResourceLoader.load_threaded_get_status(f) == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
			await get_tree().process_frame
		_held.append(ResourceLoader.load_threaded_get(f))


func _warm(scene: Node) -> void:
	if scene == null or not scene.has_method("warm_views") or DisplayServer.get_name() == "headless":
		return
	var old: Camera3D = get_viewport().get_camera_3d()
	if old == null:
		return
	var eye := Camera3D.new()
	eye.environment = old.environment
	eye.attributes = old.attributes
	eye.near = old.near
	eye.far = old.far
	eye.fov = old.fov
	scene.add_child(eye)
	eye.current = true
	for v: Array in scene.call("warm_views"):
		eye.look_at_from_position(v[0], v[1])
		for i in 2:
			await get_tree().process_frame
		if not is_instance_valid(eye) or not eye.is_inside_tree():      # bu arada sahneden çıkıldı
			return
	old.current = true
	eye.queue_free()
