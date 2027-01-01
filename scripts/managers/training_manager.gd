extends Node2D
## TrainingManager — Antrenman modu.
## Oyuncu bir kuklaya karşı sırayla dersleri yapar (data/training/*.tres).
## Her dersin bir hedefi vardır (ör. 3 güçlü vuruş); hedef dolunca ders tamamlanır.
##
## Hikâye bağlantısı (ileride): hikâyedeki "eğitim" bölümü bu sahneyi açar, istediği dersleri
## "lessons" listesine koyar ve lesson_completed / all_lessons_completed sinyallerini dinler.
## Tamamlanan dersler user://progress.cfg dosyasına yazılır (load_completed() ile okunur).
##
## Tuşlar: N sonraki ders · B önceki ders · R dersi baştan al · T trambolin · F1 yardım · Esc menü

signal lesson_completed(lesson_id: String)
signal all_lessons_completed

const UiStyle := preload("res://scripts/ui/ui_style.gd")
const Achievements := preload("res://scripts/progression/achievements.gd")
const Campaign := preload("res://scripts/progression/campaign.gd")
const Trampoline := preload("res://scripts/physics/trampoline_system.gd")
const CharacterPhysics := preload("res://scripts/character/character_physics.gd")
const CombatSystem := preload("res://scripts/combat/combat_system.gd")
const EnemyAI := preload("res://scripts/ai/enemy_ai.gd")
const Lesson := preload("res://scripts/progression/training_lesson.gd")
const Overhead := preload("res://scripts/ui/fighter_overhead.gd")
const PauseMenu := preload("res://scripts/ui/pause_menu.gd")
const Tribes := preload("res://scripts/progression/tribes.gd")
const Equipment := preload("res://scripts/equipment/equipment.gd")
const ArenaBackdrop := preload("res://scripts/arena/arena_backdrop.gd")
const FighterStats := preload("res://scripts/equipment/fighter_stats.gd")
const Difficulty := preload("res://scripts/managers/difficulty.gd")

const PROGRESS_PATH := "user://progress.cfg"

## Sırayla yapılacak dersler.
@export var lessons: Array[Resource] = []
@export var start_index: int = 0
## Kombo: iki vuruş arasında en fazla bu kadar süre (sn) olursa seri devam eder.
@export var combo_window: float = 2.0

@onready var trampoline: Trampoline = $Arena/Trampoline
@onready var player: CharacterPhysics = $Player
@onready var dummy: CharacterPhysics = $Dummy
@onready var combat: CombatSystem = $CombatSystem
@onready var ai: EnemyAI = $Dummy/EnemyAI
@onready var feedback: Node = $HitFeedback

var index: int = 0
var progress: int = 0
var done: bool = false
var completed: Dictionary = {}

# İstatistikler
var last_speed: float = 0.0
var last_damage: float = 0.0
var best_speed: float = 0.0
var total_hits: int = 0
var combo: int = 0
var best_combo: int = 0
var _since_hit: float = 99.0
var _block_cooldown: float = 0.0

var _default_block_chance: float = 0.55
var _lesson_label: Label
var _desc_label: Label
var _progress_label: Label
var _stats_label: Label
var _help_label: Label
var _banner: Label
var _banner_time: float = 0.0
## Ders geçilince bu kadar sonra kendiliğinden sonraki derse geçilir (gerçek sn; Efecan isteği).
const AUTO_NEXT_DELAY := 2.5
var _auto_next: float = -1.0


static func load_completed() -> Dictionary:
	var cfg := ConfigFile.new()
	var out: Dictionary = {}
	if cfg.load(PROGRESS_PATH) == OK and cfg.has_section("training"):
		for k in cfg.get_section_keys("training"):
			out[k] = bool(cfg.get_value("training", k, false))
	return out


