extends RefCounted
## Boy değerleri + pusatlar + Pusat'ın gizli gücü → savaşçının fizik ayarları.
## Hepsi yüzde puan olarak toplanır; her özellik 75..125 arasına kırpılır (±%25, hikâye §7.5).
## Temel değerler ilk uygulamada saklanır (meta "base_..."): tekrar uygulamak katlamaz.
##
## Özellik → fizik:
##   power (itme gücü)       → knockback_dealt
##   resist (savrulma direnci)→ knockback_taken = 1 / resist
##   sturdy (savunma sağlamlığı) → guard_push_taken = 1 / sturdy
##   air                     → air_accel, air_spin_accel
##   move                    → ground_accel, max_ground_speed
##   recover (doğrulma)      → upright_stiffness, recover_stiffness
##   guard_speed             → kılıç guard_stiffness, guard_max_accel
##   swing (savuruş hızı)    → kılıç savuruş süreleri kısalır, sertliği artar
##   charge (güç süresi)     → kılıç charge_full_time
##   reach (menzil)          → kılıç boyu
##   mass                    → gövde kütlesi

const GearAbilities := preload("res://scripts/equipment/gear_abilities.gd")
const TribeMove := preload("res://scripts/combat/tribe_move.gd")

const MIN_PCT := 75
const MAX_PCT := 125
## Pusat'ın gizli gücü: her tamga başına itme gücü ve doğrulma hızı (yüzde puan). Ekranda gösterilmez.
const HIDDEN_PER_TAMGA := 2
## Hissedilirlik: değerlerin fiziğe etkisi bu kat büyütülür (örn. hava 88 → %24 daha az hava kontrolü).
## Ekranda gösterilen değerler (75–125) değişmez; yalnızca oyundaki etki güçlenir.
const FEEL := 2.0
## Teçhizatın yüzde değerleri bu kat büyütülerek eklenir (2.2: Efecan "teçhizat etkisi güçlensin").
const ITEM_MULT := 1.5
## Ağır zırh: yerçekimini artırır (havada daha az kalır), zıplamayı kısaltır.
## YALNIZCA ağırlaştırır: hafif zırh ve boy değerleri zıplamayı/yerçekimini değiştirmez,
## böylece temel zıplama hissi her zaman aynı kalır (Efecan, 2026-12-05).
const WEIGHT_GRAVITY := 1.5
const WEIGHT_JUMP := 1.0


## Son değerleri (yüzde, 100 = nötr) hesaplar. tribe null olabilir (nötr).
static func compute(tribe: Resource, items: Array, tamgas: int = 0) -> Dictionary:
	var p: int = 100
	var b: int = 100
	var a: int = 100
	var d: int = 100
	if tribe:
		p = tribe.get("power")
		b = tribe.get("balance")
		a = tribe.get("air_control")
		d = tribe.get("defense")
	var s := {
		"power": p, "resist": b, "sturdy": d, "air": a, "move": 100, "recover": b,
		"guard_speed": d, "swing": 100, "charge": 100, "reach": 100, "mass": 100,
	}
	var map := {
		"knockback_power": "power", "knockback_resist": "resist", "guard_sturdiness": "sturdy",
		"air_control": "air", "move_speed": "move", "recover_speed": "recover", "guard_speed": "guard_speed",
		"swing_speed": "swing", "charge_time": "charge", "reach": "reach", "mass": "mass",
	}
	for it in items:
		if it == null:
			continue
		for k in map:
			s[map[k]] = int(s[map[k]]) + int(round(float(it.get(k)) * ITEM_MULT))
	s["power"] = int(s["power"]) + HIDDEN_PER_TAMGA * tamgas
	s["recover"] = int(s["recover"]) + HIDDEN_PER_TAMGA * tamgas
	for k in s:
		s[k] = clampi(int(s[k]), MIN_PCT, MAX_PCT)
	return s


