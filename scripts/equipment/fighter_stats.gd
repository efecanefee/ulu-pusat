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

const MIN_PCT := 75
const MAX_PCT := 125
## Pusat'ın gizli gücü: her tamga başına itme gücü ve doğrulma hızı (yüzde puan). Ekranda gösterilmez.
const HIDDEN_PER_TAMGA := 2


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
			s[map[k]] = int(s[map[k]]) + int(it.get(k))
	s["power"] = int(s["power"]) + HIDDEN_PER_TAMGA * tamgas
	s["recover"] = int(s["recover"]) + HIDDEN_PER_TAMGA * tamgas
	for k in s:
		s[k] = clampi(int(s[k]), MIN_PCT, MAX_PCT)
	return s


static func apply(fighter: Node, tribe: Resource, items: Array = [], tamgas: int = 0) -> Dictionary:
	var s := compute(tribe, items, tamgas)
	var m := func(key: String) -> float: return float(s[key]) / 100.0
	fighter.set("knockback_dealt", m.call("power"))
	fighter.set("knockback_taken", 1.0 / m.call("resist"))
	fighter.set("guard_push_taken", 1.0 / m.call("sturdy"))
	_scale(fighter, "upright_stiffness", m.call("recover"))
	_scale(fighter, "recover_stiffness", m.call("recover"))
	_scale(fighter, "air_accel", m.call("air"))
	_scale(fighter, "air_spin_accel", m.call("air"))
	_scale(fighter, "ground_accel", m.call("move"))
	_scale(fighter, "max_ground_speed", m.call("move"))
	_scale(fighter, "mass", m.call("mass"))
	var sword: Variant = fighter.get("sword")
	if sword is Object and sword != null:
		_scale(sword, "guard_stiffness", m.call("guard_speed"))
		_scale(sword, "guard_max_accel", m.call("guard_speed"))
		var sw: float = m.call("swing")
		_scale(sword, "swing_strike_time", 1.0 / sw)
		_scale(sword, "charged_strike_time", 1.0 / sw)
		_scale(sword, "swing_stiffness", sw)
		_scale(sword, "swing_max_accel", sw)
		_scale(sword, "charge_full_time", m.call("charge"))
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
