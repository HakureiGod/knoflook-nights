class_name Dungeon
extends RefCounted
## The old stone building that stands in the forest on some nights. It is put down out of sight, a while after
## the night began, and stays there.

signal came
signal gate_moved(opens: bool)

const CANDLE := &"candle"  # the kind of enemy they are
const FILE := "res://data/dungeon.json"
const SIZE := Vector2i(8, 8)  # squares that nobody can walk through
const HIGH := 4  # metres
const YARD := 6  # squares before the door without trees, so you can see it
const SIDE := 1  # and beside and behind it
const TRIES := 2  # places a tick, so looking never holds up the game
const FELT := 60.0  # metres; from here an arrow shows it
const FROM_CAMP := 24.0
const GATE_NEAR := 5.0  # metres; then the gate goes up
const GATE_SECONDS := 0.6
const SAME_PLACE := 0.1  # metres
const FROM_OTHERS := 11.0  # metres, from what else is worth a visit


## They stand among the enemies, so every weapon hits them. What is broken stays broken.
class Candle:
	var place: Vector2
	var is_inside: bool
	var is_broken: bool = false


class Look:
	var id: StringName
	var tint: Color
	var part: float  ## how much of the tint
	var banner: int
	var pillars: Array[Vector2i] = []


var area := Rect2i()  ## the building itself; empty while there is none
var room: DungeonRoom  ## what is inside
var fight: DungeonFight
var treasure: StringName  ## the unique thing that lies here beside the chest, or ""
var candles: Array[Candle] = []
var gate: float = 0.0  ## 0 is closed, 1 is open
var look: Look
var looks: Array[Look] = []
var comes_at: float = INF  ## seconds
var others := PackedVector2Array()  ## places to stay away from

var _map: WorldMap
var _fight_data: Dictionary
var _reward: Dictionary
var _is_opening: bool = false
var _luck := RandomNumberGenerator.new()
var _away: Vector2


func _init(map: WorldMap, luck_seed: int = 1) -> void:
	_map = map
	_luck.seed = luck_seed
	var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(FILE))
	_fight_data = data.fight
	_reward = data.reward
	_away = Vector2(data.away[0], data.away[1])
	for entry: Dictionary in data.looks:
		var one := Look.new()
		one.id = StringName(entry.id)
		one.tint = Color(entry.tint)
		one.part = entry.part
		one.banner = int(entry.banner)
		for pillar: Array in entry.pillars:
			one.pillars.append(Vector2i(int(pillar[0]), int(pillar[1])))
		looks.append(one)
	look = looks[_luck.randi() % looks.size()]
	if _luck.randf() < float(data.share):
		comes_at = _luck.randf_range(data.from, data.to)


## One right here that isn't part of the world, to draw it once in time.
static func sample(map: WorldMap, place: Vector2) -> Dungeon:
	var dungeon := Dungeon.new(map)
	dungeon.area = Rect2i(Vector2i(place.floor()), SIZE)
	dungeon.room = DungeonRoom.new(dungeon.area.position - DungeonRoom.FAR_AWAY, dungeon.look.pillars)
	dungeon._furnish()
	return dungeon


## Call it every horde tick.
func tick(seconds: float, hero: Vector2) -> void:
	if not is_there() and seconds >= comes_at:
		look_for_place(hero, _away)


## The gate goes up when the hero comes near. Call it every horde tick.
func move_gate(hero: Vector2, may_open: bool) -> void:
	if not is_there():
		return
	var opens := may_open and door().distance_to(hero) < GATE_NEAR
	if opens != _is_opening:
		_is_opening = opens
		gate_moved.emit(opens)
	gate = move_toward(gate, float(opens), Horde.TICK / GATE_SECONDS)


## Whether the hero walks in through the open gate.
func is_entering(hero: Vector2) -> bool:
	return is_there() and gate >= 1.0 and hero.y < area.end.y + 0.5 and hero.y >= area.end.y and absf(hero.x - door().x) < 0.9


func is_there() -> bool:
	return area.has_area()


## Just before the gate.
func door() -> Vector2:
	return Vector2(area.position.x + SIZE.x / 2.0, area.end.y + 0.6)


func is_felt(hero: Vector2) -> bool:
	return is_there() and door().distance_to(hero) < FELT


## Tries a few places this far from the hero. Returns whether it stands.
func look_for_place(hero: Vector2, away: Vector2, tries: int = TRIES) -> bool:
	for attempt: int in tries:
		var spot := hero + Vector2.from_angle(_luck.randf() * TAU) * _luck.randf_range(away.x, away.y)
		var building := Rect2i(Vector2i(spot.floor()) - Vector2i(SIZE.x / 2, SIZE.y), SIZE)
		if _fits(building):
			area = building
			room = DungeonRoom.new(area.position, look.pillars)
			_furnish()
			_map.build(area, yard_of(area))
			came.emit()
			return true
	return false


## Puts the candles near the hero on the field. Call it now and then, and right after going in or out.
func light_candles(horde: Horde, kind: int, health: int, hero: Vector2, is_inside: bool) -> void:
	if not is_there():
		return
	for candle: Candle in candles:
		if candle.is_broken or candle.is_inside != is_inside or not horde.is_near(candle.place, hero):
			continue
		if not horde.has_at(kind, candle.place):
			horde.add_at(kind, health, candle.place, Vector2.ZERO)


func has_broken(place: Vector2) -> void:
	for candle: Candle in candles:
		if candle.place.distance_to(place) < SAME_PLACE:
			candle.is_broken = true


## The part of the candles at the gate that still burns.
func light_at_door() -> float:
	var outside := candles.filter(func(candle: Candle) -> bool: return not candle.is_inside)
	return float(outside.filter(func(candle: Candle) -> bool: return not candle.is_broken).size()) / maxi(1, outside.size())


## How many upgrades are in the chest.
func chest_items() -> int:
	return int(_reward.items)


func _furnish() -> void:
	fight = DungeonFight.new(room, _fight_data, _luck.randi())
	treasure = StringName(_reward.treasure) if _luck.randi() % int(_reward.one_in) == 0 else &""
	candles.clear()
	var places := PackedVector2Array()
	for side: float in [-1.0, 1.0]:
		for row: int in 2:
			places.append(Vector2(door().x + side * 1.55, area.end.y + 0.35 + row * 1.9))
	for place: Vector2 in places + room.candle_places():
		var candle := Candle.new()
		candle.place = place
		candle.is_inside = candles.size() >= places.size()
		candles.append(candle)


static func yard_of(building: Rect2i) -> Rect2i:
	return building.grow_individual(SIDE, SIDE, SIDE, YARD)


func _fits(building: Rect2i) -> bool:
	var needed := building.grow_individual(1, 1, 1, 3)
	if Vector2(building.get_center()).distance_to(Vector2(_map.start)) < FROM_CAMP:
		return false
	for place: Vector2 in others:
		if place.distance_to(Vector2(building.get_center())) < FROM_OTHERS:
			return false
	for corner: Vector2i in [building.position, Vector2i(building.end.x, building.position.y)]:
		if not _map.edge.has_inside(Vector2(corner), SIDE) or not _map.edge.has_inside(Vector2(corner) + Vector2(0.0, SIZE.y + YARD), SIDE):
			return false
	return _map.is_free_land(needed)
