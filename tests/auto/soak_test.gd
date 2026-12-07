extends SceneTree
## Uzun oynatma (çökme avı): oyuncuyu da yapay zekâya verir, her arenada ve finalde maçları
## art arda oynatır. Çökerse son "[SOAK]" satırı nerede olduğunu söyler.
## Çalıştırma:  godot --path . -s res://tests/auto/soak_test.gd -- [saniye_başına_maç]
## Oyuncunun kayıtları başta yedeklenir, sonda geri yüklenir (smoke_test ile aynı yöntem).

const Campaign := preload("res://scripts/progression/campaign.gd")
const EnemyAI := preload("res://scripts/ai/enemy_ai.gd")
const SAVES := ["user://progress.cfg", "user://settings.cfg", "user://achievements.cfg"]

var _match_seconds: float = 45.0


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0 and args[0].is_valid_float():
		_match_seconds = float(args[0])
	_run.call_deferred()


func _log(t: String) -> void:
	print("[SOAK] %7.1fs  %s" % [Time.get_ticks_msec() / 1000.0, t])


func _backup(restore: bool) -> void:
	for p in SAVES:
		var a: String = ProjectSettings.globalize_path(p)
		var b: String = a + ".soakbak"
		if restore:
			if FileAccess.file_exists(b):
				DirAccess.copy_absolute(b, a)
				DirAccess.remove_absolute(b)
			elif FileAccess.file_exists(a):
				DirAccess.remove_absolute(a)
		elif FileAccess.file_exists(a):
			DirAccess.copy_absolute(a, b)


func _set_campaign(t: int, m: int) -> void:
	Campaign.start_new("gokturk")
	var cfg := ConfigFile.new()
	cfg.load("user://progress.cfg")
	cfg.set_value("campaign", "t", t)
	cfg.set_value("campaign", "m", m)
	cfg.save("user://progress.cfg")
	Campaign.in_match = true


## Oyuncuyu da yapay zekâya bağla (klavye denetimini kapat).
func _autopilot(scene: Node) -> void:
	var player: Node = scene.get_node_or_null("Player")
	if player == null:
		return
	var ctrl: Node = player.get_node_or_null("CharacterController")
	if ctrl:
		ctrl.process_mode = Node.PROCESS_MODE_DISABLED
	if player.get_node_or_null("SoakAI") == null:
		var ai: Node = EnemyAI.new()
		ai.name = "SoakAI"
		ai.set("charge_chance", 0.5)
		ai.set("jump_attack_chance", 0.35)
		player.add_child(ai)


func _play(label: String, scene_path: String) -> void:
	_log("open " + label)
	if change_scene_to_file(scene_path) != OK:
		_log("OPEN FAIL " + label)
		return
	await process_frame
	await process_frame
	var sc: Node = current_scene
	if sc == null:
		_log("NO SCENE " + label)
		return
	_autopilot(sc)
	var start: int = Time.get_ticks_msec()
	var last_report: int = start
	var matches: int = 1
	while Time.get_ticks_msec() - start < int(_match_seconds * 1000.0):
		await process_frame
		var combat: Node = sc.get_node_or_null("CombatSystem")
		if Time.get_ticks_msec() - last_report > 5000:
			last_report = Time.get_ticks_msec()
			var p: Node2D = sc.get_node_or_null("Player")
			var e: Node2D = sc.get_node_or_null("Enemy")
			_log("%s  score %s-%s  player %s  enemy %s  fps %d" % [label,
				str(combat.call("get_score", p)) if combat and p else "?", str(combat.call("get_score", e)) if combat and e else "?",
				str(p.global_position.round()) if p else "-", str(e.global_position.round()) if e else "-",
				Engine.get_frames_per_second()])
		if combat and combat.call("is_match_over"):
			matches += 1
			_log("%s match over, restarting (%d)" % [label, matches])
			await create_timer(1.0, true, false, true).timeout
			if sc.has_method("_restart"):
				Campaign.in_match = true
				sc.call("_restart")
				_autopilot(sc)
	_log("done " + label)


func _run() -> void:
	_backup(false)
	_log("start, %.0f s per arena" % _match_seconds)
	Campaign.in_match = false
	await _play("free_match", "res://scenes/main/match.tscn")
	var order: Array = Campaign.tournament_order("gokturk")
	for i in order.size():
		_set_campaign(i, 3)
		await _play("champion_" + str(order[i]), Campaign.MATCH_SCENE)
	_set_campaign(7, 0)
	await _play("final", Campaign.MATCH_SCENE)
	Campaign.in_match = false
	await _play("training", "res://scenes/main/training.tscn")
	_backup(true)
	_log("ALL DONE (no crash)")
	quit(0)
