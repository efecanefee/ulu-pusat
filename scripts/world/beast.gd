extends Node3D
## Köy hayvanı: koyun, koyun_kara, tavuk, horoz. Kendi çevresinde gezinir, otlar ya da eşelenir; yaklaşınca kaçar.

const Kit := preload("res://scripts/world/world_kit.gd")

var kind: String = "tavuk"
var home: Vector3
var ground: Callable                # engebeli yerde (x, z) için yükseklik verir
var roam: float = 1.6
var voice: AudioStreamPlayer3D
var _legs: Array[Node3D] = []
var _head: Node3D
var _wings: Array[Node3D] = []
var _goal: Vector3
var _wait: float = 0.0
var _step: float = 0.0
var _down: float = 0.0
var _say: float = 0.0
var _bird: bool = true


func build(what: String, at_pos: Vector3, how_far: float) -> void:
	kind = what
	_bird = not kind.begins_with("koyun")
	home = at_pos
	roam = how_far
	position = at_pos
	_goal = at_pos
	_wait = randf_range(0.0, 3.0)
	_say = randf_range(2.0, 14.0)
	rotation.y = randf() * TAU
	var m: Node3D = Kit.make("yol/" + kind)
	add_child(m)
	for c in m.find_children("*", "Node3D", true, false):
		if c.name.begins_with("bacak"):
			_legs.append(c)
		elif c.name.begins_with("bas"):
			_head = c
		elif c.name.begins_with("kanat"):
			_wings.append(c)
	voice = AudioStreamPlayer3D.new()
	voice.unit_size = 2.0 if _bird else 4.0
	voice.max_distance = 22.0
	voice.volume_db = -10.0
	if AudioServer.get_bus_index("SFX") != -1:
		voice.bus = "SFX"
	add_child(voice)


## who: kaçılacak kişi (Kayra).
func live(delta: float, who: Vector3, fast: bool) -> void:
	var away: Vector3 = position - who
	away.y = 0.0
	var scared: bool = away.length() < (2.4 if fast else 1.3)
	if scared:
		_goal = position + away.normalized() * 1.6
		var off: Vector3 = _goal - home
		_goal = home + off.limit_length(roam * 1.8)
		_wait = 0.0
	var d: Vector3 = _goal - position
	d.y = 0.0
	var sp: float = 0.0
	if d.length() > 0.12 and _wait <= 0.0:
		sp = (2.3 if _bird else 1.9) if scared else (0.45 if _bird else 0.5)
		position += d.normalized() * minf(sp * delta, d.length())
		rotation.y = lerp_angle(rotation.y, atan2(d.x, d.z), 1.0 - exp(-6.0 * delta))
	elif _wait <= 0.0:
		_wait = randf_range(1.5, 6.0)
		var a: float = randf() * TAU
		_goal = home + Vector3(cos(a), 0, sin(a)) * sqrt(randf()) * roam
	else:
		_wait -= delta
	if ground.is_valid():
		position.y = ground.call(position)
	_step += sp * delta * (26.0 if _bird else 7.5)
	for i in _legs.size():
		var ph: float = _step + (PI if i in [1, 2] else 0.0)
		_legs[i].rotation.x = sin(ph) * minf(sp * 1.4, 0.5)
	var low: float = 0.0
	if sp == 0.0:                               # dururken yemlenir
		var beat: float = Time.get_ticks_msec() * 0.001 + home.x * 3.0
		low = (1.25 if sin(beat * 5.5) > -0.1 and sin(beat * 0.9) > 0.0 else 0.0) if _bird else (0.85 + 0.05 * sin(beat * 7.0) if sin(beat * 0.31) > -0.4 else 0.0)
	_down = lerpf(_down, low, 1.0 - exp(-(14.0 if _bird else 2.5) * delta))
	if _head:
		_head.rotation.x = _down
	for i in _wings.size():
		_wings[i].rotation.z = (1.0 if i == 0 else -1.0) * (0.7 + 0.5 * sin(_step * 3.0) if scared else 0.0)
	_say -= delta * (6.0 if scared else 1.0)
	if _say < 0.0:
		_say = randf_range(5.0, 18.0)
		voice.stream = load("res://assets/audio/sfx/%s_%d.wav" % ["tavuk" if _bird else "koyun", randi_range(1, 2)])
		voice.pitch_scale = randf_range(0.9, 1.12)
		voice.play()
