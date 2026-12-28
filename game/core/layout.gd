class_name Layout
extends RefCounted
## Where everything of a night lies: it's all there from the start, spread over the whole world by luck. First each thing
## gets a rough place, far from the others. Then work() finds the exact one bit by bit, the nearest to the hero's fire
## first, so nobody ever sees something appear.

signal settled(kind: StringName, place: Vector2)

const FILE := "res://data/layout.json"
const DUNGEON := &"dungeon"
const TREASURE := &"treasure"
const CHEST := &"chest"
const WEAPON := &"weapon"
const TREASURE_NEAR := 14.0  # metres; the first X, so there is something to go to at once
const SHRINE_NEAR := 20.0
const FROM_START := {DUNGEON: 38.0, WEAPON: 45.0}  # metres
const AT_MOST := {DUNGEON: 60.0}  # so that most nights you come across it
const USUALLY_FROM_START := 26.0
const FROM_EDGE := 9.0
const CANDIDATES := 24  # it takes the best of so many places
const ALIKE := 0.55  # two of a kind want to be nearly twice as far apart
const ROOM := 4.0  # metres round there in which it looks for an open place
const WIDER_EVERY := 6  # tries; a dungeon looks further and further
const DUNGEON_ROOM := 6.0
const DUNGEON_MARGIN := 14.0

class Thing:
	var kind: StringName
	var spot: Vector2  ## roughly
	var tries: int = 0

var things: Array[Thing] = []  ## all of them
var dungeon: Dungeon  ## finds its own place, because it needs a lot of room

var _map: WorldMap
var _luck := RandomNumberGenerator.new()
var _waiting: Array[Thing] = []  # nearest first


## left_out: what this world doesn't have.
func _init(map: WorldMap, luck_seed: int, left_out: Array[StringName] = []) -> void:
	_map = map
	_luck.seed = luck_seed
	var counts: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(FILE))
	_add(TREASURE, _map.nearby(TREASURE_NEAR, FROM_EDGE, _luck))
	_add(Spots.SHRINE, _map.nearby(SHRINE_NEAR, FROM_EDGE, _luck, things[0].spot))
	for kind: StringName in [DUNGEON, WEAPON, Spots.SHRINE, Spots.CAMPFIRE, CHEST, TREASURE]:
		if kind in left_out:
			continue
		var there := things.filter(func(thing: Thing) -> bool: return thing.kind == kind).size()
		for number: int in int(counts.get(kind, 1)) - there:
			_add(kind, _far_from_all(kind))
	_waiting = things.duplicate()
	var start := Vector2(map.start)
	_waiting.sort_custom(func(one: Thing, other: Thing) -> bool:
		return one.spot.distance_squared_to(start) < other.spot.distance_squared_to(start))


func _add(kind: StringName, spot: Vector2) -> void:
	var thing := Thing.new()
	thing.kind = kind
	thing.spot = spot
	things.append(thing)


func _far_from_all(kind: StringName) -> Vector2:
	var best := Vector2.ZERO
	var most := -INF
	for turn: int in CANDIDATES:
		var spot := _map.somewhere(FROM_EDGE, _luck)
		var away := spot.distance_to(Vector2(_map.start))
		var room := minf(away - float(FROM_START.get(kind, USUALLY_FROM_START)), float(AT_MOST.get(kind, INF)) - away)
		if room > 0.0:
			room = INF
		for thing: Thing in things:
			room = minf(room, thing.spot.distance_to(spot) * (ALIKE if thing.kind == kind else 1.0))
		if room > most:
			most = room
			best = spot
	return best


func is_done() -> bool:
	return _waiting.is_empty()


## Nothing lies here at all.
func leave_empty() -> void:
	things.clear()
	_waiting.clear()


## What still had to find its place never will: there is another one already.
func forget(kind: StringName) -> void:
	_waiting = _waiting.filter(func(thing: Thing) -> bool: return thing.kind != kind)


## Call it every frame. Works on it for about this long.
func work(microseconds: int) -> void:
	var until := Time.get_ticks_usec() + microseconds
	while not _waiting.is_empty() and Time.get_ticks_usec() < until:
		var thing := _waiting[0]
		if thing.kind == DUNGEON:
			_build(thing)
		elif not _map.prepare_open(thing.spot, ROOM):
			_waiting.pop_front()
			settled.emit(thing.kind, _map.nearest_walkable(_map.open_place(thing.spot, 0.0, ROOM, _luck)))


## At once, however long it takes: what lies this near to the hero's fire.
func settle_near(metres: float) -> void:
	while has_near(metres):
		work(1)


func has_near(metres: float) -> bool:
	return not _waiting.is_empty() and _waiting[0].spot.distance_to(Vector2(_map.start)) < metres


func _build(thing: Thing) -> void:
	var reach := DUNGEON_ROOM + floorf(thing.tries / float(WIDER_EVERY))
	if _map.prepare(Rect2(thing.spot, Vector2.ZERO).grow(reach + DUNGEON_MARGIN)):
		return
	thing.tries += 1
	dungeon.others.clear()
	for other: Thing in things:
		if other != thing:
			dungeon.others.append(other.spot)
	if dungeon.look_for_place(thing.spot, Vector2(0.0, reach), 1):
		_waiting.erase(thing)
		settled.emit(DUNGEON, dungeon.door())
