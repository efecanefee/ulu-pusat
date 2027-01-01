extends SceneTree
## Raunt düzeni, şampiyonun ikinci evresi ve rakibin okuması: oyuncunun yerine yapay zekâ oynar.
## Çalıştırma:  godot --headless --fixed-fps 60 --path . -s res://tests/auto/rounds_test.gd -- [zorluk 0-2] [oyuncu seviyesi] [spam]
## Son satır: "[ROUND] done errors=N"

const Campaign := preload("res://scripts/progression/campaign.gd")
const EnemyAI := preload("res://scripts/ai/enemy_ai.gd")
const SAVES := ["user://progress.cfg", "user://settings.cfg", "user://achievements.cfg"]

var _errors := 0
var _diff := 1
var _lvl := 0.75
var _spam := false
var _guard := false
var _dodge := false
var _was_dg := false
var _was_edg := false
var _dodge_req := 0
var _who: Dictionary = {}   # puan nedenleri (oyuncunun puanları)


func _initialize() -> void:
	var a := OS.get_cmdline_user_args()
	if a.size() > 0 and a[0].is_valid_int():
		_diff = int(a[0])
	if a.size() > 1 and a[1].is_valid_float():
		_lvl = float(a[1])
	_spam = a.has("spam")
	_guard = a.has("guard")
	_dodge = a.has("dodge")
	_spam = _spam or _dodge
	_run.call_deferred()


func _log(t: String) -> void:
	print("[ROUND] ", t)


func _backup(restore: bool) -> void:
	for p in SAVES:
		var g: String = ProjectSettings.globalize_path(p)
		var b: String = g + ".roundbak"
		if restore:
			if FileAccess.file_exists(b):
				DirAccess.copy_absolute(b, g)
				DirAccess.remove_absolute(b)
		elif FileAccess.file_exists(g):
			DirAccess.copy_absolute(g, b)


