class_name TreasureMap
extends RefCounted
## The X's in the ground, each with a gift under it. They are all there from the start (Layout). Whoever stands on one digs
## it up.

signal scooped(place: Vector2)  ## another shovel of soil

const REACH := 1.1  # metres
const SCOOPS := 4
const SCOOP_TICKS := 9
const HOLES := 6  # as many stay open

class Mark:
	var place: Vector2
	var is_known: bool = false  ## it is on the map before you were near
	var dug: int = 0  ## ticks of digging. They stay when you step off

var marks: Array[Mark] = []
var nearest: Mark  ## to the hero; null while there is none
var is_digging: bool = false
var count: int = 0  ## how many were dug up tonight
var holes := PackedVector2Array()  ## where they were, the newest last


func add(place: Vector2) -> void:
	var mark := Mark.new()
	mark.place = place
	mark.is_known = marks.is_empty() and count == 0  # the first one: something to go to at once
	marks.append(mark)
	if nearest == null:
		nearest = mark


## Of the nearest one; INF while there is none.
func place() -> Vector2:
	return nearest.place if nearest != null else Vector2.INF


func dug_part() -> float:
	return float(nearest.dug) / (SCOOPS * SCOOP_TICKS) if nearest != null else 0.0


## Call it every horde tick. may_dig: not during a level-up, for example. Returns true when the gift is out.
func tick(hero: Vector2, may_dig: bool) -> bool:
	is_digging = false
	_look_round(hero)
	if nearest == null or not may_dig or nearest.place.distance_to(hero) > REACH:
		return false
	is_digging = true
	if nearest.dug % SCOOP_TICKS == 0:
		scooped.emit(nearest.place)
	nearest.dug += 1
	if dug_part() < 1.0:
		return false
	is_digging = false
	holes.append(nearest.place)
	if holes.size() > HOLES:
		holes.remove_at(0)
	count += 1
	marks.erase(nearest)
	_look_round(hero)
	return true


func _look_round(hero: Vector2) -> void:
	nearest = null
	for mark: Mark in marks:
		if nearest == null or mark.place.distance_squared_to(hero) < nearest.place.distance_squared_to(hero):
			nearest = mark
