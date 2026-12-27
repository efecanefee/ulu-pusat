extends Node3D
## Meydandaki güvercinler: yerde gezinir, Kayra yaklaşınca hep birlikte havalanır, bir tur atıp geri iner.

const Kit := preload("res://scripts/world/world_kit.gd")

var near: float = 3.4              # bu kadar yaklaşınca havalanırlar
var home: Vector3
var birds: Array = []
var up: bool = false
var _t: float = 0.0
var _voice: AudioStreamPlayer3D


func build(at_pos: Vector3, count: int) -> void:
	home = at_pos
	for i in count:
		var n: Node3D = Kit.make("yol/guvercin")
		add_child(n)
		var a: float = i * 2.4
		var spot: Vector3 = home + Vector3(cos(a), 0, sin(a)) * (0.35 + 0.28 * sqrt(i * 1.0) * 1.4)
		n.position = spot
		n.rotation.y = randf() * TAU
		var parts: Dictionary = {"wings": [], "head": null}
		for c in n.find_children("*", "Node3D", true, false):
			if c.name.begins_with("kanat"):
				parts["wings"].append(c)
			elif c.name.begins_with("bas"):
				parts["head"] = c
		birds.append({"node": n, "spot": spot, "ph": randf() * TAU, "wings": parts["wings"], "head": parts["head"], "late": randf() * 0.35, "r": randf_range(4.0, 7.5), "h": randf_range(5.5, 8.5)})
	_voice = AudioStreamPlayer3D.new()
	_voice.stream = load("res://assets/audio/sfx/kanat.wav")
	_voice.position = home
	_voice.unit_size = 6.0
	if AudioServer.get_bus_index("SFX") != -1:
		_voice.bus = "SFX"
	add_child(_voice)


func live(delta: float, who: Vector3) -> void:
	_t += delta
	if not up and who.distance_to(home) < near:
		up = true
		_t = 0.0
		_voice.play()
	elif up and _t > 17.0 and who.distance_to(home) > near + 2.5:
		up = false
		_t = 0.0
	elif up and _t > 17.0:
		_t = 13.0                                 # yer hâlâ dolu: dönmeyi sürdür
	for b: Dictionary in birds:
		var n: Node3D = b["node"]
		var was: Vector3 = n.position
		var beat: float = Time.get_ticks_msec() * 0.001 + b["ph"]
		var turn: float = beat * 0.75
		var sky: Vector3 = home + Vector3(cos(turn) * b["r"], b["h"] + sin(beat * 0.6) * 0.8, sin(turn) * b["r"])
		var fly: bool = up and _t > b["late"]
		if fly:
			n.position = n.position.lerp(sky, 1.0 - exp(-minf(_t, 2.0) * 1.1 * delta))
		elif n.position.distance_to(b["spot"]) > 0.05:
			n.position = n.position.move_toward(b["spot"], minf(5.5, 0.8 + n.position.distance_to(b["spot"]) * 1.5) * delta)
			fly = n.position.y > b["spot"].y + 0.06
		var v: Vector3 = (n.position - was) / maxf(delta, 0.0001)
		if fly and Vector2(v.x, v.z).length() > 0.3:
			n.rotation.y = lerp_angle(n.rotation.y, atan2(v.x, v.z), 1.0 - exp(-6.0 * delta))
			n.rotation.x = clampf(-v.y * 0.12, -0.7, 0.4)
		else:
			n.rotation.x = 0.0
		for i in b["wings"].size():
			var w: Node3D = b["wings"][i]
			w.rotation.z = (1.0 if i == 0 else -1.0) * (0.75 + 0.95 * sin(beat * 34.0)) if fly else 0.0
			w.scale = Vector3(1, 1.7, 1.5) if fly else Vector3.ONE
		if b["head"]:
			b["head"].rotation.x = 0.0 if fly else (1.1 if sin(beat * 6.0) > 0.2 and sin(beat * 0.7) > 0.0 else 0.0)
