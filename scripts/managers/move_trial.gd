extends Node2D
## Hareket talimi (2D): karşındaki talimci yalnızca bir boy hareketi yapar, sen karşılığını NEED kez doğru verirsin.
## 3D köyden açılır (move_quest.gd). Bitince hareket öğrenilir ve köye dönülür.
##   Yan Kayış  : talimci sen vurunca kayar; kayış bitince açık kalır, o anda vurmalısın.
##   Yer Sarsan : talimci haber verip davula vurur; kılıç inerken havadaysan açık kalır, yere inince vurmalısın.

signal answered(ok: bool)

const UiStyle := preload("res://scripts/ui/ui_style.gd")
const Tribes := preload("res://scripts/progression/tribes.gd")
const Campaign := preload("res://scripts/progression/campaign.gd")
const FighterStats := preload("res://scripts/equipment/fighter_stats.gd")
const ArenaBackdrop := preload("res://scripts/arena/arena_backdrop.gd")
const Overhead := preload("res://scripts/ui/fighter_overhead.gd")
const PauseMenu := preload("res://scripts/ui/pause_menu.gd")
const MoveSigns := preload("res://scripts/combat/move_signs.gd")
const MoveQuest := preload("res://scripts/progression/move_quest.gd")
const WorldLoader := preload("res://scripts/world/world_loader.gd")

const NEED := 3
## Talimcinin açık kaldığı süre (sn): her doğru karşılıkta kısalır. Maçta 0,3 sn'dir.
const OPEN := [2.2, 1.8, 1.5]
const NEAR := 165.0                 # talimcinin durmaya çalıştığı uzaklık
const REST := 1.1                   # iki deneme arası

const QUAKE_NEAR := 185.0           # Yer Sarsan'da durduğu uzaklık (etki alanı 270)
const WARN := [0.62, 0.48, 0.34]    # Yer Sarsan: haber ile kılıcın kalkışı arası (sn), her seferinde kısalır
const SLIP := {
	"bait": "Boşa vur (Boşluk). Talimci arkana kayacak.",
	"turn": "Arkanda! Dön ve vur!",
	"good": "Doğru! Kayışı bitince yakaladın.",
	"late": "Geç kaldın. Kayış biter bitmez vur.",
	"done": "Yan Kayış'ı öğrendin.",
}

@onready var trampoline: Node2D = $Arena/Trampoline
@onready var player: RigidBody2D = $Player
@onready var partner: RigidBody2D = $Partner
@onready var combat: Node = $CombatSystem
@onready var feedback: Node = $HitFeedback

var move: Node
var signs: Node2D
var count: int = 0
var over: bool = false
var _slipping: bool = false
var _open: float = 0.0              # talimci açık: bu sürede vurulursa sayılır
var _bait: bool = false            # boşa giden ilk savuruş hâlâ sürüyor: değerse sayılmaz
var _swung: bool = false
var _rest: float = 1.2
var _warn: float = -1.0             # Yer Sarsan: haber süresi
var _words: Dictionary = SLIP
var _quake: bool = false
var _say: Label
var _pips: Control
var _flash: float = 0.0


func _ready() -> void:
	if get_node_or_null("/root/Sfx"):
		get_node("/root/Sfx").call("play_music", "bozkir")
	_quake = MoveQuest.trial == "yer_sarsan"
	if _quake:
		_words = MoveQuest.hun_words().get("talim", {}).get("yer_sarsan", {})
	var tribe: String = MoveQuest.page(MoveQuest.trial)["tribe"]
	var mine = Tribes.get_by_id(Campaign.player_tribe_id()) if Campaign.is_active() else Tribes.get_selected()
	FighterStats.apply(player, mine, [])
	FighterStats.apply(partner, Tribes.get_by_id(tribe), [])
	ArenaBackdrop.attach($Arena, tribe)
	player.set("surface_y", trampoline.call("get_surface_y"))
	partner.set("surface_y", trampoline.call("get_surface_y"))
	move = partner.get_meta("tribe_move")
	signs = MoveSigns.attach(self, partner, player, true)
	combat.connect("hit_landed", _on_hit)
	combat.connect("clash", func(p: Vector2, s: float) -> void: feedback.call("on_clash", p, s))
	combat.connect("guard_event", func(k: String, _a: Node2D, _d: Node2D, p: Vector2) -> void: feedback.call("on_guard_event", k, p))
	for f in [player, partner]:
		var oh := Overhead.new()
		oh.fighter = f
		oh.show_poise = false
		oh.tag = "SEN" if f == player else "Talimci"
		oh.tag_color = Color(1.0, 0.85, 0.3) if f == player else Color(0.6, 0.88, 1.0)
		oh.tag_arrow = f == player
		add_child(oh)
	var pause := PauseMenu.new()
	pause.title_text = "TALİM"
	pause.alt_scene_path = MoveQuest.back
	pause.alt_scene_label = "Ordugâha dön" if _quake else "Köye dön"
	pause.tribe_scene_path = ""
	pause.equipment_scene_path = ""
	add_child(pause)
	pause.restart_requested.connect(_restart)
	_build_ui()
	_tell(_words["bait"], Color.WHITE)


