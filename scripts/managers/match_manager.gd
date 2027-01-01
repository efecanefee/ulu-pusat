extends Node2D
## MatchManager (GDD §9.2) — Aşama 4: oyuncu ve rakip arasında tek karşılaşma.
## Rakibi EnemyAI yönetir (Aşama 5). K ile yapay zekâ kapatılırsa rakip hareketsiz durur
## ve G ile savunmaya geçirilebilir (alıştırma için).
## Puanlama ve kazanma CombatSystem'dedir; bu dosya arayüzü ve tuşları yönetir.
## Maç akışı: "3-2-1 BAŞLA!" geri sayımı (bu sırada kimse hareket edemez), düşürmede kısa
## ağır çekim ve skor animasyonu. Esc duraklatma menüsünü açar.

const FighterSprites := preload("res://scripts/character/fighter_sprites.gd")
const UiStyle := preload("res://scripts/ui/ui_style.gd")
const Achievements := preload("res://scripts/progression/achievements.gd")
const Trampoline := preload("res://scripts/physics/trampoline_system.gd")
const CharacterPhysics := preload("res://scripts/character/character_physics.gd")
const CombatSystem := preload("res://scripts/combat/combat_system.gd")
const EnemyAI := preload("res://scripts/ai/enemy_ai.gd")
const Overhead := preload("res://scripts/ui/fighter_overhead.gd")
const PauseMenu := preload("res://scripts/ui/pause_menu.gd")
const Tribes := preload("res://scripts/progression/tribes.gd")
const Equipment := preload("res://scripts/equipment/equipment.gd")
const FighterStats := preload("res://scripts/equipment/fighter_stats.gd")
const Campaign := preload("res://scripts/progression/campaign.gd")
const TribeData := preload("res://scripts/progression/tribe_data.gd")
const ArenaBackdrop := preload("res://scripts/arena/arena_backdrop.gd")
const ArenaLayout := preload("res://scripts/arena/arena_layout.gd")
const ChampionPower := preload("res://scripts/ai/champion_power.gd")
const ScoreHud := preload("res://scripts/ui/score_hud.gd")
const RoadTrip := preload("res://scripts/progression/road_trip.gd")
const ResultPanel := preload("res://scripts/ui/result_panel.gd")
const Difficulty := preload("res://scripts/managers/difficulty.gd")
const TribeRules := preload("res://scripts/combat/tribe_rules.gd")
const TribeMove := preload("res://scripts/combat/tribe_move.gd")
const MoveSigns := preload("res://scripts/combat/move_signs.gd")
const MatchTalk := preload("res://scripts/progression/match_talk.gd")
const TalkBox := preload("res://scripts/ui/talk_box.gd")
const TribeChoices := preload("res://scripts/progression/tribe_choices.gd")

## Geri sayım her sayı için kaç saniye sürsün.
@export var countdown_step: float = 0.7
## Düşürmede ağır çekim: hız ve gerçek süre (sn).
@export var knockdown_slowmo_scale: float = 0.3
@export var knockdown_slowmo_time: float = 1.8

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
# Destan (Aşama 8)
var _campaign: bool = false
var _cm: Dictionary = {}
var _talk: Dictionary = {}
var _mid_said: bool = false
## İkinci evrede şampiyonun yapay zekâ seviyesine eklenen pay.
const RAGE_LEVEL_BONUS := 0.35
## Okuma sözleri (boylara özel sözler gelene kadar ortak sözler; match_talk'ta "read_<tür>" varsa o söylenir).
const READ_LINES := {
	"air": "Havadan geleceğini biliyordum!",
	"charged": "O ağır vuruşu ta uzaktan gördüm.",
	"move": "Aynı oyunu bir daha mı deneyeceksin?",
	"ground": "Hep aynı yerden vuruyorsun.",
	"feint": "Sahte hamleni artık yemem!",
}
## Maç öncesi atışma: sırayla okunur, bir tuşla geçilir; bitince geri sayım başlar.
var _pretalk: Array = []          # [ad, söz, renk]
var _pretalk_left: float = 0.0
var _pretalk_done: bool = false
## Raunt düzeni (Campaign.ROUNDS_TO_WIN): raunt bitince skor sıfırlanır; maç, 2 raunt alanındır.
var _rounds_on: bool = false
var _round_no: int = 1
var _round_wins: Dictionary = {}     # dövüşçü -> kazandığı raunt
var _match_pts: Dictionary = {}      # dövüşçü -> önceki rauntlarda topladığı puan
var _round_label: Label
var _between_rounds: bool = false
## Şampiyonun ikinci evresi: oyuncu öne geçince bir kez öfkelenir, daha sert dövüşür.
var _raged: bool = false
var _enemy_overhead: Node
var _choice_pending: bool = false
## Maç boyunca oyuncunun en çok kaç puan geride kaldığı ("Son Nefeste" başarımı için).
var _max_deficit: int = 0
var _won: bool = false
var _lost: bool = false
var _win_result: Dictionary = {}
var _announce_label: Label
var _result: Control
## Kurallar/tuşlar yazısı maç başında birkaç saniye görünür, sonra kaybolur; F1 ile geri gelir.
const INFO_SHOW_TIME := 7.0
var _info_left: float = INFO_SHOW_TIME
var _info_manual: bool = false
## Kervan töresi (süreli maç): kalan oyun süresi (sn); -1 = süre yok.
var _rule_time_left: float = -1.0
var _timer_label: Label
var _phase2: bool = false
## Finalde 2. evre (kara duman) oyuncu bu puana ulaşınca başlar.
const PHASE2_POINTS := 15
var _power: Node2D
var _arrow_timer: float = -1.0
var _stun_left: float = 0.0
var _smoke: CPUParticles2D


