class_name WorldMap
extends GroundMap
## One night's world, made from a recipe (data/places/*.json) and a seed. What is on a square depends only
## on those two, so a block you left behind comes back exactly the same.
##
## Paths run between crossings, one in every cell of a wide grid. Every pond stays inside its own cell of
## another grid, so ponds never touch: there is always a way around.
##
## It ends at its Edge: beyond it is thick forest, the open water of a marsh, or rock. You can get to everything inside.
##
## A recipe with shallows is a marsh: water you can wade through round every pond, and in pools between them.
##
## A recipe with caves is the inside of a mountain (Caves): rock everywhere, except where you can walk.
##
## A recipe with built is a village: houses and more in fixed places, and always the same world.

const BLOCK := 16  # squares on each side
const KEPT := 13  # blocks from the hero; further ones are forgotten
const POND_ROUNDS := 3  # a pond is a few circles in a row
const POND_ATTEMPTS := 8
const LAKES_ARE_RARE := 1.6  # 1: every size is as common
const CROSSING_FREE := 3.0  # squares of land round a crossing
const POND_EDGE := 1.0  # squares that stay free inside a pond's cell
const RAGGED := 0.7  # squares; how uneven the shore is
const OBJECT_ATTEMPTS := 40
const OPEN_ATTEMPTS := 60
const OBJECT_ROOM := 2.5  # metres
const FROM_EDGE := 3.0  # metres between a pond and the edge, so you can walk round it
const CROSSING_FROM_EDGE := 9.0
const FOREST_TREES := 0.75  # how many of the squares out there want a tree
const FOREST_BUSHES := 0.6  # and how many of the low ones a bush; at its foot they all have one
const LOW_BEFORE := 3  # squares below open ground where no tree may hide it
const BUSH := "u"
const MOST_KEPT := 4000  # squares
const ROAD_HALF := 1.0  # metres
const POOL_EDGE := 0.1  # how fast pools end near a crossing
const CAMP_DRY := 9.5  # squares round the start without water, in a marsh
const FREE_START := 4.0  # squares round the start without trees
const FREE_CAMP := Rect2i(-5, -3, 11, 7)  # nor here, from the start: they would hide the plant or the notice board
const FREE_ROAD := Rect2i(-5, -52, 13, 36)  # nor here: the camera flies this way to the gate of the mine
const FREE_BOOK := Rect2i(-4, 4, 5, 3)  # nor here: they would hide the recipe book

## Something that always stands in the same place.
class Built:
	var picture: StringName  ## in assets/art/village
	var foot: Vector2
	var area: Rect2i  ## the squares where you can't walk

var indoors: DungeonRoom  ## while the hero is in there, nothing else exists; null outside

var _recipe: Dictionary
var edge: Edge  ## where it ends
var _caves: Caves  # null under the open sky
var _rails: Rails
var _seed: int = 1
var _grounds: Dictionary[Vector2i, PackedByteArray] = {}
var _covers: Dictionary[Vector2i, PackedByteArray] = {}
var _ponds: Dictionary[Vector2i, PackedVector3Array] = {}  # circles: x, y and radius
var _objects: Dictionary[Vector2i, Dictionary] = {}
var _groves := FastNoiseLite.new()
var _flowers := FastNoiseLite.new()
var _shore := FastNoiseLite.new()
var _pools := FastNoiseLite.new()
var _crossings: Dictionary[Vector2i, Vector2i] = {}
var _is_wet_there: Dictionary[Vector2i, bool] = {}  # where the paths of the last block go
var _shallow: float = 0.0  # metres round every pond where you can wade; 0: not a marsh
var _forest: Dictionary = {}  # the trees of the recipe, without bushes
var built: Array[Built] = []  ## what always stands here
var ball_at := Vector2.INF  ## where a ball lies, if there is one

var _building := Rect2i()
var _yard := Rect2i()  # round the building; nothing grows there
var _last_block := Vector2i(1 << 30, 0)  # asking about the same block again is the usual case
var _last_ground := PackedByteArray()


## Goes to another place. Call begin() after it.
func travel(path: String) -> void:
	var data: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	if data is Dictionary:
		_read(data)
	else:
		errors.append("%s is missing or not valid JSON" % path)


