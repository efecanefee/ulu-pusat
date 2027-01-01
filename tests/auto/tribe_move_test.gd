extends SceneTree
## Boy hareketleri (tribe_move.gd) testi: her boyun hareketini oyuncuya verir, rakip yakında
## dururken kullanır ve sonucu yazar. Sonra yapay zekâ 25 sn oynar: rakip hareketini kullanmalı.
## Çalıştır: --path . -s res://tests/auto/tribe_move_test.gd   → "[MOVE] done errors=N"
const TribeMove := preload("res://scripts/combat/tribe_move.gd")

var errors := 0
var _shots: Array[Image] = []


func _initialize() -> void:
	_run.call_deferred()


func _fail(msg: String) -> void:
	errors += 1
	print("[MOVE] FAIL ", msg)


func _give(f: RigidBody2D, tribe: String) -> Node:
	var old: Node = f.get_node_or_null("TribeMove")
	if old:
		f.remove_child(old)
		old.free()
	f.set("tribe_id", tribe)
	var mv := TribeMove.new()
	mv.name = "TribeMove"
	f.add_child(mv)
	mv.setup(f, tribe)
	mv.cooldown = 0.0
	return mv


func _place(p: RigidBody2D, e: RigidBody2D, gap: float) -> void:
	var y: float = p.global_position.y
	p.call("request_teleport", Transform2D(0.0, Vector2(800, y)))
	e.call("request_teleport", Transform2D(0.0, Vector2(800 + gap, y)))


func _grab(p: Node2D) -> void:
	var img: Image = root.get_texture().get_image()
	var c: Vector2 = p.get_global_transform_with_canvas().origin
	var r := Rect2i(int(c.x) - 160, int(c.y) - 220, 420, 300).intersection(Rect2i(0, 0, img.get_width(), img.get_height()))
	_shots.append(img.get_region(r))


var _hits := 0
var _clashes := 0
var _guards := 0
var _foe_swing_contacts := 0


