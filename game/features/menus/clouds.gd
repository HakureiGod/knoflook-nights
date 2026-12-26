class_name Clouds
extends ColorRect
## What hides the world while you travel: clouds, the fog of the marsh, or the dark of a mine. Over a place you can't enter yet a part of it
## stays.

const SHADER := preload("res://assets/shaders/clouds.gdshader")
const LOCKED := 0.47
const SHAPES_COME := 2.5  # per second
const TURNS := 5.0  # per second
const SKY: Array[Color] = [Color("7f9cc0"), Color("48648f"), Color("2b3f6a")]
const FOG: Array[Color] = [Color("93a89f"), Color("6f8583"), Color("536a6e")]
const DARK: Array[Color] = [Color("3a3052"), Color("1f1932"), Color.BLACK]

var part: float = 0.0

var _seconds: float = 0.0
var _bright := SKY  # what they are when they are not dark
var _dark: float = 0.0  # 0: clouds, 1: the dark
var _dark_wanted: float = 0.0
var _shapes: float = 1.0  # how much you see of the shapes in the thick of it
var _look := ShaderMaterial.new()


func _init() -> void:
	_look.shader = SHADER
	material = _look
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	hide()
	use(false)


func _process(delta: float) -> void:
	visible = part > 0.0
	if _dark != _dark_wanted:
		_dark = move_toward(_dark, _dark_wanted, delta * TURNS)
		_show_colours()
	if visible:
		_seconds += minf(delta, 0.05) * (0.25 + part)
		_shapes = minf(1.0, _shapes + delta * SHAPES_COME)
		_look.set_shader_parameter("shapes", maxf(0.0, _shapes))
		_look.set_shader_parameter("part", part)
		_look.set_shader_parameter("seconds", _seconds)


func use(is_dark: bool, bright: Array[Color] = SKY) -> void:
	turn(is_dark, bright)
	_dark = _dark_wanted
	_show_colours()


## Everything is black at first, and slowly gets its shapes.
func begin_black() -> void:
	_shapes = -0.35  # it stays black for a moment


## The same, but the one fades into the other.
func turn(is_dark: bool, bright: Array[Color] = SKY) -> void:
	if not is_dark:
		_bright = bright
	_dark_wanted = 1.0 if is_dark else 0.0


func _show_colours() -> void:
	for number: int in 3:
		_look.set_shader_parameter(["edge", "middle", "deep"][number], _bright[number].lerp(DARK[number], _dark))


## pixels: the size of the world's picture in game pixels.
func fit(pixels: Vector2i) -> void:
	_look.set_shader_parameter("pixels", Vector2(pixels))