## Another world from the same recipe.
func begin(new_seed: int) -> void:
	new_seed = int(_recipe.get("seed", new_seed))
	_seed = new_seed
	edge = Edge.new(float(_recipe.size), Vector2(start) + Vector2(0.5, 0.5), new_seed,
			float(_recipe.get("round", Edge.ROUND)), float(_recipe.get("wavy", Edge.WAVY)))
	_caves = Caves.new(_recipe, new_seed) if _recipe.has("caves") else null
	_rails = Rails.new(_caves, is_rock, float(_recipe.get("rails", 0.0))) if _caves != null else null
	indoors = null
	_building = Rect2i()
	_yard = Rect2i()
	_grounds.clear()
	_covers.clear()
	_ponds.clear()
	_put_ponds()
	_objects.clear()
	_crossings.clear()
	_is_wet_there.clear()
	look = StringName(_recipe.get("look", ""))
	_shallow = float(_recipe.shallows.wide) if _recipe.has("shallows") else 0.0
	_last_block = Vector2i(1 << 30, 0)
	if _caves != null:
		return
	for noise: FastNoiseLite in [_groves, _flowers, _shore]:
		noise.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
		noise.fractal_type = FastNoiseLite.FRACTAL_NONE
	_groves.seed = hash([_seed, "groves"])
	_groves.frequency = 1.0 / float(_recipe.groves.size)
	_flowers.seed = hash([_seed, "flowers"])
	_flowers.frequency = 0.09
	_shore.seed = hash([_seed, "shore"])
	_shore.frequency = 0.22
	if _shallow > 0.0:
		_pools.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
		_pools.fractal_octaves = 2
		_pools.seed = hash([_seed, "pools"])
		_pools.frequency = 1.0 / float(_recipe.shallows.size)


static func block_of(place: Vector2) -> Vector2i:
	return Vector2i((place / BLOCK).floor())


## Forgets the blocks far away from here, so a long walk doesn't fill the memory.
func forget_far(from: Vector2) -> void:
	var here := block_of(from)
	for blocks: Dictionary in [_grounds, _covers]:
		for block: Vector2i in blocks.keys():
			if maxi(absi(block.x - here.x), absi(block.y - here.y)) > KEPT:
				blocks.erase(block)
	if _caves != null:
		_caves.forget_far(from, KEPT * BLOCK * 1.5)
		_rails.forget_far(from, KEPT * BLOCK * 1.5)


## Works out one more block, or one more object, of what lies round here, for who will soon ask about it. Returns whether there was
## something to do.
func prepare(area: Rect2) -> bool:
	var first := block_of(area.position)
	var last := block_of(area.end)
	for blocks: Dictionary in [_grounds, _covers]:
		for y: int in range(first.y, last.y + 1):
			for x: int in range(first.x, last.x + 1):
				if blocks.has(Vector2i(x, y)):
					continue
				if blocks == _grounds:
					_ground_code(x * BLOCK, y * BLOCK)
				else:
					thing_at(x * BLOCK, y * BLOCK)
				return true
	var start_cell := object_cell(area.position)
	var end_cell := object_cell(area.end)
	for y: int in range(start_cell.y, end_cell.y + 1):
		for x: int in range(start_cell.x, end_cell.x + 1):
			if not _objects.has(Vector2i(x, y)):
				object_in(Vector2i(x, y))
				return true
	return false


## The same for all that open_place() wants to know: it also looks at what stands in the cells beside it.
func prepare_open(spot: Vector2, room: float) -> bool:
	return prepare(Rect2(spot, Vector2.ZERO).grow(room + float(_recipe.objects.apart) + 4.0))


func is_inside(_column: int, _row: int) -> bool:
	return true


func ground_at(column: int, row: int) -> String:
	return String.chr(_ground_code(column, row))


func is_water(column: int, row: int) -> bool:
	var code := _ground_code(column, row)
	return code == WATER_CODE or code == SHALLOW_CODE


func is_shallow(column: int, row: int) -> bool:
	return _shallow > 0.0 and indoors == null and _ground_code(column, row) == SHALLOW_CODE


func is_deep(column: int, row: int) -> bool:
	return _caves == null and (_is_pond(column, row, _shallow) or (_shallow > 0.0 and _ground_code(column, row) == WATER_CODE))


func has_shallows() -> bool:
	return _shallow > 0.0


func has_lamps() -> bool:
	return is_underground() or _shallow > 0.0 or not built.is_empty()


func is_blocked(column: int, row: int) -> bool:
	if indoors != null:
		return not indoors.is_floor(Vector2i(column, row))
	var code := _ground_code(column, row)
	return code == WATER_CODE or code == ROCK_CODE or code == FOREST_CODE or _building.has_point(Vector2i(column, row)) or _is_built(column, row, 0)


func is_forest(column: int, row: int) -> bool:
	return _ground_code(column, row) == FOREST_CODE


## Never outside, so nothing worth having ends up where you can't get.
func nearest_walkable(point: Vector2) -> Vector2:
	return super(point if indoors != null else edge.pull_in(point))


## Far out in the open water there is no shore to look for.
func depth_at(column: int, row: int, most: int) -> int:
	if _shallow > 0.0 and edge.beyond(Vector2(column, row)) > edge.wavy + most:
		return most
	return super(column, row, most)


