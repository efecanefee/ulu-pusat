extends Node2D
## Aşama 3 — Kılıç Laboratuvarı.
## Oyuncu (kılıçlı) ve kılıçsız bir kukla. Kılıç vuruşlarını sayar ve panelde gösterir.

const Trampoline := preload("res://scripts/physics/trampoline_system.gd")
const CharacterPhysics := preload("res://scripts/character/character_physics.gd")
const Sword := preload("res://scripts/combat/sword.gd")

const STANCE_NAMES: Array[String] = ["Boşta (imleci izler)", "SALDIRI", "Savunma"]

@onready var trampoline: Trampoline = $Arena/Trampoline
@onready var player: CharacterPhysics = $Player
@onready var dummy: CharacterPhysics = $Dummy
@onready var hud: Label = $UI/Hud

var _hits: int = 0
var _last_hit: String = "-"
var _best_hit: float = 0.0
var _flash: float = 0.0


func _ready() -> void:
	player.surface_y = trampoline.get_surface_y()
	dummy.surface_y = trampoline.get_surface_y()
	player.sword_hit.connect(_on_sword_hit)
	player.sword_hit.connect(Callable($HitFeedback, "on_hit"))


func _on_sword_hit(target: Node2D, speed: float, _point: Vector2) -> void:
	_hits += 1
	_best_hit = maxf(_best_hit, speed)
	var who: String = str(target.get("display_name")) if target.get("display_name") != null else str(target.name)
	_last_hit = "%s, %.0f px/s" % [who, speed]
	if target == dummy:
		_flash = 0.15


func _unhandled_input(event: InputEvent) -> void:
	var key := event as InputEventKey
	if key == null or not key.pressed or key.echo:
		return
	match key.physical_keycode:
		KEY_R:
			player.request_reset()
			dummy.request_reset()
			_hits = 0
			_best_hit = 0.0
			_last_hit = "-"
		KEY_T:
			trampoline.toggle_mode()
		KEY_F1:
			hud.visible = not hud.visible
		KEY_ESCAPE:
			get_tree().quit()


func _process(delta: float) -> void:
	# Vurulan kukla kısa bir an parlar.
	_flash = maxf(_flash - delta, 0.0)
	dummy.modulate = Color(1.6, 1.3, 1.3) if _flash > 0.0 else Color.WHITE
	if not hud.visible:
		return
	var sword: Sword = player.sword as Sword
	var lines := PackedStringArray()
	lines.append("ULU PUSAT — Aşama 3: Kılıç Laboratuvarı")
	lines.append("Trambolin: %s" % trampoline.get_mode_name())
	lines.append("")
	if sword:
		var hand: Vector2 = player.hand_anchor.global_position
		lines.append("Kılıç: %s   uç hızı %4.0f px/s   el-kabza mesafesi %.1f px" % [
			STANCE_NAMES[sword.stance], sword.get_tip_speed(), hand.distance_to(sword.global_position)])
	lines.append("Vuruş sayısı %d   son vuruş: %s   en güçlü %.0f px/s" % [_hits, _last_hit, _best_hit])
	lines.append("")
	lines.append("Fare kılıcı yönlendirir · Sol tık savur · Space otomatik savuruş · Sağ tık/Shift savunma · A/D · W · S · R sıfırla · T trambolin · F1 · Esc")
	hud.text = "\n".join(lines)
