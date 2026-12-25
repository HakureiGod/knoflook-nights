class_name GiantBat
extends Boss
## The boss of the Old Mine. It screams rings of sound with a gap to slip through; rock stops them, so you can hide. It
## swoops right through you over a red lane, and is dazed when it lands. And it shakes stones from the ceiling.

signal screamed  ## one ring
signal swooped
signal landed

enum State {FLOAT, SCREAM, AIM, SWOOP, DAZED, SHAKE}

const AWAY := 3.8  # metres; where it hangs
const GLIDE := 6.0  # metres per second, at most
const HIGH := 1.0  # metres above the ground
const REST := 1.5  # seconds between two attacks
const REST_ANGRY := 0.9
const REACHES := 7.0  # metres; it doesn't attack from further away

const RINGS := 3
const RINGS_ANGRY := 5
const FIRST_RING := 0.6  # seconds with its mouth open first
const RINGS_APART := 0.7
const RING_SPEED := 4.6  # metres per second; the hero walks 4
const RING_REACH := 11.0  # metres
const RING_THICK := 0.35  # metres, to both sides
const RING_DAMAGE := 28
const PARTS := 48  # of a ring
const GAP := deg_to_rad(34.0)  # to both sides of its middle
const GAP_ASIDE := deg_to_rad(38.0)  # so far from the hero is the middle of the first gap, at most
const GAP_MOVES := deg_to_rad(30.0)  # from one ring to the next, at most

const AIM_SECONDS := 1.0
const AIM_AGAIN := 0.65  # for the next swoops, when angry
const LANE_STAYS := 0.45  # seconds before it goes the lane stops following the hero
const SWOOPS_ANGRY := 3
const SWOOP_SPEED := 17.0  # metres per second
const SWOOP_PAST := 3.0  # metres past the hero
const SWOOP_WIDE := 0.9  # metres, to both sides of the lane
const SWOOP_DAMAGE := 40
const DAZED_SECONDS := 3.2

const STONES := 9
const STONES_ANGRY := 14
const STONES_ROUND := 5.0  # metres from the hero
const STONE_RADIUS := 0.95
const STONES_APART := 0.13  # seconds
const SHAKE_SECONDS := 1.6
const ATTACKS: Array[State] = [State.AIM, State.SCREAM, State.SHAKE]


class Ring:
	var middle: Vector2
	var gap: float  ## the angle of its middle
	var metres: float = 0.5
	var is_gone: Array[bool] = []  ## per part: in the gap, or stopped by rock

	func _init(at: Vector2, free: float) -> void:
		middle = at
		gap = free
		for part: int in PARTS:
			is_gone.append(absf(angle_difference(TAU * part / PARTS, free)) < GAP)

	func strength() -> float:
		return 1.0 - smoothstep(RING_REACH * 0.7, RING_REACH, metres)


var rings: Array[Ring] = []
var height: float = HIGH  ## metres above the ground
var lane_from := Vector2.ZERO
var lane_to := Vector2.ZERO

var _map: GroundMap
var _state := State.FLOAT
var _since: float = 0.0  # seconds in this state
var _age: float = 0.0
var _left: int = 0  # rings or swoops still to come
var _swoops: int = 0  # already made, of this series
var _gap: float = 0.0
var _hits: bool = false  # the hero is in its way now
var _luck := RandomNumberGenerator.new()


func _init(new_kind: int, map: GroundMap, luck_seed: int = 1) -> void:
	super(new_kind)
	_map = map
	_luck.seed = luck_seed


## Whether it lies on the ground, where a short weapon reaches it too.
func is_dazed() -> bool:
	return _state == State.DAZED


## 0 when there is no lane, up to 1 just before it comes.
func lane_part() -> float:
	return clampf(_since / _aim_seconds(), 0.0, 1.0) if _state == State.AIM else 1.0 if _state == State.SWOOP else 0.0


func _other_damage(hero: Vector2) -> int:
	if _hits:
		return SWOOP_DAMAGE
	for ring: Ring in rings:
		var away := hero - ring.middle
		if absf(away.length() - ring.metres) < RING_THICK and not ring.is_gone[posmod(roundi(away.angle() / TAU * PARTS), PARTS)]:
			return RING_DAMAGE
	return 0


func stop() -> void:
	super()
	rings.clear()


func tick(horde: Horde, hero: Vector2) -> int:
	_spread_rings()
	_hits = false
	return super(horde, hero)


