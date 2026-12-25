class_name Finds
extends RefCounted
## What can lie on the ground after something breaks: food, the magnet and the golden garlic bomb. They stay
## until the hero walks over them, and food also waits until it's needed. A weapon that lay hidden has its own name.

const FOOD := &"food"
const MAGNET := &"magnet"
const BOMB := &"bomb"
const GRAVE_CANDLE := &"grave_candle"  ## only in a dungeon
const REACH := 1.0  # metres
const LANDED := 0.35  # seconds; it first hops out
const FOOD_HEALS := 45

## Out of 100 broken things. The rest only gives cloves or gold.
const FOOD_SHARE := 10
const MAGNET_SHARE := 6
const BOMB_SHARE := 3
## Out of 100, those that give gold and not cloves.
const GOLD_SHARE := 45

class Find:
	var kind: StringName
	var place: Vector2
	var age: float = 0.0  ## seconds

var lying: Array[Find] = []
var taken_from := Vector2.ZERO  ## where the last one lay

var _luck := RandomNumberGenerator.new()


func _init(luck_seed: int = 1) -> void:
	_luck.seed = luck_seed


## What comes out of a broken thing, or "" for only cloves or gold.
func roll() -> StringName:
	var ticket := _luck.randi() % 100
	if ticket < FOOD_SHARE:
		return FOOD
	if ticket < FOOD_SHARE + MAGNET_SHARE:
		return MAGNET
	return BOMB if ticket < FOOD_SHARE + MAGNET_SHARE + BOMB_SHARE else &""


func gives_gold() -> bool:
	return _luck.randi() % 100 < GOLD_SHARE


func drop(kind: StringName, place: Vector2) -> void:
	var find := Find.new()
	find.kind = kind
	find.place = place
	lying.append(find)


## Call it every horde tick. Returns what the hero has picked up, or "".
func tick(hero: Vector2, is_hurt: bool) -> StringName:
	var taken: Find = null
	for find: Find in lying:
		find.age += Horde.TICK
		if (taken == null and find.age >= LANDED and find.place.distance_to(hero) < REACH
				and (is_hurt or find.kind != FOOD)):
			taken = find
	if taken == null:
		return &""
	lying.erase(taken)
	taken_from = taken.place
	return taken.kind
