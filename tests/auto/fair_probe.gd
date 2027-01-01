extends SceneTree
## Dövüşün adaleti: aynı anda vuruşma, savunurken yenen puan, kesilen hamle.
## Oyuncunun yerine basit bir "insan" botu oynar (tepki süresiyle savunur, menzilde vurur).
## Çalıştırma: godot --headless --fixed-fps 60 --path . -s res://tests/auto/fair_probe.gd -- [zorluk] [bot: hum|guard|attack] [t,m] [saniye]
## Son satır: "[FAIR] done"

const Campaign := preload("res://scripts/progression/campaign.gd")
const SAVES := ["user://progress.cfg", "user://settings.cfg", "user://achievements.cfg"]

var _diff := 1
var _bot := "hum"
var _t := 1
var _m := 3
var _secs := 120.0

var _pts: Array = []          # [zaman, kim ("p"/"e"), puan]
var _c: Dictionary = {}


func _initialize() -> void:
	var a := OS.get_cmdline_user_args()
	if a.size() > 0 and a[0].is_valid_int():
		_diff = int(a[0])
	if a.size() > 1:
		_bot = a[1]
	if a.size() > 2 and a[2].contains(","):
		_t = int(a[2].split(",")[0])
		_m = int(a[2].split(",")[1])
	if a.size() > 3 and a[3].is_valid_float():
		_secs = float(a[3])
	_run.call_deferred()


func _inc(k: String, n: int = 1) -> void:
	_c[k] = int(_c.get(k, 0)) + n


func _backup(restore: bool) -> void:
	for p in SAVES:
		var g: String = ProjectSettings.globalize_path(p)
		var b: String = g + ".fairbak"
		if restore:
			if FileAccess.file_exists(b):
				DirAccess.copy_absolute(b, g)
				DirAccess.remove_absolute(b)
		elif FileAccess.file_exists(g):
			DirAccess.copy_absolute(g, b)


func _swinging(f: Node2D) -> bool:
	var sw: Variant = f.get("sword")
	return sw is Object and sw != null and bool((sw as Object).call("is_swinging"))


