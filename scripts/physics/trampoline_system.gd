extends Node2D
## TrampolineSystem (GDD §9.2, §10): arena zeminini yönetir.
##
## İki model vardır, laboratuvarda T tuşuyla aralarında geçiş yapılır:
##
## 1) SEKME (RESTITUTION): Yüzey sabit bir StaticBody2D'dir, PhysicsMaterial.bounce ile seker.
##    Zemin sonsuz kütleli olduğu için sekme yüksekliği gövdenin kütlesine bağlı DEĞİLDİR.
##    (GDD §10'daki not; laboratuvarın ilk göstereceği şey budur.)
##
## 2) YAY (SPRING): Yüzeyde çarpışma şekli yoktur. Gövdenin yüzeyin altına inen her kenar
##    noktasına yukarı doğru yay kuvveti (sertlik x çökme) ve sönüm kuvveti uygulanır.
##    Kuvvet kütleden bağımsız olduğu için ağır gövde daha derine çöker ve daha yavaş geri
##    döner. Kuvvet noktasal uygulandığından eğik düşen gövde dönmeye de başlar.
##    Yüzeyin max_depth kadar altında, delip geçmeyi engelleyen sert bir taban vardır.

enum Mode { RESTITUTION, SPRING }

@export var mode: Mode = Mode.SPRING:
	set(value):
		mode = value
		if is_node_ready():
			_apply_mode()

## Trambolinin genişliği (piksel). Düğümün konumu yüzeyin ortasıdır.
@export var width: float = 1600.0

@export_group("Sekme modeli")
## 0 = hiç sekmez, 1 = kaybı olmayan sekme.
@export_range(0.0, 1.0, 0.01) var restitution: float = 0.8

@export_group("Yay modeli")
## Her kenar noktası için piksel başına yay kuvveti.
@export var stiffness_per_point: float = 1000.0
## Her kenar noktası için dikey hızla orantılı sönüm (enerji kaybı).
@export var damping_per_point: float = 2.0
## Zemindeki gövdenin yatayda kaymasını yavaşlatan sürtünme.
@export var lateral_friction_per_point: float = 2.0
## Sert tabanın yüzeyin ne kadar altında olduğu (piksel).
@export var max_depth: float = 230.0
## Sert tabanın kalınlığı (piksel).
@export var floor_thickness: float = 200.0

@onready var _surface_body: StaticBody2D = $SurfaceBody
@onready var _surface_shape: CollisionShape2D = $SurfaceBody/CollisionShape2D
@onready var _hard_floor: StaticBody2D = $HardFloor
@onready var _hard_floor_shape: CollisionShape2D = $HardFloor/CollisionShape2D

## Birleşik davul görünüşü (DrumFrame ayarlar): direk/taban çizilmez, deri yalnızca clip_x (yerel x) aralığında.
var unified: bool = false
var clip_x: Vector2 = Vector2(-INF, INF)

## Görsel için: her gövdenin yüzeyi ne kadar ittiği (yerel x, çökme derinliği).
var _dents: Array[Vector2] = []
## Hangi gövde bir önceki adımda trambolindeydi (sekme sesi için).
var _touching: Dictionary = {}


func _ready() -> void:
	add_to_group("trampolines")
	# Her trambolinin kendi şekli ve malzemesi olsun (açılı kopyalar aynı kaynağı paylaşmasın).
	var surface_rect := RectangleShape2D.new()
	surface_rect.size = Vector2(width, 40.0)
	_surface_shape.shape = surface_rect
	# Sert taban kalın: hızlı savrulan gövde içinden geçemesin.
	var floor_rect := RectangleShape2D.new()
	floor_rect.size = Vector2(width, floor_thickness)
	_hard_floor_shape.shape = floor_rect
	_hard_floor_shape.position = Vector2(0.0, floor_thickness * 0.5)
	if _surface_body.physics_material_override:
		_surface_body.physics_material_override = _surface_body.physics_material_override.duplicate()
	_hard_floor.position = Vector2(0.0, max_depth)
	_apply_mode()


