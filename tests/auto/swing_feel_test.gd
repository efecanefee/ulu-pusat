extends SceneTree
## Kılıç tepkisi: basıştan vuruşa süre, art arda basınca 6 sn'de kaç vuruş, savunulunca kilit.
## godot --headless --fixed-fps 60 --path . -s res://tests/auto/swing_feel_test.gd
const GameSpeed := preload("res://scripts/managers/game_speed.gd")
var _errors := 0


func _initialize() -> void:
	_run.call_deferred()


func _log(t: String) -> void:
	print("[FEEL] " + t)


func _run() -> void:
	var st: Node = root.get_node_or_null("Settings")
	if st:
		st.set("difficulty", 1)
	change_scene_to_file("res://scenes/main/match.tscn")
	for i in 5:
		await physics_frame
	var mm: Node = current_scene
	var p: Node2D = mm.get("player")
	var e: Node2D = mm.get("enemy")
	var ai: Node = mm.get("ai")
	ai.set("enabled", false)
	var ctrl: Node = p.get_node_or_null("CharacterController")
	if ctrl:
		ctrl.set_physics_process(false)
	# Geri sayım bitsin.
	var t := 0.0
	while bool(p.get("input_locked")) and t < 10.0:
		await physics_frame
		t += 1.0 / 60.0
	var sw: Object = p.get("sword")
	for kv in OS.get_environment("FEEL_SET").split(",", false):
		var a: PackedStringArray = kv.split("=")
		sw.set(a[0], float(a[1]))
	e.call("request_teleport", Transform2D(0.0, Vector2(p.global_position.x + 150.0, p.global_position.y)))
	for i in 30:
		await physics_frame
	# 1) Tek basış: basıştan vuruş başlangıcına süre (gerçek saniye).
	var lat: Array = []
	for k in 5:
		for i in 60:
			await physics_frame
		p.set("swing_pressed", true)
		var f := 0
		while not bool(sw.call("is_striking", 0)) and f < 120:
			await physics_frame
			f += 1
		lat.append(f / 60.0)
	_log("press->strike real s: %s" % str(lat))
	# 2) Art arda bas: her 0.12 sn'de bir, 6 gerçek sn; vuruş sayısı.
	var strikes := 0
	var was := false
	var hits := [0]
	var combat: Node = mm.get("combat")
	combat.connect("hit_landed", func(a: Node2D, _t: Node2D, _d: float, _p: Vector2, _s: float) -> void:
		if a == p:
			hits[0] += 1)
	var ev := {}
	sw.connect("body_entered", func(b: Node) -> void:
		var tgt: Variant = b.get_meta("fighter") if b.has_meta("fighter") else b
		if tgt == e:
			var k: String = "touch_%s_%s_%d" % ["strk" if sw.call("is_striking") else "nostrk", "sw" if sw.call("is_swinging") else "idle", int(sw.call("get_tip_speed_vector").length() / 100.0)]
			ev[k] = int(ev.get(k, 0)) + 1)
	combat.connect("guard_event", func(k: String, _a: Node2D, _d: Node2D, _p: Vector2) -> void: ev[k] = int(ev.get(k, 0)) + 1)
	combat.connect("clash", func(_p: Vector2, _s: float) -> void: ev["clash"] = int(ev.get("clash", 0)) + 1)
	combat.connect("point_scored", func(_a: Node2D, _t: Node2D, pts: int, _st: bool) -> void: ev["pts"] = int(ev.get("pts", 0)) + pts)
	for i in 360:
		if i % 60 == 0:
			e.call("request_teleport", Transform2D(0.0, Vector2(p.global_position.x + 150.0, p.global_position.y)))
			_log("guard=%s down=%s ev=%s dx=%.0f dy=%.0f" % [str(e.call("is_guarding")), str(e.call("is_down")), str(ev), e.global_position.x - p.global_position.x, e.global_position.y - p.global_position.y])
		if i % 7 == 0:
			p.set("swing_pressed", true)
		await physics_frame
		var now: bool = bool(sw.call("is_striking", 0))
		if now:
			var tp: Vector2 = sw.call("get_tip_position")
			var d: float = (tp - e.global_position).length()
			ev["mind"] = minf(float(ev.get("mind", 9999.0)), d)
			var mid: Vector2 = (tp + (sw as Node2D).global_position) * 0.5
			ev["minmid"] = minf(float(ev.get("minmid", 9999.0)), (mid - e.global_position).length())
			ev["sw_layer"] = (sw as CollisionObject2D).collision_mask
			ev["e_layer"] = (e as CollisionObject2D).collision_layer
		if now and not was:
			strikes += 1
		was = now
	_log("mash 6s strikes=%d (%.2f/s) hits=%d" % [strikes, strikes / 6.0, hits[0]])
	_log("time_scale=%.2f GameSpeed=%.2f" % [Engine.time_scale, GameSpeed.SCALE])
	print("[FEEL] done errors=%d" % _errors)
	quit()
