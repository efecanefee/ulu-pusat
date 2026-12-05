extends Node2D
## MatchManager (GDD §9.2) — Aşama 4: oyuncu ve rakip arasında tek karşılaşma.
## Rakibi EnemyAI yönetir (Aşama 5). K ile yapay zekâ kapatılırsa rakip hareketsiz durur
## ve G ile savunmaya geçirilebilir (alıştırma için).
## Puanlama ve kazanma CombatSystem'dedir; bu dosya arayüzü ve tuşları yönetir.
## Maç akışı: "3-2-1 BAŞLA!" geri sayımı (bu sırada kimse hareket edemez), düşürmede kısa
## ağır çekim ve skor animasyonu. Esc duraklatma menüsünü açar.

const Trampoline := preload("res://scripts/physics/trampoline_system.gd")
const CharacterPhysics := preload("res://scripts/character/character_physics.gd")
const CombatSystem := preload("res://scripts/combat/combat_system.gd")
const EnemyAI := preload("res://scripts/ai/enemy_ai.gd")
const Overhead := preload("res://scripts/ui/fighter_overhead.gd")
const PauseMenu := preload("res://scripts/ui/pause_menu.gd")
const Tribes := preload("res://scripts/progression/tribes.gd")
const Equipment := preload("res://scripts/equipment/equipment.gd")
const FighterStats := preload("res://scripts/equipment/fighter_stats.gd")

## Geri sayım her sayı için kaç saniye sürsün.
@export var countdown_step: float = 0.7
## Düşürmede ağır çekim: hız ve gerçek süre (sn).
@export var knockdown_slowmo_scale: float = 0.3
@export var knockdown_slowmo_time: float = 1.2

@onready var trampoline: Trampoline = $Arena/Trampoline
@onready var player: CharacterPhysics = $Player
@onready var enemy: CharacterPhysics = $Enemy
@onready var combat: CombatSystem = $CombatSystem
@onready var ai: EnemyAI = $Enemy/EnemyAI
@onready var feedback: Node = $HitFeedback
@onready var player_bar: ProgressBar = $UI/PlayerPoise
@onready var enemy_bar: ProgressBar = $UI/EnemyPoise
@onready var player_label: Label = $UI/PlayerLabel
@onready var enemy_label: Label = $UI/EnemyLabel
@onready var score_label: Label = $UI/Score
@onready var info_label: Label = $UI/Info
@onready var result_label: Label = $UI/Result

var _announce: String = ""
var _manual_guard: bool = false
var _announce_time: float = 0.0
var _countdown_left: float = 0.0
var _countdown_shown: int = -1
var _go_time: float = 0.0
var _countdown_label: Label
var _pause: PauseMenu


func _ready() -> void:
	# Kavimler: oyuncu seçtiğini, rakip başka bir boydan rastgele birini alır.
	var mine := Tribes.get_selected()
	var theirs := Tribes.random_opponent(mine.id)
	FighterStats.apply(player, mine, Equipment.get_equipped_items(), Equipment.get_tamga_count())
	FighterStats.apply(enemy, theirs, [])
	player.display_name = "Sen (%s)" % mine.display_name
	enemy.display_name = theirs.display_name
	player.surface_y = trampoline.get_surface_y()
	enemy.surface_y = trampoline.get_surface_y()
	combat.hit_landed.connect(func(_a: Node2D, t: Node2D, _d: float, p: Vector2, s: float) -> void:
		feedback.call("on_hit", t, s, p))
	combat.clash.connect(func(p: Vector2, s: float) -> void: feedback.call("on_clash", p, s))
	combat.knockdown_scored.connect(_on_knockdown)
	combat.point_scored.connect(_on_point)
	combat.match_over.connect(_on_match_over)
	result_label.visible = false

	for f in [player, enemy]:
		var oh := Overhead.new()
		oh.fighter = f
		oh.show_poise = combat.uses_poise()
		add_child(oh)
	player_bar.visible = combat.uses_poise()
	enemy_bar.visible = combat.uses_poise()

	_pause = PauseMenu.new()
	_pause.alt_scene_path = "res://scenes/main/training.tscn"
	_pause.alt_scene_label = "Antrenman moduna geç"
	add_child(_pause)
	_pause.restart_requested.connect(_restart)

	_countdown_label = Label.new()
	_countdown_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_countdown_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_countdown_label.add_theme_font_size_override("font_size", 150)
	_countdown_label.add_theme_constant_override("outline_size", 18)
	_countdown_label.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.8))
	_countdown_label.position = Vector2(660, 330)
	_countdown_label.size = Vector2(600, 260)
	_countdown_label.pivot_offset = _countdown_label.size * 0.5
	$UI.add_child(_countdown_label)
	score_label.pivot_offset = score_label.size * 0.5
	_start_countdown()


func _on_knockdown(attacker: Node2D, _target: Node2D) -> void:
	_announce = "DÜŞÜRDÜ!  %s +1" % str(attacker.get("display_name"))
	_announce_time = 1.5
	_sfx("knockdown", 0.0, 1.0)
	feedback.call("slowmo", knockdown_slowmo_scale, knockdown_slowmo_time)
	_pop(score_label, 1.5, Color(1.0, 0.85, 0.3))