func _attack(horde: Horde, me: int, hero: Vector2) -> void:
	_age += Horde.TICK
	_since += Horde.TICK
	var is_angry := health_part(horde) < ANGRY_PART
	var place := Vector2(horde.x[me], horde.z[me])
	var to_height := HIGH
	match _state:
		State.FLOAT:
			if _since >= (REST_ANGRY if is_angry else REST) and place.distance_to(hero) < REACHES:
				_begin(ATTACKS[_attacks % ATTACKS.size()], place, hero, is_angry)
				_attacks += 1
		State.SCREAM:
			if _left > 0 and _since >= FIRST_RING:
				_since -= RINGS_APART
				_left -= 1
				rings.append(Ring.new(place, _gap))
				_gap += _luck.randf_range(-GAP_MOVES, GAP_MOVES)
				screamed.emit()
			elif _left == 0 and _since >= FIRST_RING:
				_go_to(State.FLOAT)
		State.AIM:
			if _since < _aim_seconds() - LANE_STAYS:
				_aim_lane(place, hero)
			if _since >= _aim_seconds():
				_go_to(State.SWOOP)
				swooped.emit()
		State.SWOOP:
			to_height = 0.3
			var next := place.move_toward(lane_to, SWOOP_SPEED * Horde.TICK)
			_hits = Geometry2D.get_closest_point_to_segment(hero, place, next).distance_to(hero) < SWOOP_WIDE
			place = next
			if place == lane_to:
				_left -= 1
				_swoops += 1
				if _left > 0:
					_go_to(State.AIM)
					_aim_lane(place, hero)
				else:
					_go_to(State.DAZED)
					landed.emit()
		State.DAZED:
			to_height = 0.0
			if _since >= DAZED_SECONDS:
				_go_to(State.FLOAT)
		State.SHAKE:
			if _since >= SHAKE_SECONDS:
				_go_to(State.FLOAT)
	if _state in [State.FLOAT, State.SHAKE]:
		var goal := hero + Vector2.from_angle(-PI / 2.0 + sin(_age * 0.7) * 0.9) * AWAY
		place += ((goal - place) * 0.1).limit_length(GLIDE * Horde.TICK)
	height = move_toward(height, to_height, 6.0 * Horde.TICK)
	horde.x[me] = place.x
	horde.z[me] = place.y
	horde.mood[me] = Flight.DAZED if _state == State.DAZED else Flight.READY if _state in [State.SCREAM, State.AIM, State.SWOOP, State.SHAKE] else Flight.CIRCLE


func _go_to(state: State) -> void:
	_state = state
	_since = 0.0


func _begin(state: State, place: Vector2, hero: Vector2, is_angry: bool) -> void:
	_go_to(state)
	match state:
		State.SCREAM:
			_left = RINGS_ANGRY if is_angry else RINGS
			_gap = (hero - place).angle() + _luck.randf_range(-GAP_ASIDE, GAP_ASIDE)
		State.AIM:
			_left = SWOOPS_ANGRY if is_angry else 1
			_aim_lane(place, hero)
			_swoops = 0
		State.SHAKE:
			_drop_stones(hero, STONES_ANGRY if is_angry else STONES)
			warned.emit()


func _aim_seconds() -> float:
	return AIM_SECONDS if _swoops == 0 else AIM_AGAIN


## Straight through the hero, up to where it can land.
func _aim_lane(place: Vector2, hero: Vector2) -> void:
	var way := (hero - place).normalized() if place.distance_to(hero) > 0.1 else Vector2.DOWN
	lane_from = place
	lane_to = hero
	var past := SWOOP_PAST
	while past > 0.0:
		if _map.can_walk(hero + way * past):
			lane_to = hero + way * past
			return
		past -= 0.5


## One where the hero is, the others round them.
func _drop_stones(hero: Vector2, amount: int) -> void:
	for number: int in amount:
		var aside := Vector2.ZERO
		if number > 0:
			aside = Vector2.from_angle(_luck.randf() * TAU) * _luck.randf_range(1.6, STONES_ROUND)
		var stone := Root.new(hero + aside, STONE_RADIUS, number * STONES_APART)
		stone.has_spikes = false
		roots.append(stone)


func _spread_rings() -> void:
	for ring: Ring in rings:
		ring.metres += RING_SPEED * Horde.TICK
		if not _map.is_underground():
			continue
		for part: int in PARTS:
			if not ring.is_gone[part]:
				var at := ring.middle + Vector2.from_angle(TAU * part / PARTS) * ring.metres
				# It screams from above, so rock right below it stops nothing.
				ring.is_gone[part] = ring.metres > 2.0 and _map.is_rock(floori(at.x), floori(at.y))
	rings = rings.filter(func(ring: Ring) -> bool: return ring.metres < RING_REACH)