func _ready() -> void:
	if get_node_or_null("/root/Sfx"):
		get_node("/root/Sfx").call("play_music", "bozkir")
	# Kukla nötr kalır.
	FighterStats.apply(player, Tribes.get_selected(), Equipment.get_equipped_items(), Equipment.get_tamga_count())
	Difficulty.apply_to_player_sword(player.get("sword"))
	ArenaBackdrop.attach(get_node_or_null("Arena"), "oba")  # antrenman: obanın gece talim yeri
	if player.sword and Campaign.is_active():
		player.sword.set("tamga_marks", Campaign.get_beaten())  # kazanılan tamgalar Pusat'ta parlar
	player.surface_y = trampoline.get_surface_y()
	dummy.surface_y = trampoline.get_surface_y()
	_default_block_chance = ai.block_chance
	completed = load_completed()

	combat.hit_landed.connect(_on_hit)
	combat.clash.connect(_on_clash)
	combat.clean_hit.connect(func(a: Node2D, _t: Node2D, p: Vector2, strong: bool) -> void:
		feedback.call("on_clean_hit", p, strong, a == player))
	combat.guard_event.connect(func(kind: String, _a: Node2D, d: Node2D, p: Vector2) -> void:
		feedback.call("on_guard_event", kind, p)
		# Savunmaya gelen vuruş artık hit_landed vermez: savunma dersi buradan sayar.
		if d == player and (kind == "block" or kind == "parry"):
			_count_block())
	combat.knockdown_scored.connect(_on_knockdown)
	combat.point_scored.connect(_on_point)

	for f in [player, dummy]:
		var oh := Overhead.new()
		oh.fighter = f
		oh.show_poise = combat.uses_poise()
		oh.tag = "SEN" if f == player else "Kukla"
		oh.tag_color = Color(1.0, 0.85, 0.3) if f == player else Color(0.8, 0.8, 0.85)
		oh.tag_arrow = f == player
		add_child(oh)

	var pause := PauseMenu.new()
	pause.title_text = "ANTRENMAN"
	pause.alt_scene_path = "res://scenes/main/match.tscn"
	pause.alt_scene_label = "Maça geç"
	if Campaign.from_map:
		# Destan haritasından gelindi: geri haritaya dönülür, kavim değiştirilemez.
		pause.alt_scene_path = Campaign.MAP_SCENE
		pause.alt_scene_label = "Turnuva haritasına dön"
		pause.tribe_scene_path = ""
	add_child(pause)
	pause.restart_requested.connect(_restart_lesson)

	_build_ui()
	_start_lesson(clampi(start_index, 0, maxi(lessons.size() - 1, 0)))


func get_lesson() -> Lesson:
	if index < 0 or index >= lessons.size():
		return null
	return lessons[index] as Lesson


func _start_lesson(i: int) -> void:
	_auto_next = -1.0
	index = i
	progress = 0
	done = false
	combo = 0
	_banner_time = 0.0
	var l := get_lesson()
	if l == null:
		return
	ai.enabled = l.dummy == Lesson.Dummy.ATTACK or l.dummy == Lesson.Dummy.FULL_AI
	ai.block_chance = 0.0 if l.dummy == Lesson.Dummy.ATTACK else _default_block_chance
	ai.reaction_time = l.dummy_reaction_time
	dummy.guard_held = false
	_show_banner(l.title, Color.WHITE, 1.6)


func _restart_lesson() -> void:
	player.request_reset()
	dummy.request_reset()
	combat.restart_match()
	_start_lesson(index)


func _on_hit(attacker: Node2D, target: Node2D, damage: float, point: Vector2, speed: float) -> void:
	feedback.call("on_hit", target, speed, point)
	var l := get_lesson()
	if attacker == player and target == dummy:
		last_speed = speed
		last_damage = damage
		best_speed = maxf(best_speed, speed)
		total_hits += 1
		combo = combo + 1 if _since_hit <= combo_window else 1
		best_combo = maxi(best_combo, combo)
		_since_hit = 0.0
		if l and speed >= l.min_speed:
			if l.goal == Lesson.Goal.HITS:
				_add_progress()
			elif l.goal == Lesson.Goal.AIR_HITS and not player.is_grounded:
				_add_progress()
	elif attacker == dummy and target == player:
		if player.guard_held:
			_count_block()
		else:
			combo = 0


