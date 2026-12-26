class_name Diggers
extends RefCounted
## Enemies that come up out of the ground, or out of shallow water. First the soil moves there for a moment, or there
## are bubbles, as a warning.

const WARNING := 1.1  # seconds
const RISING := 0.4  # from the first bit of its head to its feet
const SOIL_STAYS := 0.7

## Someone is on the way up here.
signal dug(place: Vector2)

class Digger:
	var place: Vector2
	var kind: int
	var health: int
	var age: float = 0.0  ## seconds since the soil began to move
	var is_up: bool = false
	var is_wet: bool = false

var all: Array[Digger] = []


func dig(place: Vector2, kind: int, health: int, is_wet: bool = false) -> void:
	var one := Digger.new()
	one.place = place
	one.kind = kind
	one.health = health
	one.is_wet = is_wet
	all.append(one)
	dug.emit(place)


func waiting() -> int:
	return all.filter(func(one: Digger) -> bool: return not one.is_up).size()


func clear() -> void:
	all.clear()


## Call it every horde tick.
func tick(horde: Horde) -> void:
	if all.is_empty():
		return
	for one: Digger in all:
		one.age += Horde.TICK
		if not one.is_up and one.age >= WARNING:
			one.is_up = true
			horde.add_at(one.kind, one.health, one.place, Vector2.ZERO)
			horde.rising[horde.count - 1] = RISING
	all = all.filter(func(one: Digger) -> bool: return one.age < WARNING + RISING + SOIL_STAYS)
