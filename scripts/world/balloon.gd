extends Label3D
## Konuşanın başının üstünde adı durur; sözün kendisi ekrandaki kutuda (subtitle.gd) yazar.
## words, who, face: söz, ad ve portre. Görünürlük modulate.a ile verilir.

const Subtitle := preload("res://scripts/world/subtitle.gd")
const FACE := "res://assets/world/portre/%s.webp"

var words: String = ""
var who: String = ""
var face: String = ""
var _was: float = 0.0


static func make(called: String, portrait: String = "") -> Label3D:
	var l: Label3D = load("res://scripts/world/balloon.gd").new()
	l.who = called
	l.face = FACE % portrait if portrait != "" else ""
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	l.fixed_size = true                             # uzaklık değişse de aynı büyüklükte okunur
	l.pixel_size = 0.00095
	l.font_size = 34
	l.outline_size = 12
	l.modulate = Color(1.0, 0.84, 0.46, 0.0)
	l.outline_modulate = Color(0.05, 0.03, 0.02, 0.0)
	l.no_depth_test = true
	l.render_priority = 5
	l.outline_render_priority = 4
	l.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	return l


func _ready() -> void:
	text = tr(who)


func _process(_delta: float) -> void:
	var a: float = modulate.a if words != "" else 0.0
	if a > 0.01 or _was > 0.01:
		Subtitle.of(get_tree()).put(self, who, face, words, a)
	_was = a


func _exit_tree() -> void:
	if _was > 0.01 and get_tree().get_first_node_in_group(Subtitle.GROUP):
		Subtitle.of(get_tree()).put(self, "", "", "", 0.0)