func _on_clash(point: Vector2, speed: float) -> void:
	feedback.call("on_clash", point, speed)
	# Kılıç kılıca: oyuncu savunmadayken kuklanın savuruşu karşılandıysa bu bir savunmadır.
	var dsword: Node = dummy.sword
	if player.guard_held and dsword and dsword.has_method("is_swinging") and dsword.call("is_swinging"):
		_count_block()


func _count_block() -> void:
	if _block_cooldown > 0.0:
		return
	_block_cooldown = 0.4
	var l := get_lesson()
	if l and l.goal == Lesson.Goal.BLOCKS:
		_add_progress()


func _on_knockdown(attacker: Node2D, _target: Node2D) -> void:
	feedback.call("slowmo", 0.3, 1.8)
	_sfx("knockdown", 0.0, 1.0)
	var l := get_lesson()
	if attacker == player and l and l.goal == Lesson.Goal.KNOCKDOWNS:
		_add_progress()


func _on_point(attacker: Node2D, _target: Node2D, points: int, strong: bool) -> void:
	if attacker != player:
		return
	if strong:
		feedback.call("slowmo", 0.3, 1.05)
	var l := get_lesson()
	if l and l.goal == Lesson.Goal.POINTS:
		_add_progress(points)


func _add_progress(amount: int = 1) -> void:
	var l := get_lesson()
	if l == null or done or l.goal == Lesson.Goal.FREE:
		return
	progress += amount
	_sfx("beep", -6.0, 1.0 + 0.08 * progress)
	if progress >= l.goal_value:
		_complete()


func _complete() -> void:
	var l := get_lesson()
	done = true
	completed[l.id] = true
	_save()
	_sfx("go", 0.0, 1.0)
	var all_done: bool = _all_goal_lessons_done()
	var next_hint: String = "Sonraki derse geçiliyor..." if index < lessons.size() - 1 else "Son ders"
	if index < lessons.size() - 1:
		_auto_next = AUTO_NEXT_DELAY
	_show_banner("TAMAMLANDI!\n%s" % ("Tüm dersleri geçtin!" if all_done else next_hint),
		Color(1.0, 0.85, 0.3), 3.0)
	lesson_completed.emit(l.id)
	if all_done:
		all_lessons_completed.emit()
		Achievements.unlock("usta_ogrencisi")


func _all_goal_lessons_done() -> bool:
	for r in lessons:
		var l := r as Lesson
		if l and l.goal != Lesson.Goal.FREE and not completed.get(l.id, false):
			return false
	return true


func _save() -> void:
	var cfg := ConfigFile.new()
	cfg.load(PROGRESS_PATH)  # Varsa diğer bölümleri koru.
	for k in completed:
		cfg.set_value("training", k, completed[k])
	cfg.save(PROGRESS_PATH)
	(load("res://scripts/progression/campaign.gd") as GDScript).call("_invalidate")  # Campaign'ın kare önbelleği


func _unhandled_input(event: InputEvent) -> void:
	var key := event as InputEventKey
	if key == null or not key.pressed or key.echo:
		return
	match key.physical_keycode:
		KEY_N:
			if index < lessons.size() - 1:
				_start_lesson(index + 1)
		KEY_B:
			if index > 0:
				_start_lesson(index - 1)
		KEY_R:
			_restart_lesson()
		KEY_T:
			trampoline.toggle_mode()
		KEY_F1:
			_help_label.visible = not _help_label.visible


