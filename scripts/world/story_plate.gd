extends RefCounted
## 3D bölümlerde oynanmayan anları resimle gösterir: karanlıkta resim belirir, durur, söner.

const HOLD := 3.6


## `tw` sırasına resmi ekler. `stay` ise sonunda yalnız resim söner, karanlık kalır (ardından bölüm değişecekse).
static func into(tw: Tween, parent: Node, key: String, hold: float = HOLD, stay: bool = false) -> void:
	var path: String = "res://assets/story/%s.jpg" % key
	if not ResourceLoader.exists(path):
		return
	var layer := CanvasLayer.new()
	layer.layer = 5
	layer.visible = false
	parent.add_child(layer)
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.clip_contents = true
	root.modulate.a = 0.0
	layer.add_child(root)
	var dark := ColorRect.new()
	dark.set_anchors_preset(Control.PRESET_FULL_RECT)
	dark.color = Color(0.02, 0.015, 0.01)
	dark.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(dark)
	var art := TextureRect.new()
	art.texture = load(path)
	art.set_anchors_preset(Control.PRESET_FULL_RECT)
	art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(art)
	tw.tween_callback(func() -> void:
		layer.visible = true
		art.pivot_offset = art.size * 0.5
		art.create_tween().tween_property(art, "scale", Vector2.ONE * 1.05, hold + 1.5))      # hikâye ekranındaki gibi ağır yakınlaşma
	tw.tween_property(root, "modulate:a", 1.0, 0.7)
	tw.tween_interval(hold)
	tw.tween_property(art if stay else root, "modulate:a", 0.0, 0.6)
	if not stay:
		tw.tween_callback(layer.queue_free)
