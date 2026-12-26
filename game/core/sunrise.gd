class_name Sunrise
extends RefCounted
## The first sunlight sweeps over the field, from the top to the bottom. Every enemy it touches is gone.
## Things that only stand there stay.

signal burnt(place: Vector2, kind: int)

const SECONDS := 1.5
const FROM := -20.0  # metres from the hero
const TO := 17.0

var front: float  ## how far the light has come: a z on the ground

var _hero_z: float
var _age: float


## wait: seconds before it starts.
func _init(hero_z: float, wait: float = 0.0) -> void:
	_hero_z = hero_z
	_age = -wait
	front = hero_z + FROM


## Call it every horde tick. Returns whether it's over; then no enemy is left.
func tick(horde: Horde) -> bool:
	_age += Horde.TICK
	horde.burrows.clear()  # they stay down
	horde.spores.clear()
	var part := clampf(_age / SECONDS, 0.0, 1.0)
	front = _hero_z + lerpf(FROM, TO, part)
	for i: int in range(horde.count - 1, -1, -1):
		if _age >= 0.0 and not horde.stands(i) and (part == 1.0 or horde.z[i] < front):
			burnt.emit(Vector2(horde.x[i], horde.z[i]), horde.kind[i])
			horde.take_away(i)
	return part == 1.0


func is_shining() -> bool:
	return _age >= 0.0