func _apply_mode() -> void:
	# Sekme modunda yüzeyde katı bir çarpışma şekli olur; yay modunda kapalıdır.
	_surface_shape.set_deferred("disabled", mode != Mode.RESTITUTION)
	var mat := _surface_body.physics_material_override
	if mat:
		mat.bounce = restitution
	_dents.clear()
	queue_redraw()


func toggle_mode() -> void:
	mode = Mode.SPRING if mode == Mode.RESTITUTION else Mode.RESTITUTION


func get_mode_name() -> String:
	if mode == Mode.RESTITUTION:
		return "Sekme modeli (restitution %.2f, kütleden bağımsız)" % restitution
	return "Yay modeli (kütleye duyarlı)"


func get_surface_y() -> float:
	return global_position.y


func _physics_process(_delta: float) -> void:
	_dents.clear()
	if mode == Mode.SPRING:
		for node in get_tree().get_nodes_in_group("trampoline_bodies"):
			var body := node as RigidBody2D
			# Testlerde birden fazla dünya olabilir; yalnızca kendi dünyamızdaki gövdeler.
			if body and body.get_world_2d() == get_world_2d():
				_apply_spring(body)
	queue_redraw()


func _apply_spring(body: RigidBody2D) -> void:
	# Tüm hesap trambolinin kendi koordinatında yapılır: yerel -y yüzeyin "yukarısı"dır.
	# Böylece aynı kod düz zemin ve döndürülmüş (açılı) trambolinler için çalışır.
	var points: PackedVector2Array = body.get("contact_points")
	var half_w: float = width * 0.5
	var world_to_local: Transform2D = global_transform.affine_inverse()
	var body_xf: Transform2D = body.global_transform
	var down: Vector2 = global_transform.y.normalized()   # yüzeye dik, içeri doğru
	var along: Vector2 = global_transform.x.normalized()  # yüzey boyunca
	var deepest := Vector2(0.0, 0.0)

	for p: Vector2 in points:
		var gp: Vector2 = body_xf * p
		var lp: Vector2 = world_to_local * gp
		var depth: float = lp.y
		if depth <= 0.0 or depth > max_depth + 20.0 or absf(lp.x) > half_w:
			continue
		var r: Vector2 = gp - body.global_position
		# Noktanın hızı = gövde hızı + açısal hız x kol.
		var pv: Vector2 = body.linear_velocity + Vector2(-r.y, r.x) * body.angular_velocity
		var v_in: float = pv.dot(down)
		# Zemin yalnızca dışarı iter, asla içeri çekmez.
		# Çökme max_depth ile sınırlı: gövde bir köşeye sıkışsa bile kuvvet patlamasın.
		var push: float = maxf(stiffness_per_point * minf(depth, max_depth) + damping_per_point * v_in, 0.0)
		var slide: float = -lateral_friction_per_point * pv.dot(along)
		body.apply_force(-down * push + along * slide, r)
		if depth > deepest.y:
			deepest = Vector2(lp.x, depth)

	var id: int = body.get_instance_id()
	if deepest.y > 0.0:
		# Temas yeni başladıysa ve gövde hızla geldiyse sekme sesi.
		if not _touching.get(id, false):
			var v_in_body: float = body.linear_velocity.dot(down)
			if v_in_body > 300.0:
				var sfx: Node = get_node_or_null("/root/Sfx")
				if sfx:
					sfx.call("play", "bounce", -14.0 + clampf(v_in_body / 1200.0, 0.0, 1.0) * 10.0,
						randf_range(0.9, 1.1), 0.06)
		_touching[id] = true
		_dents.append(deepest)
		# Karaktere "bu adımda bir trambolindeydin, yukarın şu yön" bilgisini ver (zıplama için).
		if body.has_method("notify_trampoline_contact"):
			body.call("notify_trampoline_contact", -down)
	else:
		_touching[id] = false


func _sag_at(x: float) -> float:
	var sag: float = 0.0
	for d: Vector2 in _dents:
		var dist: float = absf(x - d.x)
		var falloff: float = 1.0 if dist < 20.0 else clampf(1.0 - (dist - 20.0) / 260.0, 0.0, 1.0)
		sag = maxf(sag, d.y * smoothstep(0.0, 1.0, falloff))
	# Kenarlarda yüzey çerçeveye bağlı kalsın.
	var edge: float = 1.0 - pow(absf(x) / (width * 0.5), 6.0)
	return sag * edge


