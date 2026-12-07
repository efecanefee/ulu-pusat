extends Node2D
## Boy şampiyonlarının ve Kara Tolun'un özel güçleri (Efecan onayladı, 2026-12-06).
## Güçler boyun değerleriyle uyumludur:
##   pecenek  Kangar Alp  : Şahin Dalışı   (havada en iyi boy) yükselir, gölgen üstüne dalar
##   uygur    Bitig Er    : Karşı Duruş    (çevik) mavi duruşta vurursan yana kayıp seni sersemletir; dolu güç kırar
##   kipcak   Kurtbay     : Kurt Hücumu    (saldırgan) kırmızı parlar, art arda üç hızlı vuruş
##   hun      Dağbars     : Hun Oku        (en güçlü) kırmızı nişan çizgisi, 0.8 sn sonra ağır ok; tam zamanlı savunma oku geri sektirir
##   karluk   Aybike      : Dağ Kalkanı    (en savunmacı) 4 sn hasar almayan küre, sonra 2 sn yorgun
##   gokturk  Işbara Alp  : Bozkurt Uluması (dengeli) şok dalgası iter, 5 sn her yönüyle güçlenir
##   selcuklu Ilgaz Bey   : Topuz Fırlatma (disiplinli) bumerang gibi dönen topuz
##   kara_tolun           : kara dumanla ışınlanma + ölçülü dash; 2. evrede küre, ok ve uluma da
## Güç isabet ederse (savunmasız) rakip 1 puan alır. Savunma, kaçma ya da bekleme her gücün karşılığıdır.
## match_manager şampiyon/final maçında ChampionPower.attach(...) ile ekler.

const COOLDOWN_MIN := 4.5
const COOLDOWN_MAX := 6.5

var kind: String = ""
var enemy: RigidBody2D
var player: RigidBody2D
var combat: Node
var feedback: Node
var phase2: bool = false

var _rng := RandomNumberGenerator.new()
var _cool: float = 3.0
var _state: String = ""
var _t: float = 0.0
var _data: Dictionary = {}
var _projectiles: Array = []
var _buff_left: float = 0.0
var _buff_saved: Dictionary = {}
var _dash_cool: float = 6.0
var _floor_y: float = 820.0
var _label_text: String = ""
var _label_t: float = 0.0


static func attach(parent: Node, power: String, me: RigidBody2D, foe: RigidBody2D, combat_node: Node, fb: Node) -> Node2D:
	var p: Node2D = (load("res://scripts/ai/champion_power.gd") as GDScript).new()
	p.name = "ChampionPower"
	p.kind = power
	p.enemy = me
	p.player = foe
	p.combat = combat_node
	p.feedback = fb
	p.z_index = 35
	parent.add_child(p)
	return p


func _ready() -> void:
	_rng.randomize()
	if enemy and enemy.get("surface_y") != null:
		_floor_y = float(enemy.get("surface_y"))


## Maç yeniden başlarken her şeyi sıfırlar.
func reset() -> void:
	_end_state()
	_cool = 3.0
	_dash_cool = 4.0
	_end_buff()
	for p in _projectiles:
		if is_instance_valid(p):
			p.queue_free()
	_projectiles.clear()
	phase2 = false


func _busy() -> bool:
	return _state != ""


func _can_act() -> bool:
	if enemy == null or player == null or not is_instance_valid(enemy) or not is_instance_valid(player):
		return false
	if combat and combat.call("is_match_over"):
		return false
	if enemy.call("is_down") or enemy.get("stun_time") > 0.0:
		return false
	return true


# ----------------------------------------------------------------------------- akış

func _physics_process(delta: float) -> void:
	_label_t = maxf(_label_t - delta, 0.0)
	_update_projectiles(delta)
	_update_buff(delta)
	if not _can_act():
		if _busy() and (combat and combat.call("is_match_over") or enemy.call("is_down")):
			_end_state()
		queue_redraw()
		return
	if enemy.get("input_locked") == true and not _busy():
		queue_redraw()
		return  # geri sayım ya da başka bir kilit
	if _busy():
		_t += delta
		call("_run_" + _state, delta)
	else:
		_cool -= delta
		if kind == "kara_tolun":
			_dash_cool -= delta
			if _dash_cool <= 0.0 and enemy.get("is_grounded") == true and _dist_x() > 150.0:
				_dash_cool = _rng.randf_range(3.5, 5.0) * (0.7 if phase2 else 1.0)
				_begin("dash")
		if _cool <= 0.0 and not _busy():
			_cool = _rng.randf_range(COOLDOWN_MIN, COOLDOWN_MAX) * (0.6 if phase2 else 1.0)
			_begin(_pick_power())
	queue_redraw()


