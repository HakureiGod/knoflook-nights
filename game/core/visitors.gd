class_name Visitors
extends RefCounted
## The friendly ones who turn up a few times a night, a short walk away. They leave after a while, so going
## there is a choice. When and who is in data/visitors.json; nobody comes twice before everyone has been.

signal came(guest: Guest)
signal was_met(guest: Guest)
signal went(guest: Guest)

const FILE := "res://data/visitors.json"
const MEET := 1.7  # metres
const LANDED := 0.35  # seconds; they first hop out
const GOODBYE := 2.5  # seconds between meeting and going

class Kind:
	var id: StringName
	var looks: Array[StringName] = []  ## pictures; one is picked every time
	var gift: int = 0  ## gold, for finding them

class Guest:
	var kind: Kind
	var look: StringName
	var place: Vector2
	var age: float = 0.0  ## seconds
	var left: float = 0.0  ## seconds until they go
	var is_met: bool = false

var guest: Guest  ## who is there now, or null
var kinds: Array[Kind] = []
var moments: Array[float] = []  ## the seconds at which someone comes tonight

var _stay: float
var _hurry: float
var _away: Vector2
var _still_to_come: Array[Kind] = []
var _luck := RandomNumberGenerator.new()


func _init(luck_seed: int = 1) -> void:
	_luck.seed = luck_seed
	var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(FILE))
	_stay = data.stay
	_hurry = data.hurry
	_away = Vector2(data.away[0], data.away[1])
	for entry: Dictionary in data.visitors:
		var kind := Kind.new()
		kind.id = StringName(entry.id)
		kind.gift = int(entry.gift)
		for look: String in entry.looks:
			kind.looks.append(StringName(look))
		kinds.append(kind)
	for moment: Dictionary in data.moments:
		if _luck.randf() < float(moment.chance):
			moments.append(_luck.randf_range(moment.from, moment.to))


## Call it every horde tick. may_come: not during a boss fight, for example; then they come right after it.
func tick(seconds: float, hero: Vector2, map: EndlessMap, may_come: bool) -> void:
	if guest == null:
		if may_come and not moments.is_empty() and seconds >= moments[0]:
			moments.pop_front()
			invite(hero, map)
		return
	guest.age += Horde.TICK
	guest.left -= Horde.TICK
	if not guest.is_met and guest.age >= LANDED and guest.place.distance_to(hero) < MEET:
		guest.is_met = true
		guest.left = GOODBYE
		was_met.emit(guest)
	if guest.left <= 0.0:
		send_away()


## Someone comes now.
func invite(hero: Vector2, map: EndlessMap) -> void:
	send_away()
	if _still_to_come.is_empty():
		_still_to_come = kinds.duplicate()
	guest = Guest.new()
	guest.kind = _still_to_come.pop_at(_luck.randi() % _still_to_come.size())
	guest.look = guest.kind.looks[_luck.randi() % guest.kind.looks.size()]
	guest.place = map.open_place(hero, _away.x, _away.y, _luck)
	guest.left = _stay
	came.emit(guest)


func send_away() -> void:
	if guest == null:
		return
	var gone := guest
	guest = null
	went.emit(gone)


## Whether they are about to go, and nobody has come to see them.
func is_in_a_hurry() -> bool:
	return guest != null and not guest.is_met and guest.left < _hurry
