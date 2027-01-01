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
		if i == 2:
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
	var hit_steps := -1
	sw.connect("hit", func(t, sp, pt): if hit_steps < 0: hit_steps = steps)
	while steps < _frames(2.0):
		await physics_frame
		steps += 1
		if steps == 2:
			p.set("swing_pressed", false)
	var dt: float = 1.0 / Engine.physics_ticks_per_second
	print("[TICK] hit_at=", snappedf(hit_steps * dt, 0.01), "s push=", int(e.global_position.x - ex0), " hits=", sw.get("hit_count"))
	quit()