func is_rock(column: int, row: int) -> bool:
	return _ground_code(column, row) == ROCK_CODE


func is_underground() -> bool:
	return _caves != null


## The rails through this cave of a mine, or null.
func rails_in(cave: Vector2i) -> Rails.Line:
	return _rails.line_in(cave) if _rails != null else null


## The number of the cave round here.
func cave_at(place: Vector2) -> Vector2i:
	return Vector2i((place / _caves.apart()).round()) if _caves != null else Vector2i.ZERO


## A place somewhere in this world, only roughly: open_place() finds the exact one. metres: at least so far from the edge.
func somewhere(metres: float, luck: RandomNumberGenerator) -> Vector2:
	if _caves != null:
		return _caves.middle(_caves.any(luck))
	var spot := edge.middle
	for turn: int in OPEN_ATTEMPTS:
		spot = edge.middle + Vector2(luck.randf_range(-1.0, 1.0), luck.randf_range(-1.0, 1.0)) * edge.half
		if edge.has_inside(spot, metres):
			break
	return edge.pull_in(spot, metres)


## One this far from where the night begins, or in a cave beside it. not_at: somewhere else than here.
func nearby(away: float, metres: float, luck: RandomNumberGenerator, not_at := Vector2.INF) -> Vector2:
	if _caves == null:
		var spot := edge.middle
		for turn: int in OPEN_ATTEMPTS:
			spot = edge.spot_inside(edge.middle, away, metres, luck)
			if spot.distance_to(not_at) > away:
				break
		return spot
	var caves: Array[Vector2i] = _caves.leads_to(Vector2i.ZERO)
	for next: Vector2i in caves.duplicate():  # there may be only one way out of the first cave
		caves.append_array(_caves.leads_to(next))
	caves = caves.filter(func(cave: Vector2i) -> bool: return cave != Vector2i.ZERO and _caves.middle(cave) != not_at)
	var here := _caves.leads_to(Vector2i.ZERO).filter(func(cave: Vector2i) -> bool: return cave in caves)
	var choice := here if not here.is_empty() else caves
	return _caves.middle(choice[luck.randi() % choice.size()])


func is_cleared(column: int, row: int) -> bool:
	return _yard.has_point(Vector2i(column, row))


## Puts a building here, one at most. yard: the squares round it where nothing may stand.
func build(building: Rect2i, yard: Rect2i) -> void:
	_building = building
	_yard = yard


## Whether this is all dry land without a path or something that breaks.
func is_free_land(area: Rect2i) -> bool:
	for row: int in range(area.position.y, area.end.y):
		for column: int in range(area.position.x, area.end.x):
			if _ground_code(column, row) != GRASS_CODE:
				return false
	var first := object_cell(Vector2(area.position))
	var last := object_cell(Vector2(area.end))
	for y: int in range(first.y, last.y + 1):
		for x: int in range(first.x, last.x + 1):
			var object := object_in(Vector2i(x, y))
			if not object.is_empty() and Rect2(area).grow(0.5).has_point(object.place):
				return false
	return true


func is_wet(column: int, row: int) -> bool:
	var code := _ground_code(column, row)
	return code == WATER_CODE or code == PLANKS_CODE or code == SHALLOW_CODE


func is_path(column: int, row: int) -> bool:
	var code := _ground_code(column, row)
	return code == DIRT_CODE or code == PLANKS_CODE


func thing_at(column: int, row: int) -> String:
	var block := Vector2i(floori(column / float(BLOCK)), floori(row / float(BLOCK)))
	if not _covers.has(block):
		_covers[block] = _make_cover(block)
	var code := _covers[block][(row - block.y * BLOCK) * BLOCK + column - block.x * BLOCK]
	return String.chr(code) if code > 0 else ""


const WATER_CODE := 126  # the letters of GroundMap as numbers, for speed
const SHALLOW_CODE := 44
const ROCK_CODE := 35
const FOREST_CODE := 94
const PLANKS_CODE := 61
const DIRT_CODE := 58
const GRASS_CODE := 46


func _ground_code(column: int, row: int) -> int:
	var block := Vector2i(floori(column / float(BLOCK)), floori(row / float(BLOCK)))
	if block != _last_block:
		if not _grounds.has(block):
			_grounds[block] = _make_ground(block)
		_last_block = block
		_last_ground = _grounds[block]
	return _last_ground[(row - block.y * BLOCK) * BLOCK + column - block.x * BLOCK]