func _process(delta: float) -> void:
	var real_delta: float = delta / maxf(Engine.time_scale, 0.001)
	_since_hit += delta
	_block_cooldown = maxf(_block_cooldown - delta, 0.0)

	var l := get_lesson()
	# Savunan kukla: yapay zekâ kapalı, hep savunmada ve oyuncuya dönük.
	if l and not ai.enabled:
		dummy.guard_held = l.dummy == Lesson.Dummy.GUARD
		dummy.aim_point = player.global_position

	if l:
		_lesson_label.text = tr("Ders %d / %d  ·  %s%s") % [index + 1, lessons.size(), tr(l.title),
			"  " + tr("(geçildi)") if completed.get(l.id, false) else ""]
		_desc_label.text = tr(l.description)
		if l.goal == Lesson.Goal.FREE:
			_progress_label.text = ""
		else:
			_progress_label.text = "%s:  %d / %d" % [_goal_name(l), mini(progress, l.goal_value), l.goal_value]
			_progress_label.modulate = Color(1.0, 0.85, 0.3) if done else Color.WHITE

	_stats_label.text = tr("Son vuruş hızı: %d%s\nPuanın: %d\nEn hızlı vuruş: %d\nToplam vuruş: %d\nSeri: %d  (en iyi %d)") % [
		roundi(last_speed), "  " + tr("(GÜÇLÜ)") if last_speed >= combat.strong_hit_speed else "", combat.get_score(player), roundi(best_speed), total_hits, combo, best_combo]

	_banner_time = maxf(_banner_time - real_delta, 0.0)
	if _auto_next > 0.0:
		_auto_next -= real_delta
		if _auto_next <= 0.0 and index < lessons.size() - 1:
			_start_lesson(index + 1)
	_banner.visible = _banner_time > 0.0
	_banner.modulate.a = clampf(_banner_time / 0.4, 0.0, 1.0)


func _goal_name(l: Lesson) -> String:
	match l.goal:
		Lesson.Goal.HITS:
			return tr("Güçlü vuruş") if l.min_speed > 0.0 else tr("Vuruş")
		Lesson.Goal.KNOCKDOWNS:
			return tr("Yere yıkma")
		Lesson.Goal.BLOCKS:
			return tr("Karşılanan saldırı")
		Lesson.Goal.AIR_HITS:
			return tr("Havadan vuruş")
		Lesson.Goal.POINTS:
			return tr("Puan")
	return ""


func _show_banner(text: String, color: Color, time: float) -> void:
	_banner.text = text
	_banner.add_theme_color_override("font_color", color)
	_banner_time = time
	_banner.scale = Vector2.ONE * 1.5
	var tw := create_tween()
	tw.set_ignore_time_scale(true)
	tw.tween_property(_banner, "scale", Vector2.ONE, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _build_ui() -> void:
	var ui := $UI
	_lesson_label = _label(ui, Vector2(180, 30), Vector2(1000, 44), 30)
	_desc_label = _label(ui, Vector2(180, 80), Vector2(1000, 70), 20)
	_progress_label = _label(ui, Vector2(180, 160), Vector2(800, 50), 36)
	_stats_label = _label(ui, Vector2(1340, 30), Vector2(400, 200), 20)
	_stats_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_help_label = _label(ui, Vector2(180, 1000), Vector2(1560, 40), 18)
	_help_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_help_label.text = tr("A/D yürü · W zıpla · S dalış (havada) · Boşluk/Sol tık vur (basılı tut: güç) · Sağ tık/Shift savunma · E boy hareketi · N sonraki ders · B önceki · R baştan · T trambolin · F1 · Esc menü")
	_banner = _label(ui, Vector2(460, 330), Vector2(1000, 260), 72)
	UiStyle.banner(_banner, 60, 1300.0)


func _label(parent: Node, pos: Vector2, size: Vector2, font_size: int) -> Label:
	var lb := Label.new()
	lb.position = pos
	lb.size = size
	lb.add_theme_font_size_override("font_size", font_size)
	UiStyle.outline(lb)
	parent.add_child(lb)
	return lb


func _sfx(sound: String, volume_db: float, pitch: float) -> void:
	var sfx: Node = get_node_or_null("/root/Sfx")
	if sfx:
		sfx.call("play", sound, volume_db, pitch)