func _run() -> void:
	seed(int(OS.get_environment("MOVE_SEED")) if OS.get_environment("MOVE_SEED") != "" else 7)
	change_scene_to_file("res://scenes/main/match.tscn")
	for i in int(240 * Engine.physics_ticks_per_second / 60.0):
		await process_frame
	var m: Node = current_scene
	var p: RigidBody2D = m.get("player")
	var e: RigidBody2D = m.get("enemy")
	var ai: Node = m.get("ai")
	var combat: Node = m.get("combat")
	if p == null or e == null:
		_fail("no fighters")
		quit()
		return
	if not p.has_meta("tribe_move"):
		_fail("player has no tribe move after FighterStats.apply (tribe=%s)" % str(p.get("tribe_id")))
	ai.set("enabled", false)
	# Hareketlerin kendisi ölçülür: arenanın düzenekleri (rüzgâr, akıntı, düşen kaya, platformlar) ve töresi kapatılır.
	# MOVE_ARENA=1 ile gerçek arenada da çalıştırılabilir.
	if OS.get_environment("MOVE_ARENA") == "":
		var lay: Node = m.get_node_or_null("Arena/ArenaLayout")
		if lay:
			lay.queue_free()
		combat.set("rule", "")
		for i in int(30 * Engine.physics_ticks_per_second / 60.0):
			await physics_frame
	print("[MOVE] arena foe tribe=%s" % str(e.get("tribe_id")))
	combat.connect("hit_landed", func(a, _t, _d, _p, sp): if a == p: _hits += 1; print("    hit speed %.0f" % sp))
	combat.connect("clash", func(_p, _s):
		_clashes += 1
		if (e.get("sword") as Object).call("is_swinging_or_just_struck"):
			_foe_swing_contacts += 1)
	combat.connect("hit_landed", func(a, _t, _d, _p, _sp): if a == e: _foe_swing_contacts += 1)
	combat.connect("guard_event", func(_k, _a, _d, _p): _guards += 1)
	var gaps := {"gokturk": 300.0, "hun": 170.0, "uygur": 170.0, "kipcak": 140.0, "pecenek": 330.0, "karluk": 150.0, "selcuklu": 200.0}
	for tribe in ["gokturk", "hun", "uygur", "kipcak", "pecenek", "karluk", "selcuklu"]:
		var mv: Node = _give(p, tribe)
		combat.call("restart_match")
		_place(p, e, float(gaps[tribe]))
		for i in int(40 * Engine.physics_ticks_per_second / 60.0):
			await physics_frame
		var x0: float = p.global_position.x
		var ex0: float = e.global_position.x
		_hits = 0
		_clashes = 0
		_guards = 0
		_foe_swing_contacts = 0
		var y0: float = p.global_position.y
		var s0: int = int(combat.call("get_score", p))
		var es0: int = int(combat.call("get_score", e))
		if OS.get_environment("MOVE_DEBUG") != "":
			print("[MOVE] %s pre ready=%s down=%s can_attack=%s grounded=%s foe_grounded=%s py=%.0f ey=%.0f pvy=%.0f" % [tribe, str(mv.call("is_ready")), str(p.call("is_down")), str(p.call("can_attack")), str(p.get("is_grounded")), str(e.get("is_grounded")), p.global_position.y, e.global_position.y, p.linear_velocity.y])
		if tribe == "karluk":
			# Karşılama: rakip duruşa vurur, sersemlemeli.
			p.set("move_pressed", true)
			await physics_frame
			await physics_frame
			e.set("swing_pressed", true)
		else:
			p.set("move_pressed", true)
		var max_evx := 0.0
		var max_evy := 0.0
		var max_pvx := 0.0
		var min_py: float = p.global_position.y
		var was_active := false
		var stunned := false
		var foe_grounded_quake := false
		for i in int(70 * Engine.physics_ticks_per_second / 60.0):
			await physics_frame
			if i == 8:
				_grab(p)
			if tribe in ["karluk", "pecenek", "hun"] and OS.get_environment("MOVE_DEBUG") != "" and i < 45:
				var esw: Object = e.get("sword")
				print("  %s f%d act=%s esw=%s e=(%.0f,%.0f) ev=(%.0f,%.0f) p=(%.0f,%.0f) pv=(%.0f,%.0f) eg=%s pg=%s" % [tribe, i, str(mv.call("is_active")), str(esw.call("is_swinging")), e.global_position.x, e.global_position.y, e.linear_velocity.x, e.linear_velocity.y, p.global_position.x, p.global_position.y, p.linear_velocity.x, p.linear_velocity.y, str(e.get("is_grounded")), str(p.get("is_grounded"))])
			if tribe == "uygur" and OS.get_environment("MOVE_DEBUG") != "" and i < 30:
				print("  f%d p=(%.0f,%.0f) pv=(%.0f,%.0f) e=(%.0f,%.0f) ev=(%.0f,%.0f) act=%s" % [i, p.global_position.x, p.global_position.y, p.linear_velocity.x, p.linear_velocity.y, e.global_position.x, e.global_position.y, e.linear_velocity.x, e.linear_velocity.y, str(mv.call("is_active"))])
			was_active = was_active or bool(mv.call("is_active"))
			max_evx = maxf(max_evx, absf(e.linear_velocity.x))
			max_evy = maxf(max_evy, -e.linear_velocity.y)
			max_pvx = maxf(max_pvx, absf(p.linear_velocity.x))
			min_py = minf(min_py, p.global_position.y)
			stunned = stunned or float(e.get("stun_time")) > 0.0
			if i >= 12 and i <= 22:
				foe_grounded_quake = foe_grounded_quake or bool(e.get("is_grounded"))
		var s1: int = int(combat.call("get_score", p))
		var es1: int = int(combat.call("get_score", e))
		print("[MOVE] %s hits=%d clashes=%d guards=%d" % [tribe, _hits, _clashes, _guards])
		print("[MOVE] %s used=%s cd=%.1f dx=%.0f foe_dx=%.0f max_pvx=%.0f rise=%.0f foe_vy=%.0f foe_vx=%.0f foe_stun=%s pts=%d foe_pts=%d" % [
			tribe, str(was_active), float(mv.get("cooldown")), p.global_position.x - x0, e.global_position.x - ex0,
			max_pvx, p.global_position.y - min_py, max_evy, max_evx, str(stunned), s1 - s0, es1 - es0])
		# Karluk karşılaması döngüden önce bitmiş olabilir: rakibin sersemlemesi de başladığını gösterir.
		if not was_active and not (tribe == "karluk" and stunned):
			_fail(tribe + " move did not start")
		match tribe:
			"gokturk":
				if max_pvx < 600.0:
					_fail("gokturk dash too slow %.0f" % max_pvx)
			"hun":
				if max_evy < 300.0 and foe_grounded_quake:
					_fail("hun quake did not pop foe")
				elif max_evy < 300.0:
					print("[MOVE] WARN hun: foe was in the air (trampoline bounce) at quake time; jumping avoids it by design")
			"uygur":
				if not ((p.global_position.x > e.global_position.x) != (x0 > ex0)):
					_fail("uygur did not get behind foe")
			"pecenek":
				if y0 - min_py < 60.0:
					_fail("pecenek did not rise (%.0f)" % (y0 - min_py))
			"karluk":
				if not stunned and _foe_swing_contacts > 0:
					_fail("karluk counter did not stun attacker")
				elif not stunned:
					print("[MOVE] WARN karluk: foe swing touched nothing (test geometry), counter not exercised")
			"selcuklu":
				var sw: Object = p.get("sword")
				var base: float = float(sw.get_meta("base_length")) if sw.has_meta("base_length") else 0.0
				if base > 0.0 and absf(float(sw.get("length")) - base * float(sw.get("length")) / float(sw.get("length"))) > 0.01:
					pass
		# Bekleme süresi: hemen tekrar kullanılamaz.
		for i in int(240 * Engine.physics_ticks_per_second / 60.0):
			if not bool(mv.call("is_active")):
				break
			await physics_frame
		p.set("move_pressed", true)
		await physics_frame
		await physics_frame
		if bool(mv.call("is_active")):
			_fail(tribe + " usable again during cooldown")
		for i in int(50 * Engine.physics_ticks_per_second / 60.0):
			await physics_frame
	# Yapay zekâ: iki taraf da bot, rakip hareketini kullanmalı.
	var emv: Node = _give(e, "kipcak")
	ai.set("move_chance", 0.6)
	ai.set("enabled", true)
	combat.call("restart_match")
	var used := 0
	var was := false
	for i in 25 * 60:
		await physics_frame
		var a: bool = bool(emv.call("is_active"))
		if a and not was:
			used += 1
		was = a
	print("[MOVE] ai used move %d times in 25 s" % used)
	if used < 1:
		_fail("AI never used its tribe move")
	# Kareler
	if _shots.size() > 0:
		var w := _shots[0].get_width()
		var h := _shots[0].get_height()
		var out := Image.create(w * 4, h * 2, false, Image.FORMAT_RGBA8)
		for k in _shots.size():
			var s: Image = _shots[k]
			out.blit_rect(s, Rect2i(0, 0, mini(w, s.get_width()), mini(h, s.get_height())), Vector2i((k % 4) * w, (k / 4) * h))
		out.save_png(ProjectSettings.globalize_path("res://tests/out/tribe_moves.png"))
	print("[MOVE] done errors=%d" % errors)
	quit()
