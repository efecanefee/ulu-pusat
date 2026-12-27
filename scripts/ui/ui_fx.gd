extends CanvasLayer
## Tüm ekranlar için arayüz cilası (Sfx otomatik düğümü ekler, /root/Sfx/UiFx):
##   - Sahne değişince siyahtan yumuşak açılış.
##   - Her düğmede: üzerine gelince ya da seçilince hafif ses ve büyüme, basınca tok "tık" sesi.
## fade_out(callback): istenirse sahne değiştirmeden önce karartmak için.

const FADE_IN := 0.35
const HOVER_SCALE := 1.04

var _rect: ColorRect
var _scene: Node
var _quiet_until: float = 0.0


func _ready() -> void:
	layer = 128
	process_mode = Node.PROCESS_MODE_ALWAYS
	_rect = ColorRect.new()
	_rect.color = Color(0.02, 0.015, 0.01, 0.0)
	_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_rect)
	get_tree().node_added.connect(_on_node_added)


func _process(_delta: float) -> void:
	var cur: Node = get_tree().current_scene
	if cur != _scene:
		_scene = cur
		_quiet_until = _now() + 0.4  # açılışta odaklanan düğme ses çıkarmasın
		_rect.color.a = 1.0
		var tw := create_tween()
		tw.tween_property(_rect, "color:a", 0.0, FADE_IN).set_trans(Tween.TRANS_SINE)


## Ekranı karartır, sonra callback'i çağırır (sahne değişimi için).
func fade_out(callback: Callable, time: float = 0.25) -> void:
	var tw := create_tween()
	tw.tween_property(_rect, "color:a", 1.0, time)
	tw.tween_callback(callback)


func _now() -> float:
	return Time.get_ticks_msec() / 1000.0


func _on_node_added(n: Node) -> void:
	var b := n as BaseButton
	if b == null or b.has_meta("no_fx"):
		return
	b.mouse_entered.connect(_hover.bind(b, true))
	b.mouse_exited.connect(_hover.bind(b, false))
	# Klavye/kol ile seçilen düğme büyümez (yanındakilerle hizası bozulmasın); temanın altın çerçevesi yeter.
	b.focus_entered.connect(_focus_sound.bind(b))
	b.pressed.connect(_click)


func _hover(b: BaseButton, on: bool) -> void:
	if not is_instance_valid(b) or b.disabled:
		return
	if not b.has_meta("menu_line"):  # menü satırları büyümez (altın çizgi ve baklava yeter)
		b.pivot_offset = b.size * 0.5
		var tw := b.create_tween()
		tw.tween_property(b, "scale", Vector2.ONE * (HOVER_SCALE if on else 1.0), 0.08)
	if on and _now() > _quiet_until:
		_sfx("ui_hover", -12.0, randf_range(0.97, 1.03))


func _focus_sound(b: BaseButton) -> void:
	if is_instance_valid(b) and not b.disabled and _now() > _quiet_until and not b.is_hovered():
		_sfx("ui_hover", -12.0, randf_range(0.97, 1.03))


func _click() -> void:
	_sfx("ui_click", -6.0, randf_range(0.97, 1.03))


func _sfx(s: String, db: float, pitch: float) -> void:
	var sfx: Node = get_parent()
	if sfx and sfx.has_method("play"):
		sfx.call("play", s, db, pitch, 0.06)
