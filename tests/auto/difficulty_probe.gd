extends SceneTree
## Zorluk ölçümü: her zorlukta oyuncuyu iki "bot" oynatır ve skorları yazar.
##   spam : rakibe yürüyüp durmadan savurur (tuşa basıp duran oyuncu).
##   usta : oyuncunun yerine orta seviye yapay zekâ (savunur, karşı saldırır).
## Çalıştırma:  godot --path . -s res://tests/auto/difficulty_probe.gd -- [saniye]
## Çıktı: "[DIFF] ..." satırları, sonda "[DIFF] done".

const Campaign := preload("res://scripts/progression/campaign.gd")
const EnemyAI := preload("res://scripts/ai/enemy_ai.gd")
const SAVES := ["user://progress.cfg", "user://settings.cfg", "user://achievements.cfg"]

var _secs: float = 40.0
var _reps: int = 1
var _sum: Dictionary = {}   # etiket -> [oyun, oyuncu puanı toplamı, rakip puanı toplamı, oyuncu galibiyeti]


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0 and args[0].is_valid_float():
		_secs = float(args[0])
	if args.size() > 1 and args[1].is_valid_int():
		_reps = maxi(int(args[1]), 1)
	_run.call_deferred()


func _log(t: String) -> void:
	print("[DIFF] ", t)


func _wait(frames: int) -> void:
	for i in frames:
		await physics_frame


func _backup(restore: bool) -> void:
	for p in SAVES:
		var a: String = ProjectSettings.globalize_path(p)
		var b: String = a + ".diffbak"
		if restore:
			if FileAccess.file_exists(b):
				DirAccess.copy_absolute(b, a)
				DirAccess.remove_absolute(b)
			elif FileAccess.file_exists(a):
				DirAccess.remove_absolute(a)
		elif FileAccess.file_exists(a):
			DirAccess.copy_absolute(a, b)


func _set_diff(d: int) -> void:
	var st: Node = root.get_node_or_null("Settings")
	if st:
		st.set("difficulty", d)


func _probe(label: String, bot: String, campaign_tm: Array) -> void:
	if campaign_tm.is_empty():
		Campaign.in_match = false
	else:
		Campaign.start_new("gokturk")
		var cfg := ConfigFile.new()
		cfg.load("user://progress.cfg")
		cfg.set_value("campaign", "t", campaign_tm[0])
		cfg.set_value("campaign", "m", campaign_tm[1])
		cfg.save("user://progress.cfg")
		Campaign.in_match = true
	change_scene_to_file("res://scenes/main/match.tscn")
	await _wait(10)
	var m: Node = current_scene
	var player: Node2D = m.get("player")
	var enemy: Node2D = m.get("enemy")
	var combat: Node = m.get("combat")
	var ctrl: Node = player.get_node_or_null("CharacterController")
	if ctrl:
		ctrl.set_physics_process(false)
		ctrl.set_process(false)
	if bot == "usta":
		var ai2 := EnemyAI.new()
		ai2.name = "ProbeAI"
		player.add_child(ai2)
		Campaign.apply_ai(ai2, Campaign.ai_settings(0.6, "balanced"))
	var t := 0.0
	var next_swing := 0.0
	var start_ms := Time.get_ticks_msec()
	while t < _secs and not bool(combat.call("is_match_over")):
		await physics_frame
		var dt: float = 1.0 / float(Engine.physics_ticks_per_second) * Engine.time_scale
		t += dt
		if bot == "spam" and is_instance_valid(enemy):
			var dx: float = enemy.global_position.x - player.global_position.x
			player.set("move_input", signf(dx) if absf(dx) > 110.0 else 0.0)
			player.set("aim_point", enemy.global_position)
			if t >= next_swing:
				player.set("swing_pressed", true)
				next_swing = t + 0.4
		if Time.get_ticks_msec() - start_ms > int(_secs * 4000.0):
			break
	var ps: int = int(combat.call("get_score", player))
	var es: int = int(combat.call("get_score", enemy))
	_log("%s bot=%s player=%d enemy=%d time=%.0fs over=%s" % [label, bot, ps, es, t, str(combat.call("is_match_over"))])
	var key: String = label + " " + bot
	var a: Array = _sum.get(key, [0, 0, 0, 0])
	_sum[key] = [a[0] + 1, a[1] + ps, a[2] + es, a[3] + (1 if ps > es else 0)]
	Campaign.in_match = false


func _run() -> void:
	_backup(false)
	root.size = Vector2i(1280, 720)
	_log("start secs=%.0f" % _secs)
	for d in [0, 1, 2]:
		_set_diff(d)
		var dn: String = ["kolay", "normal", "zor"][d]
		for r in _reps:
			await _probe(dn + " serbest", "spam", [])
			await _probe(dn + " ilk_oncu", "spam", [0, 0])
			await _probe(dn + " ilk_oncu", "usta", [0, 0])
			await _probe(dn + " 3.boy_sampiyon", "usta", [2, 3])
	for k in _sum:
		var a: Array = _sum[k]
		_log("SUM %s games=%d avg_player=%.1f avg_enemy=%.1f player_wins=%d" % [k, a[0], float(a[1]) / a[0], float(a[2]) / a[0], a[3]])
	_backup(true)
	_log("done")
	quit(0)