func _pick_power() -> String:
	match kind:
		"pecenek":
			return "dive"
		"uygur":
			return "counter"
		"kipcak":
			return "combo"
		"hun":
			return "arrow"
		"karluk":
			return "dome"
		"gokturk":
			return "howl"
		"selcuklu":
			return "mace"
		"kara_tolun":
			var opts: Array[String] = ["smoke", "slam"]
			if phase2:
				opts = ["smoke", "slam", "dome", "arrow", "howl", "mace"]
			return opts[_rng.randi() % opts.size()]
	return ""


func _begin(s: String) -> void:
	if s == "":
		return
	_state = s
	_t = 0.0
	_data = {}
	call("_start_" + s)


func _end_state() -> void:
	if _state != "" and enemy and is_instance_valid(enemy):
		enemy.set("input_locked", false)
		enemy.set("power_shield", "")
		enemy.gravity_scale = float(_data.get("grav", enemy.gravity_scale))
		enemy.visible = true
	_state = ""
	_t = 0.0


# ----------------------------------------------------------------------------- Şahin Dalışı

func _start_dive() -> void:
	if enemy.get("is_grounded") != true:
		_state = ""
		_cool = 1.0
		return
	_shout(tr("Balta Darbesi!") if _data.get("slam", false) else tr("Şahin Dalışı!"))
	_data["grav"] = enemy.gravity_scale
	enemy.set("input_locked", true)
	enemy.linear_velocity = Vector2(0, -1250)
	_data["phase"] = "rise"


func _run_dive(_delta: float) -> void:
	match str(_data["phase"]):
		"rise":
			if enemy.linear_velocity.y >= -60.0 or _t > 0.9:
				_data["phase"] = "aim"
				_data["aim_t"] = _t
				enemy.gravity_scale = 0.0
				enemy.linear_velocity = Vector2.ZERO
		"aim":
			_data["tx"] = clampf(player.global_position.x, 220.0, 1700.0)
			enemy.linear_velocity = Vector2.ZERO
			if _t - float(_data["aim_t"]) > (0.5 if _data.get("slam", false) else 0.75):
				_data["phase"] = "fall"
				var dest := Vector2(float(_data["tx"]), _floor_y - 40.0)
				enemy.linear_velocity = (dest - enemy.global_position).normalized() * 1500.0
				_sfx("swing", 2.0, 0.7)
		"fall":
			if enemy.get("is_grounded") == true or _t > 2.6:
				if _data.get("slam", false):
					_impact(enemy.global_position, 200.0, 700.0, "Balta Darbesi")
				else:
					_impact(enemy.global_position, 150.0, 620.0, "Şahin Dalışı")
				_end_state()
	if _t > 3.5:
		_end_state()


## Kara Tolun: Balta Darbesi = yükselip baltayla yere iner (daha geniş alan, daha kısa nişan).
func _start_slam() -> void:
	_state = "dive"
	_data["slam"] = true
	_start_dive()


# ----------------------------------------------------------------------------- Karşı Duruş

func _start_counter() -> void:
	_shout(tr("Karşı Duruş"))
	enemy.set("input_locked", true)
	enemy.set("power_shield", "counter")


func _run_counter(_delta: float) -> void:
	if _t > 1.6:
		_end_state()


## combat_system çağırır: karşı duruştayken vuruldu. charge: vuruşun gücü (0..1). true = vuruş yutuldu.
func on_counter_hit(attacker: Node2D, charge: float, point: Vector2) -> bool:
	if _state != "counter":
		return false
	if charge >= 0.95:
		_end_state()
		enemy.call("break_guard")
		if feedback:
			feedback.call("on_guard_event", "break", point)
		return false  # kırıldı: vuruş normal sayılır
	_end_state()
	attacker.call("stun", 0.9)
	# Yana kayar ve hemen karşı vurur.
	var side: float = signf(enemy.global_position.x - attacker.global_position.x)
	enemy.apply_central_impulse(Vector2(side * 420.0, -120.0) * enemy.mass)
	enemy.set("swing_pressed", true)
	if feedback:
		feedback.call("on_guard_event", "parry", point)
	return true


# ----------------------------------------------------------------------------- Kurt Hücumu

