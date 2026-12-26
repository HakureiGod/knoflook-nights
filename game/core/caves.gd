class_name Caves
extends RefCounted
## The inside of a mountain: one cave in every cell of a wide grid, with tunnels to the caves beside and below it. The grid
## ends some caves away from the fire; there is a way from every cave to every other.
## WorldMap asks for it block by block; the same seed always gives the same mine.

const WAY_OUT := Rect2i(-3, -49, 9, 36)  # squares without rock: here the camera flies low, to the tunnel outside
const FLOOR := 46  # the letters of GroundMap as numbers
const ROCK := 35
const ROUNDS := 3  # a cave is a few circles in a row
const RAGGED := 1.1  # squares; how uneven the walls are
const START_ROOM := 10.0  # squares; the hero's fire stands in the middle of it
const HIGH := 2.0  # metres
const LOW := 0.5  # where rock would hide the ground behind it
const FROM_EDGE := 23.0  # metres that a cave can reach from the middle of its cell
const LIGHT_CELL := 8  # squares; at most one lamp and one crystal in each. A block is a whole number of these
const LAMP := "L"
const CRYSTALS := "CP"

var _seed: int
var _recipe: Dictionary
var _edge := FastNoiseLite.new()
var _halls: Dictionary[Vector2i, PackedVector3Array] = {}  # circles of one cell: x, y and radius


var _exits: Dictionary[Vector2i, Array] = {}  # per cave: the ways to the next ones it digs itself, right or down
var _last: int  # caves to every side of the fire


func _init(recipe: Dictionary, new_seed: int) -> void:
	_recipe = recipe
	_seed = new_seed
	_edge.seed = hash([_seed, "edge"])
	_edge.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	_edge.fractal_type = FastNoiseLite.FRACTAL_NONE
	_edge.frequency = 0.17
	_last = floori((float(recipe.size) / 2.0 - FROM_EDGE) / apart())
	_plan_tunnels()


func has_cave(cell: Vector2i) -> bool:
	return maxi(absi(cell.x), absi(cell.y)) <= _last


## Which caves have a tunnel between them: by luck, and then as many more as it takes to join them all.
func _plan_tunnels() -> void:
	var group: Dictionary[Vector2i, int] = {}  # caves with the same number are joined
	var left_out: Array[Array] = []
	for y: int in range(-_last, _last + 1):
		for x: int in range(-_last, _last + 1):
			group[Vector2i(x, y)] = group.size()
			_exits[Vector2i(x, y)] = []
	for cell: Vector2i in _exits:
		var luck := luck_for("tunnels", cell)
		for way: Vector2i in [Vector2i.RIGHT, Vector2i.DOWN]:
			var is_dug := luck.randf() < float(_recipe.tunnels.right if way == Vector2i.RIGHT else _recipe.tunnels.down)
			if not has_cave(cell + way):
				continue
			if is_dug:
				_join(group, cell, way)
			else:
				left_out.append([cell, way])
	for tunnel: Array in left_out:
		if group[tunnel[0]] != group[tunnel[0] + tunnel[1]]:
			_join(group, tunnel[0], tunnel[1])


func _join(group: Dictionary[Vector2i, int], cell: Vector2i, way: Vector2i) -> void:
	_exits[cell].append(way)
	var from := group[cell + way]
	for other: Vector2i in group:
		if group[other] == from:
			group[other] = group[cell]


func luck_for(what: String, cell: Vector2i) -> RandomNumberGenerator:
	var luck := RandomNumberGenerator.new()
	luck.seed = hash([_seed, what, cell.x, cell.y])
	return luck


## The squares of a part of the mine, row by row: rock with everything you can walk on taken out.
func carve(area: Rect2i) -> PackedByteArray:
	var ground := PackedByteArray()
	ground.resize(area.size.x * area.size.y)
	ground.fill(ROCK)
	var between := apart()
	var first := Vector2i((Vector2(area.position) / between).floor()) - Vector2i.ONE
	var last := Vector2i((Vector2(area.end) / between).floor()) + Vector2i.ONE
	for y: int in range(first.y, last.y + 1):
		for x: int in range(first.x, last.x + 1):
			for circle: Vector3 in _hall(Vector2i(x, y)):
				_take_out(ground, area, circle)
	var way_out := WAY_OUT.intersection(area)
	for row: int in range(way_out.position.y, way_out.end.y):
		for column: int in range(way_out.position.x, way_out.end.x):
			ground[(row - area.position.y) * area.size.x + column - area.position.x] = FLOOR
	return ground


