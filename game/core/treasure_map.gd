class_name TreasureMap
extends RefCounted
## An X in the ground with a gift under it. The first one is a few steps from where the night begins. Whoever stands on it
## digs it up, and after a while the next X appears, further away every time.

signal scooped(place: Vector2)  ## another shovel of soil

const FIRST := 14.0  # metres
const FURTHER := 11.0  # metres more for each one that was dug up
const FURTHEST := 58.0
const ROOM := 4.0  # metres round there in which it looks for an open place
const WAIT := 18.0  # seconds before the second one appears
const LONGER := 9.0  # seconds more for each one after that
const LONGEST := 54.0
const REACH := 1.1  # metres
const SCOOPS := 4
const SCOOP_TICKS := 9
const MOST_CAVES := 3  # so many caves further on in a mine
const HOLES := 6  # as many stay open

var place := Vector2.INF  ## of the X; INF while there is none
var age: float = 0.0  ## seconds since it appeared
var dug: int = 0  ## ticks of digging. They stay when you step off
var is_digging: bool = false
var count: int = 0  ## how many were dug up tonight
var holes := PackedVector2Array()  ## where they were, the newest last

var _map: EndlessMap
var _luck := RandomNumberGenerator.new()
var _spot := Vector2.INF
var _wait: float = 0.0


func _init(map: EndlessMap, luck_seed: int = 1) -> void:
	_map = map
	_luck.seed = luck_seed


## Metres to the next one.
static func away(number: int) -> float:
	return minf(FIRST + FURTHER * number, FURTHEST)


## Seconds before the next one appears.
static func wait(number: int) -> float:
	return 0.0 if number == 0 else minf(WAIT + LONGER * (number - 1), LONGEST)


func is_there() -> bool:
	return place != Vector2.INF


func dug_part() -> float:
	return float(dug) / (SCOOPS * SCOOP_TICKS)


## Call it every horde tick. may_dig: not during a level-up, for example. Returns true when the gift is out.
func tick(hero: Vector2, may_dig: bool) -> bool:
	is_digging = false
	if not is_there():
		_wait -= Horde.TICK
		if _wait <= 0.0:
			_settle(hero)
		return false
	age += Horde.TICK
	if not may_dig or place.distance_to(hero) > REACH:
		return false
	is_digging = true
	if dug % SCOOP_TICKS == 0:
		scooped.emit(place)
	dug += 1
	if dug_part() < 1.0:
		return false
	is_digging = false
	holes.append(place)
	if holes.size() > HOLES:
		holes.remove_at(0)
	count += 1
	place = Vector2.INF
	_spot = Vector2.INF
	_wait = wait(count)
	return true


## Looks for a place, a little of the work every tick.
func _settle(hero: Vector2) -> void:
	if _spot == Vector2.INF:
		if _map.is_underground():
			_spot = _map.further_on(mini(count + 1, MOST_CAVES), _luck, _map.cave_at(hero))
		else:
			_spot = hero + Vector2.from_angle(_luck.randf() * TAU) * away(count)
	if _map.prepare(Rect2(_spot, Vector2.ZERO).grow(ROOM + 8.0)):
		return
	place = _map.open_place(_spot, 0.0, ROOM, _luck)
	age = 0.0
	dug = 0
