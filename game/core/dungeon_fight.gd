class_name DungeonFight
extends RefCounted
## The fight in a dungeon: the door closes behind the hero, and wave after wave comes out of the floor. When the
## last one is beaten comes the mini-boss. Then the door opens and it stays quiet.
##
## The enemies are those of the hour, so a dungeon later in the night is harder.

## The door goes: closed, or open again.
signal door_moved(closes: bool)
signal wave_began(number: int)
## Time for the mini-boss: someone else shows it and puts it at boss_place(). Afterwards: boss_is_beaten().
signal boss_due
signal was_won

enum {WAITING, FIGHTING, BOSS, WON}

const FAR_IN := 3.0  # metres from the door; then it closes
const LINGERS := 4.0  # seconds; or after this
const FIRST_WAIT := 1.0  # seconds, from the door to the first wave
const NEXT_WAIT := 2.2  # from one wave to the next
const WARNING := 0.9  # a circle on the floor shows where someone will come up
const WAVE_SECONDS := 4.0  # in which a whole wave comes up
const AWAY := 4.5  # metres from the hero
const FROM_WALL := 1.2
const TRIES := 12


## Someone who is about to come up out of the floor.
class Coming:
	var place: Vector2
	var kind: int
	var left: float = WARNING  ## seconds


var state: int = WAITING
var wave: int = 0  ## 1 is the first
var coming: Array[Coming] = []
var boss: StringName  ## the kind of its mini-boss

var _parts: Array  # per wave: the part of the crowd that would be in the forest now
var _fewest: int
var _most: int
var _room: DungeonRoom
var _inside: float = 0.0  # seconds
var _wait: float = 0.0
var _to_come: int = 0
var _due: float = 0.0
var _per_tick: float = 0.0
var _luck := RandomNumberGenerator.new()


func _init(room: DungeonRoom, data: Dictionary, luck_seed: int) -> void:
	_room = room
	_parts = data.waves
	_fewest = int(data.fewest)
	_most = int(data.most)
	boss = StringName(data.boss)
	_luck.seed = luck_seed


func wave_count() -> int:
	return _parts.size()


## Call it every horde tick while the hero is inside. may_begin: not during a level-up.
func tick(horde: Horde, hero: Vector2, waves: Waves, may_begin: bool = true) -> void:
	match state:
		WAITING:
			_inside += Horde.TICK
			var is_far := hero.y < _room.area.end.y - FAR_IN or (_inside > LINGERS and hero.y < _room.area.end.y - 0.3)
			if is_far and may_begin:
				state = FIGHTING
				_room.is_closed = true
				_wait = FIRST_WAIT
				door_moved.emit(true)
		FIGHTING:
			_fight(horde, hero, waves)


func _fight(horde: Horde, hero: Vector2, waves: Waves) -> void:
	if _wait > 0.0:
		_wait -= Horde.TICK
		if _wait <= 0.0 and wave == wave_count():
			state = BOSS
			boss_due.emit()
		elif _wait <= 0.0:
			wave += 1
			_to_come = size_of(wave, waves.now().crowd)
			_per_tick = _to_come / WAVE_SECONDS * Horde.TICK
			wave_began.emit(wave)
		return
	_due += _per_tick
	while _due >= 1.0 and _to_come > 0:
		_due -= 1.0
		_to_come -= 1
		var next := Coming.new()
		next.place = _free_place(hero)
		next.kind = waves.pick()
		coming.append(next)
	for one: Coming in coming:
		one.left -= Horde.TICK
		if one.left <= 0.0:
			horde.add_at(one.kind, roundi(waves.health_of(one.kind)), one.place, Vector2.ZERO)
	coming = coming.filter(func(one: Coming) -> bool: return one.left > 0.0)
	if _to_come > 0 or not coming.is_empty() or horde.count > horde.standing:
		return
	_due = 0.0
	_wait = NEXT_WAIT


## Straight to the mini-boss, for testing.
func skip_to_boss() -> void:
	if state == WAITING:
		_room.is_closed = true
		door_moved.emit(true)
	if state <= FIGHTING:
		state = FIGHTING
		coming.clear()
		_to_come = 0
		wave = wave_count()
		_wait = 0.3


## In the middle of the room, or further away when the hero is there.
func boss_place(hero: Vector2) -> Vector2:
	var middle := Vector2(_room.area.get_center())
	return middle if middle.distance_to(hero) > AWAY else _free_place(hero)


func boss_is_beaten() -> void:
	state = WON
	_room.is_closed = false
	was_won.emit()
	door_moved.emit(false)


## How many come in this wave, when so many would be round the hero in the forest.
func size_of(number: int, crowd: int) -> int:
	return clampi(roundi(crowd * float(_parts[number - 1])), _fewest + (number - 1) * 2, _most)


func _free_place(hero: Vector2) -> Vector2:
	var best := Vector2(_room.area.get_center())
	var most := -1.0
	for attempt: int in TRIES:
		var spot := Vector2(_luck.randf_range(FROM_WALL, _room.area.size.x - FROM_WALL),
			_luck.randf_range(FROM_WALL, _room.area.size.y - FROM_WALL)) + Vector2(_room.area.position)
		if not _room.is_floor(Vector2i(spot.floor())):
			continue
		var away := spot.distance_to(hero)
		if away >= AWAY:
			return spot
		if away > most:
			most = away
			best = spot
	return best