func _play(t: int, m: int, label: String) -> void:
	Campaign.start_new("gokturk")
	var cfg := ConfigFile.new()
	cfg.load("user://progress.cfg")
	cfg.set_value("campaign", "t", t)
	cfg.set_value("campaign", "m", m)
	cfg.save("user://progress.cfg")
	Campaign.in_match = true
	change_scene_to_file("res://scenes/main/match.tscn")
	for i in 5:
		await physics_frame
	var mm: Node = current_scene
	var player: Node2D = mm.get("player")
	var enemy: Node2D = mm.get("enemy")
	var combat: Node = mm.get("combat")
	var ai: Node = mm.get("ai")
	var ctrl: Node = player.get_node_or_null("CharacterController")
	if ctrl:
		ctrl.set_physics_process(false)
		ctrl.set_process(false)
	var reads: Array = []
	var why: Dictionary = {}
	combat.connect("point_scored", func(at: Node2D, _t: Node2D, pts: int, strong: bool) -> void:
		if at == player:
			var k: String = "strong" if strong else "clean"
			k += "/" + str(combat.get("_last_reason")) if combat.get("_last_reason") != null else ""
			why[k] = int(why.get(k, 0)) + pts)
	combat.connect("guard_event", func(kind: String, _a: Node2D, d: Node2D, _p: Vector2) -> void:
		if d == enemy and kind == "dodge":
			why["enemy_dodge"] = int(why.get("enemy_dodge", 0)) + 1
		if d == player:
			var ch: float = float(enemy.get("sword").call("get_strike_charge"))
			var k2: String = "guard_%s_c%d" % [kind, int(ch * 10.0)]
			why[k2] = int(why.get(k2, 0)) + 1)
	ai.connect("read_player", func(k: String) -> void: reads.append(k))
	if ai.has_signal("habit_opening"):
		ai.connect("habit_opening", func() -> void: why["habit_open"] = int(why.get("habit_open", 0)) + 1)
	if not _spam and not _guard:
		var ai2 := EnemyAI.new()
		player.add_child(ai2)
		Campaign.apply_ai(ai2, Campaign.ai_settings(_lvl, "balanced"))
	var pre: bool = float(mm.get("_pretalk_left")) > 0.0
	var game_t := 0.0
	var rounds_seen := 1
	var raged_at := ""
	var next_swing := 0.0
	while game_t < float(OS.get_environment("ROUND_MAX") if OS.get_environment("ROUND_MAX") != "" else "600"):
		await physics_frame
		game_t += 1.0 / float(Engine.physics_ticks_per_second) * Engine.time_scale
		if _spam and float(mm.get("_pretalk_left")) <= 0.0:
			var dx: float = enemy.global_position.x - player.global_position.x
			player.set("move_input", signf(dx) if absf(dx) > 110.0 else 0.0)
			player.set("aim_point", enemy.global_position)
			var esw: Object = enemy.get("sword")
			var threat: bool = esw != null and absf(dx) < 260.0 and (bool(esw.call("is_striking", 0)))
			if _dodge and threat and float(player.call("get_dodge_ready")) >= 1.0:
				player.set("dodge_pressed", true)
				why["dodge_req"] = int(why.get("dodge_req", 0)) + 1
			elif game_t >= next_swing and not bool(player.call("is_low_dodging")) and not (_dodge and esw != null and bool(esw.call("is_swinging"))):
				player.set("swing_pressed", true)
				next_swing = game_t + 0.4
		if _guard and float(mm.get("_pretalk_left")) <= 0.0:
			player.set("guard_held", true)
			player.set("aim_point", enemy.global_position)
		var dg: bool = bool(player.call("is_low_dodging"))
		if dg and not _was_dg:
			why["dodge_start"] = int(why.get("dodge_start", 0)) + 1
		_was_dg = dg
		var edg: bool = bool(enemy.call("is_low_dodging"))
		if edg and not _was_edg:
			why["enemy_dodge_start"] = int(why.get("enemy_dodge_start", 0)) + 1
		_was_edg = edg
		if int(mm.get("_round_no")) != rounds_seen:
			rounds_seen = int(mm.get("_round_no"))
		if raged_at == "" and bool(mm.get("_raged")):
			raged_at = "round %d %d-%d" % [rounds_seen, int(combat.call("get_score", player)), int(combat.call("get_score", enemy))]
		var rw: Dictionary = mm.get("_round_wins")
		if int(rw.get(player, 0)) >= Campaign.ROUNDS_TO_WIN or int(rw.get(enemy, 0)) >= Campaign.ROUNDS_TO_WIN:
			break
	var rw2: Dictionary = mm.get("_round_wins")
	var pw: int = int(rw2.get(player, 0))
	var ew: int = int(rw2.get(enemy, 0))
	var sc: String = str(mm.call("_score_text"))
	_log("%s diff=%d bot=%s rounds=%d-%d (%s) game_time=%.0fs pretalk=%s rage=%s reads=%s" % [label, _diff,
		"dodge" if _dodge else ("spam" if _spam else ("guard" if _guard else "ai%.2f" % _lvl)), pw, ew, sc, game_t, str(pre), raged_at if raged_at != "" else "-", str(reads)])
	_log("  habit=%s player points by kind: %s" % [str(ai.get("habit")), str(why)])
	if maxi(pw, ew) != Campaign.ROUNDS_TO_WIN:
		_log("FAIL: match did not finish with %d round wins" % Campaign.ROUNDS_TO_WIN)
		_errors += 1
	if not pre:
		_log("FAIL: no pre-match talk")
		_errors += 1
	Campaign.in_match = false


func _run() -> void:
	_backup(false)
	var st: Node = root.get_node_or_null("Settings")
	if st:
		st.set("difficulty", _diff)
	if OS.get_environment("ROUND_ONLY") != "":
		var tm: PackedStringArray = OS.get_environment("ROUND_ONLY").split(",")
		await _play(int(tm[0]), int(tm[1]), "secili")
		_backup(true)
		_log("done errors=%d" % _errors)
		quit()
		return
	await _play(0, 0, "ilk_oncu")
	await _play(1, 3, "2.boy_sampiyon")
	await _play(5, 3, "6.boy_sampiyon")
	_backup(true)
	_log("done errors=%d" % _errors)
	quit()
