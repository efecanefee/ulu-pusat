extends CanvasLayer
## 3D bölüme geçerken yükleme ekranı. Dosyalar arkada okunur; perde, yeni sahne birkaç kare çizilince açılır.
## (İlk açılışta ekran kartı gölgelendiricileri hazırlar: uzun süren kısım odur ve bu ekranın altında kalır.)

const UiStyle := preload("res://scripts/ui/ui_style.gd")

var _path: String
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
	name = "WorldLoaderKapanan"                  # perde açılırken yeni bir bölüm istenirse geri çevrilmesin
	get_tree().change_scene_to_packed(scene)
	for i in 6:
		await get_tree().process_frame
	var tw := create_tween()
	tw.tween_property(_box, "modulate:a", 0.0, 0.5)
	tw.tween_callback(queue_free)
