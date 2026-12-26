class_name Flocks
extends RefCounted
## Sends the bats of a night, a flock at a time, with a warning before each. Part of the waves' file.

## A flock will come from this direction, seen from the hero.
signal coming(way: Vector2, kind: StringName)

const WARNING_SECONDS := 1.4
const CROSSING := &"bat"
const STAYING := &"bat_diver"  # unless the line names another
const UNEVEN := 0.2  # flocks come this part earlier or later
const LOOSE := 2.3  # metres between bats
const ASIDE := 1.0  # metres the flock can miss the hero by

var _lines: Array = []
var _kinds: Array[EnemyKind]
var _luck := RandomNumberGenerator.new()
var _staying: StringName = STAYING
var _next: float = -1.0  # seconds until the next flock; below 0: not planned yet
var _called: Array[Dictionary] = []  # way, seconds, bats, is_staying


func _init(lines: Array, kinds: Array[EnemyKind], luck_seed: int) -> void:
	_lines = lines
	if not lines.is_empty():
		_staying = StringName(lines[0].get("kind", STAYING))
	_kinds = kinds
	_luck.seed = luck_seed + 1


func tick(horde: Horde, hero: Vector2, waves: Waves) -> void:
	var line := _line_at(waves.seconds)
	if not line.is_empty():
		if _next < 0.0:
			_next = line.every * _luck.randf_range(1.0 - UNEVEN, 1.0 + UNEVEN) * 0.5  # the first comes soon
		_next -= Horde.TICK
		if _next <= 0.0:
			_next = line.every * _luck.randf_range(1.0 - UNEVEN, 1.0 + UNEVEN)
			_call(int(line.bats), _luck.randf() < line.staying)
	for flock: Dictionary in _called:
		flock.seconds -= Horde.TICK
		if flock.seconds <= 0.0:
			_send(flock, horde, hero, waves)
	_called = _called.filter(func(flock: Dictionary) -> bool: return flock.seconds > 0.0)


## One flock right now, for testing.
func call_flock(is_staying: bool) -> void:
	_call(8, is_staying)


func _call(bats: int, is_staying: bool) -> void:
	var way := Vector2.from_angle(_luck.randf() * TAU)
	_called.append({"way": way, "seconds": WARNING_SECONDS, "is_staying": is_staying,
		"bats": ceili(bats / 2.0) if is_staying else bats})
	coming.emit(way, _staying if is_staying else CROSSING)


func _send(flock: Dictionary, horde: Horde, hero: Vector2, waves: Waves) -> void:
	var kind := EnemyKind.find(_kinds, _staying if flock.is_staying else CROSSING)
	# Bats stay weak: they get tougher much slower than the rest of the night.
	var health := maxi(1, roundi(_kinds[kind].health * sqrt(waves.health_part())))
	var from: Vector2 = flock.way
	var beside := from.orthogonal()
	var middle := hero + from * (horde.out_of_sight(from) + 0.5) + beside * _luck.randf_range(-ASIDE, ASIDE)
	for number: int in int(flock.bats):
		if horde.count >= waves.ceiling:
			return
		# A loose arrow: the first in front, the others further back on both sides.
		var row := (number + 1) / 2
		var side := row * LOOSE * 0.6 * (1.0 if number % 2 else -1.0)
		var place := middle + from * row * LOOSE * 0.7 + beside * side
		place += Vector2(_luck.randf_range(-0.4, 0.4), _luck.randf_range(-0.4, 0.4))
		horde.add_at(kind, health, place, -from)


func _line_at(seconds: float) -> Dictionary:
	var found: Dictionary = {}
	for line: Dictionary in _lines:
		if line.minute * 60.0 <= seconds:
			found = line
	return found