func _run() -> void:
	_backup(false)
	var st: Node = root.get_node_or_null("Settings")
	if st:
		st.set("difficulty", _diff)
	Campaign.start_new("gokturk")
	var cfg := ConfigFile.new()
	cfg.load("user://progress.cfg")
	cfg.set_value("campaign", "t", _t)
	cfg.set_value("campaign", "m", _m)
	cfg.save("user://progress.cfg")
	Campaign.in_match = true
	change_scene_to_file("res://scenes/main/match.tscn")
	for i in 5:
		await physics_frame
	var mm: Node = current_scene
	var player: Node2D = mm.get("player")
	var enemy: Node2D = mm.get("enemy")
	var combat: Node = mm.get("combat")
	var ctrl: Node = player.get_node_or_null("CharacterController")
	if ctrl:
		ctrl.set_physics_process(false)
		ctrl.set_process(false)
	# Puanlar: kim, ne zaman; vurulan o an savuruyor muydu, savunma tuşu basılı mıydı.
	combat.connect("point_scored", func(at: Node2D, tg: Node2D, pts: int, _s: bool) -> void:
		var who: String = "p" if at == player else "e"
		_pts.append([_gt, who, pts])
		_inc(who + "_points", pts)
		_inc(who + "_hits")
		if who == "p":
			_inc("ai_state_when_hit_" + str(mm.get("ai").call("get_state_name")))
			_inc("ai_dist_when_hit_%d" % int(absf(player.global_position.x - tg.global_position.x) / 50.0 * 50.0))
		if _swinging(tg):
			_inc(who + "_hit_on_swinging")
			# Vurulanın hamlesi sürüyor mu? 0.15 sn sonra bak.
			var tgt: Node2D = tg
			var w: String = who
			var t0: float = _gt
			_pending.append([t0 + 0.15, tgt, w])
		if tg == player and _gi:
			var why: String = "guard_ok?"
			if float(player.get("guard_cooldown")) > 0.0:
				why = "guard_broken"
			elif float(player.get("stun_time")) > 0.0:
				why = "stunned"
			elif float(player.get("attack_lock")) > 0.0:
				why = "locked"
			elif not bool(player.call("is_guarding")):
				why = "not_guarding"
			_inc("e_point_while_guard_held")
			_inc("  why_" + why))
	combat.connect("guard_event", func(kind: String, a: Node2D, d: Node2D, _p: Vector2) -> void:
		if kind == "break" and a != d:
			_inc("break_charge_x10_%d" % int(float(a.get("sword").call("get_strike_charge")) * 10.0))
		_inc(("p" if a == player else "e") + "_" + kind + ("" if d != a else "_poise")))
	var next_swing := 0.0
	var threat_t := 0.0
	var guard_left := 0.0
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	while _gt < _secs:
		await physics_frame
		var dt: float = 1.0 / float(Engine.physics_ticks_per_second) * Engine.time_scale
		_gt += dt
		for i in range(_pending.size() - 1, -1, -1):
			var pe: Array = _pending[i]
			if _gt >= float(pe[0]):
				if _swinging(pe[1]):
					_inc(str(pe[2]) + "_hit_NOT_interrupting")
				_pending.remove_at(i)
		if float(mm.get("_pretalk_left")) > 0.0:
			continue
		var dx: float = enemy.global_position.x - player.global_position.x
		player.set("aim_point", enemy.global_position)
		_gi = false
		if _bot == "guard":
			_gi = true
		elif _bot == "attack":
			player.set("move_input", signf(dx) if absf(dx) > 110.0 else 0.0)
			if _gt >= next_swing:
				player.set("swing_pressed", true)
				next_swing = _gt + 0.4
		else:
			# İnsan gibi: rakip savurmaya başlayınca 0.25 sn sonra savunur, 0.45 sn tutar; boşta menzile girip vurur.
			var esw: Object = enemy.get("sword")
			var e_att: bool = esw != null and bool(esw.call("is_swinging")) and absf(dx) < 300.0
			threat_t = threat_t + dt if e_att else 0.0
			# Güç biriktiren rakibe savunmak yerine araya girer (turuncu kılıç görünür).
			var charging: bool = e_att and float(esw.get("_charge_time")) > 0.15 and not bool(esw.call("is_striking", 0))
			if threat_t >= 0.25 and charging and absf(dx) < 230.0 and _gt >= next_swing:
				player.set("swing_pressed", true)
				_inc("bot_cut_in")
				next_swing = _gt + rng.randf_range(0.6, 1.1)
			elif threat_t >= 0.25 and not _swinging(player):
				guard_left = 0.45
			if guard_left > 0.0:
				guard_left -= dt
				_gi = true
			else:
				player.set("move_input", signf(dx) if absf(dx) > 150.0 else 0.0)
				if absf(dx) < 230.0 and _gt >= next_swing:
					player.set("swing_pressed", true)
					next_swing = _gt + rng.randf_range(0.6, 1.1)
		if _gi:
			player.set("guard_held", true)
			player.set("move_input", 0.0)
	# Aynı anda vuruşma: iki taraf 0.35 sn içinde birbirine puan yazdı.
	var trades := 0
	for i in _pts.size():
		for j in range(i + 1, _pts.size()):
			if float(_pts[j][0]) - float(_pts[i][0]) > 0.35:
				break
			if _pts[j][1] != _pts[i][1]:
				trades += 1
				break
	var hits: int = int(_c.get("p_hits", 0)) + int(_c.get("e_hits", 0))
	print("[FAIR] diff=%d bot=%s tm=%d,%d secs=%.0f score %s" % [_diff, _bot, _t, _m, _secs, str(mm.call("_score_text"))])
	print("[FAIR] hits=%d trades=%d (%.0f%%)" % [hits, trades, 100.0 * trades / maxf(hits, 1.0)])
	var keys: Array = _c.keys()
	keys.sort()
	for k in keys:
		print("[FAIR]   %s = %d" % [k, _c[k]])
	Campaign.in_match = false
	_backup(true)
	print("[FAIR] done")
	quit()


var _pending: Array = []
var _gt := 0.0
var _gi := false
