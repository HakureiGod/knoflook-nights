class_name Waves
extends RefCounted
## Sends the enemies of one night, minute by minute, from a file in data/waves.
##
## The number on the field has a ceiling, to keep the phone fast. Enemies that don't fit wait outside and
## give their health to the next ones that do: it gets harder, not slower. After the last wave the night
## goes on without end and gets tougher every minute.

const BOSS_AWAY := 8.0  # metres
const CATCH_UP := 3.0  # how much faster they come while there are fewer than the wave wants

## It's time for a boss of this kind. Answer with send_boss(), after its show.
signal boss_due(kind: int)

class BossTime:
	var kind: int
	var at: float  ## seconds
	var calm: float  ## the part of the others that comes while it's there
	var is_called: bool = false

class Wave:
	var minute: int
	var crowd: int  ## at least this many should be around
	var per_second: float  ## new ones, also when the crowd is complete
	var health: float  ## times the enemy's own health
	var speed: float  ## times the enemy's own speed
	var enemies := PackedInt32Array()  ## per kind: how many of these for every one of the others

var flocks: Flocks
var seconds: float = 0.0
var ceiling: int = 0
var waiting: int = 0  ## how many didn't fit
var waves: Array[Wave] = []
var bosses: Array[BossTime] = []
var treants: Dictionary = {}  ## for the Grove
var is_quiet: bool = false  ## nobody comes, but the clock goes on
var is_first_night: bool = false  ## gentle at the start, for someone who has never played
var errors: PackedStringArray = []

var _kinds: Array[EnemyKind]
var _luck := RandomNumberGenerator.new()
var _carrier: int = -1  # the kind that brings a chest
var _next_carrier: float = 0.0  # seconds
var _carrier_every: float = 0.0
var _due: float = 0.0
var _first_night: Dictionary = {}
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
		if boss.kind < 0:
			errors.append("bosses: there is no enemy called %s" % entry.enemy)
		else:
			bosses.append(boss)
	treants = data.get("treants", {})
	_first_night = data.get("first_night", {})
	flocks = Flocks.new(data.get("flocks", []), kinds, luck_seed)
	for entry: Dictionary in data.waves:
		waves.append(_read_wave(entry))


## Call once every horde tick, before the horde's own.
func tick(horde: Horde, hero: Vector2, hero_direction: Vector2) -> void:
	seconds += Horde.TICK
	var wave := now()
	horde.speed_part = speed_part()
	for number: int in bosses.size():
		if not bosses[number].is_called and seconds >= bosses[number].at:
			call_boss(number)
	var calm := _calm(horde)
	if calm == 1.0:
		flocks.tick(horde, hero, self)
	if calm == 1.0 and _carrier >= 0 and seconds >= _next_carrier:  # also when the field is full
		_next_carrier = seconds + _carrier_every
		horde.add(_carrier, roundi(_kinds[_carrier].health * health_part()), hero, hero_direction)
	var hurry := CATCH_UP if horde.count - horde.standing < wave.crowd * calm else 1.0
	_due += wave.per_second * hurry * calm * Horde.TICK
	while _due >= 1.0:
		_due -= 1.0
		if horde.count - horde.standing >= ceiling:
			waiting = mini(waiting + 1, ceiling)
			continue
		var kind := _pick(wave.enemies)
		var health := _kinds[kind].health * health_part()
		if waiting > 0:
			waiting -= 1
			health *= 2.0
		horde.add(kind, roundi(health), hero, hero_direction)


## Whether the night goes on as usual: no boss, and not the quiet before the last one.
func is_usual(horde: Horde) -> bool:
	return _calm(horde) == 1.0


## Now, instead of at its own time.
func call_boss(number: int) -> void:
	bosses[number].is_called = true
	boss_due.emit(bosses[number].kind)


## Whether this kind is the one that comes at dawn.
func is_last_boss(kind: int) -> bool:
	return not bosses.is_empty() and bosses[-1].kind == kind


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
	var health := roundi(health_of(kind))
	horde.add_at(kind, health, place, Vector2.ZERO)
	return health


func now() -> Wave:
	var current := waves[0]
	for wave: Wave in waves:
		if wave.minute * 60.0 <= seconds:
			current = wave
	return current


func health_part() -> float:
	return now().health * (1.0 + _endless_health * _endless_minutes())


func speed_part() -> float:
	return minf(now().speed * (1.0 + _endless_speed * _endless_minutes()), _most_speed) * _gentle(&"speed")


## Times what a hit takes from the hero.
func damage_part() -> float:
	return _gentle(&"damage")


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
	var pick := _luck.randi() % maxi(1, total)
	for kind: int in shares.size():
		pick -= shares[kind]
		if pick < 0:
			return kind
	return 0


func _read_wave(entry: Dictionary) -> Wave:
	var wave := Wave.new()
	wave.minute = int(entry.minute)
	wave.crowd = int(entry.crowd)
	wave.per_second = entry.per_second
	wave.health = entry.health
	wave.speed = entry.get("speed", 1.0)
	wave.enemies.resize(_kinds.size())
	var known: Array = _kinds.map(func(kind: EnemyKind) -> String: return kind.id)
	for id: String in entry.enemies:
		if id in known:
			wave.enemies[known.find(id)] = int(entry.enemies[id])
		else:
			errors.append("minute %d: there is no enemy called %s" % [wave.minute, id])
	return wave
