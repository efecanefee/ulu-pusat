extends SceneTree
## Gerçek insan hareketi filmi. Kareler <klasör>/k_0000.jpg
## Çalıştırma: xvfb-run ... godot --path . --fixed-fps 60 -s res://tests/auto/living_shots.gd -- <klasör> eski|yeni|oyun [her kaçıncı kare] [en] [boy]
## Klasör "yok" ise resim almaz, ayak kaymasını ve takibi ölçer.

const Folk := preload("res://scripts/world/folk_body.gd")
## saniye, hız, yön (derece), çömelme, hareket
const PLAN := [[0.0, 0.0, 0, 0, ""], [1.8, 1.25, 0, 0, ""], [4.6, 1.25, 90, 0, ""], [7.4, 3.1, 90, 0, ""], [9.8, 3.1, 180, 0, ""],
	[12.2, 3.1, 0, 0, ""], [14.6, 0.0, 0, 0, ""], [17.0, 0.0, -130, 0, ""], [19.6, 0.75, -130, 1, ""], [22.8, 0.75, -60, 1, ""], [25.2, 0.0, -60, 1, ""], [26.4, 0.0, -60, 0, ""],
	[27.6, 4.2, -60, 0, ""], [30.2, 0.0, -60, 0, ""], [32.6, 0.0, -60, 0, "105_39"], [36.2, 1.25, 60, 0, ""], [39.0, 0.0, 30, 0, ""], [42.0, 0.0, 30, 0, "son"]]


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	var dir: String = args[0] if args.size() > 0 else "yok"
	var real: bool = args.size() < 2 or args[1] == "yeni"
	var every: int = int(args[2]) if args.size() > 2 else 2
	var size := Vector2i(int(args[3]), int(args[4])) if args.size() > 4 else Vector2i(960, 1080)
	seed(7)
	root.get_node("Settings").set("fullscreen", false)
	await process_frame
	root.mode = Window.MODE_WINDOWED
	root.min_size = Vector2i.ZERO
	root.size = size
	root.screen_space_aa = Viewport.SCREEN_SPACE_AA_SMAA
	root.content_scale_mode = Window.CONTENT_SCALE_MODE_DISABLED
	RenderingServer.render_loop_enabled = false
	change_scene_to_node(Node3D.new())
	await process_frame
	await process_frame
	var w: Node3D = current_scene
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.62, 0.66, 0.70)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.80, 0.85, 0.95)
	env.ambient_light_energy = 0.75
	env.fog_enabled = true
	env.fog_light_color = Color(0.62, 0.66, 0.70)
	env.fog_density = 0.006
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-46, 40, 0)
	sun.light_energy = 1.5
	sun.light_color = Color(1.0, 0.95, 0.86)
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 30
	w.add_child(sun)
	var ground := MeshInstance3D.new()
	ground.mesh = PlaneMesh.new()
	ground.mesh.size = Vector2(160, 160)
	var sh := Shader.new()                                # metrelik kareler: ayak kayıyor mu görünsün
	sh.code = "shader_type spatial;\nvarying vec3 p;\nvoid vertex(){p=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz;}\nvoid fragment(){vec2 g=abs(fract(p.xz)-0.5);vec2 f=fwidth(p.xz);float l=max(smoothstep(0.5-f.x-0.008,0.5-0.008,g.x),smoothstep(0.5-f.y-0.008,0.5-0.008,g.y));float c=mod(floor(p.x+0.5)+floor(p.z+0.5),2.0);ALBEDO=mix(mix(vec3(0.15,0.13,0.105),vec3(0.18,0.155,0.125),c),vec3(0.07),l*0.6);ROUGHNESS=0.9;}"
	var fm := ShaderMaterial.new()
	fm.shader = sh
	ground.material_override = fm
	w.add_child(ground)
	var cam := Camera3D.new()
	cam.environment = env
	cam.fov = 26
	w.add_child(cam)
	var mode: String = args[1] if args.size() > 1 else "yeni"      # oyun: kişiyi oyundaki gibi dışarıdan yürütür
	Folk.LivingMotion.on = mode != "eski"
	var f := Folk.new()
	w.add_child(f)
	f.build(args[6] if args.size() > 6 else "kervanbasi", "dur")
	if real:
		f.live()
	if dir != "yok":                                      # saç ve kürk gölgelendiricileri hazır olsun
		cam.look_at_from_position(Vector3(2.3, 1.55, 5.2), Vector3(0, 0.95, 0))
		for k in 40:
			RenderingServer.force_draw(false)
			OS.delay_msec(700)
	var step: int = 0
	var focus := Vector3.ZERO
	var n: int = 0
	var i: int = 0
	var feet: Dictionary = {"L": Vector3.ZERO, "R": Vector3.ZERO}
	var slide: float = 0.0
	var downs: int = 0
	var worst: float = 0.0
	var far: float = 0.0
	var took: int = 0
	var took_max: int = 0
	var took_all: float = 0.0
	var sums: int = 0
	var clip: int = -1
	var last: Array = []
	var stop: int = int(args[5]) if args.size() > 5 else 0      # yalnızca ilk kareler
	while stop == 0 or n < stop:
		var t: float = i / 60.0
		if step < PLAN.size() and t >= PLAN[step][0]:
			var p: Array = PLAN[step]
			step += 1
			if p[4] == "son":
				break
			if real:
				f.real.facing = deg_to_rad(p[2])
				f.real.going = Basis(Vector3.UP, f.real.facing) * Vector3(0, 0, p[1])
				f.real.crouch = p[3] == 1
				if p[4] != "":
					f.real.act(p[4])
			else:
				f.speed = p[1]
				f.set_meta("yon", deg_to_rad(p[2]))
		if not real:
			f.rotation.y = lerp_angle(f.rotation.y, f.get_meta("yon"), 1.0 - exp(-6.0 / 60.0))
			f.position += f.basis.z * f.speed / 60.0
		await process_frame
		if mode != "eski":
			took = f.real.took
			f.real.took = 0
			took_all += took
			sums += 1 if took > 0 else 0
			took_max = maxi(took_max, took) if i > 5 else 0
			var flag: int = f.real._db.flags[int(f.real.frame)]
			for s: String in ["L", "R"]:
				var toe: Vector3 = f.real.sole[s]
				if flag & (1 if s == "L" else 2) and i > 5:
					var v: float = Vector2(toe.x - feet[s].x, toe.z - feet[s].z).length() * 60.0
					slide += v
					worst = maxf(worst, v)
					downs += 1
				feet[s] = toe
			var jolt: float = 0.0
			for k in f.real._out.size():
				jolt = maxf(jolt, f.real._out[k].angle_to(last[k]) if last.size() > k else 0.0)
			last = f.real._out.duplicate()
			if jolt > 0.28 and dir == "yok" and i > 5:
				print("  sıçrama %.2f sn: %.0f derece" % [t, rad_to_deg(jolt)])
			far = maxf(far, (f.global_position - f._model.global_position).length())
			if f.real._clip != clip and dir == "yok":
				clip = f.real._clip
				print("%.2f %s %.0f" % [t, f.real._db.clip_names[clip], f.real.frame - f.real._db.clip_start[clip]])
		focus = focus.lerp(f._model.global_position, 1.0 - exp(-9.0 / 60.0)) if i > 0 else f.global_position
		cam.look_at_from_position(focus + Vector3(2.3, 1.55, 5.2), focus + Vector3(0, 0.95, 0))
		if dir != "yok" and i % every == 0:
			RenderingServer.force_draw(false)
			root.get_texture().get_image().save_jpg("%s/k_%04d.jpg" % [dir, n], 0.93)
			n += 1
		i += 1
	print("[HAREKET] kare %d, ayak kayması %.3f (en çok %.1f) m/sn, model uzaklığı en çok %.2f m, arama en çok %.1f, ortalama %.2f ms" % [n, slide / maxf(downs, 1), worst, far, took_max / 1000.0, took_all / maxf(sums, 1) / 1000.0])
	quit()
