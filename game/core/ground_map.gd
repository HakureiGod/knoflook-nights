class_name GroundMap
extends RefCounted
## A place as squares: what the ground is, what stands on it, and where you can walk.
## This one is drawn square by square; WorldMap makes them up as you go. One square is one metre in the 3D world, 16 pixels in the art.

const GRASS := "."
const DIRT := ":"
const WATER := "~"
const SHALLOW := ","  # water you can wade through
const PLANKS := "="
const ROCK := "#"
const FOREST := "^"  # too thick to walk through: the edge of the world
const LONGEST_BRIDGE := 40  # squares

## What each letter in "things" stands for: the pictures it can use (assets/art/greenwood, mine or marsh).
const THINGS: Dictionary = {
	"o": ["tree_oak"], "w": ["tree_willow"], "m": ["tree_maple"], "y": ["tree_yew"], "e": ["tree_elder"],
	"u": ["bush"], "g": ["tuft"], "a": ["grass_a"], "b": ["grass_b"], "r": ["rock"], "s": ["stump"],
	"f": ["flower_blue", "flower_red"],
	"L": ["mine_lamp"], "C": ["mine_crystal_blue"], "P": ["mine_crystal_pink"],
	"h": ["mine_boulder"], "i": ["mine_pebbles"], "j": ["mine_mushroom"], "k": ["mine_planks"],
	"d": ["marsh_tree_a", "marsh_tree_b", "marsh_tree_c"], "q": ["marsh_log"],
	"G": ["marsh_mushroom_green"], "V": ["marsh_mushroom_purple"], "R": ["marsh_reeds_a", "marsh_reeds_b"],
	"l": ["marsh_lily_a", "marsh_lily_b"], "t": ["marsh_tuft_a", "marsh_tuft_b"], "n": ["marsh_blades_a", "marsh_blades_b"],
}

var columns: int = 0
var rows: int = 0
var start: Vector2i
var errors: PackedStringArray = []
var look: StringName = &""  ## the folder in assets/art with its own ground, or none

var _ground: PackedStringArray = []
var _things: PackedStringArray = []


static func from_file(path: String) -> GroundMap:
	var data: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	var map := WorldMap.new() if data is Dictionary and (data.has("paths") or data.has("caves")) else GroundMap.new()
	if data is Dictionary:
		map._read(data)
	else:
		map.errors.append("%s is missing or not valid JSON" % path)
	return map


static func from_rows(ground: PackedStringArray, things: PackedStringArray = []) -> GroundMap:
	var map := GroundMap.new()
	map._read({"ground": ground, "things": things, "start": [0, 0]})
	return map


## The ground at a square. Outside the map everything is grass (the forest around it).
func ground_at(column: int, row: int) -> String:
	return _ground[row][column] if is_inside(column, row) else GRASS


## The letter of what stands on a square, or "" for nothing.
func thing_at(column: int, row: int) -> String:
	if row >= _things.size() or not is_inside(column, row):
		return ""
	var letter := _things[row][column]
	return letter if THINGS.has(letter) else ""


func is_inside(column: int, row: int) -> bool:
	return column >= 0 and row >= 0 and column < columns and row < rows


## Whether a point on the ground (in metres) can be walked on.
func can_walk(point: Vector2) -> bool:
	var column := floori(point.x)
	var row := floori(point.y)
	return is_inside(column, row) and not is_blocked(column, row)


## The nearest place the hero can walk to, so nothing worth having ends up in the water or the forest.
func nearest_walkable(point: Vector2) -> Vector2:
	if can_walk(point):
		return point
	for ring: int in range(1, 60):
		for part: int in 16:
			var spot := point + Vector2.from_angle(TAU * part / 16.0) * ring * 0.5
			if can_walk(spot):
				return spot
	return Vector2(start) + Vector2(0.5, 0.5)


## Moves from a point, sliding along water and the map's edge instead of stopping dead.
func walk(from: Vector2, step: Vector2) -> Vector2:
	for try_step: Vector2 in [step, Vector2(step.x, 0.0), Vector2(0.0, step.y)]:
		if can_walk(from + try_step):
			return from + try_step
	return from