func _start_combo() -> void:
	_shout(tr("Kurt Hücumu!"))
	enemy.set("input_locked", true)
	_data["swings"] = 0


func _run_combo(_delta: float) -> void:
	if _t < 0.5:
		return
	enemy.set("input_locked", false)
	enemy.set("move_input", signf(player.global_position.x - enemy.global_position.x))
	var due: int = int((_t - 0.5) / 0.38) + 1
	if int(_data["swings"]) < mini(due, 3):
		_data["swings"] = int(_data["swings"]) + 1
		enemy.set("attack_lock", 0.0)
		enemy.set("swing_pressed", true)
	if _t > 0.5 + 0.38 * 3 + 0.3:
		_end_state()


# ----------------------------------------------------------------------------- Hun Oku

func _start_arrow() -> void:
	_shout(tr("Hun Oku!"))
	enemy.set("input_locked", true)
	_data["target"] = player.global_position


func _run_arrow(_delta: float) -> void:
	if _t < 0.55:
		_data["target"] = player.global_position  # son 0.25 sn nişan kilitlenir
	if _t >= 0.8:
		var from: Vector2 = enemy.global_position + Vector2(0, -30)
		var dir: Vector2 = (Vector2(_data["target"]) - from).normalized()
		_projectiles.append({"kind": "arrow", "pos": from, "vel": dir * 1500.0, "hit": false, "back": false, "age": 0.0})
		_sfx("swing", 0.0, 1.4)
		_end_state()


# ----------------------------------------------------------------------------- Dağ Kalkanı

func _start_dome() -> void:
	_shout(tr("Dağ Kalkanı!"))
	enemy.set("power_shield", "dome")
	_data["len"] = 2.5 if kind == "kara_tolun" else 4.0
	_sfx("charge_full", -2.0, 0.7)


func _run_dome(delta: float) -> void:
	var length: float = float(_data["len"])
	if _t < length:
		var d: Vector2 = player.global_position - enemy.global_position
		if d.length() < 130.0:
			player.apply_central_force(d.normalized() * 5200.0 * player.mass * delta * 60.0 / 60.0)
		return
	enemy.set("power_shield", "")
	if not _data.has("tired"):
		_data["tired"] = true
		enemy.set("guard_cooldown", 2.0)
		enemy.set("attack_lock", 2.0)
		_float(enemy.global_position + Vector2(0, -150), tr("YORGUN!"), Color(0.7, 0.9, 1.0))
	if _t > length + 2.0:
		_end_state()


# ----------------------------------------------------------------------------- Bozkurt Uluması

func _start_howl() -> void:
	_shout(tr("Bozkurt Uluması!"))
	enemy.set("input_locked", true)


func _run_howl(_delta: float) -> void:
	if _t < 0.6:
		return
	_sfx("knockdown", 0.0, 0.5)
	var d: Vector2 = player.global_position - enemy.global_position
	if d.length() < 420.0:
		var k: float = 0.4 if player.call("is_guarding") else 1.0
		player.apply_central_impulse((d.normalized() + Vector2(0, -0.4)).normalized() * 720.0 * k * player.mass)
		if feedback:
			feedback.call("on_clash", player.global_position, 600.0)
	_data["wave"] = 1.0
	_start_buff(5.0)
	_end_state()


func _start_buff(t: float) -> void:
	if _buff_left <= 0.0:
		_buff_saved = {"kd": enemy.get("knockback_dealt"), "spd": enemy.get("max_ground_speed"),
			"acc": enemy.get("ground_accel")}
		enemy.set("knockback_dealt", float(_buff_saved["kd"]) * 1.3)
		enemy.set("max_ground_speed", float(_buff_saved["spd"]) * 1.25)
		enemy.set("ground_accel", float(_buff_saved["acc"]) * 1.25)
	_buff_left = t


func _update_buff(delta: float) -> void:
	if _buff_left > 0.0:
		_buff_left -= delta
		if _buff_left <= 0.0:
			_end_buff()


func _end_buff() -> void:
	if _buff_saved.is_empty() or enemy == null or not is_instance_valid(enemy):
		return
	enemy.set("knockback_dealt", _buff_saved["kd"])
	enemy.set("max_ground_speed", _buff_saved["spd"])
	enemy.set("ground_accel", _buff_saved["acc"])
	_buff_saved = {}
	_buff_left = 0.0


# ----------------------------------------------------------------------------- Topuz Fırlatma

func _start_mace() -> void:
	_shout(tr("Topuz!"))
	enemy.set("input_locked", true)


