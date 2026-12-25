class_name Light
extends RefCounted
## Beams of light that turn round the hero, and how far they get before rock stops them.

const TURNS := 128  # directions of which it knows how far the light gets
const MOST := 16.0  # metres; no beam is longer
const SPARE := 3  # directions beside a beam that it looks at as well: it turns on between two ticks
const INTO_ROCK := 0.7  # metres; so the face of a wall is lit too

var angle: float = 0.0  ## of the first beam
var half: float = 0.0  ## to both sides, in radians
var reach: float = 0.0
var count: int = 1  ## beams, evenly spread
var ends := PackedFloat32Array()  ## per direction, in metres


func _init() -> void:
	ends.resize(TURNS)
	ends.fill(MOST)


## Looks how far the light gets from here. all_round: also where no beam points now.
func look(map: GroundMap, from: Vector2, all_round: bool = false) -> void:
	if not map.is_underground():
		ends.fill(MOST)
		return
	for number: int in TURNS:
		var way := TAU * number / TURNS
		if all_round or _off(way) < half + SPARE * TAU / TURNS:
			ends[number] = minf(MOST, map.light_end(from, Vector2.from_angle(way), minf(MOST, reach + 1.0)) + INTO_ROCK)


## Whether somebody this far from the hero stands in a beam. Those above the rock are lit wherever they are.
func touches(away: Vector2, radius: float, is_above: bool = false) -> bool:
	var distance := away.length()
	if distance > reach + radius:
		return false
	var way := away.angle()
	if _off(way) > half + asin(minf(1.0, radius / maxf(distance, 0.01))):
		return false
	return is_above or gets_to(way, distance - radius)


func gets_to(way: float, distance: float) -> bool:
	return ends[posmod(roundi(way / TAU * TURNS), TURNS)] >= distance


## How far a direction is from the middle of the nearest beam.
func _off(way: float) -> float:
	var apart := TAU / count
	return absf(fposmod(way - angle + apart / 2.0, apart) - apart / 2.0)
