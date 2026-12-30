class_name Places
extends RefCounted
## The places where a night can be, in the order in which you travel past them. Each has a recipe in data/places and
## waves in data/waves, both with its name.

const FIRST := &"greenwood"
const MINE := &"mine"
const MARSH := &"marsh"
const VILLAGE := &"village"  # no nights here

class Place:
	var id: StringName
	var name: String
	var needs: String  ## what you do to get in, for who can't yet
	var is_underground: bool
	var is_misty: bool = false
	var gold_part: float  ## times the gold of the first place

static var all: Array[Place] = [
	_make(FIRST, "Greenwood", "", false, 1.0),
	_make(MINE, "The Old Mine", "Locked\nFirst reach dawn\nin Greenwood", true, 1.25),
	_make(MARSH, "Misty Marsh", "Locked\nFirst reach dawn\nin the Old Mine", false, 1.5),
]
## Where nobody fights: before the first place when you travel, and not one of all.
static var village := _make(VILLAGE, "The Village", "", false, 1.0)


static func find(id: StringName) -> Place:
	for one: Place in _way():
		if one.id == id:
			return one
	return all[0]


## Its name in the middle of a sentence.
static func name_inside(id: StringName) -> String:
	return find(id).name.replace("The ", "the ")


## The one before or after this one, or null at the end.
static func beside(id: StringName, step: int) -> Place:
	var way := _way()
	var number := way.find(find(id)) + step
	return way[number] if number >= 0 and number < way.size() else null


static func _way() -> Array[Place]:
	var way: Array[Place] = [village]
	way.append_array(all)
	return way


## Whether you may play there. With the test buttons on, you may play everywhere.
static func is_open(id: StringName) -> bool:
	if id in [FIRST, VILLAGE] or Settings.tests:
		return true
	return Memory.counted.get(&"dawn_mine", 0) > 0 if id == MARSH else Memory.can_be_hard()


## Whether it's open and you have never looked.
static func is_news(id: StringName) -> bool:
	if id == VILLAGE and Memory.is_new:  # a new player has enough to look at
		return false
	return id != FIRST and is_open(id) and id not in Memory.been


static func _make(id: StringName, called: String, needs: String, is_underground: bool, gold_part: float) -> Place:
	var one := Place.new()
	one.id = id
	one.name = called
	one.needs = needs
	one.is_underground = is_underground
	one.gold_part = gold_part
	one.is_misty = id == MARSH
	return one