func _run_mace(_delta: float) -> void:
	if _t < 0.4:
		return
	var from: Vector2 = enemy.global_position + Vector2(0, -30)
	var dir: Vector2 = (player.global_position - from).normalized()
	_projectiles.append({"kind": "mace", "pos": from, "vel": dir * 1100.0, "start": from, "back": false,
		"hit": false, "scored": false, "age": 0.0})
	_sfx("swing", 2.0, 0.6)
	_end_state()


# ----------------------------------------------------------------------------- Kara Tolun

func _start_smoke() -> void:
	_shout(tr("Kara duman!"))
	_data["from"] = enemy.global_position
	# Rakibin öbür yanında, biraz yukarıda belirir.
	var side: float = -signf(enemy.global_position.x - player.global_position.x)
	var x: float = clampf(player.global_position.x + side * 170.0, 260.0, 1660.0)
	_data["to"] = Vector2(x, _floor_y - 200.0)
	_data["gone"] = false
	enemy.set("input_locked", true)
	_sfx("charge", -4.0, 0.5)


func _run_smoke(_delta: float) -> void:
	if _t > 0.35 and not bool(_data["gone"]):
		_data["gone"] = true
		enemy.visible = false
		_data["grav"] = enemy.gravity_scale
		enemy.gravity_scale = 0.0
		enemy.linear_velocity = Vector2.ZERO
	if bool(_data["gone"]):
		enemy.linear_velocity = Vector2.ZERO
	if _t > 1.0:
		enemy.call("request_teleport", Transform2D(0.0, Vector2(_data["to"])), Vector2(0, 200))
		_sfx("knockdown", -6.0, 0.7)
		_end_state()
		# Dumandan çıkar çıkmaz baltayı indirir.
		enemy.set("attack_lock", 0.0)
		enemy.set("swing_pressed", true)


func _start_dash() -> void:
	enemy.set("input_locked", true)
	_data["dir"] = signf(player.global_position.x - enemy.global_position.x)
	_data["hit"] = false


func _run_dash(_delta: float) -> void:
	if _t < 0.45:
		return  # uyarı: kırmızı parlama
	if _t < 0.72:
		enemy.linear_velocity = Vector2(float(_data["dir"]) * 950.0, enemy.linear_velocity.y)
		if not bool(_data["hit"]) and enemy.global_position.distance_to(player.global_position) < 95.0:
			_data["hit"] = true
			_power_hit(player, Vector2(float(_data["dir"]), -0.35), 560.0, player.global_position)
		return
	_end_state()


# ----------------------------------------------------------------------------- mermiler

func _update_projectiles(delta: float) -> void:
	for p in _projectiles.duplicate():
		p["age"] = float(p["age"]) + delta
		if p["kind"] == "mace":
			if not bool(p["back"]) and (Vector2(p["pos"]) - Vector2(p["start"])).length() > 760.0:
				p["back"] = true
				p["hit"] = false
			if bool(p["back"]):
				if enemy == null or not is_instance_valid(enemy):
					_projectiles.erase(p)
					continue
				var to_me: Vector2 = enemy.global_position + Vector2(0, -30) - Vector2(p["pos"])
				if to_me.length() < 40.0:
					_projectiles.erase(p)
					continue
				p["vel"] = to_me.normalized() * 1150.0
		p["pos"] = Vector2(p["pos"]) + Vector2(p["vel"]) * delta
		var pos: Vector2 = p["pos"]
		# Hun oku geri sektiyse Dağbars'a gider.
		if p["kind"] == "arrow" and bool(p["back"]):
			if enemy and is_instance_valid(enemy) and pos.distance_to(enemy.global_position) < 50.0:
				enemy.call("stun", 1.0)
				enemy.call("flash_hurt")
				if feedback:
					feedback.call("on_hit", enemy, 800.0, pos)
				_projectiles.erase(p)
			elif pos.x < 0 or pos.x > 1920 or pos.y < -50 or pos.y > 1100:
				_projectiles.erase(p)
			continue
		if not bool(p["hit"]) and player and is_instance_valid(player) and pos.distance_to(player.global_position) < 48.0:
			p["hit"] = true
			if player.call("is_guarding"):
				if p["kind"] == "arrow" and player.call("in_parry_window"):
					p["back"] = true
					p["vel"] = (enemy.global_position - pos).normalized() * 1600.0
					if feedback:
						feedback.call("on_guard_event", "parry", pos)
					continue
				player.apply_central_impulse(Vector2(p["vel"]).normalized() * 220.0 * player.mass)
				if feedback:
					feedback.call("on_guard_event", "block", pos)
				if p["kind"] == "arrow":
					_projectiles.erase(p)
				continue
			var allow_point: bool = not bool(p.get("scored", false))
			p["scored"] = true
			_power_hit(player, Vector2(p["vel"]).normalized() + Vector2(0, -0.3), 480.0, pos, allow_point)
			if p["kind"] == "arrow":
				_projectiles.erase(p)
				continue
		if p["kind"] == "arrow" and (pos.x < 0 or pos.x > 1920 or pos.y < -50 or pos.y > 1100):
			_projectiles.erase(p)
		elif float(p["age"]) > 4.0:
			_projectiles.erase(p)


