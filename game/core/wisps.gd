class_name Wisps
extends RefCounted
## The will-o'-the-wisps of the marsh. A little light hangs near the hero. Come close and it floats away, along a way
## that can be walked, and waits when you fall behind. A golden one ends at a treasure, a violet one in a trap. One at a
## time; who is left alone goes out.

signal came(is_trap: bool)
signal set_off(is_trap: bool)  ## it begins to lead
signal ended(place: Vector2, is_trap: bool)  ## you followed it to the end

enum {AWAY, SEEKS, WAITS, LEADS, GOES}

const FIRST := 30.0  # seconds
const AGAIN := Vector2(45.0, 65.0)
const APPEARS_AT := 5.0  # metres from the hero
const MOVED_ON := 9.0  # metres; when the hero went that far while it looked for a way, it looks again
const NOTICED := 2.6  # metres
const PATIENCE := 18.0  # seconds
const LEADS_FOR := Vector2(20.0, 30.0)  # metres as the crow flies
const SPEED := 4.5  # metres per second; the hero walks 4
const AHEAD := 4.0  # metres; further than that it waits
const LOST := 12.0
const LOST_FOR := 5.0  # seconds
const REACHED := 1.8  # metres from the end
const GOES_OUT := 0.6  # seconds
const AROUND := 9  # squares it knows round the start and the end, and in between
const LOOKS := 160  # squares a tick
const SIDES: Array[Vector2i] = [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]
const SMOOTH := 3  # squares before and after it

var state: int = AWAY
var is_trap: bool = false
var place := Vector2.ZERO
var old_place := Vector2.ZERO  ## a tick ago
var age: float = 0.0  ## seconds in this state
var path := PackedVector2Array()

var _map: EndlessMap
var _luck := RandomNumberGenerator.new()
var _wait: float = FIRST
var _alone: float = 0.0
var _along: int = 0
var _count: int = 0
var _same: int = 0  # how many of the same colour came in a row
var _start: Vector2i
var _way: Vector2
var _far: float
var _from: Dictionary[Vector2i, Vector2i] = {}
var _edge: Array[Vector2i] = []
var _looked: int = 0
var _area: Rect2i
var _rests: bool = false


func _init(map: EndlessMap, luck_seed: int = 1) -> void:
	_map = map
	_luck.seed = luck_seed


func is_there() -> bool:
	return state >= WAITS


## Call it every horde tick. may_come: nothing else is going on, like a boss. may_end: not during a level-up.
func tick(hero: Vector2, may_come: bool, may_end: bool) -> void:
	age += Horde.TICK
	old_place = place
	match state:
		AWAY:
			_wait -= Horde.TICK
			if _wait <= 0.0 and may_come:
				_seek(hero)
		SEEKS:
			if not may_come:
				state = AWAY
			else:
				_look(hero)
		WAITS:
			if not may_come or age > PATIENCE:
				_go_out()
			elif place.distance_to(hero) < NOTICED:
				_become(LEADS)
				_alone = 0.0
				set_off.emit(is_trap)
		LEADS:
			_lead(hero, may_come, may_end)
		GOES:
			if age >= GOES_OUT:
				state = AWAY


## One right now, for testing.
func call_one(hero: Vector2, wants_trap: bool) -> void:
	is_trap = wants_trap
	_same = 1
	_seek(hero, false)


func _become(next: int) -> void:
	state = next
	age = 0.0


func _go_out() -> void:
	_become(GOES)
	_wait = _luck.randf_range(AGAIN.x, AGAIN.y)


func _lead(hero: Vector2, may_come: bool, may_end: bool) -> void:
	var metres := place.distance_to(hero)
	_alone = _alone + Horde.TICK if metres > LOST else 0.0
	if not may_come or _alone > LOST_FOR:
		_go_out()
		return
	var step := SPEED * Horde.TICK
	while _along < path.size() and metres < AHEAD and step > 0.001:  # less than that may not move it at all
		var before := place
		place = place.move_toward(path[_along], step)
		step -= before.distance_to(place)
		if place == path[_along]:
			_along += 1
	if _along == path.size() and metres < REACHED and may_end:
		ended.emit(place, is_trap)
		_go_out()


## Golden first, then violet, so you soon see that there are two. After that by luck, but never three alike in a row.
func _choose() -> void:
	var wants_trap := _luck.randf() < 0.5
	if _count < 2:
		wants_trap = _count == 1
	elif _same >= 2:
		wants_trap = not is_trap
	_same = _same + 1 if wants_trap == is_trap and _count > 0 else 1
	is_trap = wants_trap


func _seek(hero: Vector2, chooses: bool = true) -> void:
	if chooses and state == AWAY:
		_choose()
	_become(SEEKS)
	_way = Vector2.from_angle(_luck.randf() * TAU)
	_far = _luck.randf_range(LEADS_FOR.x, LEADS_FOR.y)
	_start = Vector2i(_map.nearest_walkable(hero + _way * APPEARS_AT).floor())
	_area = Rect2i(_start, Vector2i.ZERO).expand(_start + Vector2i(_way * _far)).grow(AROUND)
	_from = {_start: _start}
	_edge = [_start]
	_looked = 0


## Spreads out over the ground like water, until it is far enough in the direction it wants. A little every tick.
func _look(hero: Vector2) -> void:
	if (Vector2(_start) - hero).length() > MOVED_ON:
		_seek(hero, false)
		return
	_rests = not _rests
	if _rests or _map.prepare(Rect2(_area)):  # new ground is a lot of work: never two ticks in a row
		return
	for turn: int in LOOKS:
		if _looked >= _edge.size():  # shut in on this side
			_seek(hero, false)
			return
		var square := _edge[_looked]
		_looked += 1
		if Vector2(square - _start).dot(_way) >= _far and not _map.is_water(square.x, square.y):
			_appear(square)
			return
		for side: Vector2i in SIDES:
			var next := square + side
			if _area.has_point(next) and not _from.has(next) \
					and not _map.is_blocked(next.x, next.y):
				_from[next] = square
				_edge.append(next)


func _appear(end: Vector2i) -> void:
	var squares := PackedVector2Array()
	while end != _start:
		squares.append(Vector2(end) + Vector2(0.5, 0.5))
		end = _from[end]
	squares.append(Vector2(_start) + Vector2(0.5, 0.5))
	squares.reverse()
	path.clear()
	for number: int in squares.size():  # round the corners
		var near := mini(SMOOTH, mini(number, squares.size() - 1 - number))
		var sum := Vector2.ZERO
		for other: int in range(number - near, number + near + 1):
			sum += squares[other]
		path.append(sum / (near * 2.0 + 1.0))
	_from.clear()
	_edge.clear()
	_along = 0
	_count += 1
	place = path[0]
	old_place = place
	_become(WAITS)
	came.emit(is_trap)
