extends SceneTree
## 60 ve 120 fizik adımında oyun aynı mı: zıplama yüksekliği, savuruş süresi, vuruşta savrulma.
## Kullanım: godot --headless --fixed-fps 60 --path . -s res://tests/auto/tick_probe.gd -- 120
func _initialize() -> void:
	_run.call_deferred()

func _frames(sec: float) -> int:
	return int(sec * Engine.physics_ticks_per_second)

func _run() -> void:
	var a := OS.get_cmdline_user_args()
	if a.size() > 0:
		Engine.physics_ticks_per_second = int(a[0])
	seed(7)
	change_scene_to_file("res://scenes/main/match.tscn")
	for i in 5:
		await physics_frame
	var mm = current_scene
	var lay = mm.get_node_or_null("ArenaLayout")
	if lay:
		lay.queue_free()
	mm.get("ai").set("enabled", false)
	var p = mm.get("player")
	var e = mm.get("enemy")
	p.get_node("CharacterController").set_physics_process(false)
	while p.get("input_locked"):
		await physics_frame
	for i in _frames(1.0):
		await physics_frame
	# 1) Zıplama: yerden en yüksek nokta.
	var y0: float = p.global_position.y
	var top: float = y0
	p.set("jump_pressed", true)
	for i in _frames(2.5):
		await physics_frame
		if i == _frames(0.04):
			p.set("jump_pressed", false)
		top = minf(top, p.global_position.y)
	print("[TICK] ticks=", Engine.physics_ticks_per_second, " jump=", int(y0 - top))
	# 2) Savuruş süresi (basıştan vuruş bitişine, oyun süresi).
	for i in _frames(1.5):
		await physics_frame
	e.request_teleport(Transform2D(0.0, p.global_position + Vector2(170, 0)))
	for i in _frames(0.6):
		await physics_frame
	var sw = p.get("sword")
	var ex0: float = e.global_position.x
	p.set("swing_pressed", true)
	var t0 := Time.get_ticks_usec()
	var steps := 0
	var hits: Array = []
	var st := [0]
	sw.connect("hit", func(t, sp, pt): hits.append([snappedf(st[0] / float(Engine.physics_ticks_per_second), 0.01), t.name, int(sp)]))
	while steps < _frames(2.0):
		await physics_frame
		steps += 1
		st[0] = steps
		if steps == _frames(0.04):
			p.set("swing_pressed", false)
	var dt: float = 1.0 / Engine.physics_ticks_per_second
	# 3) Bilinen itiş: duran rakibe 400 px/sn yatay itiş, 1.5 sn sonra kayma.
	e.request_teleport(Transform2D(0.0, Vector2(960, p.global_position.y)))
	p.request_teleport(Transform2D(0.0, Vector2(500, p.global_position.y)))
	for i in _frames(1.5):
		await physics_frame
	var x1: float = e.global_position.x
	e.apply_central_impulse(Vector2(400, -100) * e.mass)
	var trace := []
	for i in _frames(1.5):
		await physics_frame
		if i % _frames(0.25) == 0:
			trace.append([int(e.global_position.x - x1), int(e.linear_velocity.x), e.get("is_grounded"), int(e.global_position.y)])
	print("[TICK] impulse_slide=", trace, " final=", int(e.global_position.x - x1))
	print("[TICK] hits=", hits, " push=", int(e.global_position.x - ex0))
	quit()
