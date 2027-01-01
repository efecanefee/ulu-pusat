extends SceneTree
## Vuruş hissi ölçümü (her sürümde aynı): serbest maç, rakip hareketsiz (yapay zekâ kapalı).
## Her denemede rakip 200 px öne konur, tek savuruş basılır.
## Ölçülen (gerçek saniye / px/s): basıştan vuruşa süre, kılıç ucu en yüksek hızı, isabet,
## isabetten sonra rakibin en yüksek hızı (savrulma), donma süresi, savuruştan yeni savuruşa süre.
## godot --headless --fixed-fps 60 --path . -s res://tests/auto/feel_compare.gd
var _out: Array = []


func _initialize() -> void:
	_run.call_deferred()


func _log(t: String) -> void:
	print("[HIS] " + t)


func _striking(sw: Object) -> bool:
	return bool(sw.get("_swing_striking")) and bool(sw.call("is_swinging"))


func _run() -> void:
	var st: Node = root.get_node_or_null("Settings")
	if st and st.get("difficulty") != null:
		st.set("difficulty", int(OS.get_environment("HIS_DIFF")) if OS.get_environment("HIS_DIFF") != "" else 1)
	change_scene_to_file("res://scenes/main/match.tscn")
	for i in 5:
		await physics_frame
	var mm: Node = current_scene
	var p: Node2D = mm.get("player")
	var e: Node2D = mm.get("enemy")
	var ai: Node = mm.get("ai")
	if ai:
		ai.set("enabled", false)
	var ctrl: Node = p.get_node_or_null("CharacterController")
	if ctrl:
		ctrl.set_physics_process(false)
	var n := 0
	while bool(p.get("input_locked")) and n < 900:
		await physics_frame
		n += 1
	for i in 30:
		await physics_frame
	var base_ts: float = Engine.time_scale
	var sw: Object = p.get("sword")
	var combat: Node = mm.get("combat")
	var hit := [false, Vector2.ZERO]
	var lat := 0.0
	var tip := 0.0
	var hits := 0
	var knock := 0.0
	var stop := 0.0
	var cycle := 0.0
	var trials := 8
	for k in trials:
		e.call("request_teleport", Transform2D(0.0, Vector2(p.global_position.x + 200.0, p.global_position.y)))
		for i in 45:
			await physics_frame
		hit[0] = false
		var sc0: int = int(combat.call("get_score", p)) if combat.has_method("get_score") else 0
		p.set("swing_pressed", true)
		var f := 0
		var first := -1
		var tmax := 0.0
		var emax := 0.0
		var frozen := 0
		var done_f := -1
		while f < 90:
			await physics_frame
			f += 1
			if Engine.time_scale < base_ts * 0.5:
				frozen += 1
				hit[0] = true
			if first < 0 and _striking(sw):
				first = f
			if _striking(sw):
				tmax = maxf(tmax, float(sw.call("get_tip_speed")))
			if hit[0]:
				emax = maxf(emax, (e as RigidBody2D).linear_velocity.length())
			if first >= 0 and done_f < 0 and not bool(sw.call("is_swinging")):
				done_f = f
		if combat.has_method("get_score") and int(combat.call("get_score", p)) > sc0:
			hit[0] = true
		lat += first / 60.0
		tip += tmax
		if hit[0]:
			hits += 1
			knock += emax
		stop += frozen / 60.0
		cycle += (done_f if done_f > 0 else 90) / 60.0
	_log("basis->vurus %.3f s | savurus suresi %.3f s | uc hizi %.0f px/s | isabet %d/%d | savrulma %.0f px/s | donma %.3f s | tempo %.2f" % [
		lat / trials, cycle / trials, tip / trials, hits, trials, knock / maxf(hits, 1), stop / maxf(hits, 1), base_ts])
	print("[HIS] done")
	quit()