func _ready() -> void:
	# Kavimler: oyuncu seçtiğini, rakip başka bir boydan rastgele birini alır.
	_campaign = Campaign.in_match and Campaign.is_active() and not Campaign.is_finished()
	var mine := Tribes.get_selected()
	var theirs := _free_rival(mine.id)
	var their_items: Array = []
	if _campaign:
		_cm = Campaign.current_match()
		mine = Tribes.get_by_id(Campaign.player_tribe_id())
		if _cm["kind"] == "final":
			theirs = _kara_tolun()
			# "Güçlü olması daha iyi yapay zekâ ve ekipmanla sağlanır" (hikâye §8): ağır zırh + ağır kabza.
			their_items = [Equipment.get_by_id("hun_pullu_zirh"), Equipment.get_by_id("karluk_agir_kabza")]
		else:
			theirs = Tribes.get_by_id(str(_cm["tribe_id"]))
			# Boy şampiyonu kendi boyunun teçhizatını giyer (yenince oyuncuya geçen teçhizat).
			if _cm["kind"] == "champion":
				their_items = Equipment.items_of_tribe(theirs.id)
	elif Difficulty.level() >= 2:
		# Zor serbest maç: rakip kendi boyunun teçhizatını giyer.
		their_items = Equipment.items_of_tribe(theirs.id)
	FighterStats.apply(player, mine, Equipment.get_equipped_items(), Equipment.get_tamga_count())
	FighterStats.apply(enemy, theirs, their_items)
	# Arena görünümü: Destan'da turnuvanın boyu (finalde Kut Arenası), serbest maçta rakibin boyu.
	var arena_theme: String = _free_arena(theirs.id)
	if _campaign:
		arena_theme = "kut" if _cm["kind"] == "final" else str(_cm["tribe_id"])
	ArenaBackdrop.attach(get_node_or_null("Arena"), arena_theme)
	ArenaLayout.attach(get_node_or_null("Arena"), arena_theme)
	# Boy töresi: arenanın boyunun puan kuralı (finalde yok).
	if arena_theme != "kut":
		combat.rule = TribeRules.for_tribe(arena_theme)
	combat.rule_bonus.connect(func(_f: Node2D, text: String) -> void:
		_announce = tr(text)
		_announce_time = 1.4)
	if get_node_or_null("/root/Sfx"):
		get_node("/root/Sfx").call("play_music", "kut" if arena_theme == "kut" else "savas")
	# Aynı boydan rakip birebir aynı görünmesin: koyu ton + gümüş süsler. Destan'da her rakibin
	# adından gelen küçük bir renk farkı da olur (öncüler birbirinden ayrılsın).
	var seed_text: String = str(_cm.get("name", "")) if _campaign else ""
	if theirs.id == mine.id or seed_text != "":
		_rival_look(enemy, seed_text, theirs.id == mine.id)
	# Saç ve sakal: Kayra örgülü; rakipler adına göre farklı; kadınlar uzun saçlı; Kara Tolun ak saçlı, sakallı.
	_set_hair(player, 3, Color(0.1, 0.07, 0.05), 0)
	if _campaign and _cm["kind"] == "final":
		_set_hair(enemy, 2, Color(0.78, 0.78, 0.76), 2)
		_kara_tolun_body()
	else:
		var who: String = str(_cm.get("name", "")) if _campaign else "%s%d" % [theirs.id, randi()]
		_person_look(enemy, who)
		# Boyalı görünüş: kadın savaşçının kendi resim seti varsa onu giyer (Karluk: Aybike, Bilgesu).
		if Campaign.FEMALE_NAMES.has(who) and not FighterSprites.get_set(theirs.id + "_kadin").is_empty():
			enemy.call("set_sprite_set", theirs.id + "_kadin", enemy.get("sprite_tint"))
	player.display_name = ("Kayra (%s)" if _campaign else tr("Sen (%s)")) % tr(mine.display_name)
	enemy.display_name = tr(theirs.display_name)
	if _campaign:
		enemy.display_name = str(_cm["name"]) if _cm["kind"] == "final" else "%s (%s)" % [_cm["name"], tr(theirs.display_name)]
		combat.knockdowns_to_win = int(_cm["points"])
		_rounds_on = int(_cm.get("rounds", 0)) > 0
	else:
		_rounds_on = true
		combat.knockdowns_to_win = Campaign.FREE_ROUND_POINTS
	_round_wins = {player: 0, enemy: 0}
	_match_pts = {player: 0, enemy: 0}
	_apply_ai()
	if _campaign:
		TribeChoices.apply_fighters.call_deferred(player, enemy)  # Dövüş sistemi kaydından sonra. Boy seçimlerinin küçük etkileri (tribe_choices.gd).
	# Sahte hamle: kılıcın üstünde kısa yazı.
	for f in [player, enemy]:
		var sw: Object = f.get("sword")
		if sw and sw.has_signal("feinted"):
			sw.connect("feinted", func() -> void:
				if is_instance_valid(f):
					feedback.call("_float_text", f.global_position + Vector2(0, -150), tr("SAHTE HAMLE"), Color(0.85, 0.9, 1.0), 28))
	# Rakip, oyuncunun tekrar ettiği saldırıyı okuyunca söyler (enemy_ai.gd "okuma").
	if ai.has_signal("read_player"):
		ai.connect("read_player", _on_ai_read)
	# Huy açığı: şampiyon soluklanınca üstünde kısa yazı (vurma anı).
	if ai.has_signal("habit_opening"):
		ai.connect("habit_opening", func() -> void:
			if is_instance_valid(enemy):
				feedback.call("_float_text", enemy.global_position + Vector2(0, -150), tr("AÇIK!"), Color(1.0, 0.85, 0.35), 30))
	Difficulty.apply_to_player_sword(player.get("sword"))
	player.surface_y = trampoline.get_surface_y()
	enemy.surface_y = trampoline.get_surface_y()
	combat.hit_landed.connect(func(_a: Node2D, t: Node2D, _d: float, p: Vector2, s: float) -> void:
		feedback.call("on_hit", t, s, p))
	combat.clash.connect(func(p: Vector2, s: float) -> void: feedback.call("on_clash", p, s))
	combat.clean_hit.connect(func(a: Node2D, _t: Node2D, p: Vector2, strong: bool) -> void:
		feedback.call("on_clean_hit", p, strong, a == player))
	combat.guard_event.connect(func(kind: String, _a: Node2D, _d: Node2D, p: Vector2) -> void:
		feedback.call("on_guard_event", kind, p))
	combat.knockdown_scored.connect(_on_knockdown)
	combat.point_scored.connect(_on_point)
	combat.point_scored.connect(_on_talk_point)
	combat.match_over.connect(_on_match_over)
	result_label.visible = false
	# Okunurluk: boyalı arka plan üstünde koyu konturlu yazılar; sonuç yazısı ortada, panelli, satır kaydırmalı.
	UiStyle.banner(result_label, 54)
	# Duyurular (kara duman, Umay'ın oku...) puan çubuklarının altında ayrı satırda.
	_announce_label = Label.new()
	_announce_label.position = Vector2(360.0, 112.0)
	_announce_label.size = Vector2(1200.0, 60.0)
	_announce_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_announce_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_announce_label.add_theme_font_size_override("font_size", 30)
	_announce_label.add_theme_color_override("font_color", Color(1.0, 0.82, 0.45))
	score_label.get_parent().add_child(_announce_label)
	UiStyle.outline(_announce_label)
	# İsimler çubukların üstünde, tamga madalyonlarının iç yanında.
	player_label.position = Vector2(320.0, 30.0)
	player_label.size = Vector2(540.0, 36.0)
	player_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	enemy_label.position = Vector2(1060.0, 30.0)
	enemy_label.size = Vector2(540.0, 36.0)
	enemy_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	# Boy renginde, tamgalı puan çubukları.
	var hud: Control = ScoreHud.new()
	hud.set("left", player)
	hud.set("right", enemy)
	hud.set("combat", combat)
	score_label.get_parent().add_child(hud)
	score_label.get_parent().move_child(hud, 0)
	# Kazanılan tamgalar: puan çubuğunun altında ve Pusat'ın bıçağında görünür.
	var beaten: Array = Campaign.get_beaten() if Campaign.is_active() else []
	hud.set("tamgas", beaten)
	if player.sword:
		player.sword.set("tamga_marks", beaten)
	for lb in [player_label, enemy_label, score_label, info_label]:
		UiStyle.outline(lb)
	# Kurallar ve tuşlar: ekranın altında, davulun koyu tahtası üstünde (duyurularla çakışmaz).
	info_label.position = Vector2(160.0, 984.0)
	info_label.size = Vector2(1600.0, 80.0)
	info_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	info_label.add_theme_font_size_override("font_size", 19)
	info_label.add_theme_constant_override("line_spacing", 2)
	# Skor: tamga madalyonları arasındaki koyu levhanın üstünde, büyük.
	score_label.position = Vector2(810.0, 40.0)
	score_label.size = Vector2(300.0, 70.0)
	score_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	score_label.add_theme_font_size_override("font_size", 44)
	score_label.add_theme_color_override("font_color", Color(1.0, 0.93, 0.78))
	# Raunt: skor levhasının altında "RAUNT 2" ve iki yanda kazanılan rauntlar (●).
	_round_label = Label.new()
	_round_label.position = Vector2(660.0, 104.0)
	_round_label.size = Vector2(600.0, 34.0)
	_round_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_round_label.add_theme_font_size_override("font_size", 22)
	_round_label.add_theme_color_override("font_color", Color(0.98, 0.86, 0.55))
	UiStyle.outline(_round_label, 6)
	_round_label.visible = _rounds_on
	score_label.get_parent().add_child(_round_label)
	if _rounds_on:
		_announce_label.position.y = 140.0
	# Maç sonu penceresi (tıklanır düğmeli).
	_result = ResultPanel.new()
	$UI.add_child(_result)

	for f in [player, enemy]:
		var oh := Overhead.new()
		oh.fighter = f
		# Denge çubuğu: puanlı maçta savunma dengesini gösterir (savunmada erir).
		oh.show_poise = combat.uses_poise() or combat.guard_drain_enabled
		if f == player:
			oh.tag = "SEN"
			oh.tag_color = Color(1.0, 0.85, 0.3)
			oh.tag_arrow = true
		else:
			oh.tag = str(_cm["name"]) if _campaign else theirs.display_name
			oh.tag_color = Color(1.0, 0.55, 0.45)
			_enemy_overhead = oh
		add_child(oh)
	MoveSigns.attach(self, enemy, player)     # 3D köyde öğrenilen hareketin işaretleri
	_ensure_power()
	player_bar.visible = combat.uses_poise()
	enemy_bar.visible = combat.uses_poise()

	_pause = PauseMenu.new()
	_pause.alt_scene_path = "res://scenes/main/training.tscn"
	_pause.alt_scene_label = "Antrenman moduna geç"
	if _campaign:
		_pause.alt_scene_path = Campaign.MAP_SCENE
		_pause.alt_scene_label = "Turnuva haritası"
		_pause.tribe_scene_path = ""
		_pause.equipment_scene_path = ""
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


