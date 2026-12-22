class_name FieldCamera
extends Camera3D
## Looks down at the hero from an angle, without turning. Pictures at the hero's distance are shown at
## exactly their own size: one art pixel is one game pixel.

const TILT := deg_to_rad(50.0)
const DISTANCE := 25.0
const PIXELS_PER_METRE := 16.0
## The camera looks a little above the feet, at the hero's middle.
const LOOK_AT := Vector3(0.0, 0.6, 0.0)


func _init() -> void:
	rotation = Vector3(-TILT, 0.0, 0.0)
	near = 1.0
	far = 200.0


func fit(pixels: Vector2i) -> void:
	keep_aspect = Camera3D.KEEP_HEIGHT
	fov = rad_to_deg(2.0 * atan(pixels.y / 2.0 / PIXELS_PER_METRE / DISTANCE))


func follow(point: Vector3) -> void:
	position = point + LOOK_AT + Vector3(0.0, sin(TILT), cos(TILT)) * DISTANCE
