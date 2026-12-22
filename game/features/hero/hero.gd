class_name Hero
extends Node3D
## The garlic you play: walking, and how it looks while doing so.

const ART := "res://assets/art/heroes/"
const SPEED := 4.0  # metres per second
const QUICKNESS := 40.0  # how fast it starts, stops and turns, in metres per second, per second
const HOPS_PER_SECOND := 3.0
const HOP_HEIGHT := 0.16
const FORWARD := 2.0  # metres: slimes this close in front don't cover the hero

## Where the hero stands on the ground (x, z).
var place := Vector2.ZERO
## Which way the hero is going, 0 to 1 long.
var heading := Vector2.ZERO

## Metres per second.
var speed: float = SPEED

var _map: GroundMap
var _picture := &"garlic_blue_left"
var _walked: float = 0.0
var _batch: SpriteBatch


func _init(map: GroundMap) -> void:
	_map = map
	place = Vector2(map.start) + Vector2(0.5, 0.5)
	var pictures: Dictionary = {}
	for picture: StringName in [&"garlic_blue_left", &"garlic_blue_right"]:
		pictures[picture] = Outline.around(load(ART + picture + ".png"), Color.WHITE)
	_batch = SpriteBatch.new(SpriteSheet.new(pictures), 1)
	_batch.add(_picture, foot())
	_batch.bring_forward(FORWARD)
	add_child(_batch)


## The hero's feet in the 3D world.
func foot() -> Vector3:
	return Vector3(place.x, 0.0, place.y)


## wanted: which way to walk, 0 to 1 long.
func walk(wanted: Vector2, delta: float) -> void:
	heading = heading.move_toward(wanted, QUICKNESS / speed * delta)
	place = _map.walk(place, heading * speed * delta)
	if wanted.is_zero_approx():
		_walked = 0.0
	else:
		_walked += delta * heading.length()
		if absf(wanted.x) > 0.1:
			_picture = &"garlic_blue_left" if wanted.x < 0.0 else &"garlic_blue_right"
	var hop := absf(sin(_walked * HOPS_PER_SECOND * PI)) * HOP_HEIGHT
	_batch.move(0, foot() + Vector3(0.0, hop, 0.0))
	_batch.show_picture(0, _picture)
