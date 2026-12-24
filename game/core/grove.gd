class_name Grove
extends RefCounted
## Small Treants, late in the night: never more than a few at once. Some walk in from out of sight. Others wait
## ahead of the hero as a bare tree, and wake up when the hero comes close or something hits them.
##
## Awake they are slow and very tough. Now and then one stops and sends up a root where the hero stands.

signal woke(place: Vector2)
signal warned
signal burst

const AWAKE := &"treant_small"
const ASLEEP := &"treant_asleep"
const WAKES := 4.2  # metres
const TOUGH := 10  # asleep it has this many times its health, so no hit can break it before it wakes
const REACH := 8.0  # metres; it doesn't attack from further away
const WAIT := 3.6  # seconds between two attacks
const FIRST_WAIT := 1.2  # after waking up
const STANDS := 1.1  # seconds, while it attacks
const DAMAGE := 32
const RADIUS := 0.95
const AHEAD := 0.45  # radians to both sides of where the hero is going
const TRIES := 8

var roots: Array[Boss.Root] = []

var _awake: int
var _asleep: int
var _from: float
var _every: float
var _most: int
var _asleep_part: float
var _next: float
var _map: GroundMap
var _luck := RandomNumberGenerator.new()


func _init(data: Dictionary, kinds: Array[EnemyKind], map: GroundMap, luck_seed: int = 1) -> void:
	_awake = EnemyKind.find(kinds, AWAKE)
	_asleep = EnemyKind.find(kinds, ASLEEP)
	_from = data.from
	_every = data.every
	_most = int(data.most)
	_asleep_part = data.asleep
	_next = _from
	_map = map
	_luck.seed = luck_seed


## Call it every horde tick, outside. may_come: whether new ones may. Returns the damage to the hero, or 0.
func tick(horde: Horde, hero: Vector2, heading: Vector2, waves: Waves, may_come: bool = true) -> int:
	var here := 0
	var i := horde.kind.find(_awake)
	while i >= 0 and i < horde.count:
		here += 1
		_fight(horde, i, hero)
		i = horde.kind.find(_awake, i + 1)
	i = horde.kind.find(_asleep)
	while i >= 0 and i < horde.count:
		here += 1
		_sleep(horde, i, hero, waves)
		i = horde.kind.find(_asleep, i + 1)
	if may_come and waves.seconds >= _next:
		_next = waves.seconds + _every * _luck.randf_range(0.7, 1.3)
		if here < _most:
			send(horde, hero, heading, waves, _luck.randf() < _asleep_part)
	return _move_roots(hero)


func send(horde: Horde, hero: Vector2, heading: Vector2, waves: Waves, is_asleep: bool) -> void:
	var health := roundi(waves.health_of(_awake))
	if not is_asleep:
		horde.add(_awake, health, hero, heading)
		return
	for attempt: int in TRIES:
		var way := heading if heading != Vector2.ZERO else Vector2.from_angle(_luck.randf() * TAU)
		way = way.normalized().rotated(_luck.randf_range(-AHEAD, AHEAD))
		var place := hero + way * (horde.out_of_sight(way) + _luck.randf_range(1.5, 3.0))
		if _map.can_walk(place) and not _map.is_path(floori(place.x), floori(place.y)):
			horde.add_at(_asleep, health * TOUGH, place, Vector2.ZERO)
			return


func _sleep(horde: Horde, i: int, hero: Vector2, waves: Waves) -> void:
	var place := Vector2(horde.x[i], horde.z[i])
	var health := roundi(waves.health_of(_awake))
	var is_hit := horde.flash[i] > 0.0
	if not is_hit and place.distance_to(hero) > WAKES:
		return
	horde.turn_into(i, _awake, health)
	horde.timer[i] = FIRST_WAIT
	horde.aim_x[i] = 0.0
	woke.emit(place)


## timer: until its next attack. aim_x: how long it still stands still; those that walk don't use it.
func _fight(horde: Horde, i: int, hero: Vector2) -> void:
	horde.aim_x[i] = maxf(0.0, horde.aim_x[i] - Horde.TICK)
	horde.mood[i] = Flight.READY if horde.aim_x[i] > 0.0 else Flight.CIRCLE
	horde.timer[i] -= Horde.TICK
	if horde.timer[i] > 0.0 or Vector2(horde.x[i], horde.z[i]).distance_to(hero) > REACH:
		return
	horde.timer[i] = WAIT
	horde.aim_x[i] = STANDS
	roots.append(Boss.Root.new(hero, RADIUS))
	warned.emit()


func _move_roots(hero: Vector2) -> int:
	var damage := 0
	for root: Boss.Root in roots:
		var was_up := root.is_up()
		root.age += Horde.TICK
		if root.is_up() and not was_up:
			burst.emit()
		if root.hurts(hero):
			damage = DAMAGE
	roots = roots.filter(func(root: Boss.Root) -> bool: return root.age < Boss.Root.WARNING + Boss.Root.UP)
	return damage