## Serbest maçta rakip ve arena. Sığınak baskınındaki reis düellosu (hideout_duel.gd) bunları değiştirir.
func _free_rival(mine_id: String) -> TribeData:
	return Tribes.random_opponent(mine_id)


func _free_arena(rival_id: String) -> String:
	return rival_id


func _on_knockdown(attacker: Node2D, _target: Node2D) -> void:
	_announce = tr("DÜŞÜRDÜ! %s +1") % str(attacker.get("display_name"))
	_announce_time = 1.5
	_sfx("knockdown", 0.0, 1.0)
	feedback.call("slowmo", knockdown_slowmo_scale, knockdown_slowmo_time)
	_pop(score_label, 1.5, Color(1.0, 0.85, 0.3))


## Her puanda: duyuru ve skor animasyonu. Güçlü vuruşta kısa ağır çekim.
func _on_point(attacker: Node2D, _target: Node2D, points: int, strong: bool) -> void:
	if attacker == player:
		Achievements.add_stat("points_scored", points)
		if strong:
			Achievements.add_stat("strong_hits")
	_max_deficit = maxi(_max_deficit, _total(enemy) - _total(player))
	_maybe_rage()
	if combat.uses_poise():
		return  # Eski biçimde duyuruyu _on_knockdown yapar.
	var who: String = str(attacker.get("display_name"))
	if strong:
		_announce = tr("GÜÇLÜ VURUŞ! %s +%d") % [who, points]
		# Ağır çekim hit_feedback.on_clean_hit'te (vuranın kim olduğuna göre).
		_pop(score_label, 1.6, Color(1.0, 0.6, 0.2))
	else:
		_announce = tr("Temiz vuruş: %s +%d") % [who, points]
		_sfx("beep", -8.0, 1.3)
		_pop(score_label, 1.25, Color(1.0, 0.9, 0.5))
	_announce_time = 1.2


func _on_match_over(winner: Node2D) -> void:
	ai.enabled = false
	if _rounds_on:
		_round_wins[winner] = int(_round_wins.get(winner, 0)) + 1
		if int(_round_wins[winner]) < Campaign.ROUNDS_TO_WIN:
			_end_round(winner)
			return
	result_label.visible = true
	_record_match_stats(winner == player)
	if _campaign:
		_campaign_over(winner == player)
		return
	result_label.visible = false
	var score := _score_text()
	var title: String = tr("KAZANDIN!") if winner == player else tr("%s KAZANDI") % str(winner.get("display_name"))
	_result.call("show_result", title, winner == player, [], score, [
		[tr("Yeni maç  (R)"), _restart],
		[tr("Ana menü"), func() -> void:
			Engine.time_scale = 1.0
			get_tree().change_scene_to_file("res://scenes/main/main_menu.tscn")],
	])


