class_name Sight
extends RefCounted
## What the camera can see round the hero, to let enemies appear just outside it. All in metres.

const SPAWN_ABOVE := 22.0
const SPAWN_DEPTH := 3.0
const TALLEST := 3.5  # an enemy just below the screen could still stick up into it this far
const LEFT_BEHIND := 9.0  # beyond where they appear
const FROM_BELOW := 0.25  # the part of them that appears below the screen
const FROM_ABOVE := 0.17  # and beyond its top; the others come from the sides

var half_view: float = 7.0  ## half the width at the hero
var view_widens: float = 0.0  ## how much of that is added per metre further away
var spawn_below: float = 15.0
var far_above: float = SPAWN_ABOVE  ## where the ground ends at the top of the screen


## to_x, to_z: the way from an enemy to the hero. above: how far away in the north still counts as near.
func is_left_behind(to_x: float, to_z: float, above: float = SPAWN_ABOVE) -> bool:
	return (absf(to_x) > side_at(-to_z) + SPAWN_DEPTH + LEFT_BEHIND
		or -to_z > spawn_below + SPAWN_DEPTH + LEFT_BEHIND or to_z > above + LEFT_BEHIND)


## How far to the side is out of sight, for a point this many metres below the hero (above: negative).
func side_at(below: float) -> float:
	return half_view * maxf(0.6, 1.0 - below * view_widens) + 1.0


## How far away the ground is just out of sight, in this direction.
func edge(way: Vector2) -> float:
	var distance := 2.0
	while distance < 40.0 and is_seen(way * distance):
		distance += 0.5
	return distance


## at: seen from the hero.
func is_seen(at: Vector2) -> bool:
	return absf(at.x) < side_at(at.y) and at.y < spawn_below and at.y > -SPAWN_ABOVE


## A place just out of sight, seen from the hero: beside or below the screen, or so far
## in the north that the screen ends there.
func hidden_spot(luck: RandomNumberGenerator) -> Vector2:
	var deeper := luck.randf() * SPAWN_DEPTH
	var side := luck.randf()
	if side < FROM_BELOW:
		var wide := side_at(spawn_below)
		return Vector2(luck.randf_range(-wide, wide), spawn_below + deeper)
	if side < FROM_BELOW + FROM_ABOVE:
		var far := far_above + deeper
		return Vector2(luck.randf_range(-1.0, 1.0) * side_at(-far), -far)
	var below := luck.randf_range(-SPAWN_ABOVE, spawn_below)
	return Vector2((side_at(below) + deeper) * (1.0 if luck.randf() < 0.5 else -1.0), below)
