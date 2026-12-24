class_name Gravekeeper
extends Boss
## The mini-boss of a dungeon. It lights a ring of souls round itself that fly away in all directions, with room
## to slip through. And it sinks into the floor: a red spot follows the hero, stops, and there it comes up again.
## After that it needs a moment to catch its breath.

signal lit
signal let_go
signal sank

enum State {WALK, CAST, SINK, UNDER, RISE}

const REST := 1.7  # seconds between two attacks
const REST_ANGRY := 1.0
const SOULS := 9  # in a ring
const SOULS_AWAY := 1.5  # metres round it, before they go
const LIGHTING := 0.95  # seconds from the first soul until they go
const RING_AGAIN := 0.55  # when angry a second ring follows, through the gaps of the first
const SOUL_SPEED := 3.7  # metres per second; the hero is a little faster
const SOUL_DAMAGE := 30
const SOUL_REACH := 0.55  # metres between its middle and the hero's
const SOUL_SECONDS := 6.0
const RISING_SOULS := 6  # that fly out where it comes up, when angry
const SINK_SECONDS := 0.55
const HUNT_SECONDS := 1.1
const HUNT_SPEED := 6.5  # metres per second
const HUNT_AGE := 0.3  # how far along the red spot stays while it follows
const RISE_RADIUS := 1.6
const RISE_SECONDS := 0.25
const TIRED := 1.9  # seconds
const ATTACKS: Array[State] = [State.CAST, State.SINK]


class Soul:
	var place: Vector2
	var old_place: Vector2
	var way: Vector2
	var age: float = 0.0
	var waits: float  ## seconds before it goes

	func _init(at: Vector2, to: Vector2, wait: float) -> void:
		place = at
		old_place = at
		way = to
		waits = wait


var souls: Array[Soul] = []
var sunk: float = 0.0  ## 0 to 1

var _map: GroundMap
var _state := State.WALK
var _since: float = 0.0
var _rest: float = 1.2
var _second_ring: float = 0.0  # seconds until it goes; 0 is none
var _way: float = 0.0  # where the first soul of the ring goes
var _health: int = 0  # while it is in the floor
var _spot: Root


func _init(new_kind: int, map: GroundMap) -> void:
	super(new_kind)
	_map = map


func is_away() -> bool:
	return _state == State.UNDER


func health_part(horde: Horde) -> float:
	return float(_health) / most_health if is_away() else super(horde)


func _other_damage(hero: Vector2) -> int:
	for soul: Soul in souls:
		if soul.waits <= 0.0 and soul.place.distance_to(hero) < SOUL_REACH:
			return SOUL_DAMAGE
	return 0


func _attack(horde: Horde, me: int, hero: Vector2) -> void:
	_since += Horde.TICK
	_move_souls()
	var is_angry := health_part(horde) < ANGRY_PART
	match _state:
		State.WALK:
			_rest -= Horde.TICK
			if _rest <= 0.0:
				_begin(horde, me, hero)
		State.CAST:
			_cast(Vector2(horde.x[me], horde.z[me]), is_angry)
		State.SINK:
			sunk = minf(1.0, _since / SINK_SECONDS)
			if _since >= SINK_SECONDS:
				_health = horde.health[me]
				_spot = Root.new(Vector2(horde.x[me], horde.z[me]), RISE_RADIUS)
				_spot.has_spikes = false
				roots.append(_spot)
				horde.take_away(me)
				_go_to(State.UNDER)
				return
		State.UNDER:
			_hunt(horde, hero, is_angry)
			return
		State.RISE:
			sunk = maxf(0.0, 1.0 - _since / RISE_SECONDS)
			if _since >= TIRED:
				_go_to(State.WALK)
				_rest = REST_ANGRY if is_angry else REST
	horde.mood[me] = Flight.CIRCLE if _state == State.WALK else Flight.READY


func _go_to(state: State) -> void:
	_state = state
	_since = 0.0


func _begin(horde: Horde, me: int, hero: Vector2) -> void:
	_go_to(ATTACKS[_attacks % ATTACKS.size()])
	_attacks += 1
	if _state == State.SINK:
		sank.emit()
		return
	var place := Vector2(horde.x[me], horde.z[me])
	_way = (hero - place).angle()
	_light(place, _way, SOULS, LIGHTING)
	lit.emit()


func _light(place: Vector2, first: float, amount: int, wait: float) -> void:
	for number: int in amount:
		var way := Vector2.from_angle(first + TAU * number / amount)
		souls.append(Soul.new(place + way * SOULS_AWAY, way, wait))


func _cast(place: Vector2, is_angry: bool) -> void:
	if _second_ring > 0.0:
		_second_ring -= Horde.TICK
		if _second_ring <= 0.0:
			_rest_again(is_angry)
	elif _since >= LIGHTING:
		let_go.emit()
		if is_angry:
			_second_ring = RING_AGAIN
			_light(place, _way + PI / SOULS, SOULS, RING_AGAIN)
		else:
			_rest_again(is_angry)


func _rest_again(is_angry: bool) -> void:
	_second_ring = 0.0
	_rest = REST_ANGRY if is_angry else REST
	_go_to(State.WALK)


## The red spot follows the hero, then stays where it is and fills up.
func _hunt(horde: Horde, hero: Vector2, is_angry: bool) -> void:
	if _since < HUNT_SECONDS:
		_spot.age = minf(_spot.age, HUNT_AGE)
		var next := _spot.place.move_toward(hero, HUNT_SPEED * Horde.TICK)
		if _map.can_walk(next):
			_spot.place = next
		return
	if not _spot.is_up():
		return
	horde.add_at(kind, _health, _spot.place, Vector2.ZERO)
	horde.mood[horde.count - 1] = Flight.READY
	_go_to(State.RISE)
	if is_angry:
		_light(_spot.place, randf() * TAU, RISING_SOULS, 0.0)


func _move_souls() -> void:
	for soul: Soul in souls:
		soul.old_place = soul.place
		soul.age += Horde.TICK
		if soul.waits > 0.0:
			soul.waits -= Horde.TICK
		else:
			soul.place += soul.way * SOUL_SPEED * Horde.TICK
	# Walls and pillars stop them: you can hide.
	souls = souls.filter(func(soul: Soul) -> bool:
		return soul.age < SOUL_SECONDS and (soul.waits > 0.0 or _map.can_walk(soul.place)))