func _unhandled_input(event: InputEvent) -> void:
	# Maç öncesi konuşma: tuş, tık ya da kol düğmesi sıradaki söze geçer (Esc menü için kalır).
	if _pretalk_left > 0.0 and event.is_pressed() and not event.is_echo() and not Campaign.input_blocked():
		var esc := event is InputEventKey and (event as InputEventKey).physical_keycode == KEY_ESCAPE
		if not esc and (event is InputEventKey or event is InputEventMouseButton or event is InputEventJoypadButton):
			_skip_pretalk_line()
			get_viewport().set_input_as_handled()
			return
	var key := event as InputEventKey
	if key == null or not key.pressed or key.echo:
		return
	if Campaign.input_blocked():
		return
	if _campaign:
		_campaign_input(key)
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
			_toggle_info()


func _record_match_stats(player_won: bool) -> void:
	Achievements.add_stat("matches_played")
	if not player_won:
		return
	Achievements.add_stat("matches_won")
	if combat.get_score(enemy) + int(_match_pts.get(enemy, 0)) == 0:
		Achievements.add_stat("flawless_wins")
		Achievements.unlock("kusursuz")
	if _max_deficit >= 10:
		Achievements.unlock("son_nefes")
	if not _campaign:
		Achievements.record_tribe_win(str(player.get("tribe_id")))


## Şampiyon ve final maçlarında rakibin özel gücü (maç başından itibaren).
func _ensure_power() -> void:
	if _campaign and _cm["kind"] in ["champion", "final"] and _power == null:
		var pk: String = "kara_tolun" if _cm["kind"] == "final" else str(_cm["tribe_id"])
		_power = ChampionPower.attach(self, pk, enemy, player, combat, feedback)
		enemy.set_meta("power", _power)
	if _campaign and _cm["kind"] == "final":
		# Ulu Zırh: hafif vuruşlar Kara Tolun'a puan getirmez (güç biriktirilmiş, çok hızlı ya da sersemken vuruş sayılır).
		enemy.set_meta("ulu_zirh", true)


func _restart() -> void:
	if _campaign and _won:
		return  # Kazanılan Destan maçı tekrar oynanmaz (ilerleme kaydedildi).
	_ensure_power()
	player.request_reset()
	enemy.request_reset()
	combat.restart_match()
	_round_no = 1
	_ahead_said = false
	_round_wins = {player: 0, enemy: 0}
	_match_pts = {player: 0, enemy: 0}
	_between_rounds = false
	_set_rage(false)
	for f in [player, enemy]:
		if f.has_meta("gear"):
			f.get_meta("gear").call("reset")
		if f.has_meta("tribe_move"):
			f.get_meta("tribe_move").call("reset")
	ai.enabled = true
	_manual_guard = false
	result_label.visible = false
	_result.call("hide_result")
	if _campaign:
		_reset_final()
	_announce_time = 0.0
	_max_deficit = 0
	_start_countdown()


func _start_countdown() -> void:
	# Destan: önce iki taraf sırayla konuşur (yalnızca maçın ilk açılışında), sonra geri sayım.
	if _campaign and not _pretalk_done:
		_pretalk_done = true
		_build_pretalk()
		if not _pretalk.is_empty():
			_set_locked(true)
			_countdown_left = 0.0
			_next_pretalk()
			return
	_countdown_left = countdown_step * 3.0
	_countdown_shown = -1
	_set_locked(true)
	# Töre maç başında duyurulur.
	if combat.rule != "":
		_announce = "%s: %s" % [tr(TribeRules.title(combat.rule)), tr(TribeRules.text(combat.rule))]
		_announce_time = countdown_step * 3.0 + 2.5
	_rule_time_left = TribeRules.TIME_LIMIT if combat.rule == "timed" else -1.0
	_say_start()
	_show_move_cards()
	if _rule_time_left > 0.0 and _timer_label == null:
		_timer_label = Label.new()
		_timer_label.position = Vector2(860.0, 0.0)  # skor levhasının üstü (alttaki duyuru yazısıyla çakışmasın)
		_timer_label.size = Vector2(200.0, 36.0)
		_timer_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_timer_label.add_theme_font_size_override("font_size", 26)
		_timer_label.add_theme_color_override("font_color", Color(1.0, 0.9, 0.6))
		UiStyle.outline(_timer_label, 7)
		$UI.add_child(_timer_label)
	if _timer_label:
		_timer_label.visible = _rule_time_left > 0.0


## Maç başında iki küçük kart: iki tarafın boy hareketi (geri sayımla birlikte belirir, sonra söner).
var _move_cards: Array = []


func _show_move_cards() -> void:
	for c in _move_cards:
		if is_instance_valid(c):
			c.queue_free()
	_move_cards.clear()
	var sides := [[player, 70.0, HORIZONTAL_ALIGNMENT_LEFT], [enemy, 1450.0, HORIZONTAL_ALIGNMENT_RIGHT]]
	for sd in sides:
		var f: Node = sd[0]
		var k: String = TribeMove.kind_for(str(f.get("tribe_id")))
		if k == "":
			continue
		var acc: Color = f.get("accent_color") if f.get("accent_color") is Color else Color(1, 0.85, 0.5)
		var box := VBoxContainer.new()
		box.position = Vector2(float(sd[1]), 150.0)
		box.size = Vector2(400.0, 80.0)
		box.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var who := Label.new()
		who.text = UiStyle.upper(tr("Boy hareketi") + (" (E)" if f == player else ""))
		who.horizontal_alignment = sd[2]
		who.add_theme_font_size_override("font_size", 18)
		who.add_theme_color_override("font_color", Color(0.93, 0.86, 0.66))
		UiStyle.outline(who, 6)
		var nm := Label.new()
		nm.text = tr(TribeMove.move_name(k))
		nm.horizontal_alignment = sd[2]
		nm.add_theme_font_size_override("font_size", 34)
		nm.add_theme_color_override("font_color", acc.lightened(0.45))
		UiStyle.outline(nm, 8)
		box.add_child(who)
		box.add_child(nm)
		$UI.add_child(box)
		box.modulate.a = 0.0
		var tw := create_tween()
		tw.tween_property(box, "modulate:a", 1.0, 0.4)
		tw.tween_interval(countdown_step * 3.0 + 1.6)
		tw.tween_property(box, "modulate:a", 0.0, 0.8)
		tw.tween_callback(box.queue_free)
		_move_cards.append(box)


