class_name Tunnel
extends ColorRect
## The way out of the Old Mine. You fly through it for as long as the world outside isn't ready yet; then the end comes
## near, and through it you see what lies behind this picture.

const SHADER := preload("res://assets/shaders/tunnel.gdshader")
const ART := "res://assets/art/mine/"
const SPEED := 25.0  # metres per second
const END_SEEN := 33.0  # metres
const GETS_LIGHT := 0.3  # seconds
const AT_LEAST := 0.35  # seconds before the end comes near

var is_out: bool = false

var _age: float = 0.0
var _gone: float = 0.0
var _left: float = END_SEEN
var _look := ShaderMaterial.new()


## pixels: the size of the world's picture in game pixels. outside: the light at the end.
func _init(pixels: Vector2i, outside: Color) -> void:
	_look.shader = SHADER
	_look.set_shader_parameter("rock", load(ART + "rock.png"))
	_look.set_shader_parameter("ground", load(ART + "floor.png"))
	_look.set_shader_parameter("pixels", Vector2(pixels))
	_look.set_shader_parameter("outside", outside)
	material = _look
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	fly(0.0, false)


func fly(delta: float, is_ready: bool) -> void:
	_age += delta
	_gone += SPEED * delta
	if is_ready and _age >= AT_LEAST:
		_left -= SPEED * delta
	is_out = _left <= 0.0
	visible = not is_out
	_look.set_shader_parameter("gone", _gone)
	_look.set_shader_parameter("left", maxf(0.01, _left))
	_look.set_shader_parameter("shown", minf(1.0, _age / GETS_LIGHT))
