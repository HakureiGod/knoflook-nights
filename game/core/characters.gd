class_name Characters
extends RefCounted
## Who can play: each starts a night with another weapon and has one special. The list is data/characters.json. A goal
## makes somebody appear at the campfire, and then they cost gold once. Memory keeps who you have and who plays.

const FILE := "res://data/characters.json"
const FIRST := &"kid"
const HOVER := Vector2(0.14, 0.07)  # metres above the ground, and how far up and down from there
const HOVERS_PER_SECOND := 0.6

class Character:
	var id: StringName
	var name: String
	var picture: String  ## in assets/art, without .png; looks to the left
	var weapon: StringName
	var also: StringName  ## a second weapon, or &""
	var level: int = 1  ## of that weapon
	var text: String  ## the special
	var boosts: Dictionary = {}  ## for Build.lasting
	var price: int  ## 0: theirs is a goal so hard that they come for free
	var frames: int = 0  ## of standing and of running, in a folder named like the picture; 0: the one picture hops.
		## A ghost has one row for both
	var is_heavy: bool  ## hops slower and lower, and you hear it
	var floats: bool  ## a ghost, which hovers instead of hopping
	var is_coming: bool  ## in the list, but not in the game yet


	func weapons() -> Array[StringName]:
		return [weapon] if also == &"" else [weapon, also]


	## How high a ghost is after this many seconds, in metres.
	func hover(seconds: float) -> float:
		return HOVER.x + HOVER.y * sin(seconds * HOVERS_PER_SECOND * TAU) if floats else 0.0

static var all: Array[Character] = _load_all()
static var lent: StringName = &""  # who plays in the daily run
static var tried: StringName = &""  # with the test buttons on you can try anybody; nothing of that is kept


static func find(id: StringName) -> Character:
	for one: Character in all:
		if one.id == id:
			return one
	return null


## Who plays.
static func current() -> Character:
	var one := find(lent if lent != &"" else tried if tried != &"" else Memory.hero)
	return one if one != null else find(FIRST)


static func has(one: Character) -> bool:
	return one.id == FIRST or one.id in Memory.heroes or (one.price == 0 and Goals.all.any(func(goal: Goals.Goal) -> bool:
		return goal.character == one.id and goal.id in Memory.reached))


## Whether they have come to the fire: then you can buy them.
static func has_come(one: Character) -> bool:
	return has(one) or (not one.is_coming and Goals.has_character(one.id))


static func can_buy(one: Character) -> bool:
	return has_come(one) and not has(one) and Memory.gold >= one.price


## Returns whether they were bought.
static func buy(one: Character) -> bool:
	if not can_buy(one):
		return false
	Memory.keep_hero(one.id, Memory.gold - one.price)
	return true


static func choose(one: Character) -> void:
	tried = &""
	if has(one):
		Memory.play_as(one.id)


static func try_out(one: Character) -> void:
	tried = one.id


static func _load_all() -> Array[Character]:
	var found: Array[Character] = []
	var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(FILE))
	for entry: Dictionary in data.characters:
		var one := Character.new()
		one.id = StringName(entry.id)
		one.name = entry.name
		one.picture = entry.picture
		one.weapon = StringName(entry.get("weapon", ""))
		one.also = StringName(entry.get("also", ""))
		one.is_heavy = entry.get("is_heavy", false)
		one.level = int(entry.get("level", 1))
		one.text = entry.get("text", "")
		for what: String in entry.get("boosts", {}):
			one.boosts[StringName(what)] = entry.boosts[what]
		one.price = int(entry.get("price", 0))
		one.frames = int(entry.get("frames", 0))
		one.floats = entry.get("floats", false)
		one.is_coming = entry.get("is_coming", false)
		found.append(one)
	return found
