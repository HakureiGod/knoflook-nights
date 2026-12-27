class_name Waves
extends RefCounted
## Sends the enemies of one night, minute by minute, from a file in data/waves.
##
## The number on the field has a ceiling, to keep the phone fast. Enemies that don't fit wait outside and
## give their health to the next ones that do: it gets harder, not slower. After the last wave the night
## goes on without end and gets tougher every minute.

const BOSS_AWAY := 8.0  # metres
const CATCH_UP := 3.0  # how much faster they come while there are fewer than the wave wants
const WARNING := Flocks.WARNING_SECONDS  # before a wall of them comes
const RING := 6.0  # metres round the hero
const RING_GAP := 1.3  # radians, the way out
const RING_TRIES := 10
const RING_WIDER := 2.0  # metres
const WALL_FREE := 0.7  # this part of a wall needs ground to stand on
const WALL_APART := 1.1  # metres
const WALL_AHEAD := 10.0  # metres; a wall in the north comes out of the ground here
## Whoever keeps walking north would leave everyone behind. So they come out of the ground ahead.
const NORTH := -0.6  # how much of the way has to go north
const NORTH_AFTER := 3.5  # seconds
const NORTH_AGAIN := 4.5
const NORTH_AHEAD := 9.5  # metres
const NORTH_WIDE := 4.0

const RISE_AWAY := Vector2(3.0, 7.5)  # metres from the hero, for those that come out of the water
const RISE_TRIES := 14

## It's time for a boss of this kind. Answer with send_boss(), after its show.
signal boss_due(kind: int)
## A ring closes round the hero.
signal ring_came
## A wall of them comes from this direction, seen from the hero.
signal wall_comes(way: Vector2)

class BossTime:
	var kind: int
	var at: float  ## seconds
	var calm: float  ## the part of the others that comes while it's there
	var health: float  ## times its own health; 0 is that of the hour
	var is_called: bool = false

class Wave:
	var minute: int
	var crowd: int  ## at least this many should be around
	var per_second: float  ## new ones, also when the crowd is complete
	var health: float  ## times the enemy's own health
	var speed: float  ## times the enemy's own speed
	var damage: float  ## times what the enemy's own hit takes
	var enemies := PackedInt32Array()  ## per kind: how many of these for every one of the others

## The night comes in peaks: more of them, with something special as it begins, and a rest after it.
class Peak:
	var at: float  ## seconds
	var seconds: float
	var more: float  ## times the usual crowd
	var moment: StringName  ## ring or wall
	var count: int  ## how many come with it
	var is_past: bool = false  ## its moment has been, or was skipped

var flocks: Flocks
var diggers := Diggers.new()
var peaks: Array[Peak] = []
var seconds: float = 0.0
var ceiling: int = 0
var waiting: int = 0  ## how many didn't fit
var waves: Array[Wave] = []
var bosses: Array[BossTime] = []
var treants: Dictionary = {}  ## for the Grove
var has_dawn: bool = true  ## its last boss brings the red sun; not in a daily run
var crowd_part: float = 1.0  ## a daily run can have fewer of them
var is_quiet: bool = false  ## nobody comes, but the clock goes on
var is_hard: bool = false  ## chosen by someone who has reached dawn: tougher, for more gold
var is_first_night: bool = false  ## gentle at the start, for someone who has never played
var errors: PackedStringArray = []

var _kinds: Array[EnemyKind]
var _luck := RandomNumberGenerator.new()
var _carrier: int = -1  # the kind that brings a chest
var _next_carrier: float = 0.0  # seconds
var _carrier_every: float = 0.0
var _due: float = 0.0
var _first_night: Dictionary = {}
var _hard: Dictionary = {}
var _rest_seconds: float = 0.0
var _rest_part: float = 1.0
var _peaks_again: float = 0.0  # seconds from one peak to the next, once the list is over
var _walls: Array[Dictionary] = []  # that were warned of: way, count, seconds
var _north: float = 0.0  # seconds the hero has walked north
var _endless_from: float = 0.0
var _endless_health: float = 0.0
var _endless_speed: float = 0.0
var _most_speed: float = 1.0


static func from_file(path: String, kinds: Array[EnemyKind], luck_seed: int = 1) -> Waves:
	return Waves.new(JSON.parse_string(FileAccess.get_file_as_string(path)), kinds, luck_seed)