func _read(data: Dictionary) -> void:
	var parts := ["paths", "ponds", "groves", "trees", "small", "objects"]
	if data.has("caves"):
		parts = ["caves", "tunnels", "small", "objects"]
	if not data.has("size"):
		errors.append("the recipe has no \"size\"")
	for part: String in parts:
		if not data.get(part) is Dictionary:
			errors.append("the recipe has no \"%s\"" % part)
	if not errors.is_empty():
		return
	_recipe = data
	_read_built(data)
	ball_at = Vector2(data.ball[0], data.ball[1]) if data.has("ball") else Vector2.INF
	_forest = _recipe.get("trees", {}).duplicate()
	_forest.erase(BUSH)
	for part: String in ["trees", "small", "in_shallows", "on_deep"]:
		var letters: Dictionary = _recipe.get(part, {})
		for letter: String in letters.get("kinds", letters):
			if not THINGS.has(letter):
				errors.append("\"%s\" has an unknown letter: %s" % [part, letter])
	if _recipe.has("ponds") and _pond_room() < float(_recipe.ponds.largest) + 1.0:
		errors.append("the largest pond doesn't fit in its cell")
	begin(1)


func luck_for(what: String, cell: Vector2i) -> RandomNumberGenerator:
	var luck := RandomNumberGenerator.new()
	luck.seed = hash([_seed, what, cell.x, cell.y])
	return luck


## --- Ground ---

func _make_ground(block: Vector2i) -> PackedByteArray:
	if _caves != null:
		return _caves.carve(Rect2i(block * BLOCK, Vector2i(BLOCK, BLOCK)))
	var ground := PackedByteArray()
	ground.resize(BLOCK * BLOCK)
	ground.fill(GRASS_CODE)
	var corner := block * BLOCK
	var area := Rect2i(corner, Vector2i(BLOCK, BLOCK))
	_fill_ponds(ground, area)
	if _shallow > 0.0:
		_fill_pools(ground, area)
	var apart := int(_recipe.paths.apart)
	var first := Vector2i((Vector2(corner) / apart).floor()) - Vector2i.ONE
	var last := Vector2i((Vector2(corner + area.size) / apart).floor()) + Vector2i.ONE
	for y: int in range(first.y, last.y + 1):
		for x: int in range(first.x, last.x + 1):
			var cell := Vector2i(x, y)
			if not _has_crossing(cell):
				continue
			var luck := luck_for("paths", cell)
			var goes_right := luck.randf() < float(_recipe.paths.right) or cell == Vector2i.ZERO
			if goes_right and _has_crossing(cell + Vector2i.RIGHT):
				_lay_path(ground, area, _crossing(cell), _crossing(cell + Vector2i.RIGHT), false)
			if luck.randf() < float(_recipe.paths.down) and _has_crossing(cell + Vector2i.DOWN):
				_lay_path(ground, area, _crossing(cell), _crossing(cell + Vector2i.DOWN), true)
	if _is_wet_there.size() > MOST_KEPT:
		_is_wet_there.clear()
	_lay_square(ground, area)
	if _recipe.has("trampled_from"):
		_trample(ground, area, float(_recipe.trampled_from))
	_end_world(ground, area)
	return ground


## The bare earth of a village: round places and straight roads.
func _lay_square(ground: PackedByteArray, area: Rect2i) -> void:
	if built.is_empty():
		return
	for number: int in ground.size():
		var spot := Vector2(area.position) + Vector2(number % BLOCK + 0.5, number / BLOCK + 0.5)
		if ground[number] == GRASS_CODE and _is_trodden(spot):
			ground[number] = DIRT_CODE


func _is_trodden(spot: Vector2) -> bool:
	for circle: Array in _recipe.squares:
		if spot.distance_to(Vector2(circle[0], circle[1])) < float(circle[2]):
			return true
	for road: Array in _recipe.roads:
		var on_it := Geometry2D.get_closest_point_to_segment(spot, Vector2(road[0], road[1]), Vector2(road[2], road[3]))
		if on_it.distance_to(spot) < ROAD_HALF:
			return true
	return false


## Whether a house or something else stands here, or at most so many squares away.
func _is_built(column: int, row: int, near: int) -> bool:
	for one: Built in built:
		if one.area.grow(near).has_point(Vector2i(column, row)):
			return true
	return false


## Whether a tree here would stand in front of somebody.
func _hides_stop(column: int, row: int) -> bool:
	return stops().any(func(stop: Vector3) -> bool: return Rect2(stop.x - 2.5, stop.y - 1.0, 5.0, 6.0).has_point(Vector2(column + 0.5, row + 0.5)))


## Where people like to stand in a village: x, y, and which way they look, -1 or 1.
func stops() -> Array[Vector3]:
	var found: Array[Vector3] = []
	for stop: Array in _recipe.get("stops", []):
		found.append(Vector3(stop[0], stop[1], stop[2]))
	return found


