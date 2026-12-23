class_name SunView
extends Node2D
## The edge of the sunlight while it sweeps over the field.

const TAIL := 9.0  # metres of light behind the edge
const STRIPES := 12

var _sunrise: Sunrise
var _camera: Camera3D
var _colour := Color.WHITE


func _init(camera: Camera3D) -> void:
	_camera = camera


## null: no light.
func use(sunrise: Sunrise, colour: Color = Color.WHITE) -> void:
	_sunrise = sunrise
	_colour = colour
	visible = sunrise != null


func _process(_delta: float) -> void:
	if visible:
		queue_redraw()


func _draw() -> void:
	if _sunrise == null or not _sunrise.is_shining():
		return
	var wide := get_viewport_rect().size.x
	var bottom := _height_of(_sunrise.front)
	for stripe: int in STRIPES:
		var top := _height_of(_sunrise.front - TAIL * (stripe + 1) / STRIPES)
		draw_rect(Rect2(0.0, top, wide, bottom - top), Color(_colour, 0.5 * (1.0 - float(stripe) / STRIPES)))
		bottom = top
	draw_rect(Rect2(0.0, _height_of(_sunrise.front) - 1.0, wide, 3.0), Color(1.0, 0.95, 0.75, 0.9))


func _height_of(z: float) -> float:
	return roundf(_camera.unproject_position(Vector3(_camera.position.x, 0.0, z)).y)