## Kervan töresi: süre işler; bitince önde olan kazanır, eşitse ilk puan kazanır.
func _update_rule_timer(delta: float) -> void:
	if _rule_time_left <= 0.0 or _countdown_left > 0.0 or combat.is_match_over():
		return
	_rule_time_left = maxf(_rule_time_left - delta, 0.0)
	if _timer_label:
		var s: int = ceili(_rule_time_left)
		_timer_label.text = "%d:%02d" % [s / 60, s % 60]
		_timer_label.modulate = Color(1.0, 0.5, 0.4) if s <= 10 else Color.WHITE
	if _rule_time_left <= 0.0:
		if not combat.end_by_time():
			_announce = tr("Süre bitti: ilk puanı alan kazanır!")
			_announce_time = 3.0
			if _timer_label:
				_timer_label.text = tr("ALTIN VURUŞ")


## Destan maç konuşmaları (match_talk.gd). Maç başı sözleri maçtan önce okunur;
## maç içindeki sözler ekran kenarında, konuşanın tarafında sabit kutuda durur.
func _say_start() -> void:
	_mid_said = false
	if not _campaign:
		return
	if _talk.is_empty():
		_talk = MatchTalk.lines_for(str(_cm.get("kind", "")), str(_cm.get("tribe_id", "")), str(_cm.get("name", "")))


func _build_pretalk() -> void:
	_pretalk.clear()
	_talk = MatchTalk.lines_for(str(_cm.get("kind", "")), str(_cm.get("tribe_id", "")), str(_cm.get("name", "")))
	if _talk.has("pre"):
		for ln in _talk["pre"]:
			var f: Node2D = player if str(ln[0]) == "kayra" else enemy
			if str(ln[1]) != "":
				_pretalk.append([_speaker(f), tr(str(ln[1])), _side_color(f)])
		_add_habit_line()
		return
	if _talk.has("start"):
		_pretalk.append([_speaker(enemy), tr(str(_talk["start"])), _side_color(enemy)])
	if _talk.has("kayra_start"):
		_pretalk.append([_speaker(player), tr(str(_talk["kayra_start"])), _side_color(player)])
	_add_habit_line()


## Şampiyon maçında konuşmanın sonunda huyu ve açığı yazılır (okunabilir dövüş).
func _add_habit_line() -> void:
	var tid: String = str(_cm.get("tribe_id", ""))
	if str(_cm.get("habit", "")) == "" or not Campaign.HABITS.has(tid):
		return
	var hb: Array = Campaign.HABITS[tid]
	_pretalk.append([tr("Huyu: %s") % tr(str(hb[1])), tr(str(hb[2])) + ". " + tr("Açığı: %s") % tr(str(hb[3])) + ".", Color(1.0, 0.82, 0.4)])


func _next_pretalk() -> void:
	if _pretalk.is_empty():
		var b: Node = $UI.get_node_or_null("TalkBox2")
		if b:
			b.call("hide_now")
		_pretalk_left = 0.0
		_start_countdown()
		return
	var ln: Array = _pretalk.pop_front()
	_pretalk_left = TalkBox.read_time(str(ln[1]))
	TalkBox.show_line($UI, 2, str(ln[0]), str(ln[1]), ln[2], _pretalk_left + 0.25, tr("Geçmek için bir tuşa bas"))


func _update_pretalk(real_delta: float) -> void:
	if _pretalk_left <= 0.0:
		return
	_pretalk_left -= real_delta
	if _pretalk_left <= 0.0:
		_next_pretalk()


func _skip_pretalk_line() -> void:
	if _pretalk_left > 0.0:
		_pretalk_left = 0.0
		_next_pretalk()


func _speaker(f: Node2D) -> String:
	if f == player:
		return "Kayra"
	return str(_cm.get("name", enemy.display_name)) if _campaign else str(enemy.display_name)


func _side_color(f: Node2D) -> Color:
	var c: Variant = f.get("accent_color")
	return c if c is Color else Color(1.0, 0.85, 0.5)


func _say_side(f: Node2D, msg: String) -> void:
	TalkBox.show_line($UI, 0 if f == player else 1, _speaker(f), msg, _side_color(f), TalkBox.read_time(msg))


## Maç içi sözler: önde/geride kalınca (rauntta bir kez), arada da vuruşlara karşılık (seyrek).
var _ahead_said: bool = false
var _talk_ms: int = -100000
const TALK_GAP_MS := 6500


func _on_talk_point(a: Node2D, _t: Node2D, _p: int, _s: bool) -> void:
	if combat.is_match_over() or _between_rounds:
		return
	if _talk.has("hit_given"):
		var now: int = Time.get_ticks_msec()
		var lead: int = combat.get_score(player) - combat.get_score(enemy)
		var line: String = ""
		if not _ahead_said and absi(lead) >= 3:
			_ahead_said = true
			line = str(_talk.get("you_ahead" if lead > 0 else "they_ahead", ""))
		elif now - _talk_ms > TALK_GAP_MS and randf() < 0.45:
			var pool: Array = _talk["hit_given"] if a == player else _talk.get("hit_taken", [])
			if not pool.is_empty():
				line = str(pool[randi() % pool.size()])
		if line != "":
			_talk_ms = now
			_say_side(enemy, tr(line))
		return
	if _mid_said or not _talk.has("mid"):
		return
	var half: int = int(ceil(combat.knockdowns_to_win * 0.5))
	if combat.get_score(player) >= half or combat.get_score(enemy) >= half:
		_mid_said = true
		_say_side(enemy, tr(str(_talk["mid"])))


