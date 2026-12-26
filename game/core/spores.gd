class_name Spores
extends RefCounted
## What the mushrooms of the marsh leave behind when they die: they swell up, burst, and then there is a cloud of
## poison for a while. It hurts only the hero.

## A cloud is there now.
signal burst(place: Vector2)

const RADIUS := 1.7  # metres; as wide as the picture on the ground
const HERO_IN := 0.15  # metres the hero can be in it unhurt
const SWELLS := 0.8  # seconds; time to step away
const SECONDS := 3.5
const GOES := 0.5  # seconds to fade away; it doesn't hurt then
const DAMAGE := 14
const MOST := 6  # those that die after that leave none

class Cloud:
	var place: Vector2
	var age: float = -SWELLS  ## seconds since it burst

	func hurts() -> bool:
		return age >= 0.0 and age < SECONDS

var all: Array[Cloud] = []


func clear() -> void:
	all.clear()


## Returns whether there was room for it.
func leave(place: Vector2) -> bool:
	if all.size() >= MOST:
		return false
	var cloud := Cloud.new()
	cloud.place = place
	all.append(cloud)
	return true


## Call it every horde tick.
func tick() -> void:
	if all.is_empty():
		return
	for cloud: Cloud in all:
		var before := cloud.age
		cloud.age += Horde.TICK
		if before < 0.0 and cloud.age >= 0.0:
			burst.emit(cloud.place)
	all = all.filter(func(cloud: Cloud) -> bool: return cloud.age < SECONDS + GOES)


func damage_at(hero: Vector2) -> int:
	for cloud: Cloud in all:
		if cloud.hurts() and cloud.place.distance_to(hero) < RADIUS - HERO_IN:
			return DAMAGE
	return 0
