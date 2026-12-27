class_name Edge
extends RefCounted
## Where a world ends: a large square with round corners round the hero's fire, with an uneven border. All in metres.

const ROUND := 0.38  # the part of half the world that a corner is round
const WAVY := 4.5  # how far the border goes in and out
const STEP := 1.5

var half: float  ## from the middle to a side
var middle: Vector2
var round_part: float  ## 1: it's a circle
var wavy: float

var _bays := FastNoiseLite.new()


func _init(size: float, around: Vector2, new_seed: int, roundness: float = ROUND, waves: float = WAVY) -> void:
	half = size / 2.0
	round_part = roundness
	wavy = waves
	middle = around
	_bays.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	_bays.fractal_type = FastNoiseLite.FRACTAL_NONE
	_bays.seed = hash([new_seed, "bays"])
	_bays.frequency = 0.045


## How far this is outside the even border; below 0: inside.
func beyond(place: Vector2) -> float:
	var corner := half * round_part
	var out := (place - middle).abs() - Vector2.ONE * (half - corner)
	return out.max(Vector2.ZERO).length() + minf(0.0, maxf(out.x, out.y)) - corner


## The same with its bays, for one square. They are so gentle that no square inside is ever cut off.
func beyond_square(column: int, row: int) -> float:
	var even := beyond(Vector2(column + 0.5, row + 0.5))
	if absf(even) > wavy:
		return even
	return even + _bays.get_noise_2d(column, row) * wavy


## Whether there are at least this many metres to the border, wherever it bends.
func has_inside(place: Vector2, metres: float = 0.0) -> bool:
	return beyond(place) < -wavy - metres


## The same place, or the nearest one that lies so far inside.
func pull_in(place: Vector2, metres: float = 0.0) -> Vector2:
	while not has_inside(place, metres) and place.distance_to(middle) > STEP:
		place = place.move_toward(middle, STEP)
	return place


## A place this far away in a random direction, but never outside.
func spot_inside(from: Vector2, away: float, metres: float, luck: RandomNumberGenerator) -> Vector2:
	var spot := from
	for turn: int in 16:
		spot = from + Vector2.from_angle(luck.randf() * TAU) * away
		if has_inside(spot, metres):
			return spot
	return pull_in(spot, metres)