func _take_out(ground: PackedByteArray, area: Rect2i, circle: Vector3) -> void:
	var reach := circle.z + RAGGED * 1.6
	var from := Vector2i(maxi(area.position.x, floori(circle.x - reach)), maxi(area.position.y, floori(circle.y - reach)))
	var to := Vector2i(mini(area.end.x, ceili(circle.x + reach)), mini(area.end.y, ceili(circle.y + reach)))
	for row: int in range(from.y, to.y):
		for column: int in range(from.x, to.x):
			var number := (row - area.position.y) * area.size.x + column - area.position.x
			if ground[number] == FLOOR:
				continue
			if _is_in(circle, column, row):
				ground[number] = FLOOR


## Whether this square is in the circle, or in a bulge of it. A bulge only counts when the next square towards the
## middle is in it too: so there are no holes in the rock that you can't get to, and a tunnel never closes.
func _is_in(circle: Vector3, column: int, row: int) -> bool:
	var away := Vector2(column + 0.5 - circle.x, row + 0.5 - circle.y)
	var metres := away.length()
	if metres < circle.z:
		return true
	if metres >= circle.z + _bulge(circle, away / metres):
		return false
	if absf(away.x) > absf(away.y):
		return _is_in(circle, column - int(signf(away.x)), row)
	return _is_in(circle, column, row - int(signf(away.y)))


func _bulge(circle: Vector3, way: Vector2) -> float:
	return maxf(0.0, _edge.get_noise_2d(circle.x + way.x * circle.z, circle.y + way.y * circle.z)) * RAGGED * 1.6


## The middle of the cave in this cell.
func middle(cell: Vector2i) -> Vector2:
	if cell == Vector2i.ZERO:
		return Vector2(0.5, 0.5)
	var luck := luck_for("cave", cell)
	return (Vector2(cell) + Vector2(luck.randf_range(-0.2, 0.2), luck.randf_range(-0.2, 0.2))) * float(_recipe.caves.apart)


func _hall(cell: Vector2i) -> PackedVector3Array:
	if not _halls.has(cell):
		_halls[cell] = _make_hall(cell)
	return _halls[cell]


func _make_hall(cell: Vector2i) -> PackedVector3Array:
	var circles := PackedVector3Array()
	if not has_cave(cell):
		return circles
	var luck := luck_for("hall", cell)
	var here := middle(cell)
	if cell == Vector2i.ZERO:
		for side: float in [-3.0, 0.0, 3.0]:
			circles.append(Vector3(here.x + side, here.y, START_ROOM - absf(side) * 0.4))
	else:
		var size := luck.randf_range(float(_recipe.caves.smallest), float(_recipe.caves.largest))
		var way := Vector2.from_angle(luck.randf() * TAU)
		for number: int in ROUNDS:
			var radius := size * (1.0 if number == 1 else luck.randf_range(0.5, 0.8))
			var spot := here + way * (number - 1) * size * luck.randf_range(0.5, 0.8)
			circles.append(Vector3(spot.x, spot.y, radius))
	for way: Vector2i in _exits[cell]:
		_dig(circles, here, middle(cell + way), luck)
	return circles


## A winding tunnel.
func _dig(circles: PackedVector3Array, from: Vector2, to: Vector2, luck: RandomNumberGenerator) -> void:
	var steps := ceili(from.distance_to(to))
	var across := (to - from).normalized().orthogonal()
	var bend := luck.randf_range(-1.0, 1.0) * float(_recipe.tunnels.bend)
	var twist := luck.randf_range(-0.6, 0.6) * float(_recipe.tunnels.bend)
	var radius := luck.randf_range(float(_recipe.tunnels.narrowest), float(_recipe.tunnels.widest)) * 0.5
	for step: int in range(1, steps):
		var part := float(step) / steps
		var spot := from.lerp(to, part) + across * (sin(PI * part) * bend + sin(TAU * part) * twist)
		circles.append(Vector3(spot.x, spot.y, radius))


