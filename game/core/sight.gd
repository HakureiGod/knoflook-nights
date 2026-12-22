class_name Sight
extends RefCounted
## What the camera can see round the hero, to let enemies appear just outside it. All in metres.

const SPAWN_ABOVE := 22.0
const SPAWN_DEPTH := 3.0
const TALLEST := 2.0  # an enemy just below the screen could still stick up into it this far
const LEFT_BEHIND := 9.0  # beyond where they appear

var half_view: float = 7.0  ## half the width at the hero
var view_widens: float = 0.0  ## how much of that is added per metre further away
var spawn_below: float = 15.0


## to_x, to_z: the way from an enemy to the hero.
func is_left_behind(to_x: float, to_z: float) -> bool:
	return (absf(to_x) > side_at(-to_z) + SPAWN_DEPTH + LEFT_BEHIND
		or -to_z > spawn_below + SPAWN_DEPTH + LEFT_BEHIND or to_z > SPAWN_ABOVE + LEFT_BEHIND)


## How far to the side is out of sight, for a point this many metres below the hero (above: negative).
func side_at(below: float) -> float:
	return half_view * maxf(0.6, 1.0 - below * view_widens) + 1.0


## A place just out of sight, seen from the hero: beside or below the screen.
func hidden_spot(luck: RandomNumberGenerator) -> Vector2:
	var deeper := luck.randf() * SPAWN_DEPTH
	if luck.randf() < 0.25:
		var wide := side_at(spawn_below)
		return Vector2(luck.randf_range(-wide, wide), spawn_below + deeper)
	var below := luck.randf_range(-SPAWN_ABOVE, spawn_below)
	return Vector2((side_at(below) + deeper) * (1.0 if luck.randf() < 0.5 else -1.0), below)
