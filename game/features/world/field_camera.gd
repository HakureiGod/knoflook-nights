class_name FieldCamera
extends Camera3D
## Looks down at the hero from an angle, without turning. Pictures at the hero's distance are shown at
## exactly their own size: one art pixel is one game pixel.
##
## Two styles to choose from. DEEP has perspective: further away is smaller. FLAT has none: every picture
## keeps its size everywhere, and the camera moves in whole pixels so the ground never shimmers.

enum Style { DEEP, FLAT }

const DISTANCE := 25.0
const PIXELS_PER_METRE := 16.0
const DEEP_TILT := deg_to_rad(50.0)
## The flat camera's tilt makes a metre of ground exactly 12 pixels high, so the ground's pixels always
## fall the same way.
const FLAT_PIXELS_PER_METRE_DOWN := 12.0
const FLAT_TILT := asin(FLAT_PIXELS_PER_METRE_DOWN / PIXELS_PER_METRE)
## The camera looks a little above the feet, at the hero's middle.
const LOOK_AT := Vector3(0.0, 0.6, 0.0)

var style := Style.DEEP

var _pixels := Vector2i(216, 480)


func _init() -> void:
	near = 1.0
	far = 200.0
	keep_aspect = Camera3D.KEEP_HEIGHT
	_set_up()


## pixels: the size of the world's picture in game pixels.
func fit(pixels: Vector2i) -> void:
	_pixels = pixels
	_set_up()


func use_style(wanted: Style) -> void:
	style = wanted
	_set_up()


func tilt() -> float:
	return DEEP_TILT if style == Style.DEEP else FLAT_TILT


## The nearest place on whole pixels, for the flat camera. The deep one has no such grid.
func on_pixels(point: Vector3) -> Vector3:
	if style == Style.DEEP:
		return point
	return Vector3(snappedf(point.x, 1.0 / PIXELS_PER_METRE), point.y,
		snappedf(point.z, 1.0 / FLAT_PIXELS_PER_METRE_DOWN))


func follow(point: Vector3) -> void:
	position = on_pixels(point) + LOOK_AT + Vector3(0.0, sin(tilt()), cos(tilt())) * DISTANCE


## Half the width you can see at the hero, in metres.
func half_width() -> float:
	return _pixels.x / 2.0 / PIXELS_PER_METRE


## How much wider the view gets with every metre further away, as a part of half_width().
func widening() -> float:
	return cos(tilt()) / DISTANCE if style == Style.DEEP else 0.0


## How far the ground below the hero can be seen, in metres.
func sight_below() -> float:
	if style == Style.FLAT:
		return _pixels.y / 2.0 / FLAT_PIXELS_PER_METRE_DOWN
	var height := sin(tilt()) * DISTANCE + LOOK_AT.y
	return cos(tilt()) * DISTANCE - height / tan(tilt() + _half_angle())


func _set_up() -> void:
	rotation = Vector3(-tilt(), 0.0, 0.0)
	if style == Style.DEEP:
		projection = Camera3D.PROJECTION_PERSPECTIVE
		fov = rad_to_deg(2.0 * _half_angle())
	else:
		projection = Camera3D.PROJECTION_ORTHOGONAL
		size = _pixels.y / PIXELS_PER_METRE


func _half_angle() -> float:
	return atan(_pixels.y / 2.0 / PIXELS_PER_METRE / DISTANCE)
