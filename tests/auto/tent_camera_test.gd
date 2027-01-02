extends "res://tests/auto/opening_test.gd"
## Otağ içinde kamera: hiçbir yerde, hiçbir yönde duvarın ve çatının dışına çıkmaz; V göz hizasına geçirir.
## Çalıştırma: godot --headless --path . --fixed-fps 60 -s res://tests/auto/tent_camera_test.gd     Son satır: [OTAG] done errors=N


func _run() -> void:
	var c: Node = await _open(5)
	for i in 3000:
		await physics_frame
		if c.scene.walker and not c.scene.walker.locked:
			break
	var w: Node = c.scene.walker
	var room: Node = get_nodes_in_group("kapali_alan")[0]
	w.locked = true
	seed(4)
	for eyes in [false, true]:
		w.eyes = eyes
		var least: float = 9.0
		for i in 200:
			var a: float = randf() * TAU
			var r: float = sqrt(randf()) * 3.0
			var at: Vector3 = room.to_global(Vector3(sin(a) * r, 0.02, cos(a) * r))
			if at.distance_to(c.scene.SPOT) < 1.1:             # ocağa varınca sahne ilerler
				continue
			w.global_position = at
			w.yaw = randf() * TAU
			w.pitch = randf_range(-1.1, 0.5)
			for j in Engine.physics_ticks_per_second / 2:
				await physics_frame
			least = minf(least, room.depth(w.camera.global_position))
		_check(least > 0.12, "%s kamera çadırın içinde kalıyor (yüzeye en az %.2f m)" % ["göz hizasında" if eyes else "arkadan bakarken", least])
		var seen: bool = w.body.find_children("*", "MeshInstance3D", true, false).any(func(m: Node) -> bool: return m.layers & w.camera.cull_mask)
		_check(seen != eyes, "oyuncunun gövdesi %s" % ["kamerayı kapatmıyor" if eyes else "görünüyor"])
	w.eyes = false
	w.locked = false
	var key := InputEventKey.new()
	key.physical_keycode = KEY_V
	key.pressed = true
	w._unhandled_input(key)
	_check(w.eyes, "V göz hizasına geçiriyor")
	w.eyes = false
	print("[OTAG] done errors=", errors)
	quit(1 if errors else 0)
