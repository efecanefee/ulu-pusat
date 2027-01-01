extends SceneTree
## Hareket klibi: aynı sırayla duruş, yürüyüş, temiz vuruş, blok, darbe yeme ve savunma.
## Pencereli çalıştırıp kaydetmek için:
## godot --path . --fixed-fps 60 --write-movie out.avi -s res://tests/auto/moves_clip.gd
## Son satır: "[MOVES] done"

var _p: Node2D
var _e: Node2D


func _initialize() -> void:
	seed(7)  # hep aynı rakip ve arena
	_run.call_deferred()


func _wait(sec: float) -> void:
	var n: int = int(sec * 60.0)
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
	change_scene_to_file("res://scenes/main/match.tscn")
	for i in 5:
		await physics_frame
	var mm: Node = current_scene
	# Aynı koşul için arena engelleri (balbal, platform) kaldırılır.
	for n in mm.find_children("ArenaLayout", "", true, false):
		n.queue_free()
	_p = mm.get("player")
	_e = mm.get("enemy")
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
	print("[MOVES] durus")
	# Yürüyüş: oyuncu rakibe doğru yürür.
	for i in 30:
		_aim()
		_p.set("move_input", 1.0)
		await physics_frame
	_p.set("move_input", 0.0)
	await _wait(0.4)
	print("[MOVES] temiz vurus 1")
	_place(190.0)
	await _wait(0.5)
	_aim()
	_p.set("swing_pressed", true)
	await _wait(2.2)
	print("[MOVES] blok")
	_place(190.0)
	await _wait(0.5)
	for i in 80:
		_aim()
		_e.set("guard_held", true)
		if i == 12:
			_p.set("swing_pressed", true)
		await physics_frame
	_e.set("guard_held", false)
	await _wait(1.0)
	print("[MOVES] darbe yeme")
	_place(190.0)
	await _wait(0.5)
	_aim()
	_e.set("swing_pressed", true)
	await _wait(2.2)
	print("[MOVES] savunma")
	_place(190.0)
	await _wait(0.5)
	for i in 80:
		_aim()
		_p.set("guard_held", true)
		if i == 12:
			_e.set("swing_pressed", true)
		await physics_frame
	_p.set("guard_held", false)
	await _wait(1.0)
	print("[MOVES] temiz vurus 2")
	_place(200.0)
	await _wait(0.5)
	_aim()
	_p.set("swing_pressed", true)
	await _wait(2.2)
	print("[MOVES] done")
	quit()
