extends Node2D
## Aşama 2 — Hareket Laboratuvarı.
## Oyuncu karakteri ve hareketsiz bir kukla. Karakterin tuşları CharacterController'dadır;
## bu dosya yalnızca sıfırlama, trambolin modu ve ölçüm panelini yönetir.

const Trampoline := preload("res://scripts/physics/trampoline_system.gd")
const CharacterPhysics := preload("res://scripts/character/character_physics.gd")
const TestBody := preload("res://scripts/physics/test_body.gd")

@onready var trampoline: Trampoline = $Arena/Trampoline
@onready var player: CharacterPhysics = $Player
@onready var dummy: TestBody = $Dummy
@onready var hud: Label = $UI/Hud

var _balance_losses: int = 0
var _longest_unbalanced: float = 0.0


func _ready() -> void:
	player.surface_y = trampoline.get_surface_y()
	dummy.surface_y = trampoline.get_surface_y()
	player.balance_lost.connect(func() -> void: _balance_losses += 1)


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
		KEY_F1:
			hud.visible = not hud.visible
		KEY_ESCAPE:
			get_tree().quit()


func _reset_all() -> void:
	player.request_reset()
	dummy.request_reset()
	_balance_losses = 0
	_longest_unbalanced = 0.0


func _process(_delta: float) -> void:
	if not player.is_balanced:
		_longest_unbalanced = maxf(_longest_unbalanced, player.unbalanced_time)
	if not hud.visible:
		return
	var lines := PackedStringArray()
	lines.append("ULU PUSAT — Aşama 2: Hareket Laboratuvarı")
	lines.append("Trambolin: %s" % trampoline.get_mode_name())
	lines.append("")
	lines.append("Durum: %s · %s" % [
		"Yerde" if player.is_grounded else "Havada",
		"Dik" if player.is_balanced else "Devrik (tuş bırakınca doğrulur)"])
	lines.append("Eğim %4.0f°   dönüş hızı %5.1f rad/s   hız %4.0f px/s   yükseklik %4.0f px" % [
		rad_to_deg(player.get_tilt()), player.angular_velocity, player.linear_velocity.length(),
		maxf(trampoline.get_surface_y() - player.get_bottom_y(), 0.0)])
	lines.append("Son tepe %3.0f px   devrilme %d   en uzun devrik kalma %.1f sn" % [
		player.get_last_apex(), _balance_losses, _longest_unbalanced])
	lines.append("")
	lines.append("A/D hareket (havada döner) · W zıpla (zamanlamalı) · S dalış · R sıfırla · T trambolin modu · F1 panel · Esc çıkış")
	hud.text = "\n".join(lines)
