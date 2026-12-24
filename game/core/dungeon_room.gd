class_name DungeonRoom
extends RefCounted
## The large room inside a dungeon. It lies far away in the same world, so everything that walks and fights works
## there just as it does outside. While the hero is in it, the map only knows this room.

const SIZE := Vector2i(18, 18)
const FAR_AWAY := Vector2i(1000, 0)  # squares from the building
const DOOR_WIDE := 2
const CAMERA_ASIDE := 3.5  # metres that the middle of the picture keeps from the walls
const CAMERA_ABOVE := 5.0
const CAMERA_BELOW := 5.5
const STEP_IN := 1.0  # metres from the door

var area: Rect2i
var pillars: Array[Vector2i] = []
var is_closed: bool = false  ## nobody gets out


## near: the building this room belongs to. standing: the pillars, counted from the corner of the room.
func _init(near: Vector2i, standing: Array[Vector2i]) -> void:
	area = Rect2i(near + FAR_AWAY, SIZE)
	for pillar: Vector2i in standing:
		pillars.append(area.position + pillar)


func is_floor(square: Vector2i) -> bool:
	return (area.has_point(square) and square not in pillars) or (not is_closed and doorway().has_point(square))


## The squares in the wall where you go in and out.
func doorway() -> Rect2i:
	return Rect2i(area.position.x + (SIZE.x - DOOR_WIDE) / 2, area.end.y, DOOR_WIDE, 1)


func door() -> Vector2:
	return Vector2(area.position.x + SIZE.x / 2.0, area.end.y)


## Where the hero stands after coming in.
func inside() -> Vector2:
	return door() - Vector2(0.0, STEP_IN)


func candle_places() -> PackedVector2Array:
	var places := PackedVector2Array()
	var middle := door().x
	for side: float in [-1.0, 1.0]:
		places.append(Vector2(middle + side * 4.2, area.position.y + 0.5))
		places.append(Vector2(middle + side * 1.6, area.end.y - 0.4))
		for part: float in [0.3, 0.65]:
			places.append(Vector2(middle + side * (SIZE.x / 2.0 - 0.5), area.position.y + SIZE.y * part))
	return places


## Where the camera looks when the hero is here: not too far past the walls.
func looked_at(hero: Vector2) -> Vector2:
	var seen := Rect2(area).grow_individual(-CAMERA_ASIDE, -CAMERA_ABOVE, -CAMERA_ASIDE, -CAMERA_BELOW)
	return hero.clamp(seen.position, seen.end)


func is_leaving(hero: Vector2) -> bool:
	return hero.y > area.end.y + 0.3
