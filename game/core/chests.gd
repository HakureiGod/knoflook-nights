class_name Chests
extends RefCounted
## The chests on the ground, and how much is in each. They stay until the hero walks over them.

const REACH := 1.1  # metres
const LANDED := 0.35  # seconds; a new chest first hops out
const ONE_IN_FIVES := 12  # one in this many chests holds five upgrades
const ONE_IN_THREES := 4  # and one in this many holds three
const GOLD_EACH := 12  # for every upgrade in it
const GOLD_SPREAD := 0.25
## When there is nothing left to improve, gold takes the place of an upgrade.
const GOLD_INSTEAD := 30

class Chest:
	var place: Vector2
	var items: int
	var is_golden: bool = false  ## the one from a dungeon
	var age: float = 0.0  ## seconds

var is_better: bool = false  ## three or five upgrades twice as often
var lying: Array[Chest] = []

var _luck := RandomNumberGenerator.new()


func _init(luck_seed: int = 1) -> void:
	_luck.seed = luck_seed


## items: how many upgrades are in it; 0 leaves it to luck.
func drop(place: Vector2, items: int = 0, is_golden: bool = false) -> void:
	var chest := Chest.new()
	chest.place = place
	chest.items = items if items > 0 else roll()
	chest.is_golden = is_golden
	lying.append(chest)


## Call it every horde tick. Returns the chest the hero has reached, or null.
func tick(hero: Vector2) -> Chest:
	for chest: Chest in lying:
		chest.age += Horde.TICK
	for chest: Chest in lying:
		if chest.age >= LANDED and chest.place.distance_to(hero) < REACH:
			lying.erase(chest)
			return chest
	return null


func roll() -> int:
	var ticket := _luck.randi() % (ONE_IN_FIVES * ONE_IN_THREES / (2 if is_better else 1))
	if ticket < ONE_IN_THREES:
		return 5
	return 3 if ticket < ONE_IN_THREES + ONE_IN_FIVES else 1


## upgrades: how many of its items turned out to be upgrades.
func gold_in(items: int, upgrades: int) -> int:
	var usual := items * GOLD_EACH * _luck.randf_range(1.0 - GOLD_SPREAD, 1.0 + GOLD_SPREAD)
	return roundi(usual) + (items - upgrades) * GOLD_INSTEAD