func _say_end(player_won: bool) -> void:
	var k: String = "lose" if player_won else "win"
	if _talk.has(k):
		_say_side(enemy, tr(str(_talk[k])))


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
	_update_pretalk(delta / maxf(Engine.time_scale, 0.001))
	_update_countdown(delta / maxf(Engine.time_scale, 0.001))
	_update_rule_timer(delta)
	if _campaign and _cm.get("kind", "") == "final":
		_update_final(delta)
	# Yapay zekâ kapalıysa rakip yalnızca G ile savunur.
	if not ai.enabled and not combat.is_match_over():
		enemy.guard_held = _manual_guard
		enemy.aim_point = player.global_position

	player_bar.max_value = player.max_poise
	player_bar.value = player.poise
	enemy_bar.max_value = enemy.max_poise
	enemy_bar.value = enemy.poise
	player_label.text = "%s%s" % [player.display_name, "  — YERDE" if player.is_down() else ""]
	# Yapay zekâ durumu yalnızca F1 bilgi ekranı açıkken (geliştirici bilgisi).
	var ai_text: String = ""
	if info_label.visible and _info_manual and OS.is_debug_build():
		ai_text = "  (%s)" % (("YZ: " + ai.get_state_name()) if ai.enabled else "YZ kapalı")
	enemy_label.text = "%s%s%s" % [enemy.display_name, ai_text, "  — " + tr("YERDE") if enemy.is_down() else ""]

	score_label.text = "%d  —  %d" % [combat.get_score(player), combat.get_score(enemy)]
	if _rounds_on:
		var pw: int = int(_round_wins.get(player, 0))
		var ew: int = int(_round_wins.get(enemy, 0))
		_round_label.text = "%s   %s   %s" % ["●".repeat(pw) + "○".repeat(Campaign.ROUNDS_TO_WIN - pw),
			tr("RAUNT %d") % _round_no, "○".repeat(Campaign.ROUNDS_TO_WIN - ew) + "●".repeat(ew)]
	if _countdown_left <= 0.0 and _info_left > 0.0 and not _info_manual:
		_info_left -= delta / maxf(Engine.time_scale, 0.001)
		if _info_left <= 0.0:
			var tw := create_tween()
			tw.tween_property(info_label, "modulate:a", 0.0, 0.8)
			tw.tween_callback(func() -> void:
				if not _info_manual:
					info_label.visible = false)
	_announce_time = maxf(_announce_time - delta, 0.0)
	_announce_label.text = tr(_announce) if _announce_time > 0.0 else ""

	var rule: String = (tr("3 raunt · Raunt %d puan · Güçlü vuruş +2") if _rounds_on else tr("İlk %d puan kazanır · Güçlü vuruş +2")) \
		if not combat.uses_poise() else tr("İlk %d düşürme kazanır · Vuruşlar denge çubuğunu azaltır, bitince rakip yere yığılır")
	if combat.rule != "":
		rule += " · %s: %s" % [tr(TribeRules.title(combat.rule)), tr(TribeRules.text(combat.rule))]
	rule += "\n"
	var keys: String = tr("Saldırı: Sol tık/Boşluk · Savunma: Sağ tık/Shift") + " · " + tr("Sahte hamle: savururken savun") + " · " + tr("Alçak kaçış: yerde S") + " · " + _move_hint() + " · " + tr("F1 bilgi · Esc menü")
	if _campaign:
		info_label.text = "%s · %s\n" % [_cm["title"], _cm["name"]] + rule % combat.knockdowns_to_win + keys
		return
	# Deneme tuşları (K, G, T) yalnızca geliştirme sürümünde yazılır.
	if OS.is_debug_build():
		keys += " · K/G/T"
	info_label.text = rule % combat.knockdowns_to_win + keys


## "Boy hareketi: E (Kurt Adımı)" — oyuncunun boyunun hareketi.
func _move_hint() -> String:
	var k: String = TribeMove.kind_for(str(player.get("tribe_id")))
	if k == "":
		return tr("Boy hareketi: E")
	return tr("Boy hareketi: E") + " (" + tr(TribeMove.move_name(k)) + ")"



## Rakibin görünüşünü oyuncudan ayırır (yalnızca renk; fizik değişmez).
const HAIR_COLORS := [Color(0.1, 0.07, 0.05), Color(0.2, 0.12, 0.07), Color(0.32, 0.18, 0.1), Color(0.05, 0.05, 0.06),
	Color(0.45, 0.3, 0.16)]


func _set_hair(f: Node, style: int, col: Color, beard: int) -> void:
	f.set("hair_style", style)
	f.set("hair_color", col)
	f.set("beard_style", beard)
	f.set("beard_color", col)


## Ada göre sabit saç/sakal; kadın adlarında uzun saç ve sakal yok.
func _person_look(f: Node, who: String) -> void:
	var h: int = absi(who.hash())
	var col: Color = HAIR_COLORS[h % HAIR_COLORS.size()]
	if Campaign.FEMALE_NAMES.has(who):
		_set_hair(f, 2 + int(h / 7.0) % 2, col, 0)  # uzun saç ya da örgü
	else:
		_set_hair(f, [1, 3, 1, 2][int(h / 3.0) % 4], col, int(h / 11.0) % 3)


func _rival_look(f: Node, seed_text: String, same_tribe: bool) -> void:
	var body: Color = f.get("body_color")
	var acc: Color = f.get("accent_color")
	var h: int = seed_text.hash()
	if seed_text != "":
		body.h = fposmod(body.h + float(h % 7 - 3) * 0.015, 1.0)
		body.v = clampf(body.v * (0.85 + float(abs(h) % 5) * 0.06), 0.1, 1.0)
	if same_tribe:
		body = body.darkened(0.35)
		acc = Color(0.82, 0.84, 0.9)
		f.call("set_sprite_set", String(f.get("sprite_set")), Color(0.68, 0.7, 0.8))  # boyalı resim koyu, soğuk ton
	f.set("body_color", body)
	f.set("accent_color", acc)


# ---------------------------------------------------------------- Destan (Aşama 8)

## Kara Tolun: Kuzeyin Demir Ordusu'nun komutanı (kurgu). Değerler boylardan biraz yüksek;
## asıl güç yapay zekâdan ve ağır teçhizattan gelir (hile yok, aynı fizik).
func _kara_tolun() -> TribeData:
	var t := TribeData.new()
	t.id = "kara_tolun"
	t.display_name = "Kuzeyin Demir Ordusu"
	t.power = 110
	t.balance = 112
	t.air_control = 100
	t.defense = 108
	t.body_color = Color(0.13, 0.12, 0.15)
	t.accent_color = Color(0.75, 0.16, 0.1)
	t.headgear = TribeData.Headgear.MASK_HELMET
	return t


## Kara Tolun herkesten iri ve çift taraflı balta kullanır: uzun menzil, ağır vuruş.
func _kara_tolun_body() -> void:
	if enemy.has_meta("tolun_body"):
		return
	enemy.set_meta("tolun_body", true)
	enemy.set("body_scale", 1.22)
	var sw: Node = enemy.get("sword")
	if sw:
		sw.set("weapon_style", 1)
		if sw.has_method("set_length"):
			sw.call("set_length", float(sw.get("length")) * 1.3)
		sw.set("knockback_multiplier", float(sw.get("knockback_multiplier")) * 1.2)


