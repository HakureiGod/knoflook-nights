class_name Hero
extends Node3D
## The garlic you play: walking, and how it looks while doing so.

const ART := "res://assets/art/heroes/"
const SPEED := 4.0  # metres per second
const QUICKNESS := 40.0  # how fast it starts, stops and turns, in metres per second, per second
const HOPS_PER_SECOND := 3.0
const HOP_HEIGHT := 0.16
const JUMP_SECONDS := 0.34
const JUMP_HEIGHT := 0.75
const WAVE_SECONDS := 0.55
const FLASH_SECONDS := 0.12
const BLINKS_PER_SECOND := 9.0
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
var _lift: float = 0.0  # metres above the ground
var _hop: float = 0.0
var _jump_left: float = 0.0
var _wave_left: float = 0.0
var _flash_left: float = 0.0
var _blink_left: float = 0.0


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
	_jump_left = maxf(0.0, _jump_left - delta)
	_wave_left = maxf(0.0, _wave_left - delta)
	_hop = absf(sin(_walked * HOPS_PER_SECOND * PI)) * HOP_HEIGHT
	_hop = maxf(_hop, sin(_jump_left / JUMP_SECONDS * PI) * JUMP_HEIGHT)
	_flash_left = maxf(0.0, _flash_left - delta)
	_blink_left = maxf(0.0, _blink_left - delta)
	_batch.visible = fmod(_blink_left * BLINKS_PER_SECOND, 1.0) < 0.5
	_draw_hero()


## Lifts the hero this many metres off the ground.
func lift(height: float) -> void:
	_lift = height
	_draw_hero()


## All white for a moment.
func flash() -> void:
	_flash_left = FLASH_SECONDS
	_draw_hero()


## New health: a jump for joy, while walking on, and a green wave from the feet up.
func cheer() -> void:
	_jump_left = JUMP_SECONDS
	_wave_left = WAVE_SECONDS


## Blinks for this long: nobody can hurt the hero meanwhile.
func blink(seconds: float) -> void:
	_blink_left = seconds


## Back to where the map says, for a new night.
func start_over() -> void:
	place = Vector2(_map.start) + Vector2(0.5, 0.5)
	heading = Vector2.ZERO
	_jump_left = 0.0
	_wave_left = 0.0
	_flash_left = 0.0
	_blink_left = 0.0
	_lift = 0.0
	visible = true
	_draw_hero()


func _draw_hero() -> void:
	_batch.show_heal_wave(1.0 - _wave_left / WAVE_SECONDS if _wave_left > 0.0 else -1.0)
	_batch.move(0, foot() + Vector3(0.0, maxf(_hop, _lift), 0.0))
	if _flash_left > 0.0:
		_batch.show_flash(0, _picture)
	else:
		_batch.show_picture(0, _picture)
