class_name Chests
extends RefCounted
## The chests on the ground, and how much is in each. They stay until the hero walks over them.

const REACH := 1.1  # metres
const SEEN := 16.0  # metres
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
	var is_found: bool = true  ## one that lay here from the start: once the hero has been near
	var is_golden: bool = false  ## the one from a dungeon
	var age: float = 0.0  ## seconds

var luck: float = 1.0  ## 2: three or five upgrades twice as often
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


## One that belongs to the world and lies here from the start.
func lay(place: Vector2) -> void:
	drop(place)
	lying[-1].is_found = false
	lying[-1].age = LANDED


## Call it every horde tick. Returns the chest the hero has reached, or null.
func tick(hero: Vector2) -> Chest:
	for chest: Chest in lying:
		chest.age += Horde.TICK
		chest.is_found = chest.is_found or chest.place.distance_to(hero) < SEEN
	for chest: Chest in lying:
		if chest.age >= LANDED and chest.place.distance_to(hero) < REACH:
			lying.erase(chest)
			return chest
	return null


func roll() -> int:
	var ticket := _luck.randi() % floori(ONE_IN_FIVES * ONE_IN_THREES / luck)
	if ticket < ONE_IN_THREES:
		return 5
	return 3 if ticket < ONE_IN_THREES + ONE_IN_FIVES else 1


## upgrades: how many of its items turned out to be upgrades.
func gold_in(items: int, upgrades: int) -> int:
	var usual := items * GOLD_EACH * _luck.randf_range(1.0 - GOLD_SPREAD, 1.0 + GOLD_SPREAD)
	return roundi(usual) + (items - upgrades) * GOLD_INSTEAD
