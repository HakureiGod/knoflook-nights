class_name Burrows
extends RefCounted
## The moles that are under the ground. They dig straight at the hero, through rock too, and nothing can reach them there.
## You see a heap of soil that moves. It stops where the hero is about to walk, shakes, and up comes the mole.

const SPEED := 4.7  # metres per second; the hero walks 4
const STARTS_AT := 4.5  # metres from the hero it chooses its spot
const AHEAD := 1.3  # metres in front of a hero who walks
const LOOSE := 0.7  # metres it can miss by
const WARNING := 1.0  # seconds; time to step aside
const MOST_AT_ONCE := 2  # others wait their turn
const WAITS_AT := 5.5  # metres
const TRAIL_EVERY := 0.09  # seconds

class Mole:
	var kind: int
	var health: int
	var place: Vector2
	var old: Vector2  ## a tick ago
	var spot := Vector2.INF  ## where it will come up
	var shakes: float = 0.0  ## seconds the soil has moved there
	var trail_in: float = 0.0

var all: Array[Mole] = []
var trail: Array[Dictionary] = []  ## the soil behind them: {place, age}

var _luck := RandomNumberGenerator.new()


func _init(luck_seed: int = 1) -> void:
	_luck.seed = luck_seed


func add(kind: int, health: int, place: Vector2) -> void:
	var mole := Mole.new()
	mole.kind = kind
	mole.health = health
	mole.place = place
	mole.old = place
	all.append(mole)


func clear() -> void:
	all.clear()
	trail.clear()


## Call it every horde tick. The moles that come up join the horde.
func tick(horde: Horde, hero: Vector2, heading: Vector2) -> void:
	for bit: Dictionary in trail:
		bit.age += Horde.TICK
	trail = trail.filter(func(bit: Dictionary) -> bool: return bit.age < Diggers.SOIL_STAYS)
	if all.is_empty():
		return
	var busy := all.filter(func(mole: Mole) -> bool: return mole.spot != Vector2.INF).size()
	for mole: Mole in all:
		mole.old = mole.place
		if mole.shakes > 0.0:
			mole.shakes += Horde.TICK
			continue
		if mole.spot == Vector2.INF and mole.place.distance_to(hero) < STARTS_AT and busy < MOST_AT_ONCE:
			mole.spot = _choose_spot(horde, hero, heading)
			busy += 1
		_dig_on(mole, hero, mole.spot == Vector2.INF and busy >= MOST_AT_ONCE)
	for mole: Mole in all:
		if mole.shakes >= WARNING:
			horde.add_at(mole.kind, mole.health, mole.spot, Vector2.ZERO)
			horde.rising[horde.count - 1] = Diggers.RISING
			trail.append({"place": mole.spot, "age": 0.0})
	all = all.filter(func(mole: Mole) -> bool: return mole.shakes < WARNING)


func _choose_spot(horde: Horde, hero: Vector2, heading: Vector2) -> Vector2:
	var spot := hero + heading * AHEAD + Vector2.from_angle(_luck.randf() * TAU) * _luck.randf() * LOOSE
	return spot if horde.has_room(spot) else hero


func _dig_on(mole: Mole, hero: Vector2, waits: bool) -> void:
	var goal := mole.spot
	if goal == Vector2.INF:
		goal = hero + (mole.place - hero).normalized() * (WAITS_AT if waits else 0.0)
	mole.place = mole.place.move_toward(goal, SPEED * Horde.TICK)
	if mole.place == mole.spot:
		mole.shakes = Horde.TICK
	mole.trail_in -= Horde.TICK
	if mole.trail_in <= 0.0 and mole.place != mole.old:
		mole.trail_in = TRAIL_EVERY
		trail.append({"place": mole.place, "age": 0.0})
