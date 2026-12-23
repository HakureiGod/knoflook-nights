class_name Breakables
extends RefCounted
## Puts the breakable things of the map on the field when the hero comes near. There they stand among the
## enemies, so every weapon hits them. What is broken stays broken all night.

const LOOK_EVERY := 10  # ticks
const CLOVES := 4  # that fall out of one
const SPREAD := 0.7  # metres

var _map: EndlessMap
var _kinds: Array[EnemyKind]
var _broken: Dictionary[Vector2i, bool] = {}
var _wait: int = 0


func _init(map: EndlessMap, kinds: Array[EnemyKind]) -> void:
	_map = map
	_kinds = kinds


## Call it every horde tick.
func tick(horde: Horde, hero: Vector2) -> void:
	_wait -= 1
	if _wait > 0:
		return
	_wait = LOOK_EVERY
	var standing: Dictionary[Vector2i, bool] = {}
	for i: int in horde.count:
		if _kinds[horde.kind[i]].stands():
			standing[_map.object_cell(Vector2(horde.x[i], horde.z[i]))] = true
	var middle := _map.object_cell(hero)
	for y: int in range(middle.y - 2, middle.y + 2):
		for x: int in range(middle.x - 1, middle.x + 2):
			var cell := Vector2i(x, y)
			if _broken.has(cell) or standing.has(cell):
				continue
			var object := _map.object_in(cell)
			if object.is_empty() or not horde.is_near(object.place, hero):
				continue
			var kind := EnemyKind.find(_kinds, object.kind)
			horde.add_at(kind, _kinds[kind].health, object.place, Vector2.ZERO)


func has_broken(place: Vector2) -> void:
	_broken[_map.object_cell(place)] = true


## Where the cloves of a broken thing land.
static func clove_places(place: Vector2) -> PackedVector2Array:
	var places := PackedVector2Array()
	for number: int in CLOVES:
		places.append(place + Vector2.from_angle(TAU * (number + 0.5) / CLOVES) * SPREAD)
	return places


## What each of them is worth: more later in the night, when a level takes more.
static func clove_worth(seconds: float) -> int:
	return 1 + int(seconds / 150.0)
