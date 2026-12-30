extends "res://tests/auto/opening_test.gd"
## Açılış sahnelerinin görüntüleri: bot oynar, her sözün ortasında bir kare çekilir.
## Çalıştırma: xvfb-run ... godot --path . --fixed-fps 60 -s res://tests/auto/opening_shots.gd -- <tr|en> <sahne> [genişlik] [seçilen kareler: 1,3,5] [kalite]
## Çıktı: user://acilis_<sahne>_<no>.png. Son satır: [ACILIS] done

var _wide: int = 960
var _pick: PackedStringArray = []
var _n: int = 0


func _run() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	_wide = int(args[2]) if args.size() > 2 else 960
	_pick = args[3].split(",") if args.size() > 3 and args[3] != "" else PackedStringArray()
	var st: Node = root.get_node("Settings")
	st.set("fullscreen", false)
	st.graphics = int(args[4]) if args.size() > 4 else 1
	st.language = args[0]
	st.apply_language()
	root.mode = Window.MODE_WINDOWED
	root.min_size = Vector2i.ZERO
	root.size = Vector2i(_wide, _wide * 9 / 16)
	RenderingServer.render_loop_enabled = false
	var o: GDScript = load("res://scripts/world/opening/opening.gd")
	await _play(o.ORDER.find(args[1]))
	print("[ACILIS] done")
	quit()


func _seen(id: String, said: int, since: int) -> void:
	if since != 100 and since % 720 != 0:
		return
	_n += 1
	if not _pick.is_empty() and not str(_n) in _pick:
		return
	for i in 14:                       # sis ve yumuşak gölge birkaç karede oturur
		await process_frame
		RenderingServer.force_draw(false)
	root.get_texture().get_image().save_png("user://acilis_%s_%02d.png" % [id, _n])
	print("[ACILIS] kare %d  söz %d" % [_n, said])
