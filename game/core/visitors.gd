class_name Visitors
extends RefCounted
## The friendly ones who turn up a few times a night, a short walk away. They leave after a while, so going
## there is a choice. When and who is in data/visitors.json; nobody comes twice before everyone has been.

signal came(guest: Guest)
signal was_met(guest: Guest)
signal went(guest: Guest)
signal arrived(guest: Guest)  ## the one who followed is safe

const FILE := "res://data/visitors.json"
const MERCHANT := &"merchant"
const FRIEND_AT := 75.0  # seconds
const FRIEND_PRICE := 0.5
const MEET := 1.7  # metres
const LANDED := 0.35  # seconds; they first hop out
const GOODBYE := 2.5  # seconds between meeting and going
const CRUMB := 0.1  # metres between two places the follower remembers
const FOLLOW_SPEED := 3.8  # metres per second; the hero is a little faster
const BEHIND := 1.3  # metres; closer they don't come
const LOOKS_ROUND := 40  # times, for a place where the hero has been
const LOST := 9.0  # metres; further away they stop and wait
const SAFE_NEAR := 4.0  # metres from the fire
const SEAT := Vector2(1.2, 0.2)  # beside the fire
const REST := 12.0  # seconds they stay at the fire
const WALKED_AWAY := 3.0  # metres; after that some want to talk again

class Kind:
	var id: StringName
	var looks: Array[StringName] = []  ## pictures; one is picked every time
	## shop: sells every time you come. deal: offers one, until you take it. follow: comes along to a fire.
	var does: StringName

class Guest:
	var kind: Kind
	var look: StringName
	var place: Vector2
	var age: float = 0.0  ## seconds
	var left: float = 0.0  ## seconds until they go
	var is_met: bool = false
	var is_near: bool = false  ## the hero hasn't walked away yet since the last talk
	var is_friend: bool = false  ## the merchant who comes early
	var thanks: Shop  ## only the Worker has one, once they are safe
	var is_done: bool = false  ## there is nothing more to talk about
	var shop: Shop  ## only a merchant has one, from the first visit on
	var deal: Deal  ## only the stranger has one, from the first talk on
	var goal := Vector2.INF  ## the fire a follower wants to go to
	var is_following: bool = false
	var looks_right: bool = false
	var walked: float = 0.0  ## metres
	var _crumbs := PackedVector2Array()  # where the hero walked, so a follower never ends up behind a pond

	func may_talk() -> bool:
		return not is_near and not is_done and not is_following

	## Whether they were on their way with the hero, and are waiting now.
	func is_lost() -> bool:
		return kind.does == &"follow" and is_met and not is_done and not is_following

var guest: Guest  ## who is there now, or null
var kinds: Array[Kind] = []
var expects_friend: bool = false  ## a merchant comes early, besides the others, at half the price
var moments: Array[float] = []  ## the seconds at which someone comes tonight

var _stay: float
var _hurry: float
var explored: Explored  ## they turn up where the hero has been, if they can; null: anywhere

var _away: Vector2
var _journey: Vector2
var _journey_time: float
var _still_to_come: Array[Kind] = []
var _luck := RandomNumberGenerator.new()


func _init(luck_seed: int = 1) -> void:
	_luck.seed = luck_seed
	var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(FILE))
	_stay = data.stay
	_hurry = data.hurry
	_away = Vector2(data.away[0], data.away[1])
	_journey = Vector2(data.journey[0], data.journey[1])
	_journey_time = data.journey_time
	for entry: Dictionary in data.visitors:
		var kind := Kind.new()
		kind.id = StringName(entry.id)
		kind.does = StringName(entry.does)
		for look: String in entry.looks:
			kind.looks.append(StringName(look))
		kinds.append(kind)
	for moment: Dictionary in data.moments:
		if _luck.randf() < float(moment.chance):
			moments.append(_luck.randf_range(moment.from, moment.to))


