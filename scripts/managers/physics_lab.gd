extends Node2D
## Aşama 1 — Fizik Laboratuvarı.
## Tuşları dinler, gövdeleri sıfırlar, trambolin modunu değiştirir ve ölçüm panelini günceller.
## (Aşama 2'deki oyuncu kontrolleri burada değildir; bu sahne yalnızca test içindir.)

const Trampoline := preload("res://scripts/physics/trampoline_system.gd")
const TestBody := preload("res://scripts/physics/test_body.gd")

const MASS_STEP: float = 10.0
const MIN_MASS: float = 10.0
const MAX_MASS: float = 400.0
## C tuşunda gövdelere verilen hız değişimi (px/s). Kütleyle çarpılır, böylece
## iki gövde aynı hızla atılır ve çarpışmanın sonucunu kütle farkı belirler.
const CLASH_VELOCITY := Vector2(450.0, -380.0)
## J tuşunda seçili gövdeye verilen yukarı hız (px/s). Yalnızca trambolinin üstündeyken çalışır.
## Aşama 2'deki gerçek zıplamanın geçici bir taklidi: trambolin enerji kaybeder,
## zıplamayı canlı tutan şey karakterin kendi itişidir.
const JUMP_VELOCITY: float = 650.0

@onready var trampoline: Trampoline = $Arena/Trampoline
@onready var hud: Label = $UI/Hud
@onready var bodies: Array[TestBody] = [$LightBody, $HeavyBody]

var selected_index: int = 0


func _ready() -> void:
	for b in bodies:
		b.surface_y = trampoline.get_surface_y()
	_update_selection()


func _unhandled_input(event: InputEvent) -> void:
	var key := event as InputEventKey
	if key == null or not key.pressed or key.echo:
		return
	match key.physical_keycode:
		KEY_R:
			_reset_all()
		KEY_T:
			trampoline.toggle_mode()
			_reset_all()
		KEY_1:
			selected_index = 0
			_update_selection()
		KEY_2:
			selected_index = 1
			_update_selection()
		KEY_UP:
			_change_mass(MASS_STEP)
		KEY_DOWN:
			_change_mass(-MASS_STEP)
		KEY_C:
			_clash()
		KEY_J:
			_jump()
		KEY_F1:
			hud.visible = not hud.visible
		KEY_ESCAPE:
			get_tree().quit()


func _reset_all() -> void:
	for b in bodies:
		b.request_reset()


func _update_selection() -> void:
	for i in bodies.size():
		bodies[i].selected = (i == selected_index)


func _change_mass(delta_mass: float) -> void:
	var b: TestBody = bodies[selected_index]
	b.mass = clampf(b.mass + delta_mass, MIN_MASS, MAX_MASS)


## İki gövdeyi birbirine doğru fırlatır (çarpışma testi).
func _clash() -> void:
	var a: TestBody = bodies[0]
	var b: TestBody = bodies[1]
	var dir_a: float = signf(b.global_position.x - a.global_position.x)
	if dir_a == 0.0:
		dir_a = 1.0
	a.apply_central_impulse(Vector2(CLASH_VELOCITY.x * dir_a, CLASH_VELOCITY.y) * a.mass)
	b.apply_central_impulse(Vector2(-CLASH_VELOCITY.x * dir_a, CLASH_VELOCITY.y) * b.mass)


## Seçili gövde trambolinin üstündeyse (veya içine çökmüşse) onu yukarı iter.
func _jump() -> void:
	var b: TestBody = bodies[selected_index]
	if b.get_bottom_y() < trampoline.get_surface_y() - 15.0:
		return  # Havada zıplama yok.
	b.apply_central_impulse(Vector2(0.0, -JUMP_VELOCITY) * b.mass)


func _process(_delta: float) -> void:
	if not hud.visible:
		return
	var lines := PackedStringArray()
	lines.append("ULU PUSAT — Aşama 1: Fizik Laboratuvarı")
	lines.append("Trambolin: %s" % trampoline.get_mode_name())
	lines.append("Fizik: %d Hz   Yer çekimi: %.0f px/s²" % [
		Engine.physics_ticks_per_second,
		float(ProjectSettings.get_setting("physics/2d/default_gravity"))])
	lines.append("")
	for i in bodies.size():
		var b: TestBody = bodies[i]
		lines.append("%s[%d] %s   kütle %3.0f kg   hız %4.0f px/s   sekme %d   ilk tepe %3.0f px   son tepe %3.0f px   en derin çökme %3.0f px" % [
			"> " if i == selected_index else "   ", i + 1, b.display_name, b.mass,
			b.linear_velocity.length(), b.bounce_count, b.get_first_apex(),
			b.get_last_apex(), maxf(b.max_sink_depth, 0.0)])
	lines.append("")
	lines.append("R sıfırla · T trambolin modu · 1/2 gövde seç · ↑/↓ kütle ±10 · C çarpıştır · J zıplat · F1 paneli gizle · Esc çıkış")
	hud.text = "\n".join(lines)
