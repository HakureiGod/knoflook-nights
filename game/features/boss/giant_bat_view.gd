class_name GiantBatView
extends SpriteBatch
## What belongs to the giant bat: its shadow, the red lane before it swoops, its rings of sound, and the stones that
## fall. The flat things are drawn on on_ground.

const NEAREST := 4.0  # metres before the camera
const STONE := preload("res://assets/art/boss/stone.png")
const MOST := 30
const FALL_SECONDS := 0.4
const FALLS_FROM := 9.0  # metres
const RED := Color("ff3b30")
const SOUND := Color("c8fbff")
const SHADOW := Color(0.02, 0.01, 0.05, 0.4)

var on_ground := Node2D.new()

var _camera: Camera3D
var _bat: GiantBat
var _place := Vector2.ZERO


func _init(camera: Camera3D) -> void:
	super(SpriteSheet.new({&"stone": STONE}), MOST)
	let_glow(0.5)
	never_hide()
	_camera = camera
	on_ground.draw.connect(_draw_ground)


## bat: null while there is none. place: where it is now.
func show_bat(bat: GiantBat, place: Vector2) -> void:
	var was_there := _bat != null
	_bat = bat
	_place = place
	multimesh.visible_instance_count = 0
	if bat != null or was_there:
		on_ground.queue_redraw()
	if bat == null:
		return
	for root: Boss.Root in bat.roots:
		var left := Boss.Root.WARNING - root.age
		if left > 0.0 and left < FALL_SECONDS and multimesh.visible_instance_count < MOST:
			var part := left / FALL_SECONDS
			add(&"stone", Vector3(root.place.x, FALLS_FROM * (1.0 - (1.0 - part) * (1.0 - part)), root.place.y))


func _on_screen(place: Vector2) -> Vector2:
	return _camera.unproject_position(Vector3(place.x, 0.0, place.y))


func _draw_ground() -> void:
	if _bat == null:
		return
	on_ground.draw_set_transform(_on_screen(_place).round(), 0.0, Vector2(1.0, 0.45))
	on_ground.draw_circle(Vector2.ZERO, 22.0 - _bat.height * 5.0, SHADOW)
	on_ground.draw_set_transform(Vector2.ZERO)
	if _bat.lane_part() > 0.0:
		_draw_lane(_bat.lane_part())
	for ring: GiantBat.Ring in _bat.rings:
		_draw_ring(ring)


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


## It fades in and fills up from the bat's side.
func _draw_lane(part: float) -> void:
	var way := (_bat.lane_to - _bat.lane_from).normalized()
	var side := way.orthogonal() * GiantBat.SWOOP_WIDE
	var strength := smoothstep(0.0, 0.3, part)
	for length: float in [1.0, part]:
		var end := _bat.lane_from.lerp(_bat.lane_to, length)
		var one := in_front(_camera, _bat.lane_from + side, end + side)
		var other := in_front(_camera, _bat.lane_from - side, end - side)
		if one.is_empty() or other.is_empty():
			continue
		var corners := PackedVector2Array([_on_screen(one[0]), _on_screen(one[1]), _on_screen(other[1]), _on_screen(other[0])])
		if corners[0].distance_to(corners[1]) < 1.0:
			continue
		on_ground.draw_colored_polygon(corners, Color(RED, 0.26 * strength))
		if length == 1.0:
			corners.append(corners[0])
			on_ground.draw_polyline(corners, Color(RED, strength), 1.5)


## In as few strokes as it has pieces.
func _draw_ring(ring: GiantBat.Ring) -> void:
	var strength := ring.strength()
	for line: int in 3:
		var colour := Color(SOUND, strength * [0.95, 0.5, 0.22][line])
		var stroke := PackedVector2Array()
		for number: int in GiantBat.PARTS + 1:
			var is_gone := number == GiantBat.PARTS or ring.is_gone[number]
			if not is_gone or not stroke.is_empty():
				stroke.append(_on_screen(ring.middle
					+ Vector2.from_angle(TAU * (number - 0.5) / GiantBat.PARTS) * maxf(0.0, ring.metres - line * 0.28)))
			if is_gone and not stroke.is_empty():
				on_ground.draw_polyline(stroke, colour, [3.0, 2.0, 2.0][line])
				stroke.clear()