func _init(data: Dictionary, kinds: Array[EnemyKind], luck_seed: int = 1) -> void:
	_kinds = kinds
	_luck.seed = luck_seed
	ceiling = int(data.ceiling)
	_endless_from = data.endless.from_minute
	_endless_health = data.endless.health
	_endless_speed = data.endless.speed
	_most_speed = data.endless.most_speed
	if data.has("carrier"):
		_carrier = EnemyKind.find(kinds, StringName(data.carrier.enemy))
		_next_carrier = data.carrier.first
		_carrier_every = data.carrier.every
		if _carrier < 0:
			errors.append("carrier: there is no enemy called %s" % data.carrier.enemy)
	for entry: Dictionary in data.get("bosses", []):
		var boss := BossTime.new()
		boss.kind = EnemyKind.find(kinds, StringName(entry.enemy))
		boss.at = entry.at
		boss.calm = entry.calm
		boss.health = entry.get("health", 0.0)
		if boss.kind < 0:
			errors.append("bosses: there is no enemy called %s" % entry.enemy)
		else:
			bosses.append(boss)
	has_dawn = data.get("has_dawn", true)
	treants = data.get("treants", {})
	_first_night = data.get("first_night", {})
	_hard = data.get("hard", {})
	_rest_seconds = data.get("rest", {}).get("seconds", 0.0)
	_rest_part = data.get("rest", {}).get("part", 1.0)
	_peaks_again = data.get("peaks_again", 0.0)
	for entry: Dictionary in data.get("peaks", []):
		var peak := Peak.new()
		peak.at = entry.at
		peak.seconds = entry.seconds
		peak.more = entry.more
		peak.moment = StringName(entry.moment)
		peak.count = int(entry.count)
		peaks.append(peak)
		if peak.moment not in [&"ring", &"wall"]:
			errors.append("peaks: there is no moment called %s" % entry.moment)
	flocks = Flocks.new(data.get("flocks", []), kinds, luck_seed)
	for entry: Dictionary in data.waves:
		waves.append(_read_wave(entry))


## Call once every horde tick, before the horde's own.
func tick(horde: Horde, hero: Vector2, hero_direction: Vector2) -> void:
	seconds += Horde.TICK
	var wave := now()
	horde.speed_part = speed_part()
	horde.health_part = health_part()
	for number: int in bosses.size():
		if not bosses[number].is_called and seconds >= bosses[number].at \
				and not (horde.has_kind(bosses[number].kind) and not is_last_boss(bosses[number].kind)):  # one at a time
			call_boss(number)
	var calm := _calm(horde)
	if calm == 1.0:
		flocks.tick(horde, hero, self)
		_watch_north(horde, hero, hero_direction)
	_look_for_peak(horde, hero, calm == 1.0)
	_send_walls(horde, hero)
	diggers.tick(horde)
	if calm == 1.0:
		calm = flow()
	calm *= _harder(&"crowd") * crowd_part
	if is_quiet:
		diggers.clear()
		_walls.clear()
	if is_usual(horde) and _carrier >= 0 and seconds >= _next_carrier:  # also when the field is full
		_next_carrier = seconds + _carrier_every
		horde.add(_carrier, roundi(_kinds[_carrier].health * health_part()), hero, hero_direction)
	var hurry := CATCH_UP if horde.crowd() < minf(wave.crowd * calm, ceiling) else 1.0
	_due += wave.per_second * hurry * calm * Horde.TICK
	while _due >= 1.0:
		_due -= 1.0
		if horde.crowd() >= ceiling:
			waiting = mini(waiting + 1, ceiling)
			continue
		var kind := _pick(wave.enemies)
		var health := _kinds[kind].health * health_part()
		if _kinds[kind].from_water and _rise(horde, hero, kind):
			continue
		if waiting > 0:
			waiting -= 1
			health *= 2.0
		horde.add(kind, roundi(health), hero, hero_direction)


## How many come now, next to what is usual this minute: more in a peak, few in the rest after it.
func flow() -> float:
	for peak: Peak in peaks:
		var since := seconds - peak.at
		if since >= 0.0 and since < peak.seconds:
			return peak.more
		if since >= peak.seconds and since < peak.seconds + _rest_seconds:
			return _rest_part
	return 1.0


func _look_for_peak(horde: Horde, hero: Vector2, may_begin: bool) -> void:
	for peak: Peak in peaks:
		if peak.is_past or seconds < peak.at:
			continue
		peak.is_past = true
		if may_begin and seconds < peak.at + peak.seconds:
			begin_moment(peak.moment, ceili(peak.count * crowd_part), horde, hero)
	if _peaks_again > 0.0 and not peaks.is_empty() and seconds >= peaks[-1].at + _peaks_again:
		var next := Peak.new()
		next.at = peaks[-1].at + _peaks_again
		next.seconds = peaks[-1].seconds
		next.more = peaks[-1].more
		next.moment = &"wall" if peaks[-1].moment == &"ring" else &"ring"
		next.count = peaks[-1].count
		peaks.append(next)