func _campaign_over(player_won: bool) -> void:
	_say_end(player_won)
	if player_won:
		_won = true
		_win_result = Campaign.record_win()
		var lines: Array = []
		if bool(_win_result.get("final", false)):
			Achievements.unlock("kut_arenasi")
		if str(_win_result["champion"]) != "":
			Achievements.unlock("ilk_tamga")
			if Campaign.get_beaten().size() >= 7:
				Achievements.unlock("yedi_tamga")
			var tribe := Tribes.get_by_id(str(_win_result["champion"]))
			var item = Equipment.get_by_id(str(_win_result["reward"]))
			lines.append(tr("%s tamgası ve %s senin!") % [tr(tribe.display_name), tr(item.display_name) if item else tr("teçhizat")])
			_sfx("knockdown", 0.0, 0.8)
		result_label.visible = false
		var champ: String = str(_win_result["champion"])
		if champ != "" and TribeChoices.has_choice(champ):
			# Boyun seçimi: sonları değiştirir (Destan). Enter ile geçilmez, seçmek gerekir.
			_choice_pending = true
			var c: Dictionary = TribeChoices.BY_TRIBE[champ]
			lines.append(tr(str(c["q"])))
			lines.append("• %s — %s" % [tr(str(c["a"])), tr(TribeChoices.effect_text(champ, "a"))])
			lines.append("• %s — %s" % [tr(str(c["b"])), tr(TribeChoices.effect_text(champ, "b"))])
			_result.call("show_result", tr("KAZANDIN!"), true, lines, _score_text(), [
				[tr(str(c["a"])), func() -> void: _pick_tribe_choice(champ, "a")],
				[tr(str(c["b"])), func() -> void: _pick_tribe_choice(champ, "b")]])
			return
		_result.call("show_result", tr("KAZANDIN!"), true, lines, _score_text(), [
			[tr("Devam  (Enter)"), _continue_after_win]])
	else:
		_lost = true
		result_label.visible = false
		_result.call("show_result", tr("%s KAZANDI") % str(_cm["name"]), false, [], _score_text(), [
			[tr("Tekrar dene  (Enter)"), func() -> void:
				_lost = false
				_restart()],
			[tr("Turnuva haritası  (M)"), func() -> void: get_tree().change_scene_to_file(Campaign.MAP_SCENE)],
		])


func _campaign_input(key: InputEventKey) -> void:
	match key.physical_keycode:
		KEY_ENTER, KEY_KP_ENTER:
			if _won:
				_continue_after_win()
			elif _lost:
				_lost = false
				_restart()
		KEY_M:
			if _lost:
				get_tree().change_scene_to_file(Campaign.MAP_SCENE)
		KEY_R:
			if not _won:
				_lost = false
				_restart()
		KEY_F1:
			_toggle_info()


func _score_text() -> String:
	if _rounds_on:
		return tr("Raunt %d — %d   ·   Puan %d — %d") % [int(_round_wins.get(player, 0)), int(_round_wins.get(enemy, 0)),
			_total(player), _total(enemy)]
	return "%d  —  %d" % [combat.get_score(player), combat.get_score(enemy)]


## Maç boyunca toplam puan (bitmiş rauntlar + şimdiki raunt).
func _total(f: Node2D) -> int:
	return int(_match_pts.get(f, 0)) + combat.get_score(f)


## Raunt bitti ama maç sürüyor: kısa duyuru, sonra yeni raunt (skor sıfır, dövüşçüler yerine).
func _end_round(winner: Node2D) -> void:
	_between_rounds = true
	for f in [player, enemy]:
		_match_pts[f] = int(_match_pts.get(f, 0)) + combat.get_score(f)
	_set_locked(true)
	var who: String = "Kayra" if (winner == player and _campaign) else str(winner.get("display_name"))
	if winner == player and not _campaign:
		who = tr("Sen")
	_countdown_label.text = tr("%d. RAUNT: %s") % [_round_no, UiStyle.upper(who)]
	_countdown_label.add_theme_font_size_override("font_size", 72)
	_countdown_label.modulate = Color(1.0, 0.85, 0.3) if winner == player else Color(1.0, 0.6, 0.5)
	_go_time = 2.4
	_sfx("knockdown", -2.0, 0.9)
	_pop(_countdown_label, 1.4, _countdown_label.modulate)
	if winner == enemy and _talk.has("round_win"):
		_say_side(enemy, tr(str(_talk["round_win"])))
	elif winner == player and _talk.has("round_lose"):
		_say_side(enemy, tr(str(_talk["round_lose"])))
	get_tree().create_timer(2.6, true, false, true).timeout.connect(_next_round)


func _next_round() -> void:
	if not _between_rounds or not is_instance_valid(player):
		return
	_between_rounds = false
	_round_no += 1
	_ahead_said = false
	_countdown_label.add_theme_font_size_override("font_size", 150)
	player.request_reset()
	enemy.request_reset()
	combat.restart_match()
	for f in [player, enemy]:
		if f.has_meta("tribe_move"):
			f.get_meta("tribe_move").call("reset")
	ai.enabled = true
	_maybe_rage()
	_start_countdown()


## Şampiyonun ikinci evresi: oyuncu bir raunt önde ya da raunt içinde 4 puan öndeyse.
func _maybe_rage() -> void:
	if _raged or not _campaign or str(_cm.get("kind", "")) != "champion":
		return
	var lead: int = combat.get_score(player) - combat.get_score(enemy)
	if int(_round_wins.get(player, 0)) > int(_round_wins.get(enemy, 0)) or lead >= 4:
		_set_rage(true)
		_announce = tr("%s ÖFKELENDİ! İkinci evre: daha hızlı, daha sert") % str(_cm["name"])
		_announce_time = 3.0
		_sfx("knockdown", -2.0, 0.7)
		_say_side(enemy, tr(str(_talk.get("rage", "Şimdi gerçekten başlıyoruz!"))))


func _set_rage(on: bool) -> void:
	_raged = on
	_apply_ai()
	if on:
		var lv: float = Difficulty.campaign_ai_level(float(_cm.get("level", 0.0))) + RAGE_LEVEL_BONUS
		var st: Dictionary = Difficulty.boost_ai(Campaign.ai_settings(lv, str(_cm.get("style", ""))))
		st["attack_cooldown"] = float(st["attack_cooldown"]) * 0.8
		st["move_chance"] = clampf(float(st["move_chance"]) + 0.15, 0.0, 0.9)
		Campaign.apply_ai(ai, st)
		_apply_habit()
	if _enemy_overhead:
		_enemy_overhead.set("tag", (str(_cm.get("name", "")) + "  ·  " + tr("ÖFKELİ")) if on else str(_cm.get("name", enemy.display_name)))
		_enemy_overhead.set("tag_color", Color(1.0, 0.35, 0.25) if on else Color(1.0, 0.55, 0.45))


