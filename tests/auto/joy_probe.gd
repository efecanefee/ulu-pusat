extends SceneTree
var _t := 0.0
var _count := {}
func _initialize() -> void:
	print("[JOY] connected=", Input.get_connected_joypads())
	for d in Input.get_connected_joypads():
		print("[JOY] device ", d, " name=", Input.get_joy_name(d), " guid=", Input.get_joy_guid(d))
func _process(delta: float) -> bool:
	_t += delta
	for d in Input.get_connected_joypads():
		for a in 6:
			var v := Input.get_joy_axis(d, a)
			if absf(v) > 0.3:
				var k := "axis %d/%d" % [d, a]
				_count[k] = _count.get(k, 0) + 1
		for b in 16:
			if Input.is_joy_button_pressed(d, b):
				var k2 := "button %d/%d" % [d, b]
				_count[k2] = _count.get(k2, 0) + 1
	for act in ["ui_accept", "ui_cancel", "ui_down", "ui_up", "ui_left", "ui_right"]:
		if Input.is_action_just_pressed(act):
			_count["action " + act] = _count.get("action " + act, 0) + 1
	if _t > 12.0:
		print("[JOY] counts over 12s: ", _count)
		return true
	return false