static func apply(fighter: Node, tribe: Resource, items: Array = [], tamgas: int = 0) -> Dictionary:
	var s := compute(tribe, items, tamgas)
	# m: ham oran (1.12 gibi); f: hissedilir etki (1 + (m - 1) * FEEL).
	var m := func(key: String) -> float: return float(s[key]) / 100.0
	var f := func(key: String) -> float: return maxf(1.0 + (float(s[key]) / 100.0 - 1.0) * FEEL, 0.3)
	fighter.set("knockback_dealt", f.call("power"))
	fighter.set("knockback_taken", 1.0 / f.call("resist"))
	fighter.set("guard_push_taken", 1.0 / f.call("sturdy"))
	_scale(fighter, "upright_stiffness", f.call("recover"))
	_scale(fighter, "recover_stiffness", f.call("recover"))
	_scale(fighter, "air_accel", f.call("air"))
	_scale(fighter, "air_spin_accel", f.call("air"))
	_scale(fighter, "max_spin_speed", f.call("air"))
	_scale(fighter, "ground_accel", f.call("move"))
	_scale(fighter, "max_ground_speed", f.call("move"))
	# Ağırlık: kütle artar (trambolinde daha çok çöker). Yalnızca fazla kütle yerçekimini artırır
	# ve zıplamayı kısaltır; hiçbir şey zıplamayı temelin üstüne çıkarmaz.
	var w: float = m.call("mass")
	_scale(fighter, "mass", w)
	var heavy: float = maxf(w - 1.0, 0.0)
	_scale(fighter, "gravity_scale", 1.0 + heavy * WEIGHT_GRAVITY)
	_scale(fighter, "jump_velocity", maxf(1.0 - heavy * WEIGHT_JUMP, 0.5))
	_scale(fighter, "max_launch_speed", maxf(1.0 - heavy * WEIGHT_JUMP * 0.6, 0.5))
	var sword: Variant = fighter.get("sword")
	if sword is Object and sword != null:
		_scale(sword, "guard_stiffness", f.call("guard_speed"))
		_scale(sword, "guard_max_accel", f.call("guard_speed"))
		var sw: float = f.call("swing")
		_scale(sword, "swing_strike_time", 1.0 / sw)
		_scale(sword, "charged_strike_time", 1.0 / sw)
		_scale(sword, "swing_stiffness", sw)
		_scale(sword, "swing_max_accel", sw)
		_scale(sword, "charge_full_time", f.call("charge"))
		var base_len: float = _base(sword, "length")
		if sword.has_method("set_length"):
			sword.call("set_length", base_len * m.call("reach"))
	# Görünüş.
	if tribe:
		fighter.set("body_color", tribe.get("body_color"))
		fighter.set("accent_color", tribe.get("accent_color"))
		fighter.set("headgear", int(tribe.get("headgear")))
		fighter.set("tribe_id", tribe.get("id"))
	fighter.set("armor_style", 0)
	fighter.set("helmet_style", -1)
	for it in items:
		if it == null:
			continue
		match int(it.get("slot")):
			0:
				fighter.set("armor_style", int(it.get("style")))
			1:
				if sword is Object and sword != null:
					sword.set("hilt_style", int(it.get("style")))
			2:
				if int(it.get("style")) >= 0:
					fighter.set("headgear", int(it.get("style")))
					fighter.set("helmet_style", int(it.get("style")))
	# Özel yetenekler (yeniden uygulamada eskisi kaldırılır).
	var old_gear: Node = fighter.get_node_or_null("GearAbilities")
	if old_gear:
		fighter.remove_child(old_gear)
		old_gear.queue_free()
	var gear := GearAbilities.new()
	gear.name = "GearAbilities"
	fighter.add_child(gear)
	gear.setup(fighter, items)
	# Boy hareketi (tribe_move.gd): boyu olan herkes, rakipler de.
	var old_move: Node = fighter.get_node_or_null("TribeMove")
	if old_move:
		fighter.remove_child(old_move)
		old_move.queue_free()
		if fighter.has_meta("tribe_move"):
			fighter.remove_meta("tribe_move")
	var tid: String = str(fighter.get("tribe_id")) if fighter.get("tribe_id") != null else ""
	if TribeMove.kind_for(tid) != "" and fighter is RigidBody2D:
		var mv := TribeMove.new()
		mv.name = "TribeMove"
		fighter.add_child(mv)
		mv.setup(fighter as RigidBody2D, tid)
	return s


static func _base(obj: Object, prop: String) -> float:
	var key := "base_" + prop
	if not obj.has_meta(key):
		obj.set_meta(key, float(obj.get(prop)))
	return float(obj.get_meta(key))


static func _scale(obj: Object, prop: String, factor: float) -> void:
	if obj.get(prop) == null:
		return
	obj.set(prop, _base(obj, prop) * factor)
