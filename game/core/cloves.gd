class_name Cloves
extends RefCounted
## The garlic cloves on the ground: number i in each list belongs to clove i. Close to the hero they fly
## over by themselves.

const MOST := 300
const PICKUP := 1.7  # metres, before boosts
const TOUCH := 0.4
const START_SPEED := 3.0  # metres per second
const FASTER := 30.0  # metres per second, every second
const LANDED := 0.3  # seconds; a new clove first hops out

var count: int = 0
var x := PackedFloat32Array()
var z := PackedFloat32Array()
var old_x := PackedFloat32Array()
var old_z := PackedFloat32Array()
var worth := PackedInt32Array()
var age := PackedFloat32Array()  ## seconds
var speed := PackedFloat32Array()  ## 0 while it lies still


func _init() -> void:
	for list: PackedFloat32Array in [x, z, old_x, old_z, age, speed]:
		list.resize(MOST)
	worth.resize(MOST)


func clear() -> void:
	count = 0


## When there are too many, the furthest one goes and gives its worth to the new one: nothing is lost.
func drop(place: Vector2, new_worth: int, hero: Vector2) -> void:
	if count == MOST:
		var furthest := _furthest(hero)
		new_worth += worth[furthest]
		_remove(furthest)
	x[count] = place.x
	z[count] = place.y
	old_x[count] = place.x
	old_z[count] = place.y
	worth[count] = new_worth
	age[count] = 0.0
	speed[count] = 0.0
	count += 1


## Moves them one horde tick. Returns the worth of those that arrived.
func tick(hero: Vector2, pickup_part: float) -> int:
	var gained := 0
	var pickup := PICKUP * pickup_part
	for i: int in range(count - 1, -1, -1):  # backwards, because those that arrive leave the lists
		age[i] += Horde.TICK
		old_x[i] = x[i]
		old_z[i] = z[i]
		var to_x := hero.x - x[i]
		var to_z := hero.y - z[i]
		var distance := sqrt(to_x * to_x + to_z * to_z)
		if speed[i] <= 0.0:
			if distance > pickup or age[i] < LANDED:
				continue
			speed[i] = START_SPEED
		speed[i] += FASTER * Horde.TICK
		var step := speed[i] * Horde.TICK
		if distance <= step + TOUCH:
			gained += worth[i]
			_remove(i)
			continue
		x[i] += to_x / distance * step
		z[i] += to_z / distance * step
	return gained


## The magnet: every clove flies to the hero.
func call_all() -> void:
	for i: int in count:
		speed[i] = maxf(speed[i], START_SPEED)


func _furthest(hero: Vector2) -> int:
	var found := 0
	var most := -1.0
	for i: int in count:
		var squared := (x[i] - hero.x) * (x[i] - hero.x) + (z[i] - hero.y) * (z[i] - hero.y)
		if squared > most:
			most = squared
			found = i
	return found


func _remove(i: int) -> void:
	count -= 1
	for list: PackedFloat32Array in [x, z, old_x, old_z, age, speed]:
		list[i] = list[count]
	worth[i] = worth[count]