## One of them, but not the first.
func any(luck: RandomNumberGenerator) -> Vector2i:
	var cell := Vector2i.ZERO
	while cell == Vector2i.ZERO:
		cell = Vector2i(luck.randi_range(-_last, _last), luck.randi_range(-_last, _last))
	return cell


## The caves you can walk to from this one.
func leads_to(cell: Vector2i) -> Array[Vector2i]:
	var found: Array[Vector2i] = []
	for way: Vector2i in [Vector2i.RIGHT, Vector2i.DOWN]:
		if way in _exits.get(cell, []):
			found.append(cell + way)
		if way in _exits.get(cell - way, []):
			found.append(cell - way)
	return found


func apart() -> float:
	return float(_recipe.caves.apart)


## Forgets the caves far away from here.
func forget_far(from: Vector2, metres: float) -> void:
	for cell: Vector2i in _halls.keys():
		if (Vector2(cell) * float(_recipe.caves.apart)).distance_to(from) > metres:
			_halls.erase(cell)


## What stands on the floor of a block, as letters. is_rock(column, row) may ask about the squares round it too.
func furnish(area: Rect2i, is_rock: Callable) -> PackedByteArray:
	var cover := PackedByteArray()
	cover.resize(area.size.x * area.size.y)
	var luck := luck_for("cover", area.position)
	var share := float(_recipe.small_share)
	for number: int in cover.size():
		var ticket := luck.randf()
		var square := area.position + Vector2i(number % area.size.x, number / area.size.x)
		if ticket < share and not is_rock.call(square.x, square.y) and not _is_camp(square):
			cover[number] = _pick(_recipe.small, ticket / share)
	for y: int in range(area.position.y, area.end.y, LIGHT_CELL):
		for x: int in range(area.position.x, area.end.x, LIGHT_CELL):
			var lights := _lights_in(Vector2i(x, y), is_rock)
			for square: Vector2i in lights:
				cover[(square.y - area.position.y) * area.size.x + square.x - area.position.x] = lights[square]
	return cover


## At most one lamp on a wall, and one crystal at the foot of one.
func _lights_in(corner: Vector2i, is_rock: Callable) -> Dictionary[Vector2i, int]:
	var found: Dictionary[Vector2i, int] = {}
	var luck := luck_for("lights", corner)
	var walls: Array[Vector2i] = []
	var edges: Array[Vector2i] = []
	for row: int in range(corner.y, corner.y + LIGHT_CELL):
		for column: int in range(corner.x, corner.x + LIGHT_CELL):
			if is_rock.call(column, row) or _is_camp(Vector2i(column, row)):
				continue
			if is_rock.call(column, row - 1):
				if is_rock.call(column, row - 2) and is_rock.call(column, row - 3):
					walls.append(Vector2i(column, row))  # the wall behind it is high
				edges.append(Vector2i(column, row))
			elif is_rock.call(column - 1, row) or is_rock.call(column + 1, row):
				edges.append(Vector2i(column, row))
	if not walls.is_empty() and luck.randf() < float(_recipe.lamps):
		found[walls[luck.randi() % walls.size()]] = LAMP.unicode_at(0)
	if not edges.is_empty() and luck.randf() < float(_recipe.crystals):
		var square := edges[luck.randi() % edges.size()]
		if not found.has(square):
			found[square] = CRYSTALS.unicode_at(luck.randi() % CRYSTALS.length())
	return found


static func _is_camp(square: Vector2i) -> bool:
	return Rect2i(-5, -3, 11, 11).has_point(square)


func _pick(shares: Dictionary, ticket: float) -> int:
	var total := 0.0
	for one: float in shares.values():
		total += one
	var left := ticket * total
	for letter: String in shares:
		left -= float(shares[letter])
		if left < 0.0:
			return letter.unicode_at(0)
	return 0