func _read_built(data: Dictionary) -> void:
	built.clear()
	for line: Array in data.get("built", []):
		var one := Built.new()
		one.picture = StringName(line[0])
		one.foot = Vector2(line[1], line[2])
		var takes: Array = data.takes.get(line[0], [1, 1])
		var from := Vector2(one.foot.x - takes[0] / 2.0, one.foot.y - takes[1])
		one.area = Rect2i(Vector2i(from.round()), Vector2i(takes[0], takes[1]))
		built.append(one)


## Those that the recipe puts somewhere itself. All of one pond lies in one cell.
func _put_ponds() -> void:
	for circle: Array in _recipe.get("ponds_at", []):
		var cell := Vector2i((Vector2(circle[0], circle[1]) / float(_recipe.ponds.apart)).floor())
		var circles: PackedVector3Array = _ponds.get(cell, PackedVector3Array())
		circles.append(Vector3(circle[0], circle[1], circle[2]))
		_ponds[cell] = circles


## Bare earth, from so many metres inside the border: an arena.
func _trample(ground: PackedByteArray, area: Rect2i, metres: float) -> void:
	for number: int in ground.size():
		if edge.beyond_square(area.position.x + number % BLOCK, area.position.y + number / BLOCK) < -metres:
			ground[number] = DIRT_CODE


## What lies beyond the edge. In a marsh the water gets deep there bit by bit.
func _end_world(ground: PackedByteArray, area: Rect2i) -> void:
	var half := area.size / 2.0
	if edge.has_inside(Vector2(area.position) + half, half.length() + _shallow):
		return
	for number: int in ground.size():
		var beyond := edge.beyond_square(area.position.x + number % BLOCK, area.position.y + number / BLOCK)
		if beyond >= 0.0:
			ground[number] = WATER_CODE if _shallow > 0.0 else FOREST_CODE
		elif beyond > -_shallow and ground[number] != WATER_CODE:
			ground[number] = SHALLOW_CODE


func _has_crossing(cell: Vector2i) -> bool:
	return edge.has_inside(Vector2(_crossing(cell)), CROSSING_FROM_EDGE)


func _fill_ponds(ground: PackedByteArray, area: Rect2i) -> void:
	for x: int in [area.position.x, area.end.x - 1]:
		for y: int in [area.position.y, area.end.y - 1]:
			for circle: Vector3 in _pond_at(x, y):
				var reach := Vector2.ONE * (circle.z + RAGGED)
				var middle := Vector2(circle.x, circle.y)
				var near := Rect2i(Rect2(middle - reach, reach * 2.0).grow(1.0)).intersection(area)
				for row: int in range(near.position.y, near.end.y):
					for column: int in range(near.position.x, near.end.x):
						if _is_pond(column, row):
							ground[(row - area.position.y) * BLOCK + column - area.position.x] = (
								WATER_CODE if _shallow == 0.0 or _is_pond(column, row, _shallow) else SHALLOW_CODE)


func _fill_pools(ground: PackedByteArray, area: Rect2i) -> void:
	for number: int in BLOCK * BLOCK:
		if ground[number] == GRASS_CODE and _is_pool(area.position.x + number % BLOCK, area.position.y + number / BLOCK):
			ground[number] = SHALLOW_CODE


## Shallow water that has nothing to do with a pond. Never where paths meet, nor at the fire.
func _is_pool(column: int, row: int) -> bool:
	var wet := _pools.get_noise_2d(column, row) - float(_recipe.shallows.from)
	if wet <= 0.0:
		return false
	var square := Vector2i(column, row)
	if Vector2(square - start).length() < CAMP_DRY:
		return false
	var near := Vector2i((Vector2(square) / float(_recipe.paths.apart)).round())
	for y: int in range(near.y - 1, near.y + 2):
		for x: int in range(near.x - 1, near.x + 2):
			if wet < (CROSSING_FREE + 2.5 - Vector2(square - _crossing(Vector2i(x, y))).length()) * POOL_EDGE:
				return false
	return true


## Where the paths of this cell meet. The hero starts on the one in the middle.
func _crossing(cell: Vector2i) -> Vector2i:
	if cell == Vector2i.ZERO:
		return start
	if not _crossings.has(cell):
		var luck := luck_for("crossing", cell)
		var apart := float(_recipe.paths.apart)
		_crossings[cell] = cell * int(apart) + Vector2i(
			roundi(luck.randf_range(-0.28, 0.28) * apart), roundi(luck.randf_range(-0.28, 0.28) * apart))
	return _crossings[cell]