func _draw() -> void:
	if unified:
		_draw_unified()
		return
	var hw: float = width * 0.5
	# Boyalı arenalara uysun: koyu ahşap çerçeve, gerili deri yüzey (arenalar dev kam davullarıdır).
	var wood := Color(0.16, 0.1, 0.06)
	var wood_hi := Color(0.46, 0.31, 0.17)
	# Sert taban (yarı saydam gölge)
	draw_rect(Rect2(-hw, max_depth, width, 14.0), Color(0.05, 0.035, 0.025, 0.55))
	# Çerçeve direkleri
	draw_line(Vector2(-hw, -6.0), Vector2(-hw, max_depth), wood, 9.0)
	draw_line(Vector2(hw, -6.0), Vector2(hw, max_depth), wood, 9.0)
	draw_line(Vector2(-hw, -4.0), Vector2(-hw, max_depth - 2.0), wood_hi, 3.0)
	draw_line(Vector2(hw, -4.0), Vector2(hw, max_depth - 2.0), wood_hi, 3.0)

	if mode == Mode.RESTITUTION:
		draw_rect(Rect2(-hw, 0.0, width, 10.0), Color(0.62, 0.47, 0.3, 0.92))
		return

	var pts := PackedVector2Array()
	var steps: int = int(width / 16.0)
	for i in steps + 1:
		var x: float = -hw + width * float(i) / float(steps)
		pts.append(Vector2(x, _sag_at(x)))
	var hide_col := Color(0.6, 0.45, 0.28, 0.9)
	var down := Vector2(0.0, 10.0)
	for i in pts.size() - 1:  # deri şerit: parça parça dörtgen (düz yüzeyde de güvenli)
		draw_colored_polygon(PackedVector2Array([pts[i], pts[i + 1], pts[i + 1] + down, pts[i] + down]), hide_col)
	draw_polyline(pts, Color(0.1, 0.065, 0.04), 7.0, true)
	draw_polyline(pts, Color(0.88, 0.74, 0.52), 3.0, true)


## Birleşik davul derisi: dokulu deri şeridi; çöken yerde koyu, gerili çukur.
func _draw_unified() -> void:
	var hw: float = width * 0.5
	var x0: float = maxf(-hw, clip_x.x)
	var x1: float = minf(hw, clip_x.y)
	if x1 <= x0:
		return
	if texture_repeat != CanvasItem.TEXTURE_REPEAT_ENABLED:
		texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	var steps: int = maxi(int((x1 - x0) / 14.0), 1)
	var pts := PackedVector2Array()
	for i in steps + 1:
		var x: float = lerpf(x0, x1, float(i) / float(steps))
		pts.append(Vector2(x, _sag_at(x)))
	var hide_tex: Texture2D = load("res://assets/arena/tex/hide.png") if ResourceLoader.exists("res://assets/arena/tex/hide.png") else null
	var down := Vector2(0.0, 10.0)
	for i in pts.size() - 1:
		var a: Vector2 = pts[i]
		var b: Vector2 = pts[i + 1]
		# Çukur: dinlenme hattı ile çöken deri arası gerili, gölgeli deri.
		if a.y > 0.5 or b.y > 0.5:
			draw_colored_polygon(PackedVector2Array([Vector2(a.x, 0.0), Vector2(b.x, 0.0), b, a]), Color(0.32, 0.22, 0.13, 0.85))
		var quad := PackedVector2Array([a, b, b + down, a + down])
		if hide_tex:
			var uvs := PackedVector2Array()
			for q in quad:
				uvs.append(q / 102.4)
			draw_polygon(quad, PackedColorArray([Color.WHITE]), uvs, hide_tex)
		else:
			draw_colored_polygon(quad, Color(0.6, 0.45, 0.28, 0.95))
	draw_polyline(pts, Color(0.1, 0.065, 0.04), 5.0, true)
	draw_polyline(pts, Color(0.88, 0.74, 0.52), 2.0, true)