func _restart() -> void:
	if over:
		return
	player.call("request_reset")
	partner.call("request_reset")
	combat.call("restart_match")
	move.call("reset")
	count = 0
	_slipping = false
	_open = 0.0
	_warn = -1.0
	signs.set("warn", 0.0)
	_rest = 1.2
	signs.set("weak_left", 0.0)
	_tell(_words["bait"], Color.WHITE)


func _physics_process(delta: float) -> void:
	_flash = maxf(_flash - delta * 2.0, 0.0)
	partner.set("move_input", 0.0)
	partner.set("guard_held", false)
	partner.set("aim_point", player.global_position)
	if over:
		return
	_rest = maxf(_rest - delta, 0.0)
	move.set("cooldown", minf(float(move.get("cooldown")), _rest))      # talimde bekleme süresi yok
	if bool(move.call("is_active")):
		_slipping = true
		return
	if _slipping:                                                       # hareket bu adımda bitti
		_slipping = false
		if _quake and not _jumped():
			return
		_open = OPEN[count]
		_bait = _blade_moves()
		_swung = _player_swings()
		signs.set("weak_left", _open)
		_tell(_words["turn"], Color(1.0, 0.86, 0.35))
		return
	if _open > 0.0:
		_open -= delta
		var swings: bool = _player_swings()
		_bait = _bait and _blade_moves() and not (swings and not _swung)      # yeni savuruş tuzak değildir
		_swung = swings
		if _open <= 0.0:
			_rest = REST
			_tell(_words["late"], Color(1.0, 0.6, 0.45))
			answered.emit(false)
		return
	var gap: float = player.global_position.x - partner.global_position.x
	if _quake:
		_come_and_slam(delta, gap)
	elif _rest <= 0.0 and _player_swings() and bool(move.call("ai_defense_ok", player)):
		partner.set("move_pressed", true)
	elif absf(gap) > NEAR + 30.0:
		partner.set("move_input", signf(gap))
	elif absf(gap) < NEAR - 60.0 and _rest <= 0.0:
		partner.set("move_input", -signf(gap))


## Yer Sarsan: yanaşır, haber verir, vurur.
func _come_and_slam(delta: float, gap: float) -> void:
	if _warn > 0.0:
		_warn -= delta
		signs.set("warn", clampf(_warn / WARN[count], 0.01, 1.0))
		if _warn <= 0.0:
			signs.set("warn", 0.0)
			partner.set("move_pressed", true)
		return
	if absf(gap) > QUAKE_NEAR + 35.0:
		partner.set("move_input", signf(gap))
	elif absf(gap) < 105.0:
		partner.set("move_input", -signf(gap))
	elif _rest <= 0.0 and bool(partner.get("is_grounded")) and bool(player.get("is_grounded")) and bool(partner.call("can_attack")):
		_warn = WARN[count]
		_sfx("charge_full", -6.0, 1.1)
		_tell(_words["warn"], Color(1.0, 0.72, 0.4))