## A winding path from one crossing to the next. It goes straight over water, so a bridge is never crooked.
func _lay_path(ground: PackedByteArray, area: Rect2i, from: Vector2i, to: Vector2i, goes_down: bool) -> void:
	var wide := int(_recipe.paths.wide)
	var bend := int(_recipe.paths.bend)
	if not Rect2i(from, Vector2i.ZERO).expand(to).grow(bend + wide + 1).intersects(area):
		return
	# Along the path, and across it.
	var a := Vector2i(from.y, from.x) if goes_down else from
	var b := Vector2i(to.y, to.x) if goes_down else to
	var across := a.y
	for along: int in range(a.x, b.x + 1):
		var part := float(along - a.x) / maxi(1, b.x - a.x)
		var wave := _shore.get_noise_2d(along * 0.35, a.x * 7.0 + a.y * 13.0) * bend * sin(PI * part) * 1.6
		var wanted := roundi(lerpf(a.y, b.y, smoothstep(0.1, 0.9, part)) + wave)
		var is_bridge := _crosses_water(along, across, wide, goes_down)
		if not is_bridge and not _crosses_water(along + 1, across, wide, goes_down):
			var next := across + clampi(wanted - across, -1, 1)
			if next != across and not _crosses_water(along, next, wide, goes_down):
				_lay_step(ground, area, along, across, wide, goes_down, false)  # as wide where it bends
				across = next
		_lay_step(ground, area, along, across, wide, goes_down, is_bridge)
	while across != b.y:
		across += signi(b.y - across)
		_lay_step(ground, area, b.x, across, wide, goes_down, _crosses_water(b.x, across, wide, goes_down))


func _crosses_water(along: int, across: int, wide: int, goes_down: bool) -> bool:
	for side: int in wide:
		var column := across + side if goes_down else along
		var row := along if goes_down else across + side
		if _shallow == 0.0:
			if _is_pond(column, row):
				return true
			continue
		var square := Vector2i(column, row)  # a path asks about each of them a few times
		if not _is_wet_there.has(square):
			_is_wet_there[square] = _is_pond(column, row) or _is_pool(column, row)
		if _is_wet_there[square]:
			return true
	return false


func _lay_step(
		ground: PackedByteArray, area: Rect2i, along: int, across: int, wide: int, goes_down: bool, is_bridge: bool) -> void:
	for side: int in wide:
		var square := Vector2i(across + side, along) if goes_down else Vector2i(along, across + side)
		if area.has_point(square):
			var number := (square.y - area.position.y) * BLOCK + square.x - area.position.x
			if is_bridge:
				ground[number] = PLANKS_CODE
			elif ground[number] == GRASS_CODE:
				ground[number] = DIRT_CODE


## --- Ponds ---

## How far a pond's circles can reach from the middle of its cell.
func _pond_room() -> float:
	return float(_recipe.ponds.apart) * 0.5 - POND_EDGE - RAGGED


## The circles of the only pond that can reach this square.
func _pond_at(column: int, row: int) -> PackedVector3Array:
	var apart := float(_recipe.ponds.apart)
	var cell := Vector2i(floori(column / apart), floori(row / apart))
	if not _ponds.has(cell):
		_ponds[cell] = _make_pond(cell)
	return _ponds[cell]


## within: only what lies at least this many metres from its shore.
func _is_pond(column: int, row: int, within: float = 0.0) -> bool:
	for circle: Vector3 in _pond_at(column, row):
		var away := Vector2(column + 0.5 - circle.x, row + 0.5 - circle.y).length()
		var reach := circle.z - within
		if away < reach - RAGGED or (away < reach + RAGGED
				and away < reach + _shore.get_noise_2d(column, row) * RAGGED):
			return true
	return false


## Small ones are common and lakes are rare. No pond lies on a crossing, because paths begin and end on land:
## then it tries again, smaller and somewhere else.
func _make_pond(cell: Vector2i) -> PackedVector3Array:
	var luck := luck_for("pond", cell)
	if luck.randf() >= float(_recipe.ponds.share):
		return PackedVector3Array()
	var smallest := float(_recipe.ponds.smallest)
	var largest := lerpf(smallest, float(_recipe.ponds.largest), pow(luck.randf(), LAKES_ARE_RARE))
	for attempt: int in POND_ATTEMPTS:
		var circles := _pond_circles(cell, largest, luck)
		if not _is_on_crossing(circles) and not _is_at_edge(circles):
			return circles
		largest = maxf(smallest, largest * 0.85)
	return PackedVector3Array()


func _pond_circles(cell: Vector2i, largest: float, luck: RandomNumberGenerator) -> PackedVector3Array:
	var circles := PackedVector3Array()
	var middle := (Vector2(cell) + Vector2(0.5, 0.5)) * float(_recipe.ponds.apart)
	var way := Vector2.from_angle(luck.randf_range(-0.6, 0.6))  # rather wide than tall
	var shift := Vector2.from_angle(luck.randf() * TAU) * sqrt(luck.randf()) * (_pond_room() - largest)
	for number: int in POND_ROUNDS:
		var radius := largest * (1.0 if number == 1 else luck.randf_range(0.55, 0.85))
		var spot := shift + way * (number - 1) * luck.randf_range(0.8, 1.2) * largest
		spot = spot.limit_length(_pond_room() - radius)
		circles.append(Vector3(middle.x + spot.x, middle.y + spot.y, radius))
	return circles


