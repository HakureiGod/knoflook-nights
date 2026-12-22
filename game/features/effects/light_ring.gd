class_name LightRing
extends MeshInstance3D
## A ring of light that runs over the ground from the hero, at every new level. In real time,
## also in slow motion.

const RING_SHADER := preload("res://assets/shaders/ring.gdshader")
const REACH := 7.0  # metres
const SECONDS := 0.5
const ABOVE_GROUND := 0.03

var _age: float = SECONDS
var _reach: float = REACH
var _look := ShaderMaterial.new()


func _init() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	var plane := PlaneMesh.new()
	plane.size = Vector2.ONE * REACH * 2.0
	_look.shader = RING_SHADER
	plane.material = _look
	mesh = plane
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	visible = false


func start(foot: Vector3, reach: float) -> void:
	_reach = reach
	position = foot + Vector3(0.0, ABOVE_GROUND, 0.0)
	_age = 0.0
	visible = true


func _process(delta: float) -> void:
	if not visible:
		return
	_age += delta / Engine.time_scale
	visible = _age < SECONDS
	var part := clampf(_age / SECONDS, 0.0, 1.0)
	_look.set_shader_parameter("radius", _reach * (1.0 - (1.0 - part) * (1.0 - part)))
	_look.set_shader_parameter("strength", 1.0 - part)
