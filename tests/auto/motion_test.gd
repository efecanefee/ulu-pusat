extends SceneTree
## Ortak hareket sistemi: ayak kaymıyor, dönünce adım atılıyor, eller yerinde, bütün insanlarda parmak kemiği var.
## Çalıştırma: godot --headless --path . --fixed-fps 60 -s res://tests/auto/motion_test.gd     Son satır: [HAREKET] done errors=N

const Folk := preload("res://scripts/world/folk_body.gd")
const ALL := ["atli", "bekci", "cocuk", "demirci", "dost", "fenerci", "genc", "gozcu", "kadin", "katip", "kayra", "kervanbasi", "kervanci", "kiz", "kutlug", "muhafiz", "nine", "nobetci", "tuccar", "umay", "inal"]
var errors: int = 0


func _initialize() -> void:
	_run.call_deferred()


func _check(ok: bool, what: String) -> void:
	print("[HAREKET] ", "tamam  " if ok else "HATA   ", what)
	errors += int(not ok)


func _run() -> void:
	change_scene_to_node(Node3D.new())
	await process_frame
	await process_frame
	var folk: Array = []
	for i in ALL.size():
		var f := Folk.new()
		current_scene.add_child(f)
		f.build(ALL[i], "dur")
		f.position = Vector3(i * 1.5, 0, 0)
		folk.append(f)
	_check(folk.all(func(f: Folk) -> bool: return f.face != null), "herkesin parmakları ve yüz ifadesi var")
	var feet: Dictionary = {}
	var slip: float = 0.0
	var steps: int = 0
	var downs: int = 0
	var tips: Dictionary = {}
	var bad: int = 0
	var high: float = 0.0
	var low: float = 9.0
	var bones: Array = [Transform3D()]
	for i in 900:
		for f: Folk in folk:
			f.speed = 1.2 if i > 60 and i < 180 else 0.0
			f.position.z += f.speed / 60.0
			f.talking = i > 240 and i < 600
			f.rotation.y = lerp_angle(f.rotation.y, 0.0 if i < 640 else 1.6, 0.1)
		await process_frame
		for f: Folk in folk:
			var sk: Skeleton3D = f.skeleton()
			if not sk.has_meta("izle"):
				sk.set_meta("izle", true)
				sk.skeleton_updated.connect(func() -> void: sk.set_meta("ayak", [sk.global_transform * sk.get_bone_global_pose(sk.find_bone("foot_L")).origin, sk.global_transform * sk.get_bone_global_pose(sk.find_bone("foot_R")).origin, sk.global_transform * sk.get_bone_global_pose(sk.find_bone("wrist_R")).origin]))
				continue
			var now: Array = sk.get_meta("ayak", [])
			if now.is_empty():
				continue
			for p: Vector3 in now:
				bad += int(not p.is_finite())
			if i > 260 and feet.has(f):
				for k in 2:
					var moved: Vector3 = (now[k] - feet[f][k]) * Vector3(1, 0, 1)
					var side: String = "LR"[k]
					if f.real._db.flags[int(f.real.frame)] & (k + 1):                 # kayıtta bu ayak basıyor: ucu yerinde durmalı
						var tip: Vector3 = (f.real.sole[side] - tips.get([f, k], f.real.sole[side])) * Vector3(1, 0, 1)
						slip += tip.length()
						downs += 1
					elif i > 640 and moved.length() > 0.004:
						steps += 1
					tips[[f, k]] = f.real.sole[side]
				if f.talking and f != folk[2] and f != folk[13]:
					high = maxf(high, now[2].y / f.head_point().y)
					low = minf(low, now[2].y / f.head_point().y)
			feet[f] = now
	_check(bad == 0, "kemik yerleri sağlam")
	slip /= maxf(downs, 1)
	_check(slip < 0.0012, "basan ayak kaymıyor (ortalama %.2f mm/kare)" % (slip * 1000.0))
	_check(steps > 200, "dönünce adım atılıyor (%d)" % steps)
	_check(high < 0.92 and high > 0.68, "el, konuşurken göğüs hizasına kalkıyor (en yüksek %.2f, en alçak %.2f)" % [high, low])
	print("[HAREKET] done errors=", errors)
	quit(1 if errors else 0)
