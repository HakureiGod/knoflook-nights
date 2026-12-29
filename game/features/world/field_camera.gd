class_name FieldCamera
extends Camera3D
## Looks down at the hero from an angle, with perspective and without turning. The ground gets
## smaller further away; standing pictures don't: one art pixel is always one game pixel (sprite.gdshader).
##
## Chosen in Milestone 0 over a camera without perspective (that version is in Git, 0.0.6-alpha).

const TILT := deg_to_rad(50.0)
const DISTANCE := 25.0
const MOST_ABOVE := 70.0  # metres
const PIXELS_PER_METRE := 16.0
## The camera looks a little above the feet, at the hero's middle.
const LOOK_AT := Vector3(0.0, 0.6, 0.0)

var _pixels := Vector2i(216, 480)


func _init() -> void:
	near = 1.0
	far = 200.0
	keep_aspect = Camera3D.KEEP_HEIGHT
	rotation = Vector3(-TILT, 0.0, 0.0)
	fit(_pixels)


## pixels: the size of the world's picture in game pixels.
func fit(pixels: Vector2i) -> void:
	_pixels = pixels
	fov = rad_to_deg(2.0 * _half_angle())


## Turns up from its usual angle, by this many radians. It stays where it is.
func look_up(angle: float) -> void:
	rotation.x = angle - TILT


func follow(point: Vector3) -> void:
	position = point + LOOK_AT + Vector3(0.0, sin(TILT), cos(TILT)) * DISTANCE


## Moves the picture this many game pixels out of its place.
func shift(pixels: Vector2) -> void:
	h_offset = pixels.x / PIXELS_PER_METRE
	v_offset = pixels.y / PIXELS_PER_METRE


## Half the width you can see at the hero, in metres.
func half_width() -> float:
	return _pixels.x / 2.0 / PIXELS_PER_METRE


## How much wider the view gets with every metre further away, as a part of half_width().
func widening() -> float:
	return cos(TILT) / DISTANCE


## How far the ground below the hero can be seen, in metres.
func sight_below() -> float:
	var height := sin(TILT) * DISTANCE + LOOK_AT.y
	return cos(TILT) * DISTANCE - height / tan(TILT + _half_angle())


## And how far above the hero.
func sight_above() -> float:
	var height := sin(TILT) * DISTANCE + LOOK_AT.y
	return minf(MOST_ABOVE, height / tan(maxf(0.05, TILT - _half_angle())) - cos(TILT) * DISTANCE)


func _half_angle() -> float:
	return atan(_pixels.y / 2.0 / PIXELS_PER_METRE / DISTANCE)
