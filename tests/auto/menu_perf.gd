extends SceneTree
## Ana menü akıcılık ölçümü:  godot --path . -s res://tests/auto/menu_perf.gd
## 1) 5 sn boşta, 2) 5 sn düğmeler arasında odak gezdirme (fare üstüne gelme gibi), 3) 5 sn fareyle gezme.
## Her bölüm için ortalama / en kötü kare süresi ve 25 ms'yi aşan takılmaları yazar ("[PERF] ...").

var _frames: Array = []


func _initialize() -> void:
	_run.call_deferred()


func _log(t: String) -> void:
	print("[PERF] " + t)


func _measure(label: String, seconds: float, step: Callable) -> void:
	var times: PackedFloat64Array = []
	var spikes: Array = []
	var start: int = Time.get_ticks_usec()
	var last: int = start
	var i: int = 0
	while Time.get_ticks_usec() - start < int(seconds * 1000000.0):
		step.call(i)
		await process_frame
		var now: int = Time.get_ticks_usec()
		var ms: float = (now - last) / 1000.0
		last = now
		times.append(ms)
		if ms > 25.0:
			spikes.append("%d:%.1f" % [i, ms])
		i += 1
	var total: float = 0.0
	var worst: float = 0.0
	for t in times:
		total += t
		worst = maxf(worst, t)
	_log("%s frames=%d avg=%.2fms fps=%.0f worst=%.1fms spikes>25ms=%d %s" % [label, times.size(),
		total / maxf(times.size(), 1), 1000.0 * times.size() / maxf(total, 1.0), worst, spikes.size(),
		str(spikes.slice(0, 20))])
	_log("%s draw_calls=%d objects=%d nodes=%d vram=%.0fMB static_mem=%.0fMB" % [label,
		Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME),
		Performance.get_monitor(Performance.RENDER_TOTAL_OBJECTS_IN_FRAME),
		Performance.get_monitor(Performance.OBJECT_NODE_COUNT),
		Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED) / 1048576.0,
		Performance.get_monitor(Performance.MEMORY_STATIC) / 1048576.0])


func _buttons(n: Node, out: Array) -> void:
	if n is BaseButton and (n as Control).is_visible_in_tree():
		out.append(n)
	for c in n.get_children():
		_buttons(c, out)


func _run() -> void:
	_log("vsync=%d fps_limit=%d screen_hz=%.0f window=%s" % [DisplayServer.window_get_vsync_mode(),
		Engine.max_fps, DisplayServer.screen_get_refresh_rate(), str(DisplayServer.window_get_size())])
	var t0: int = Time.get_ticks_msec()
	change_scene_to_file("res://scenes/main/main_menu.tscn")
	await process_frame
	await process_frame
	_log("scene_open=%dms" % (Time.get_ticks_msec() - t0))
	await _measure("idle", 5.0, func(_i: int) -> void: pass)
	var btns: Array = []
	_buttons(current_scene, btns)
	_log("buttons=%d" % btns.size())
	await _measure("focus_walk", 5.0, func(i: int) -> void:
		if not btns.is_empty() and i % 12 == 0:
			(btns[(i / 12) % btns.size()] as Control).grab_focus())
	await _measure("mouse_walk", 5.0, func(i: int) -> void:
		if not btns.is_empty() and i % 12 == 0:
			var b: Control = btns[(i / 12) % btns.size()]
			var ev := InputEventMouseMotion.new()
			ev.position = b.get_global_rect().get_center() * root.get_final_transform().get_scale()
			ev.global_position = ev.position
			root.push_input(ev))
	_log("done")
	quit(0)
