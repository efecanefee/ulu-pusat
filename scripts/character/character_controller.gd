extends Node
## CharacterController (GDD §9.2): oyuncunun klavye girdisini karakterin
## kontrol girdilerine çevirir. Fizik bu dosyada değildir.
## Bu düğümü bir karakterin (CharacterPhysics) altına çocuk olarak ekle.
##
## Tuşlar (GDD §6 + zıplama kararı):
##   A / D  : yatay hareket (havada: dönüş)
##   W      : trambolinden zıpla (zamanlamalı)
##   S      : aşağı dalış (trambolinden ivme kazanmak için)
##   Fare   : kılıcın yönü (kılıç imlece döner)
##   Sol tık veya Space: rakibe kilitli otomatik savuruş (her seferinde aynı hareket).
##                       Basılı tutunca güç birikir, bırakınca daha sert savurur.
##   Sağ tık veya Sol Shift: savunma duruşu
##   E      : boy hareketi (tribe_move.gd)
##   (Hiç tuşa basılmazsa karakter kendiliğinden doğrulur.)

const CharacterPhysics := preload("res://scripts/character/character_physics.gd")

## Tuş eylemleri. Proje ayarlarında (Input Map) yoksa burada oluşturulur.
const ACTIONS: Dictionary = {
	"move_left": [KEY_A, KEY_LEFT],
	"move_right": [KEY_D, KEY_RIGHT],
	"jump": [KEY_W, KEY_UP],
	"dive": [KEY_S, KEY_DOWN],
	"swing": [KEY_SPACE],
	"guard": [KEY_SHIFT],
	"tribe_move": [KEY_E],
}
const MOUSE_ACTIONS: Dictionary = {
	"attack": MOUSE_BUTTON_LEFT,
	"guard": MOUSE_BUTTON_RIGHT,
}

var character: CharacterPhysics


func _ready() -> void:
	character = get_parent() as CharacterPhysics
	assert(character != null, "CharacterController bir CharacterPhysics gövdesinin altında olmalı.")
	_ensure_actions()
	# Girdiyi karakterden ÖNCE okuyalım ki aynı fizik adımında işlensin.
	process_physics_priority = -1


static func _ensure_actions() -> void:
	for action: String in ACTIONS:
		if InputMap.has_action(action):
			continue
		InputMap.add_action(action)
		for keycode in ACTIONS[action]:
			var ev := InputEventKey.new()
			ev.physical_keycode = keycode
			InputMap.action_add_event(action, ev)
	for action: String in MOUSE_ACTIONS:
		if not InputMap.has_action(action):
			InputMap.add_action(action)
		var has_mouse := false
		for ev in InputMap.action_get_events(action):
			if ev is InputEventMouseButton and (ev as InputEventMouseButton).button_index == MOUSE_ACTIONS[action]:
				has_mouse = true
		if has_mouse:
			continue
		var mb := InputEventMouseButton.new()
		mb.button_index = MOUSE_ACTIONS[action]
		InputMap.action_add_event(action, mb)


func _physics_process(_delta: float) -> void:
	if character == null:
		return
	character.move_input = Input.get_axis("move_left", "move_right")
	if Input.is_action_just_pressed("jump"):
		character.jump_pressed = true
	character.dive_held = Input.is_action_pressed("dive")
	# Yerde S: alçak kaçış (havada S yine dalıştır).
	if Input.is_action_just_pressed("dive") and bool(character.get("is_grounded")):
		character.set("dodge_pressed", true)
	character.aim_point = character.get_global_mouse_position()
	# Sol tık da Space gibi rakibe kilitli otomatik savuruş yapar (Efecan'ın isteği).
	character.attack_held = false
	character.guard_held = Input.is_action_pressed("guard")
	if InputMap.has_action("tribe_move") and Input.is_action_just_pressed("tribe_move"):
		character.set("move_pressed", true)
	if Input.is_action_just_pressed("swing") or Input.is_action_just_pressed("attack"):
		character.swing_pressed = true
	# set(): karakter dosyası eski bir sürümse hata vermez, sadece etkisiz kalır.
	character.set("swing_held", Input.is_action_pressed("swing") or Input.is_action_pressed("attack"))