func begin_moment(moment: StringName, wanted: int, horde: Horde, hero: Vector2) -> void:
	if moment == &"ring":
		var gap := _luck.randf() * TAU
		for number: int in wanted:
			var angle := gap + RING_GAP / 2.0 + (TAU - RING_GAP) * number / maxi(1, wanted - 1)
			var place := hero + Vector2.from_angle(angle) * RING
			for turn: int in RING_TRIES:  # at the edge of the world the rest comes closer together
				if not horde.is_past_edge(place):
					break
				angle = gap + RING_GAP / 2.0 + (TAU - RING_GAP) * _luck.randf()
				place = hero + Vector2.from_angle(angle) * (RING + _luck.randf_range(0.0, RING_WIDER))
			_dig(horde, place, _simplest())
		ring_came.emit()
		return
	var way := _way_for_wall(horde, hero, wanted)
	_walls.append({"way": way, "count": wanted, "seconds": WARNING})
	wall_comes.emit(way)


## By luck, but not from outside the world: from there hardly anyone would come.
func _way_for_wall(horde: Horde, hero: Vector2, wanted: int) -> Vector2:
	var ways: Array[Vector2] = [Vector2.UP, Vector2.DOWN, Vector2.LEFT, Vector2.RIGHT]
	var first := _luck.randi() % ways.size()
	var best := ways[first]
	var most := -1
	for turn: int in ways.size():
		var way := ways[(first + turn) % ways.size()]
		var free := wanted - Array(_wall_places(way, wanted, horde, hero)).filter(horde.is_past_edge).size()
		if free >= wanted * WALL_FREE:
			return way
		if free > most:
			most = free
			best = way
	return best


## Two rows of them, side by side.
func _wall_places(way: Vector2, wanted: int, horde: Horde, hero: Vector2) -> PackedVector2Array:
	var places := PackedVector2Array()
	var away := WALL_AHEAD if way == Vector2.UP else horde.out_of_sight(way) + 0.5
	var in_row := ceili(wanted / 2.0)
	for number: int in wanted:
		var row := number / in_row
		var beside := (number % in_row - (in_row - 1) / 2.0 + row * 0.5) * WALL_APART
		places.append(hero + way * (away + row * WALL_APART) + way.orthogonal() * beside)
	return places


func _send_walls(horde: Horde, hero: Vector2) -> void:
	for wall: Dictionary in _walls:
		wall.seconds -= Horde.TICK
		if wall.seconds > 0.0:
			continue
		var way: Vector2 = wall.way
		for place: Vector2 in _wall_places(way, wall.count, horde, hero):
			if way == Vector2.UP:
				_dig(horde, place, _simplest())
			elif horde.has_room(place) and horde.crowd() < ceiling:
				horde.add_at(_simplest(), roundi(health_of(_simplest())), place, Vector2.ZERO)
	_walls = _walls.filter(func(wall: Dictionary) -> bool: return wall.seconds > 0.0)


func _watch_north(horde: Horde, hero: Vector2, hero_direction: Vector2) -> void:
	if hero_direction.y > NORTH:
		_north = maxf(0.0, _north - Horde.TICK)
		return
	_north += Horde.TICK
	if _north < NORTH_AFTER:
		return
	_north -= NORTH_AGAIN
	var middle := hero + hero_direction.normalized() * NORTH_AHEAD
	for number: int in clampi(3 + floori(seconds / 80.0), 3, 11):
		_dig(horde, middle + Vector2(_luck.randf_range(-NORTH_WIDE, NORTH_WIDE), _luck.randf_range(-1.5, 1.5)), _pick(now().enemies))


func _dig(horde: Horde, place: Vector2, kind: int) -> void:
	if horde.has_room(place) and horde.crowd() + diggers.waiting() < ceiling:
		diggers.dig(place, kind, roundi(health_of(kind)), horde.map().is_shallow(floori(place.x), floori(place.y)))


## One more of this kind now, for testing.
func send(kind: int, horde: Horde, hero: Vector2, hero_direction: Vector2) -> void:
	if not (_kinds[kind].from_water and _rise(horde, hero, kind)):
		horde.add(kind, roundi(health_of(kind)), hero, hero_direction)


