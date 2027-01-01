extends Resource
## Gerçek insan hareketi kayıtları (assets/world/insan/hareket/yuruyus.res). living_motion.gd kullanır.
## Kaynak ve lisans: assets/world/KAYNAKLAR.txt. Saniyede 30 kare.

const FEATURES := 27                  # sıra: 3 yer (x,z), 3 yön (sin,cos), sol ayak yer+hız, sağ ayak yer+hız, kalça hızı
const WALK := 1
const IDLE := 2
const CROUCH := 4
const ACTION := 8

@export var bones: PackedStringArray
@export var clip_names: PackedStringArray
@export var clip_start: PackedInt32Array
@export var clip_size: PackedInt32Array
@export var clip_kind: PackedInt32Array
@export var offset: PackedFloat32Array
@export var scale: PackedFloat32Array
@export var feature: PackedFloat32Array       # kare * 27, ölçeklenmiş
@export var rot: PackedFloat32Array           # kare * kemik * 4
@export var hip: PackedFloat32Array           # kare * 3, yürüyüş çizgisine göre
@export var going: PackedFloat32Array         # kare * 3: yana hız, öne hız, dönüş hızı
@export var flags: PackedByteArray            # 1 sol ayak basıyor, 2 sağ ayak basıyor


func clip_of(frame: int) -> int:
	return clip_start.bsearch(frame + 1) - 1
