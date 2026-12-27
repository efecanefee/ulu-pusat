extends StyleBox
## Süslü kutu (2.1 teması): döşenmiş deri zemin + kenarlara doğru koyulaşma + altın kabartma çerçeve
## (köşelerde koçboynuzu). Bütün paneller UiStyle.panel_box() üzerinden bunu kullanır.

var frame: Texture2D
var leather: Texture2D
var margin: float = 64.0
var leather_alpha: float = 0.92


func _draw(to_canvas_item: RID, rect: Rect2) -> void:
	var rs := RenderingServer
	var inner: Rect2 = rect.grow(-8.0)
	if leather_alpha > 0.0:
		if leather:
			rs.canvas_item_add_texture_rect(to_canvas_item, inner, leather.get_rid(), true,
				Color(1, 1, 1, leather_alpha))
		else:
			rs.canvas_item_add_rect(to_canvas_item, inner, Color(0.08, 0.055, 0.035, leather_alpha))
		# Kenarlara doğru koyulaşma (çadır içi gibi loş köşeler).
		var steps := 8
		for i in steps:
			var w: float = minf(inner.size.x, inner.size.y) * 0.12 * float(i) / steps
			var r: Rect2 = inner.grow(-w)
			if r.size.x <= 0.0 or r.size.y <= 0.0:
				break
			var a: float = 0.05 * leather_alpha
			rs.canvas_item_add_rect(to_canvas_item, Rect2(r.position, Vector2(r.size.x, 6.0)), Color(0, 0, 0, a))
			rs.canvas_item_add_rect(to_canvas_item, Rect2(Vector2(r.position.x, r.end.y - 6.0), Vector2(r.size.x, 6.0)), Color(0, 0, 0, a))
			rs.canvas_item_add_rect(to_canvas_item, Rect2(r.position, Vector2(6.0, r.size.y)), Color(0, 0, 0, a))
			rs.canvas_item_add_rect(to_canvas_item, Rect2(Vector2(r.end.x - 6.0, r.position.y), Vector2(6.0, r.size.y)), Color(0, 0, 0, a))
	if frame:
		rs.canvas_item_add_nine_patch(to_canvas_item, rect, Rect2(Vector2.ZERO, frame.get_size()), frame.get_rid(),
			Vector2(margin, margin), Vector2(margin, margin),
			RenderingServer.NINE_PATCH_STRETCH, RenderingServer.NINE_PATCH_STRETCH, false)
