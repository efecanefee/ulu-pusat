extends SceneTree
## Baskının zorluğu: Kayra'yı belli bir yoldan yürütür, nerede yakalandığını ve kaç saniye sürdüğünü yazar.
## Çalıştırma: godot --headless --path . --fixed-fps 60 -s res://tests/auto/hideout_probe.gd -- <egil|yuru|kos|bayilt> [tekrar] [yan|on] [isaret]

const Journey := preload("res://scripts/world/journey.gd")
const WAY := [[-1.5, -31.5], [-0.8, -27.0], [3.8, -18.5], [4.0, -13.5], [-4.6, -12.6], [-5.0, -5.0], [-3.6, 2.0], [-3.2, 7.4], [-6.4, 9.0]]

const SIDE_WAY := [[-13.0, -13.0], [-9.0, -12.6], [-5.0, -10.0], [-4.6, -5.0], [-3.6, 2.0], [-3.2, 7.4], [-6.4, 9.0]]


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	for n in (int(args[1]) if args.size() > 1 else 3):
		var side: bool = args.size() > 2 and args[2] == "yan"
		Journey.raid_tracks = 3 if side else 0
		change_scene_to_file(Journey.HIDEOUT)
		await process_frame
		await process_frame
		var h: Node = current_scene
		for i in 120:
			await physics_frame
		while h.talk.active:
			h.talk.advance()
		await physics_frame
		for i in 60 * n * 2:                                 # her denemede nöbetçiler başka yerde olsun
			await physics_frame
		h.player.low = args[0] in ["egil", "bayilt"]
		h.player.test_run = args[0] == "kos"
		var way: Array = SIDE_WAY if side else WAY
		var k: int = 0
		var t: int = 0
		var stuck: String = ""
		while not h.caught and k < way.size() and t < 60 * 150:
			var goal: Vector3 = h._at(way[k][0], way[k][1])
			if args[0] == "bayilt" and not h._busy:           # yakındaki nöbetçiye arkadan sokul
				if h._use == "bayilt":
					h.use()
				for g: Node3D in h.guards:
					if not g.out and not g.held and g.position.distance_to(h.player.position) < 9.0 and g.global_basis.z.dot((h.player.position - g.position).normalized()) < -0.2:
						goal = g.position - g.global_basis.z * 0.9
			var d: Vector3 = goal - h.player.position
			d.y = 0.0
			if d.length() < 0.5 and goal == h._at(way[k][0], way[k][1]):
				k += 1
			if "isaret" in args and k >= (3 if side else 5) - 1 and h.stage == 1:
				h.give_signal()
			h.player.yaw = 0.0
			h.player.test_input = Vector2(d.x, -d.z).normalized()
			t += 1
			await physics_frame
		h.player.test_input = Vector2.ZERO
		print("[ZORLUK] %s: %s, %.0f sn, durak %d/%d, yer (%.1f, %.1f), bayılan %d, en çok şüphe %.2f" % [args[0], "YAKALANDI" if h.caught else "kafese ulaştı" if k == way.size() else "TAKILDI",
			t / 60.0, k, way.size(), h.player.position.x, -h.player.position.z, h.choked, h.guards.map(func(g: Node) -> float: return g.doubt).max()])
	quit()
