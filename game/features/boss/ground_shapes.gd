class_name GroundShapes
extends RefCounted
## Flat things of a boss, drawn on the ground: a red lane that warns, a ring with gaps, a shadow.

const NEAREST := 4.0  # metres before the camera
const RED := Color("ff3b30")
const SHADOW := Color(0.02, 0.01, 0.05, 0.4)


static func on_screen(camera: Camera3D, place: Vector2) -> Vector2:
	return camera.unproject_position(Vector3(place.x, 0.0, place.y))


## The part of a line on the ground that lies in front of the camera: from and to, or nothing. What is behind it has no
## place on the screen.
static func in_front(camera: Camera3D, from: Vector2, to: Vector2) -> PackedVector2Array:
	var from_deep := _deep(camera, from) - NEAREST
	var to_deep := _deep(camera, to) - NEAREST
	if from_deep < 0.0 and to_deep < 0.0:
		return PackedVector2Array()
	if from_deep < 0.0:
		from = from.lerp(to, from_deep / (from_deep - to_deep))
	elif to_deep < 0.0:
		to = to.lerp(from, to_deep / (to_deep - from_deep))
	return PackedVector2Array([from, to])


static func _deep(camera: Camera3D, place: Vector2) -> float:
	return (Vector3(place.x, 0.0, place.y) - camera.global_position).dot(-camera.global_basis.z)


static func draw_shadow(canvas: Node2D, camera: Camera3D, place: Vector2, wide: float, colour: Color = SHADOW) -> void:
	canvas.draw_set_transform(on_screen(camera, place).round(), 0.0, Vector2(1.0, 0.45))
	canvas.draw_circle(Vector2.ZERO, wide, colour)
	canvas.draw_set_transform(Vector2.ZERO)


## It fades in and fills up from the side of the boss. part: 0 to 1; wide: metres, to both sides.
static func draw_lane(canvas: Node2D, camera: Camera3D, from: Vector2, to: Vector2, wide: float, part: float) -> void:
	var side := (to - from).normalized().orthogonal() * wide
	var strength := smoothstep(0.0, 0.3, part)
	for length: float in [1.0, part]:
		var end := from.lerp(to, length)
		var one := in_front(camera, from + side, end + side)
		var other := in_front(camera, from - side, end - side)
		if one.is_empty() or other.is_empty():
			continue
		var corners := PackedVector2Array([on_screen(camera, one[0]), on_screen(camera, one[1]), on_screen(camera, other[1]), on_screen(camera, other[0])])
		if corners[0].distance_to(corners[1]) < 1.0:
			continue
		canvas.draw_colored_polygon(corners, Color(RED, 0.26 * strength))
		if length == 1.0:
			corners.append(corners[0])
			canvas.draw_polyline(corners, Color(RED, strength), 1.5)


## In as few strokes as it has pieces. thick: how much wider than a ring of sound its lines are.
static func draw_ring(canvas: Node2D, camera: Camera3D, ring: GiantBat.Ring, sound: Color, thick: float = 1.0) -> void:
	var strength := ring.strength()
	for line: int in 3:
		var colour := Color(sound, strength * [0.95, 0.5, 0.22][line])
		var stroke := PackedVector2Array()
		for number: int in GiantBat.PARTS + 1:
			var is_gone := number == GiantBat.PARTS or ring.is_gone[number]
			if not is_gone or not stroke.is_empty():
				stroke.append(on_screen(camera, ring.middle
					+ Vector2.from_angle(TAU * (number - 0.5) / GiantBat.PARTS) * maxf(0.0, ring.metres - line * 0.28)))
			if is_gone and not stroke.is_empty():
				canvas.draw_polyline(stroke, colour, [3.0, 2.0, 2.0][line] * thick)
				stroke.clear()
