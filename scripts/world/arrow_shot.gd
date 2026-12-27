extends Node3D
## Okçu atlının oku: yerde kızıl halka belirir, önce Kayra'yı izler, sonra durur; ok halkanın ortasına iner.

const FOLLOW := 0.75               # halka bu süre Kayra'yı izler
const WAIT := 0.65                 # durduktan sonra kaçmak için kalan süre
const RADIUS := 1.05
const FLY := 0.32

var lat: float = 0.0
var left: float = FOLLOW + WAIT
var _ring: MeshInstance3D
var _arrow: Node3D
var _mat: StandardMaterial3D


func _ready() -> void:
	_mat = StandardMaterial3D.new()
	_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_mat.albedo_color = Color(1.0, 0.16, 0.08, 0.85)
	_mat.no_depth_test = true
	_ring = MeshInstance3D.new()
	var t := TorusMesh.new()
	t.inner_radius = RADIUS - 0.09
	t.outer_radius = RADIUS
	_ring.mesh = t
	_ring.scale.y = 0.15
	_ring.material_override = _mat
	_ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_ring)
	_arrow = Node3D.new()
	_arrow.visible = false
	add_child(_arrow)
	for d in [[0.012, 0.85, 0.0, Color(0.35, 0.22, 0.12)], [0.035, 0.16, 0.36, Color(0.75, 0.70, 0.62)]]:
		var m := MeshInstance3D.new()
		var c := CylinderMesh.new()
		c.top_radius = d[0]
		c.bottom_radius = d[0]
		c.height = d[1]
		m.mesh = c
		m.position.z = d[2]
		m.rotation.x = PI / 2
		var mt := StandardMaterial3D.new()
		mt.albedo_color = d[3]
		m.material_override = mt
		_arrow.add_child(m)


## ground: halkanın yeri; from: okçunun eli. Ok indiği karede true döner.
func fly(delta: float, ground: Vector3, from: Vector3) -> bool:
	left -= delta
	position = ground + Vector3.UP * 0.12
	_ring.scale = Vector3(1, 0.15, 1) * (1.0 + 0.5 * maxf(0.0, left - WAIT))
	_mat.albedo_color.a = 0.45 if left > WAIT else 0.95
	if left < FLY:
		_arrow.visible = true
		var k: float = 1.0 - maxf(0.0, left) / FLY
		var a: Vector3 = from - position
		_arrow.position = a.lerp(Vector3(0, 0.15, 0), k) + Vector3.UP * sin(PI * k) * 0.9
		var dir: Vector3 = (Vector3(0, -0.4, 0) - _arrow.position).normalized()
		_arrow.basis = Basis.looking_at(-dir, Vector3.RIGHT if absf(dir.y) > 0.95 else Vector3.UP)
	return left <= 0.0


## Ok yere saplanmış kalır, birkaç saniye sonra kaybolur.
func stick() -> void:
	_ring.visible = false
	get_tree().create_timer(4.0).timeout.connect(queue_free)
