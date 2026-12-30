extends "res://scripts/world/arm_reach.gd"
## Meşale taşıyan kişinin sağ kolu: ışığı omuz hizasında yukarıda tutar (yürürken ve at üstünde).

var lift: float = 1.0
var aside: float = 0.0             # konuşurken meşaleyi yana açar, yüzünü kapatmaz


func _process_modification_with_delta(_delta: float) -> void:
	var sk: Skeleton3D = get_skeleton()
	if sk == null or lift < 0.01:
		return
	var from: Vector3 = sk.get_bone_global_pose(sk.find_bone("upperarm01_R")).origin
	var now: Vector3 = sk.get_bone_global_pose(sk.find_bone("wrist_R")).origin
	_reach(sk, "R", now.lerp(from + Vector3(-0.17, 0.10, 0.36).lerp(Vector3(-0.44, 0.04, 0.14), aside), lift), Vector3(-0.6, -0.8, -0.1), Vector3(0.1, 1.0, -0.15))
