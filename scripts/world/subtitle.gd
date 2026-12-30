extends CanvasLayer
## Yürürken ya da at üstünde söylenen sözler: ekranın altında hep aynı yerde duran kutu (speech_box.gd).
## Baş üstü yazıları (balloon.gd) sözü buraya gönderir; aynı anda tek kişi konuşur.

const SpeechBox := preload("res://scripts/world/speech_box.gd")
const GROUP := "altyazi"

var box: SpeechBox
var _words: String = ""
var _by: Object                    # sözü gösterilen yazı


static func of(tree: SceneTree) -> CanvasLayer:
	var n: Node = tree.get_first_node_in_group(GROUP)
	if n == null or n.is_queued_for_deletion():
		n = load("res://scripts/world/subtitle.gd").new()
		tree.current_scene.add_child(n)
	return n


func _init() -> void:
	add_to_group(GROUP)
	layer = 4
	var root := Control.new()
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)
	box = SpeechBox.new(root)
	visible = false


## a: görünürlük (0-1). Söz bitince a = 0 gelir ve kutu kapanır.
func put(by: Object, who: String, face: String, words: String, a: float) -> void:
	if a <= 0.01:
		if by == _by:
			visible = false
			_by = null
		return
	if by != _by or _words != words:
		_by = by
		_words = words
		box.fill(tr(who), face, words)
	visible = true
	box.panel.modulate.a = a