func _is_at_edge(circles: PackedVector3Array) -> bool:
	for circle: Vector3 in circles:
		if not edge.has_inside(Vector2(circle.x, circle.y), circle.z + FROM_EDGE + _shallow):
			return true
	return false


func _is_on_crossing(circles: PackedVector3Array) -> bool:
	var near := Vector2i((Vector2(circles[1].x, circles[1].y) / float(_recipe.paths.apart)).round())
	for y: int in range(near.y - 1, near.y + 2):
		for x: int in range(near.x - 1, near.x + 2):
			var crossing := Vector2(_crossing(Vector2i(x, y)))
			for circle: Vector3 in circles:
				var free := CAMP_DRY if _shallow > 0.0 and x == 0 and y == 0 else CROSSING_FREE
				if crossing.distance_to(Vector2(circle.x, circle.y)) < circle.z + free:
					return true
	return false


## --- Things that break ---

## At most one thing stands in every cell of a wide grid.
func object_cell(place: Vector2) -> Vector2i:
	return Vector2i((place / float(_recipe.objects.apart)).floor())


## What stands in this cell: {kind: StringName, place: Vector2}, or nothing. Lanterns stand beside a path when
## there is one.
func object_in(cell: Vector2i) -> Dictionary:
	if not _objects.has(cell):
		_objects[cell] = _make_object(cell)
	return _objects[cell]


func _make_object(cell: Vector2i) -> Dictionary:
	var luck := luck_for("object", cell)
	if luck.randf() >= float(_recipe.objects.share):
		return {}
	var kind := &""
	var ticket := luck.randf()
	var shares: Dictionary = _recipe.objects.kinds
	var total := 0.0
	for share: float in shares.values():
		total += share
	for name: String in shares:
		ticket -= float(shares[name]) / total
		if ticket < 0.0:
			kind = StringName(name)
			break
	var apart := int(_recipe.objects.apart)
	var found := {}
	for attempt: int in OBJECT_ATTEMPTS:
		var square := cell * apart + Vector2i(luck.randi_range(1, apart - 2), luck.randi_range(1, apart - 2))
		if not _is_open(square):
			continue
		found = {"kind": kind, "place": Vector2(square) + Vector2(0.5, 0.5)}
		if kind != &"lantern" or _is_beside_path(square):
			break
	return found


## Grass where nothing hides what stands there: no tree on it or right in front of it.
func _is_open(square: Vector2i) -> bool:
	if _ground_code(square.x, square.y) != GRASS_CODE or Vector2(square - start).length() < FREE_START or _yard.has_point(square):
		return false
	if _caves != null:
		return thing_at(square.x, square.y).is_empty() and _rails.lines_in(Rect2i(square, Vector2i.ONE).grow(1)).is_empty()
	for row: int in range(0, 4):
		for column: int in range(-1, 2):
			if _recipe.trees.has(thing_at(square.x + column, square.y + row)):
				return false
	return true


## A random open place this far from here, with room to stand all round it.
func open_place(from: Vector2, nearest: float, farthest: float, luck: RandomNumberGenerator) -> Vector2:
	for attempt: int in OPEN_ATTEMPTS:
		var way := Vector2.from_angle(luck.randf() * TAU) * luck.randf_range(nearest, farthest)
		var square := Vector2i((from + way).floor())
		var place := Vector2(square) + Vector2(0.5, 0.5)
		if _is_open(square) and _has_dry_edge(square) and not _is_near_object(place):
			return place
	return nearest_walkable(edge.spot_inside(from, nearest, 0.0, luck))


func _has_dry_edge(square: Vector2i) -> bool:
	for row: int in range(-1, 2):
		for column: int in range(-1, 2):
			if is_wet(square.x + column, square.y + row) or is_rock(square.x + column, square.y + row):
				return false
	return true


func _is_near_object(place: Vector2) -> bool:
	var cell := object_cell(place)
	for row: int in range(-1, 2):
		for column: int in range(-1, 2):
			var object := object_in(cell + Vector2i(column, row))
			if not object.is_empty() and place.distance_to(object.place) < OBJECT_ROOM:
				return true
	return false


func _is_beside_path(square: Vector2i) -> bool:
	return (is_path(square.x - 1, square.y) or is_path(square.x + 1, square.y)
		or is_path(square.x, square.y - 1) or is_path(square.x, square.y + 1))


## --- What stands on it ---

