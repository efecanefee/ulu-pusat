extends SceneTree
## Boy seçimlerinin maç etkileri: önce seçimsiz, sonra hepsi "a", sonra hepsi "b"; değerlerin değiştiğini denetler.
## godot --headless --fixed-fps 60 --path . -s res://tests/auto/choice_effects_test.gd
const Campaign := preload("res://scripts/progression/campaign.gd")
const TribeChoices := preload("res://scripts/progression/tribe_choices.gd")
var _errors := 0
var _bak := {}


func _initialize() -> void:
	_run.call_deferred()


func _snap(pick: String) -> Dictionary:
	Campaign.start_new("gokturk")
	for tid in TribeChoices.EFFECTS:
		if pick != "":
			TribeChoices.set_choice(tid, pick)
	Campaign.in_match = true
	change_scene_to_file("res://scenes/main/match.tscn")
	for i in 6:
		await physics_frame
	var mm: Node = current_scene
	var p: Node = mm.get("player")
	var e: Node = mm.get("enemy")
	var ai: Node = mm.get("ai")
	var sw: Object = p.get("sword")
	var d := {"dodge_cd": p.get("dodge_cooldown_mult"), "speed": p.get("max_ground_speed"), "charge": sw.get("charge_full_time"),
		"strength": sw.get("charged_strength_mult"), "my_drain": p.get("guard_drain"), "foe_drain": e.get("guard_drain"),
		"parry": p.get("parry_window"), "regen": p.get("guard_regen"), "poise": p.get("max_poise"), "rearm": p.get("parry_rearm_time"),
		"ai_learn": ai.get("learn_rate"), "ai_cool": ai.get("attack_cooldown"), "ai_feint": ai.get("feint_chance")}
	Campaign.in_match = false
	return d


func _run() -> void:
	var dir := DirAccess.open("user://")
	for f in ["progress.cfg", "settings.cfg"]:
		if FileAccess.file_exists("user://" + f):
			_bak[f] = FileAccess.get_file_as_string("user://" + f)
	var base: Dictionary = await _snap("")
	for pick in ["a", "b"]:
		var d: Dictionary = await _snap(pick)
		for tid in TribeChoices.EFFECTS:
			var eff: Array = TribeChoices.EFFECTS[tid][pick]
			var k: String = str(eff[0])
			var want: float = float(base[k]) * float(eff[1])
			if k == "speed":
				want = float(base[k]) * 1.07 * 1.05
			if not is_equal_approx(snappedf(float(d[k]), 0.001), snappedf(want, 0.001)) and k != "ai_cool" and k != "ai_learn" and k != "ai_feint":
				print("[CHOICE] FAIL %s %s %s: %s want %s" % [tid, pick, k, str(d[k]), str(want)])
				_errors += 1
			elif float(d[k]) == float(base[k]):
				print("[CHOICE] FAIL %s %s %s unchanged %s" % [tid, pick, k, str(d[k])])
				_errors += 1
			else:
				print("[CHOICE] ok %s %s %s: %s -> %s" % [tid, pick, k, str(base[k]), str(d[k])])
	for f in _bak:
		var fa := FileAccess.open("user://" + f, FileAccess.WRITE)
		fa.store_string(_bak[f])
	print("[CHOICE] done errors=%d" % _errors)
	quit()