## Kılıç indiğinde oyuncu havada mıydı? Değilse yeniden denenir.
func _jumped() -> bool:
	if not bool(move.get("caught")) and not bool(player.get("is_grounded")):
		return true
	_rest = REST + 0.5
	_tell(_words["ground"], Color(1.0, 0.6, 0.45))
	answered.emit(false)
	return false


func _player_swings() -> bool:
	var s: Variant = player.get("sword")
	return s is Object and s != null and bool((s as Object).call("is_swinging"))


## Savuruş sürüyor ya da az önce bitti: kılıç hâlâ vurabilir.
func _blade_moves() -> bool:
	var s: Variant = player.get("sword")
	return s is Object and s != null and bool((s as Object).call("is_swinging_or_just_struck"))


func _on_hit(attacker: Node2D, target: Node2D, _damage: float, point: Vector2, speed: float) -> void:
	feedback.call("on_hit", target, speed, point)
	if attacker != player or target != partner or _open <= 0.0 or _bait or not _blade_moves() or over:      # savrulurken değen kılıç dersi bitirmez
		return
	count += 1
	_open = 0.0
	_rest = REST
	_flash = 1.0
	signs.set("weak_left", 0.0)
	_sfx("beep", -4.0, 1.0 + 0.15 * count)
	answered.emit(true)
	if count >= NEED:
		_finish()
	else:
		_tell(_words["good"], Color(0.6, 1.0, 0.65))


func _finish() -> void:
	over = true
	MoveQuest.learn(MoveQuest.trial)
	_sfx("go", 0.0, 1.0)
	_tell(_words["done"], Color(1.0, 0.86, 0.35))
	await get_tree().create_timer(2.2, true, false, true).timeout
	if is_inside_tree():
		Engine.time_scale = 1.0
		WorldLoader.open(get_tree(), MoveQuest.back, "Ordugâha dönülüyor" if _quake else "Köye dönülüyor")


func _tell(text: String, col: Color) -> void:
	_say.text = tr(text)
	_say.add_theme_color_override("font_color", col)
	_pips.queue_redraw()


func _process(_delta: float) -> void:
	if _flash > 0.0:
		_pips.queue_redraw()


func _build_ui() -> void:
	var ui: Node = $UI
	var box := Control.new()
	box.position = Vector2(460, 24)
	box.size = Vector2(1000, 176)
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui.add_child(box)
	UiStyle.panel(box, Vector2.ZERO, box.size, 0.86)
	var head: Label = _label(box, Vector2(0, 22), Vector2(1000, 44), 32)
	head.text = tr("Talim") + ": " + tr(MoveQuest.page(MoveQuest.trial)["title"])
	head.add_theme_color_override("font_color", Color(1.0, 0.86, 0.5))
	_say = _label(box, Vector2(20, 68), Vector2(960, 50), 32)
	_pips = Control.new()
	_pips.position = Vector2(500, 142)
	_pips.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_pips.draw.connect(_draw_pips)
	box.add_child(_pips)
	var help: Label = _label(ui, Vector2(160, 1010), Vector2(1600, 40), 22)
	help.text = tr("A/D yürü · W zıpla · Boşluk vur · Esc menü ve köye dönüş")


func _draw_pips() -> void:
	for i in NEED:
		var p := Vector2((i - (NEED - 1) * 0.5) * 54.0, 0)
		var r: float = 13.0 + (6.0 * _flash if i == count - 1 else 0.0)
		var d := PackedVector2Array([p + Vector2(0, -r), p + Vector2(r, 0), p + Vector2(0, r), p + Vector2(-r, 0)])
		if i < count:
			_pips.draw_colored_polygon(d, Color(1.0, 0.82, 0.35))
		d.append(d[0])
		_pips.draw_polyline(d, Color(0.9, 0.7, 0.35), 2.5, true)


func _label(parent: Node, pos: Vector2, size_px: Vector2, font: int) -> Label:
	var lb := Label.new()
	lb.position = pos
	lb.size = size_px
	lb.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lb.add_theme_font_size_override("font_size", font)
	UiStyle.outline(lb)
	parent.add_child(lb)
	return lb


func _sfx(sound: String, db: float, pitch: float) -> void:
	var sfx: Node = get_node_or_null("/root/Sfx")
	if sfx:
		sfx.call("play", sound, db, pitch)
