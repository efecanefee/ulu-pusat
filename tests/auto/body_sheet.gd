extends SceneTree
## Tüm boyalı savaşçıları büyük çizer: tests/out/body_<ad>.png
## godot --path . -s res://tests/auto/body_sheet.gd -- <ad> [poz] [zırh]
const FighterArt = preload("res://scripts/ui/fighter_art.gd")
const IDS := ["gokturk", "uygur", "kipcak", "hun", "pecenek", "karluk", "karluk_kadin", "selcuklu", "kara_tolun"]

class Sheet extends Node2D:
	var pose_id := 0
	var armor := 0
	func _draw() -> void:
		draw_rect(Rect2(0, 0, 1920, 1080), Color(0.32, 0.36, 0.3))
		for i in IDS.size():
			var c := Vector2(110 + i * 212, 700)
			FighterArt.draw_figure(self, c, 3.0, -1, Color.GOLD, Color.GRAY, armor, 0, IDS[i], -1, pose_id)
			draw_set_transform(Vector2.ZERO)

func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	var a := OS.get_cmdline_user_args()
	var s := Sheet.new()
	s.pose_id = int(a[1]) if a.size() > 1 else 0
	s.armor = int(a[2]) if a.size() > 2 else 0
	root.add_child(s)
	for i in 6:
		await process_frame
	root.get_texture().get_image().save_png(ProjectSettings.globalize_path("res://tests/out/body_%s.png" % (a[0] if a.size() > 0 else "x")))
	print("[BODY] done")
	quit()
