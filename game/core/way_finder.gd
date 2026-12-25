class_name WayFinder
extends RefCounted
## Shows those that walk the way to the hero, round the water and over the bridges. It keeps a small map round
## the hero with the way for every square, and draws a new one when the hero reaches another square: a part
## per tick, so it never takes long.

const REACH := 24  # squares to every side of the hero
const SIZE := REACH * 2 + 1
const PER_TICK := 330  # squares; a new map is ready in about half a second

enum {WATER, LAND, IN_SIGHT}  # in sight: nothing but land between it and the hero

const SIDES: Array[Vector2i] = [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1),
	Vector2i(1, 1), Vector2i(-1, 1), Vector2i(1, -1), Vector2i(-1, -1)]

static var _rings := PackedInt32Array()  # all squares, nearest first: its number, and the two before it on the way to the hero

var _map: GroundMap
var _corner := Vector2i(1 << 30, 0)  # of the finished map
var _ground := PackedByteArray()
var _next := PackedInt32Array()  # the square to go to from each square, or -1
var _new_corner := Vector2i(1 << 30, 0)  # of the one being drawn
var _new_ground := PackedByteArray()
var _new_next := PackedInt32Array()
var _queue := PackedInt32Array()
var _done: int = 0  # squares looked at
var _at: int = 0  # in the queue
var _is_drawing: bool = false
var _has_water: bool = false


func _init(map: GroundMap) -> void:
	_map = map
	if _rings.is_empty():
		_rings = _make_rings()


## The way to go from a place, 1 long. Zero: straight at the hero.
func way(from: Vector2) -> Vector2:
	var column := floori(from.x) - _corner.x
	var row := floori(from.y) - _corner.y
	if column < 0 or row < 0 or column >= SIZE or row >= SIZE or _ground.is_empty():
		return Vector2.ZERO
	var square := row * SIZE + column
	if _ground[square] == IN_SIGHT or _next[square] < 0:
		return Vector2.ZERO
	var next := _next[square]
	return (Vector2(_corner.x + next % SIZE + 0.5, _corner.y + next / SIZE + 0.5) - from).normalized()


## Whether there is a way from here to the hero, as far as the map goes. While there is no map yet, there always is.
func reaches(from: Vector2) -> bool:
	if _ground.is_empty():
		return true
	var column := floori(from.x) - _corner.x
	var row := floori(from.y) - _corner.y
	if column < 0 or row < 0 or column >= SIZE or row >= SIZE:
		return false
	return _ground[row * SIZE + column] == IN_SIGHT or _next[row * SIZE + column] >= 0


## Another world: the old map is worth nothing.
func forget() -> void:
	_corner = Vector2i(1 << 30, 0)
	_ground.clear()
	_is_drawing = false


## Call it every tick. all_at_once: for tests.
func tick(hero: Vector2, all_at_once: bool = false) -> void:
	if not _is_drawing:
		var corner := Vector2i(hero.floor()) - Vector2i(REACH, REACH)
		if corner == _corner and not _ground.is_empty():
			return
		_begin(corner)
	var budget := (1 << 30) if all_at_once else PER_TICK
	if _done < SIZE * SIZE:
		budget = _look(budget)
	if budget > 0 and (not _has_water or _spread(budget)):
		_is_drawing = false
		_corner = _new_corner
		_ground = _new_ground.duplicate()
		_next = _new_next.duplicate()


func _begin(corner: Vector2i) -> void:
	_is_drawing = true
	_has_water = false
	_new_corner = corner
	_new_ground.resize(SIZE * SIZE)
	_new_next.resize(SIZE * SIZE)
	_new_next.fill(-1)
	_queue.resize(1)
	_queue[0] = REACH * SIZE + REACH
	_done = 0


## Finds the water, and what the hero can see over land. Returns what is left of the budget.
func _look(budget: int) -> int:
	var last := mini(SIZE * SIZE, _done + budget)
	for number: int in range(_done, last):
		var square := _rings[number * 3]
		if _map.is_blocked(_new_corner.x + square % SIZE, _new_corner.y + square / SIZE):
			_new_ground[square] = WATER
			_has_water = true
		elif (number == 0 or (_new_ground[_rings[number * 3 + 1]] == IN_SIGHT
				and _new_ground[_rings[number * 3 + 2]] == IN_SIGHT)):
			_new_ground[square] = IN_SIGHT
		else:
			_new_ground[square] = LAND
	budget -= last - _done
	_done = last
	if _done == SIZE * SIZE:
		_at = 0
	return budget


## From the hero outwards, square by square; everyone goes back the way it came. Returns whether it's finished.
func _spread(budget: int) -> bool:
	while _at < _queue.size():
		if budget <= 0:
			return false
		budget -= 1
		var square := _queue[_at]
		_at += 1
		var column := square % SIZE
		var row := square / SIZE
		for side: Vector2i in SIDES:
			var to_column := column + side.x
			var to_row := row + side.y
			if to_column < 0 or to_row < 0 or to_column >= SIZE or to_row >= SIZE:
				continue
			var to := to_row * SIZE + to_column
			if _new_next[to] >= 0 or _new_ground[to] == WATER or to == _queue[0]:
				continue
			# Not across a corner of water.
			if side.x != 0 and side.y != 0 and (_new_ground[row * SIZE + to_column] == WATER
					or _new_ground[to_row * SIZE + column] == WATER):
				continue
			_new_next[to] = square
			_queue.append(to)
	return true


static func _make_rings() -> PackedInt32Array:
	var rings := PackedInt32Array([REACH * SIZE + REACH, 0, 0])
	for away: int in range(1, REACH + 1):
		for y: int in range(-away, away + 1):
			for x: int in range(-away, away + 1):
				if maxi(absi(x), absi(y)) < away:
					continue
				var before := Vector2(x, y) * (away - 1) / away
				for place: Vector2i in [Vector2i(x, y), Vector2i(before.floor()), Vector2i(before.ceil())]:
					rings.append((place.y + REACH) * SIZE + place.x + REACH)
	return rings
