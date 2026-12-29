extends "res://scripts/managers/match_manager.gd"
## Sığınak baskınının sonu: Kara Tamgalı reisle 2D düello. Tek raunt. Baskında yakalanıldıysa reis önde başlar.
## Kazanınca köye dönülür, kaybedince yeniden denenir ya da köye dönülür (baskın sonra yine yapılabilir).

const Journey := preload("res://scripts/world/journey.gd")
const WorldLoader := preload("res://scripts/world/world_loader.gd")

const POINTS := 10
const HEAD_START := 3              # yakalanınca reisin baştaki puanı
const LEVEL := 0.12                # ilk turnuvaların öncüleri kadar, biraz üstü


func _ready() -> void:
	Campaign.in_match = false
	super()
	if Campaign.is_active():            # serbest maç kurulumu seçili boyu alır: destandaki Kayra'nın kendisi olsun
		FighterStats.apply(player, Tribes.get_by_id(Campaign.player_tribe_id()), Equipment.get_equipped_items(), Equipment.get_tamga_count())
	player.display_name = "Kayra"
	enemy.display_name = tr("Kara Tamgalı reis")
	enemy.call("set_sprite_set", "kipcak", Color(0.42, 0.38, 0.46))
	FighterStats.apply(enemy, _free_rival(""), [Equipment.get_by_id("pecenek_deri_zirh"), Equipment.get_by_id("kipcak_maske_migfer")])
	_enemy_overhead.set("tag", tr("Reis"))
	_rounds_on = false
	_round_label.visible = false
	combat.knockdowns_to_win = POINTS
	Campaign.apply_ai(ai, Difficulty.boost_ai(Campaign.ai_settings(Difficulty.campaign_ai_level(LEVEL), "aggressive")))
	remove_child(_pause)                # yerine köye dönen menü
	_pause.queue_free()
	_pause = PauseMenu.new()
	_pause.alt_scene_path = Journey.VILLAGE
	_pause.alt_scene_label = "Köye dön"
	_pause.tribe_scene_path = ""
	_pause.equipment_scene_path = ""
	add_child(_pause)
	_pause.restart_requested.connect(_restart)
	_lead.call_deferred()


func _free_rival(_mine_id: String) -> TribeData:
	var t := TribeData.new()
	t.id = "kara_tamga"
	t.display_name = "Kara Tamgalılar"
	t.power = 104
	t.balance = 102
	t.body_color = Color(0.16, 0.15, 0.20)
	t.accent_color = Color(0.62, 0.14, 0.10)
	t.headgear = TribeData.Headgear.MASK_HELMET
	return t


func _free_arena(_rival_id: String) -> String:
	return "oba"


## Yakalanıldıysa reis hazırlıklıdır: düelloya önde başlar.
func _lead() -> void:
	if not Journey.raid_caught:
		return
	combat.scores[enemy] = HEAD_START
	_announce = tr("Reis seni duydu: %d puan önde başlıyor.") % HEAD_START
	_announce_time = countdown_step * 3.0 + 3.0


func _restart() -> void:
	if _won:
		return
	super()
	_lead()


func _on_match_over(winner: Node2D) -> void:
	ai.enabled = false
	var win: bool = winner == player
	_record_match_stats(win)
	_won = win
	if win:
		Journey.win_raid()
		_result.call("show_result", tr("KAZANDIN!"), true, [tr("Kamp dağıldı. Tuğcu kurtuldu.")], _score_text(), [[tr("Köye dön"), _home]])
	else:
		_result.call("show_result", tr("%s KAZANDI") % tr("Reis"), false, [], _score_text(), [[tr("Tekrar dene"), _restart], [tr("Köye dön"), _home]])


func _home() -> void:
	Engine.time_scale = 1.0
	WorldLoader.open(get_tree(), Journey.VILLAGE, "Köye dönülüyor")


## Serbest maçın deneme tuşları (K, G, T) burada yok.
func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.is_pressed() and not event.is_echo() and event.physical_keycode == KEY_R and _result.visible and not Campaign.input_blocked():
		_restart()
