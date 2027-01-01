extends SceneTree
## Hareket klibi: aynı sırayla duruş, yürüyüş, temiz vuruş, blok, darbe yeme ve savunma.
## Pencereli çalıştırıp kaydetmek için:
## godot --path . --fixed-fps 60 --write-movie out.avi -s res://tests/auto/moves_clip.gd
## Son satır: "[MOVES] done"

var _p: Node2D
var _e: Node2D
## Titreme ölçümü: her bölümde kılıç açısının yön değiştirme sayısı (gidip gelme).
var _seg := "-"
var _last := {}
var _flips := {}


func _probe() -> void:
	if _p == null or _e == null:
		return
	for f in [_p, _e]:
		var sw = f.get("sword")
		if sw == null:
			continue
		var r: float = sw.global_rotation
		var k: int = sw.get_instance_id()
		if _last.has(k):
			var d: float = wrapf(r - _last[k][0], -PI, PI)
			if absf(d) > 0.035 and absf(d) < 1.0 and _last[k][1] != 0.0 and signf(d) != _last[k][1]:
				_flips[_seg] = int(_flips.get(_seg, 0)) + 1
				if OS.has_environment("MOVES_DBG"):
					print("  flip ", _seg, " ", "P" if f == _p else "E", " f", Engine.get_physics_frames(), " d=", snappedf(rad_to_deg(d), 0.1), " st=", sw.get("stance"), " ph=", sw.call("get_swing_phase"), " hold=", sw.get("_blade_hold"))
			_last[k] = [r, signf(d) if absf(d) > 0.02 else _last[k][1]]
		else:
			_last[k] = [r, 0.0]


func _mark(n: String) -> void:
	if _seg != "-":
		print("[MOVES] titreme ", _seg, " = ", int(_flips.get(_seg, 0)))
	_seg = n
	print("[MOVES] ", n)


func _initialize() -> void:
	seed(7)  # hep aynı rakip ve arena
	_run.call_deferred()


func _wait(sec: float) -> void:
	var n: int = int(sec * Engine.physics_ticks_per_second)
	for i in n:
		await physics_frame


func _place(gap: float) -> void:
	var y: float = _p.global_position.y
	var cx: float = 1180.0
	_p.call("request_teleport", Transform2D(0.0, Vector2(cx - gap * 0.5, y)))
	_e.call("request_teleport", Transform2D(0.0, Vector2(cx + gap * 0.5, y)))


func _aim() -> void:
	_p.set("aim_point", _e.global_position)
	_e.set("aim_point", _p.global_position)


func _run() -> void:
	if OS.has_environment("MOVES_TICKS"):
		Engine.physics_ticks_per_second = int(OS.get_environment("MOVES_TICKS"))
	process_frame.connect(_probe)
	change_scene_to_file("res://scenes/main/match.tscn")
	for i in 5:
		await physics_frame
	var mm: Node = current_scene
	var cs: Node = mm.get_node("CombatSystem")
	cs.connect("guard_event", func(k, a, d, pt): print("[MOVES] olay ", _seg, " ", k))
	cs.connect("clash", func(pt, sp): print("[MOVES] olay ", _seg, " clash ", int(sp)))
	cs.connect("clean_hit", func(a, t, pt, st): print("[MOVES] olay ", _seg, " temiz"))
	# Aynı koşul için arena engelleri (balbal, platform) kaldırılır.
	for n in mm.find_children("ArenaLayout", "", true, false):
		n.queue_free()
	_p = mm.get("player")
	_e = mm.get("enemy")
	for kv in OS.get_environment("MOVES_SET").split(",", false):
		var pr := kv.split("=")
		for f in [_p, _e]:
			f.get("sword").set(pr[0], str_to_var(pr[1]))
	var ai: Node = mm.get("ai")
	if ai:
		ai.set("enabled", false)
	var ctrl: Node = _p.get_node_or_null("CharacterController")
	if ctrl:
		ctrl.set_physics_process(false)
		ctrl.set_process(false)
	await _wait(1.0)
	while float(mm.get("_countdown_left")) > 0.0 or float(mm.get("_pretalk_left")) > 0.0:
		await physics_frame
	await _wait(0.6)
	var n := 0
	while bool(_p.get("input_locked")) and n < 900:
		await physics_frame
		n += 1
	_place(330.0)
	await _wait(1.2)
	_mark("durus")
	# Yürüyüş: oyuncu rakibe doğru yürür.
	for i in int(30 * Engine.physics_ticks_per_second / 60.0):
		_aim()
		_p.set("move_input", 1.0)
		await physics_frame
	_p.set("move_input", 0.0)
	await _wait(0.4)
	_mark("temiz vurus 1")
	_place(190.0)
	await _wait(0.5)
	_aim()
	_p.set("swing_pressed", true)
	await _wait(2.2)
	_mark("blok")
	_place(190.0)
	await _wait(0.5)
	for i in int(80 * Engine.physics_ticks_per_second / 60.0):
		_aim()
		_e.set("guard_held", true)
		if i == int(12 * Engine.physics_ticks_per_second / 60.0):
			_p.set("swing_pressed", true)
		await physics_frame
	_e.set("guard_held", false)
	await _wait(1.0)
	_mark("darbe yeme")
	_place(190.0)
	await _wait(0.5)
	_aim()
	_e.set("swing_pressed", true)
	await _wait(2.2)
	_mark("savunma")
	_place(190.0)
	await _wait(0.5)
	for i in int(80 * Engine.physics_ticks_per_second / 60.0):
		_aim()
		_p.set("guard_held", true)
		if i == int(12 * Engine.physics_ticks_per_second / 60.0):
			_e.set("swing_pressed", true)
		await physics_frame
	_p.set("guard_held", false)
	await _wait(1.0)
	_mark("temiz vurus 2")
	_place(185.0)
	await _wait(0.5)
	_aim()
	_p.set("swing_pressed", true)
	await _wait(2.2)
	_mark("done")
	quit()
