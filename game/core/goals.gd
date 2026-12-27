class_name Goals
extends RefCounted
## Things to do over all your nights. Each gives some gold or a character. The list is data/goals.json; what you have
## counted and reached is kept by Memory.
##
## A night works on its own copy, so a test night can show everything and still keep nothing.

const FILE := "res://data/goals.json"

class Goal:
	var id: StringName
	var text: String
	var heading: String = "Goal reached!"  ## on the banner
	var counts: StringName  ## what TestField counts
	var need: int
	var is_most: bool  ## the most in one night, instead of everything together
	var is_clock: bool  ## need is in seconds
	var is_secret: bool
	var icon: String  ## in assets/art, without .png
	var gold: int
	var petals: int = 0  ## golden petals: only from daily goals
	var is_daily: bool = false  ## then Daily counts it
	var character: StringName  ## or &""
	var name: String  ## of the character
	var after: StringName  ## the goal that makes this one possible, or &""

static var all: Array[Goal] = _load_all()
static var tonight: Array[Goal] = []  # reached since the night began
static var is_trial: bool = false  # nothing is kept

static var _counts: Dictionary[StringName, int] = {}
static var _reached: Array[StringName] = []


static func begin_night() -> void:
	is_trial = false
	tonight = []
	_counts = Memory.counted.duplicate()
	_reached = Memory.reached.duplicate()


## Something happened. For goals about the most in one night, amount is how many there are now.
## Returns the goals that are reached by it.
static func count(what: StringName, amount: int = 1) -> Array[Goal]:
	var before: int = _counts.get(what, 0)
	var now := maxi(before, amount) if _is_most(what) else before + amount
	var news: Array[Goal] = []
	if now == before:
		return news
	_counts[what] = now
	for goal: Goal in all:
		if goal.counts == what and now >= goal.need and goal.id not in _reached:
			_reached.append(goal.id)
			tonight.append(goal)
			news.append(goal)
	if not news.is_empty() and not is_trial:
		Memory.keep_goals(_counts, _reached, gold_of(news))
	return news


## The goals you have reached without anybody telling: a weapon you found or made before its goal was in the game.
static func catch_up() -> Array[Goal]:
	var news: Array[Goal] = []
	var had: Array[String] = []
	for id: StringName in Memory.weapons:
		had.append("found_" + id)
	for id: StringName in Memory.recipes:
		had.append("made_" + id)
	for what: String in had:
		if _is_most(what):  # so counting it again changes nothing
			news.append_array(count(StringName(what)))
	for goal: Goal in all:
		if goal.id not in _reached and _counts.get(goal.counts, 0) >= goal.need:
			_reached.append(goal.id)
			tonight.append(goal)
			news.append(goal)
			if not is_trial:
				Memory.keep_goals(_counts, _reached, goal.gold)
	return news


## Whether this belongs to a place or a time that you haven't reached: a daily run may only show it.
static func is_ahead(what: StringName) -> bool:
	return all.any(func(goal: Goal) -> bool:
		return goal.counts == what and goal.after != &"" and goal.after not in Memory.reached)


## Call it now and then, and at the end of a night.
static func keep() -> void:
	if not is_trial and _counts != Memory.counted:
		Memory.keep_goals(_counts, _reached, 0)


static func has(goal: Goal) -> bool:
	return Daily.has(goal) if goal.is_daily else goal.id in _reached


static func has_id(id: StringName) -> bool:
	return id in _reached


static func has_character(character: StringName) -> bool:
	return all.any(func(goal: Goal) -> bool: return goal.character == character and has(goal))


## Up to need.
static func progress(goal: Goal) -> int:
	if goal.is_daily:
		return Daily.progress(goal)
	return goal.need if has(goal) else mini(_counts.get(goal.counts, 0), goal.need)


static func part(goal: Goal) -> float:
	return float(progress(goal)) / goal.need


static func gold_of(goals: Array[Goal]) -> int:
	var gold := 0
	for goal: Goal in goals:
		gold += goal.gold
	return gold


## What is left to do, without the secret ones: the closest to done first. Equal ones stay in the order of the list,
## and what isn't possible yet comes last.
static func closest(most: int = 100) -> Array[Goal]:
	var left := all.filter(func(goal: Goal) -> bool: return not goal.is_secret and not has(goal))
	left.sort_custom(func(one: Goal, other: Goal) -> bool:
		if _is_possible(one) != _is_possible(other):
			return _is_possible(one)
		if is_equal_approx(part(one), part(other)):
			return all.find(one) < all.find(other)
		return part(one) > part(other))
	var found: Array[Goal] = []
	found.assign(left.slice(0, most))
	return found


## Without the secret ones.
static func done_count() -> int:
	return total() - closest().size()


static func total() -> int:
	return all.filter(func(goal: Goal) -> bool: return not goal.is_secret).size()


static func is_all_done() -> bool:
	return done_count() == total()


static func _is_possible(goal: Goal) -> bool:
	return goal.after == &"" or has_id(goal.after)


static func _is_most(what: StringName) -> bool:
	return all.any(func(goal: Goal) -> bool: return goal.counts == what and goal.is_most)


static func _load_all() -> Array[Goal]:
	var found: Array[Goal] = []
	var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(FILE))
	for entry: Dictionary in data.goals:
		found.append(read(entry))
	return found


static func read(entry: Dictionary) -> Goal:
	var goal := Goal.new()
	goal.id = StringName(entry.id)
	goal.text = entry.text
	goal.counts = StringName(entry.counts)
	goal.need = int(entry.need)
	goal.is_most = entry.get("is_most", false)
	goal.is_clock = entry.get("is_clock", false)
	goal.is_secret = entry.get("is_secret", false)
	goal.icon = entry.icon
	goal.gold = int(entry.get("gold", 0))
	goal.character = StringName(entry.get("character", ""))
	goal.after = StringName(entry.get("after", ""))
	goal.name = entry.get("name", "")
	return goal
