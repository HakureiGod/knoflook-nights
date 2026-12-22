class_name GarlicCloud
extends MeshInstance3D
## A cloud round the hero that hurts everything inside it, again and again.

const CLOUD_SHADER := preload("res://assets/shaders/cloud.gdshader")
const ABOVE_GROUND := 0.02
const ROOM := 1.3  # the mesh is larger than the cloud, for its uneven edge

var _kind := WeaponKind.load_one(&"garlic_cloud")
var _look := ShaderMaterial.new()


func _init() -> void:
	var plane := PlaneMesh.new()
	plane.size = Vector2.ONE * _kind.reach * 2.0 * ROOM
	_look.shader = CLOUD_SHADER
	_look.set_shader_parameter("reach", _kind.reach)
	plane.material = _look
	mesh = plane
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


## Call once every horde tick.
func tick(horde: Horde, place: Vector2) -> void:
	horde.hurt_round(place, _kind)


## Call once a frame.
func follow(foot: Vector3) -> void:
	position = foot + Vector3(0.0, ABOVE_GROUND, 0.0)