## Her puanda: duyuru ve skor animasyonu. Güçlü vuruşta kısa ağır çekim.
func _on_point(attacker: Node2D, _target: Node2D, points: int, strong: bool) -> void:
	if combat.uses_poise():
		return  # Eski biçimde duyuruyu _on_knockdown yapar.
	var who: String = str(attacker.get("display_name"))
	if strong:
		_announce = "GÜÇLÜ VURUŞ!  %s +%d" % [who, points]
		_sfx("knockdown", -4.0, 1.15)
		feedback.call("slowmo", knockdown_slowmo_scale, knockdown_slowmo_time * 0.6)
		_pop(score_label, 1.6, Color(1.0, 0.6, 0.2))
	else:
		_announce = "Temiz vuruş  %s +%d" % [who, points]
		_sfx("beep", -8.0, 1.3)
		_pop(score_label, 1.25, Color(1.0, 0.9, 0.5))
	_announce_time = 1.2


func _on_match_over(winner: Node2D) -> void:
	ai.enabled = false
	result_label.visible = true
	if winner == player:
		result_label.text = "KAZANDIN!\nR: yeni maç"
	else:
		result_label.text = "%s KAZANDI\nR: yeni maç" % str(winner.get("display_name"))


func _unhandled_input(event: InputEvent) -> void:
	var key := event as InputEventKey
	if key == null or not key.pressed or key.echo:
		return
	match key.physical_keycode:
		KEY_R:
			_restart()
		KEY_K:
			ai.enabled = not ai.enabled
			_manual_guard = false
		KEY_G:
			if not ai.enabled:
				_manual_guard = not _manual_guard
		KEY_T:
			trampoline.toggle_mode()
		KEY_F1:
			info_label.visible = not info_label.visible


func _restart() -> void:
	player.request_reset()
	enemy.request_reset()
	combat.restart_match()
	ai.enabled = true
	_manual_guard = false
	result_label.visible = false
	_announce_time = 0.0
	_start_countdown()


func _start_countdown() -> void:
	_countdown_left = countdown_step * 3.0
	_countdown_shown = -1
	_set_locked(true)


func _set_locked(locked: bool) -> void:
	player.input_locked = locked
	enemy.input_locked = locked


func _update_countdown(delta: float) -> void:
	if _countdown_left > 0.0:
		_countdown_left -= delta
		if _countdown_left <= 0.0:
			_set_locked(false)
			_countdown_label.text = "BAŞLA!"
			_countdown_label.modulate = Color(1.0, 0.85, 0.3)
			_go_time = 0.8
			_sfx("go", 0.0, 1.0)
			_pop(_countdown_label, 1.6, Color(1.0, 0.85, 0.3))
			return
		var n: int = ceili(_countdown_left / countdown_step)
		if n != _countdown_shown:
			_countdown_shown = n
			_countdown_label.text = str(n)
			_countdown_label.modulate = Color.WHITE
			_sfx("beep", -2.0, 1.0)
			_pop(_countdown_label, 1.8, Color.WHITE)
	elif _go_time > 0.0:
		_go_time -= delta
		_countdown_label.modulate.a = clampf(_go_time / 0.3, 0.0, 1.0)
	_countdown_label.visible = _countdown_left > 0.0 or _go_time > 0.0


## Yazıyı büyütüp eski boyuna döndürür ("pıt" efekti).
func _pop(node: Control, from_scale: float, flash: Color) -> void:
	node.scale = Vector2.ONE * from_scale
	var tw := create_tween()
	tw.set_ignore_time_scale(true)  # Ağır çekimde de normal hızda oynasın.
	tw.tween_property(node, "scale", Vector2.ONE, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	if node == score_label:
		node.modulate = flash
		tw.parallel().tween_property(node, "modulate", Color.WHITE, 0.6)


func _sfx(sound: String, volume_db: float, pitch: float) -> void:
	var sfx: Node = get_node_or_null("/root/Sfx")
	if sfx:
		sfx.call("play", sound, volume_db, pitch)


func _process(delta: float) -> void:
	_update_countdown(delta / maxf(Engine.time_scale, 0.001))
	# Yapay zekâ kapalıysa rakip yalnızca G ile savunur.
	if not ai.enabled and not combat.is_match_over():
		enemy.guard_held = _manual_guard
		enemy.aim_point = player.global_position

	player_bar.max_value = player.max_poise
	player_bar.value = player.poise
	enemy_bar.max_value = enemy.max_poise
	enemy_bar.value = enemy.poise
	player_label.text = "%s%s" % [player.display_name, "  — YERDE" if player.is_down() else ""]
	var ai_text: String = ("YZ: " + ai.get_state_name()) if ai.enabled else "YZ kapalı"
	enemy_label.text = "%s%s  (%s)%s" % [enemy.display_name,
		"  [savunmada]" if enemy.guard_held else "", ai_text, "  — YERDE" if enemy.is_down() else ""]

	var head: String = "%d  —  %d" % [combat.get_score(player), combat.get_score(enemy)]
	_announce_time = maxf(_announce_time - delta, 0.0)
	if _announce_time > 0.0:
		head += "\n" + _announce
	score_label.text = head

	var rule: String = "İlk %d puan kazanır · Savunulmayan vuruş +1, güçlü vuruş (basılı tut / dalış) +2 · Savunmaya gelen vuruş puan getirmez\n" \
		if not combat.uses_poise() else "İlk %d düşürme kazanır · Vuruşlar denge çubuğunu azaltır, bitince rakip yere yığılır\n"
	info_label.text = rule % combat.knockdowns_to_win \
		+ "Fare/Sol tık/Space saldırı · Sağ tık savunma · A/D · W · S · K rakip yapay zekâsı aç/kapat · G (YZ kapalıyken) rakibi savunmaya al · R yeni maç · T trambolin · F1 · Esc menü"