## Out of the shallow water near the hero. Returns whether there was a place.
func _rise(horde: Horde, hero: Vector2, kind: int) -> bool:
	if not horde.map().has_shallows() or horde.is_indoors:
		return false
	for turn: int in RISE_TRIES:
		var place := hero + Vector2.from_angle(_luck.randf() * TAU) * _luck.randf_range(RISE_AWAY.x, RISE_AWAY.y)
		if horde.map().is_shallow(floori(place.x), floori(place.y)) and horde.has_room(place):
			_dig(horde, place, kind)
			return true
	return false


## Who comes most when the night begins: everyone in a ring or a wall is the same.
func _simplest() -> int:
	var shares := waves[0].enemies
	var best := 0
	for kind: int in shares.size():
		if shares[kind] > shares[best]:
			best = kind
	return best


## Whether the night goes on as usual: no boss, and not the quiet before the last one.
func is_usual(horde: Horde) -> bool:
	return _calm(horde) == 1.0


## Now, instead of at its own time.
func call_boss(number: int) -> void:
	bosses[number].is_called = true
	boss_due.emit(bosses[number].kind)


## Whether this kind is the one that comes at dawn.
func is_last_boss(kind: int) -> bool:
	return has_dawn and not bosses.is_empty() and bosses[-1].kind == kind


## The part of the usual enemies that comes now.
func _calm(horde: Horde) -> float:
	var calm := 0.0 if is_quiet else 1.0
	for boss: BossTime in bosses:
		if boss.is_called and horde.has_kind(boss.kind):
			calm = minf(calm, boss.calm)
	return calm


## The boss stands at the top of the screen, as its show ends. Returns its health.
func send_boss(kind: int, horde: Horde, hero: Vector2) -> int:
	return send_boss_to(kind, horde, hero + Vector2(0.0, -BOSS_AWAY))


func send_boss_to(kind: int, horde: Horde, place: Vector2) -> int:
	var health := roundi(_boss_health(kind))
	horde.add_at(kind, health, place, Vector2.ZERO)
	return health


func _boss_health(kind: int) -> float:
	var health := health_of(kind)
	for boss: BossTime in bosses:
		if boss.kind == kind and boss.is_called and boss.health > 0.0:
			health = _kinds[kind].health * boss.health * _harder(&"health")
	return health


func now() -> Wave:
	var current := waves[0]
	for wave: Wave in waves:
		if wave.minute * 60.0 <= seconds:
			current = wave
	return current


func health_part() -> float:
	return now().health * (1.0 + _endless_health * _endless_minutes()) * _harder(&"health")


func speed_part() -> float:
	return minf(now().speed * (1.0 + _endless_speed * _endless_minutes()) * _harder(&"speed"), _most_speed) * _gentle(&"speed")


## Times what a hit takes from the hero.
func damage_part() -> float:
	return now().damage * _harder(&"damage") * _gentle(&"damage")


## 1 on a normal night.
func _harder(what: StringName) -> float:
	return _hard.get(String(what), 1.0) if is_hard else 1.0


## 1 on every night but the first. That one begins with its own part and gets back to normal bit by bit.
func _gentle(what: StringName) -> float:
	if not is_first_night or _first_night.is_empty():
		return 1.0
	return lerpf(_first_night[what], 1.0, clampf(inverse_lerp(_first_night.until, _first_night.gone, seconds), 0.0, 1.0))


## One of the kinds of this hour, by luck.
func pick() -> int:
	return _pick(now().enemies)


func health_of(kind: int) -> float:
	return _kinds[kind].health * health_part()


func clock_text() -> String:
	return Night.clock(seconds)


## Whole minutes since the endless night began, counting the one that has started.
func _endless_minutes() -> int:
	return maxi(0, floori(seconds / 60.0 - _endless_from) + 1)


func _pick(shares: PackedInt32Array) -> int:
	var total := 0
	for share: int in shares:
		total += share
	var ticket := _luck.randi() % maxi(1, total)
	for kind: int in shares.size():
		ticket -= shares[kind]
		if ticket < 0:
			return kind
	return 0


func _read_wave(entry: Dictionary) -> Wave:
	var wave := Wave.new()
	wave.minute = int(entry.minute)
	wave.crowd = int(entry.crowd)
	wave.per_second = entry.per_second
	wave.health = entry.health
	wave.speed = entry.get("speed", 1.0)
	wave.damage = entry.get("damage", 1.0)
	wave.enemies.resize(_kinds.size())
	var known: Array = _kinds.map(func(kind: EnemyKind) -> String: return kind.id)
	for id: String in entry.enemies:
		if id in known:
			wave.enemies[known.find(id)] = int(entry.enemies[id])
		else:
			errors.append("minute %d: there is no enemy called %s" % [wave.minute, id])
	return wave