## Güç isabet etti: savrulma, kırmızı parlama, (savunmasızsa) 1 puan.
func _power_hit(target: RigidBody2D, dir: Vector2, power: float, point: Vector2, give_point: bool = true) -> void:
	if target.call("is_guarding"):
		target.apply_central_impulse(dir.normalized() * power * 0.35 * target.mass)
		if feedback:
			feedback.call("on_guard_event", "block", point)
		return
	target.apply_central_impulse(dir.normalized() * power * target.mass)
	target.call("flash_hurt")
	target.call("notify_hit")
	if feedback:
		feedback.call("on_hit", target, 900.0, point)
	if give_point and combat and not combat.call("is_match_over"):
		combat.call("_add_points", enemy, target, 1, false)


## Dalış inişi gibi alan vuruşu.
func _impact(at: Vector2, radius: float, power: float, _name: String) -> void:
	_sfx("knockdown", -2.0, 0.8)
	if feedback:
		feedback.call("on_clash", at, 900.0)
	var d: Vector2 = player.global_position - at
	if absf(d.x) < radius and absf(d.y) < 160.0:
		_power_hit(player, Vector2(signf(d.x) if d.x != 0.0 else 1.0, -0.6), power, player.global_position)


# ----------------------------------------------------------------------------- çizim