## Call it every horde tick. may_come: not during a boss fight, for example; then they come right after it.
## may_talk: not during a level-up, for example.
func tick(seconds: float, hero: Vector2, map: WorldMap, may_come: bool, may_talk: bool = true) -> void:
	if guest == null:
		if may_come and expects_friend and seconds >= FRIEND_AT:
			expects_friend = false
			invite(hero, map, MERCHANT)
			guest.is_friend = true
		elif may_come and not moments.is_empty() and seconds >= moments[0]:
			moments.pop_front()
			invite(hero, map)
		return
	guest.age += Horde.TICK
	guest.left -= Horde.TICK
	var away := guest.place.distance_to(hero)
	if away > WALKED_AWAY:
		guest.is_near = false
	if may_talk and guest.may_talk() and guest.age >= LANDED and away < MEET:
		var talked_to := guest
		guest.is_near = true
		if guest.kind.does == &"follow":
			_take_along(hero, map)
		guest.is_met = true
		was_met.emit(talked_to)
		return
	if guest.is_following:
		_follow(hero, may_talk)
	elif guest.is_done and guest.kind.does == &"follow":
		_go_to(guest.goal + SEAT, map)
	if guest.left <= 0.0:
		send_away()


func _take_along(hero: Vector2, map: WorldMap) -> void:
	if not guest.is_met:
		guest.goal = map.open_place(guest.place, _journey.x, _journey.y, _luck)
		guest.left = _journey_time
	guest.is_following = true
	guest._crumbs = PackedVector2Array([hero])


## Walks exactly where the hero walked.
func _follow(hero: Vector2, may_talk: bool) -> void:
	if may_talk and guest.place.distance_to(guest.goal) < SAFE_NEAR:
		guest.is_following = false
		guest.is_done = true
		guest.left = REST
		arrived.emit(guest)
		return
	if guest._crumbs[-1].distance_to(hero) >= CRUMB:
		guest._crumbs.append(hero)
	var away := guest.place.distance_to(hero)
	if away > LOST:
		guest.is_following = false
		return
	var room := FOLLOW_SPEED * Horde.TICK if away > BEHIND else 0.0
	while room > 0.0 and not guest._crumbs.is_empty():
		var next := guest.place.move_toward(guest._crumbs[0], room)
		room -= guest.place.distance_to(next)
		_step_to(next)
		if next != guest._crumbs[0]:
			break
		if guest._crumbs.size() == 1:
			break
		guest._crumbs.remove_at(0)


func _go_to(place: Vector2, map: WorldMap) -> void:
	_step_to(map.walk(guest.place, (place - guest.place).limit_length(FOLLOW_SPEED * Horde.TICK)))


func _step_to(place: Vector2) -> void:
	if absf(place.x - guest.place.x) > 0.01:
		guest.looks_right = place.x > guest.place.x
	guest.walked += guest.place.distance_to(place)
	guest.place = place


## They have nothing more to do here.
func say_goodbye() -> void:
	if guest != null:
		guest.is_done = true
		guest.left = minf(guest.left, GOODBYE)


## Someone comes now. wanted: who; otherwise it's up to luck.
func invite(hero: Vector2, map: WorldMap, wanted: StringName = &"") -> void:
	send_away()
	if _still_to_come.is_empty():
		_still_to_come = kinds.duplicate()
	guest = Guest.new()
	var turn := _still_to_come.find_custom(func(kind: Kind) -> bool: return kind.id == wanted)
	if wanted == &"":
		turn = _luck.randi() % _still_to_come.size()
	elif turn < 0:
		_still_to_come = kinds.duplicate()
		turn = _still_to_come.find_custom(func(kind: Kind) -> bool: return kind.id == wanted)
	guest.kind = _still_to_come.pop_at(turn)
	guest.look = guest.kind.looks[_luck.randi() % guest.kind.looks.size()]
	guest.place = _place_to_come(hero, map)
	guest.left = _stay
	came.emit(guest)


func _place_to_come(hero: Vector2, map: WorldMap) -> Vector2:
	var place := map.open_place(hero, _away.x, _away.y, _luck)
	if explored == null:
		return place
	for turn: int in LOOKS_ROUND:
		if explored.sees(place):
			return place
		var way := Vector2.from_angle(_luck.randf() * TAU) * _luck.randf_range(_away.x, _away.y)
		if explored.sees(hero + way):
			place = map.open_place(hero + way, 0.0, 3.0, _luck)
	return place


func send_away() -> void:
	if guest == null:
		return
	var gone := guest
	guest = null
	went.emit(gone)


## Where the arrow points: to the visitor, or to the fire while they follow you. INF: nowhere.
func pointed_at() -> Vector2:
	if guest == null or guest.is_done:
		return Vector2.INF
	return guest.goal if guest.is_following else guest.place


## Whether they are about to go, and there was still something to do.
func is_in_a_hurry() -> bool:
	return guest != null and not guest.is_done and guest.left < _hurry