## Rakip oyuncunun tekrar ettiği saldırıyı okudu: kenarda bir söz.
func _on_ai_read(kind: String) -> void:
	if combat.is_match_over() or _between_rounds:
		return
	var key: String = "read_" + kind
	var line: String = str(_talk.get(key, _talk.get("read", READ_LINES.get(kind, ""))))
	if line != "":
		_say_side(enemy, tr(line))


func _toggle_info() -> void:
	_info_manual = true
	info_label.visible = not info_label.visible
	info_label.modulate.a = 1.0


func _pick_tribe_choice(tribe_id: String, pick: String) -> void:
	TribeChoices.set_choice(tribe_id, pick)
	_choice_pending = false
	_continue_after_win()


func _continue_after_win() -> void:
	if _choice_pending:
		return
	Engine.time_scale = 1.0
	Campaign.in_match = false
	Campaign.block_input(get_tree())
	if RoadTrip.begin(get_tree(), _win_result):        # ödül ekranı ve öteki boya yolculuk
		return
	var story: String = str(_win_result.get("story", ""))
	if story != "":
		Campaign.story_id = story
		Campaign.story_next = Campaign.MAP_SCENE
		get_tree().change_scene_to_file(Campaign.STORY_SCENE)
	else:
		get_tree().change_scene_to_file(Campaign.MAP_SCENE)


## Final: oyuncu PHASE2_POINTS puana ulaşınca 2. evre (kara duman, daha saldırgan), biraz sonra Umay'ın oku.
func _update_final(delta: float) -> void:
	if combat.is_match_over():
		return
	if not _phase2 and combat.get_score(player) >= PHASE2_POINTS:
		_phase2 = true
		if _power:
			_power.set("phase2", true)
		_announce = "KARA DUMAN! Kara Tolun öfkelendi"
		_announce_time = 2.5
		_sfx("knockdown", 0.0, 0.6)
		Campaign.apply_ai(ai, Campaign.ai_settings(1.4, "aggressive"))
		_smoke = CPUParticles2D.new()
		_smoke.amount = 40
		_smoke.lifetime = 1.2
		_smoke.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
		_smoke.emission_rect_extents = Vector2(30, 50)
		_smoke.direction = Vector2.UP
		_smoke.spread = 40.0
		_smoke.gravity = Vector2(0, -60)
		_smoke.initial_velocity_min = 20.0
		_smoke.initial_velocity_max = 60.0
		_smoke.scale_amount_min = 6.0
		_smoke.scale_amount_max = 14.0
		var ramp := Gradient.new()
		ramp.set_color(0, Color(0.1, 0.08, 0.1, 0.8))
		ramp.set_color(1, Color(0.05, 0.03, 0.05, 0.0))
		_smoke.color_ramp = ramp
		_smoke.z_index = -1
		_smoke.local_coords = false
		enemy.add_child(_smoke)
		_arrow_timer = 5.0
	if _arrow_timer > 0.0:
		_arrow_timer -= delta
		if _arrow_timer <= 0.0:
			_fire_umay_arrow()
	if _stun_left > 0.0:
		_stun_left -= delta
		if _stun_left <= 0.0:
			enemy.input_locked = false


## Umay kafesinden kurtulur, arenanın kenarından ok atar; Kara Tolun birkaç saniye sersemler.
func _fire_umay_arrow() -> void:
	var from := Vector2(60.0 if enemy.global_position.x > 960.0 else 1860.0, 120.0)
	var arrow := UmayArrow.new()
	arrow.position = from
	arrow.rotation = (enemy.global_position - from).angle()
	arrow.z_index = 40
	add_child(arrow)
	_announce = "UMAY KAFESTEN KURTULDU!"
	_announce_time = 1.5
	var tw := create_tween()
	tw.tween_property(arrow, "position", enemy.global_position, 0.45)
	tw.tween_callback(func() -> void:
		arrow.queue_free()
		if combat.is_match_over():
			return
		_stun_left = 2.5
		enemy.input_locked = true
		enemy.call("flash_hurt")
		enemy.call("notify_hit")
		feedback.call("on_hit", enemy, 900.0, enemy.global_position)
		_announce = "UMAY'IN OKU! Kara Tolun sersemledi"
		_announce_time = 2.0)


func _reset_final() -> void:
	if _power:
		_power.call("reset")
	_won = false
	_phase2 = false
	_arrow_timer = -1.0
	_stun_left = 0.0
	if _smoke:
		_smoke.queue_free()
		_smoke = null
	_apply_ai()


## Yapay zekâ ayarı: Destan'da maç sırası + zorluk payı, serbest maçta zorluk seviyesi.
func _apply_ai() -> void:
	if _campaign:
		Campaign.apply_ai(ai, Difficulty.boost_ai(Campaign.ai_settings(Difficulty.campaign_ai_level(float(_cm.get("level", 0.0))),
				str(_cm.get("style", "")))))
		_apply_habit()
	else:
		Campaign.apply_ai(ai, Difficulty.boost_ai(Campaign.ai_settings(Difficulty.free_ai_level(), "")))


## Şampiyonun dövüş huyu (Campaign.HABITS): yapay zekâya verilir; "read" okumayı hızlandırır.
func _apply_habit() -> void:
	var h: String = str(_cm.get("habit", ""))
	ai.set("habit", h)
	if h == "read":
		ai.set("learn_rate", float(ai.get("learn_rate")) * 1.8)
	TribeChoices.apply_ai(ai)


## Umay'ın oku (basit çizim).
class UmayArrow extends Node2D:
	func _draw() -> void:
		draw_line(Vector2(-40, 0), Vector2(0, 0), Color(0.75, 0.55, 0.3), 3.0)
		draw_colored_polygon(PackedVector2Array([Vector2(8, 0), Vector2(-4, -5), Vector2(-4, 5)]), Color(0.85, 0.85, 0.9))
		draw_line(Vector2(-40, 0), Vector2(-48, -6), Color(0.9, 0.3, 0.25), 2.0)
		draw_line(Vector2(-40, 0), Vector2(-48, 6), Color(0.9, 0.3, 0.25), 2.0)