## Deep water or a building.
func is_blocked(column: int, row: int) -> bool:
	return is_inside(column, row) and ground_at(column, row) == WATER


func is_rock(column: int, row: int) -> bool:
	return is_inside(column, row) and ground_at(column, row) == ROCK


## How many metres from here, going this way, the first rock begins, or most when there is none before that.
func light_end(from: Vector2, way: Vector2, most: float) -> float:
	var square := Vector2i(from.floor())
	var step := Vector2i(1 if way.x > 0.0 else -1, 1 if way.y > 0.0 else -1)
	var each := Vector2(INF if way.x == 0.0 else absf(1.0 / way.x), INF if way.y == 0.0 else absf(1.0 / way.y))
	var next := Vector2(
		INF if way.x == 0.0 else (square.x + maxi(step.x, 0) - from.x) / way.x,
		INF if way.y == 0.0 else (square.y + maxi(step.y, 0) - from.y) / way.y)
	while true:
		var gone := minf(next.x, next.y)
		if gone >= most:
			break
		if next.x < next.y:
			square.x += step.x
			next.x += each.x
		else:
			square.y += step.y
			next.y += each.y
		if is_rock(square.x, square.y):
			return gone
	return most


## Too thick a forest to walk through.
func is_forest(_column: int, _row: int) -> bool:
	return false


## Whether this place lies inside a mountain.
func is_underground() -> bool:
	return false


## Whether what stood here was taken away, for a building.
func is_cleared(_column: int, _row: int) -> bool:
	return false


## Water, deep or shallow.
func is_water(column: int, row: int) -> bool:
	return is_inside(column, row) and ground_at(column, row) in [WATER, SHALLOW]


func is_shallow(column: int, row: int) -> bool:
	return is_inside(column, row) and ground_at(column, row) == SHALLOW


## Water you can't wade through, or that same water under a bridge.
func is_deep(column: int, row: int) -> bool:
	return is_wet(column, row) and not is_shallow(column, row)


## Whether there is water here that you can wade through.
func has_shallows() -> bool:
	return false


## Whether things that stand here give light.
func has_lamps() -> bool:
	return is_underground()


## How many squares a wet square is from the shore: 0 on land, never more than most.
func depth_at(column: int, row: int, most: int) -> int:
	for away: int in most:
		for side: int in range(-away, away + 1):
			var rest := away - absi(side)
			if not is_wet(column + side, row + rest) or not is_wet(column + side, row - rest):
				return away
	return most


## Whether you cross this bridge from top to bottom: then the path goes on above or below it.
func bridge_runs_down(column: int, row: int) -> bool:
	for side: int in [-1, 1]:
		var at := row
		while ground_at(column, at) == PLANKS and absi(at - row) < LONGEST_BRIDGE:
			at += side
		if ground_at(column, at) == DIRT:
			return true
	return false


## A path or a bridge.
func is_path(column: int, row: int) -> bool:
	return ground_at(column, row) in [DIRT, PLANKS]


## Water, or water under a bridge.
func is_wet(column: int, row: int) -> bool:
	return ground_at(column, row) in [WATER, SHALLOW, PLANKS]


func _read(data: Dictionary) -> void:
	_ground = PackedStringArray(data.get("ground", []))
	_things = PackedStringArray(data.get("things", []))
	rows = _ground.size()
	columns = _ground[0].length() if rows > 0 else 0
	for row: int in rows:
		if _ground[row].length() != columns:
			errors.append("ground row %d has %d squares instead of %d" % [row, _ground[row].length(), columns])
	for row: int in _things.size():
		if _things[row].length() != columns:
			errors.append("things row %d has %d squares instead of %d" % [row, _things[row].length(), columns])
	if columns == 0:
		errors.append("there is no ground")
	var where: Array = data.get("start", [0, 0])
	start = Vector2i(int(where[0]), int(where[1]))
	if errors.is_empty() and not can_walk(Vector2(start) + Vector2(0.5, 0.5)):
		errors.append("the start square can't be walked on")
	if not errors.is_empty():
		columns = 0
		rows = 0