func _make_cover(block: Vector2i) -> PackedByteArray:
	if _caves != null:
		return _furnish_mine(Rect2i(block * BLOCK, Vector2i(BLOCK, BLOCK)))
	var cover := PackedByteArray()
	cover.resize(BLOCK * BLOCK)
	var luck := luck_for("cover", block)
	var most_trees := float(_recipe.groves.inside)
	var few_trees := float(_recipe.groves.outside)
	var grove_from := float(_recipe.groves.from)
	var small_from := 1.0 - float(_recipe.small_share)
	_ground_code(block.x * BLOCK, block.y * BLOCK)
	var ground := _grounds[block]
	for number: int in BLOCK * BLOCK:
		var ticket := luck.randf()  # low: a tree, high: something small
		if ground[number] == SHALLOW_CODE or (ground[number] == WATER_CODE and _shallow > 0.0):
			var plants: Dictionary = _recipe.in_shallows if ground[number] == SHALLOW_CODE else _recipe.on_deep
			if ticket < float(plants.share):
				cover[number] = _pick(plants.kinds, luck.randf())
			continue
		if ground[number] == FOREST_CODE:
			cover[number] = _forest_at(cover, number, block, ticket, luck.randf())
			continue
		if (ticket >= most_trees and ticket < small_from) or ground[number] != GRASS_CODE:
			continue
		var column := block.x * BLOCK + number % BLOCK
		var row := block.y * BLOCK + number / BLOCK
		if _is_built(column, row, 1 if ticket < most_trees else 0) or (ticket < most_trees and _hides_stop(column, row)):
			continue
		if ticket < most_trees:
			if ((ticket < few_trees or _groves.get_noise_2d(column, row) > grove_from) and _has_room(column, row)
					and not _has_tree_beside(cover, number)):
				cover[number] = _pick(_recipe.trees, luck.randf())
		else:
			var letter := _pick(_recipe.small, luck.randf())
			if letter == "f".unicode_at(0) and _flowers.get_noise_2d(column, row) < 0.0:
				continue  # flowers stand together
			cover[number] = letter
	return cover


## Thick forest, with bushes at its foot. Only bushes where trees would hide open ground behind them.
func _forest_at(cover: PackedByteArray, number: int, block: Vector2i, ticket: float, which: float) -> int:
	var column := block.x * BLOCK + number % BLOCK
	var row := block.y * BLOCK + number / BLOCK
	var is_low := false
	for up: int in range(1, LOW_BEFORE + 1):
		for side: int in range(-1, 2):
			is_low = is_low or not is_forest(column + side, row - up)
	var is_foot := false
	for side: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
		is_foot = is_foot or not is_forest(column + side.x, row + side.y)
	if is_low:
		return BUSH.unicode_at(0) if is_foot or ticket < FOREST_BUSHES else 0
	if ticket < FOREST_TREES and not _has_tree_beside(cover, number):
		return _pick(_forest, which)
	return BUSH.unicode_at(0) if is_foot else 0


## Nothing stands on the rails.
func _furnish_mine(area: Rect2i) -> PackedByteArray:
	var things := _caves.furnish(area, is_rock)
	for line: Rails.Line in _rails.lines_in(area):
		var on_it := line.squares().intersection(area)
		for row: int in range(on_it.position.y, on_it.end.y):
			for column: int in range(on_it.position.x, on_it.end.x):
				things[(row - area.position.y) * BLOCK + column - area.position.x] = 0
	return things


## Trees keep a little apart, so you can see between them.
func _has_tree_beside(cover: PackedByteArray, number: int) -> bool:
	var column := number % BLOCK
	for before: Vector2i in [Vector2i(-1, 0), Vector2i(-1, -1), Vector2i(0, -1), Vector2i(1, -1)]:
		var other := number + before.y * BLOCK + before.x
		if (column + before.x >= 0 and column + before.x < BLOCK and other >= 0 and cover[other] > 0
				and _recipe.trees.has(String.chr(cover[other]))):
			return true
	return false


## Trees keep off the paths, and don't stand where the hero begins.
func _has_room(column: int, row: int) -> bool:
	var from_start := Vector2i(column, row) - start
	if Vector2(from_start).length() < FREE_START:
		return false
	for free: Rect2i in [FREE_CAMP, FREE_BOOK, FREE_ROAD]:
		if free.has_point(from_start):
			return false
	for side: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
		if is_path(column + side.x, row + side.y):
			return false
	return true


## shares: a letter and how often it comes.
func _pick(shares: Dictionary, ticket: float) -> int:
	var total := 0.0
	for share: float in shares.values():
		total += share
	var left := ticket * total
	for letter: String in shares:
		left -= float(shares[letter])
		if left < 0.0:
			return letter.unicode_at(0)
	return 0
