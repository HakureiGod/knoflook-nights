class_name LightPillar
extends MeshInstance3D
## A pillar of light behind the hero at a new level. Runs in real time, also in slow motion.

const PILLAR_SHADER := preload("res://assets/shaders/pillar.gdshader")
const SIZE := Vector2(1.75, 9.0)  # metres
const SECONDS := 0.6
const BEHIND := 0.05

var _age: float = SECONDS
var _look := ShaderMaterial.new()


func _init() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	var quad := QuadMesh.new()
	quad.size = SIZE
	_look.shader = PILLAR_SHADER
	_look.set_shader_parameter("size", SIZE)
	quad.material = _look
	mesh = quad
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	visible = false


## Drawn once, completely see-through, when the game starts: the graphics chip prepares it then, and not
## with a hiccup in the middle of the first level-up. It has to be in sight for that.
func warm_up(foot: Vector3) -> void:
	position = foot
	_look.set_shader_parameter("part", 1.0)
	set_process(false)
	visible = true
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	visible = _age < SECONDS
	set_process(true)


func start(foot: Vector3) -> void:
	position = foot + Vector3(0.0, SIZE.y / 2.0, -BEHIND)
	_age = 0.0
	visible = true


func _process(delta: float) -> void:
	if not visible:
		return
	_age += delta / Engine.time_scale
	visible = _age < SECONDS
	_look.set_shader_parameter("part", clampf(_age / SECONDS, 0.0, 1.0))