func _draw() -> void:
	if enemy == null or not is_instance_valid(enemy):
		return
	var e: Vector2 = enemy.global_position
	var now: float = Time.get_ticks_msec() / 1000.0
	match _state:
		"dive":
			if str(_data.get("phase", "")) != "rise":
				var tx: float = float(_data.get("tx", e.x))
				var k: float = clampf((_t - float(_data.get("aim_t", _t))) / 0.75, 0.0, 1.0)
				draw_set_transform(Vector2(tx, _floor_y - 2.0), 0.0, Vector2(1.0, 0.28))
				draw_circle(Vector2.ZERO, 40.0 + 50.0 * k, Color(0.6, 0.05, 0.02, 0.25 + 0.35 * k))
				draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		"counter":
			var a: float = 0.35 + 0.2 * sin(now * 12.0)
			draw_arc(e, 70.0, 0.0, TAU, 40, Color(0.4, 0.75, 1.0, a + 0.3), 5.0)
			draw_circle(e, 66.0, Color(0.4, 0.75, 1.0, a * 0.35))
		"combo":
			if _t < 0.5:
				draw_circle(e, 60.0 + 20.0 * _t, Color(1.0, 0.2, 0.1, 0.25))
		"arrow":
			var from: Vector2 = e + Vector2(0, -30)
			var tgt: Vector2 = _data.get("target", player.global_position)
			var dir: Vector2 = (tgt - from).normalized()
			var locked: bool = _t >= 0.55
			draw_line(from, from + dir * 2000.0, Color(1.0, 0.15, 0.1, 0.55 if locked else 0.25 + 0.15 * sin(now * 20.0)), 3.0 if locked else 2.0)
		"dome":
			if _t < float(_data.get("len", 4.0)):
				var pulse: float = 0.5 + 0.5 * sin(now * 6.0)
				draw_circle(e, 120.0, Color(0.95, 0.85, 0.45, 0.12 + 0.06 * pulse))
				draw_arc(e, 120.0, 0.0, TAU, 56, Color(1.0, 0.9, 0.5, 0.75), 4.0)
				draw_arc(e, 112.0, now, now + PI * 0.7, 20, Color(1, 1, 1, 0.5), 2.0)
		"howl":
			draw_circle(e, 50.0 + 60.0 * _t, Color(0.85, 0.2, 0.1, 0.2))
		"smoke":
			var from2: Vector2 = _data.get("from", e)
			var to2: Vector2 = _data.get("to", e)
			for i in 10:
				var ang: float = i * TAU / 10.0 + now
				var r: float = 30.0 + 50.0 * minf(_t * 2.0, 1.0)
				draw_circle(from2 + Vector2(cos(ang), sin(ang) * 0.7) * r, 26.0, Color(0.05, 0.04, 0.06, 0.55 * clampf(1.2 - _t, 0.0, 1.0)))
			if _t > 0.4:
				draw_arc(to2, 50.0, 0.0, TAU, 32, Color(0.6, 0.1, 0.1, 0.5 + 0.3 * sin(now * 18.0)), 4.0)
				for i in 8:
					var ang2: float = i * TAU / 8.0 - now * 2.0
					draw_circle(to2 + Vector2(cos(ang2), sin(ang2)) * 40.0 * (1.0 - (_t - 0.4)), 16.0, Color(0.05, 0.04, 0.06, 0.5))
		"dash":
			if _t < 0.45:
				draw_circle(e, 55.0, Color(0.9, 0.1, 0.05, 0.15 + 0.25 * sin(now * 30.0)))
				var dx: float = float(_data.get("dir", 1.0))
				draw_line(e, e + Vector2(dx * 260.0, 0), Color(0.9, 0.1, 0.05, 0.35), 4.0)
	if _buff_left > 0.0:
		var a2: float = 0.3 + 0.15 * sin(now * 10.0)
		draw_arc(e, 64.0, 0.0, TAU, 36, Color(0.95, 0.25, 0.1, a2 + 0.2), 4.0)
	if float(_data.get("wave", 0.0)) > 0.0:
		pass
	for p in _projectiles:
		var pos: Vector2 = p["pos"]
		var v: Vector2 = p["vel"]
		if p["kind"] == "arrow":
			var d: Vector2 = v.normalized()
			draw_line(pos - d * 46.0, pos, Color(0.7, 0.5, 0.3), 3.0)
			draw_colored_polygon(PackedVector2Array([pos + d * 10.0, pos + d.orthogonal() * 5.0, pos - d.orthogonal() * 5.0]), Color(0.85, 0.85, 0.9))
			draw_line(pos - d * 46.0, pos - d * 54.0 + d.orthogonal() * 6.0, Color(0.9, 0.3, 0.25), 2.0)
			draw_line(pos - d * 46.0, pos - d * 54.0 - d.orthogonal() * 6.0, Color(0.9, 0.3, 0.25), 2.0)
		else:
			var ang3: float = float(p["age"]) * 18.0
			var hd := Vector2.from_angle(ang3)
			draw_line(pos - hd * 26.0, pos + hd * 14.0, Color(0.4, 0.27, 0.15), 5.0)
			draw_circle(pos + hd * 18.0, 13.0, Color(0.05, 0.035, 0.025))
			draw_circle(pos + hd * 18.0, 11.0, Color(0.6, 0.6, 0.64))
			for i in 6:
				var sp := Vector2.from_angle(ang3 + i * TAU / 6.0)
				draw_circle(pos + hd * 18.0 + sp * 11.0, 3.0, Color(0.75, 0.75, 0.8))
	if _label_t > 0.0:
		var font: Font = ThemeDB.fallback_font
		var a3: float = clampf(_label_t / 0.4, 0.0, 1.0)
		var tw: float = font.get_string_size(_label_text, HORIZONTAL_ALIGNMENT_LEFT, -1, 30).x
		var lp: Vector2 = e + Vector2(-tw * 0.5, -165)
		draw_string_outline(font, lp, _label_text, HORIZONTAL_ALIGNMENT_LEFT, -1, 30, 8, Color(0, 0, 0, 0.9 * a3))
		draw_string(font, lp, _label_text, HORIZONTAL_ALIGNMENT_LEFT, -1, 30, Color(1.0, 0.82, 0.4, a3))


# ----------------------------------------------------------------------------- yardımcılar

func _dist_x() -> float:
	return absf(player.global_position.x - enemy.global_position.x)


func _shout(text: String) -> void:
	_label_text = text
	_label_t = 1.4


func _float(at: Vector2, text: String, col: Color) -> void:
	if feedback and feedback.has_method("_float_text"):
		feedback.call("_float_text", at, text, col, 36)


func _sfx(sound: String, volume_db: float, pitch: float) -> void:
	var sfx: Node = get_node_or_null("/root/Sfx")
	if sfx:
		sfx.call("play", sound, volume_db, pitch)
