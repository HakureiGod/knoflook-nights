class_name Daily
extends RefCounted
## Three small goals that are new every day: an easy, a middle and a hard one. They give gold and golden petals. The
## list is data/daily.json, the date on the phone chooses, and Memory keeps today's. Missing a day costs nothing.
##
## Like Goals, a night works on its own copy, so a test night can show everything and still keep nothing.

const FILE := "res://data/daily.json"
const DAY := 86400
const LOOKS_BACK := 6  # days, to know what the day before had

static var is_on: bool = true  # the tests turn it off: every day would be another test
static var tried_day: int = 0  # tests choose the day
static var today: Array[Goals.Goal] = []
static var tonight: Array[Goals.Goal] = []  # reached since the night began

static var _sizes: Array[Array] = _load_all()  # of Goal: the easy, the middle and the hard ones
static var _day: int = 0
static var _counts: Dictionary[StringName, int] = {}  # by goal
static var _reached: Array[StringName] = []
static var _has_news: bool = false  # counted, and not kept yet


## They begin after your first night: before that there is enough to discover.
static func is_open() -> bool:
	return is_on and not Memory.is_new


## Call it whenever you are at the camp: it takes what was kept, or chooses new ones on a new day.
static func refresh() -> void:
	tonight = []
	today = []
	_counts = {}
	_reached = []
	_has_news = false
	if not is_open():
		return
	_day = _date()
	var kept := Memory.daily
	if int(kept.get("day", 0)) == _day:
		for id: Variant in kept.get("goals", []):
			var goal := _find(StringName(str(id)))
			if goal != null:
				today.append(goal)
	if today.size() == _sizes.size():
		var counts: Dictionary = kept.get("counts", {})
		for id: Variant in counts:
			_counts[StringName(str(id))] = int(counts[id])
		for id: Variant in kept.get("reached", []):
			_reached.append(StringName(str(id)))
		return
	today = choose(_day)
	Memory.keep_daily(_to_dictionary(false), 0, 0)


## Those of a day. Every size has its own order, new after each round. What you can't do yet is passed over, and so is
## the same thing twice on one day, and what the day before most likely had.
static func choose(day: int, days_back: int = LOOKS_BACK) -> Array[Goals.Goal]:
	var found: Array[Goals.Goal] = []
	var before: Array[Goals.Goal] = choose(day - 1, days_back - 1) if days_back > 0 else ([] as Array[Goals.Goal])
	for size: int in _sizes.size():
		var goals: Array = _sizes[size]
		var order := range(goals.size())
		var luck := RandomNumberGenerator.new()
		luck.seed = hash([size, day / goals.size()])
		for number: int in range(order.size() - 1, 0, -1):
			var other := luck.randi_range(0, number)
			var kept: int = order[number]
			order[number] = order[other]
			order[other] = kept
		for step: int in goals.size():
			var goal: Goals.Goal = goals[order[(day + step) % goals.size()]]
			if (goal.after == &"" or goal.after in Memory.reached) \
					and goal not in before and not found.any(func(one: Goals.Goal) -> bool: return one.counts == goal.counts):
				found.append(goal)
				break
	return found


## Something happened, the same as for Goals. Returns those that are reached by it.
static func count(what: StringName, amount: int = 1) -> Array[Goals.Goal]:
	var news: Array[Goals.Goal] = []
	for goal: Goals.Goal in today:
		if goal.counts != what or goal.id in _reached:
			continue
		var before: int = _counts.get(goal.id, 0)
		var now := mini(goal.need, maxi(before, amount) if goal.is_most else before + amount)
		if now == before:
			continue
		_counts[goal.id] = now
		_has_news = true
		if now >= goal.need:
			_reached.append(goal.id)
			news.append(goal)
	if not news.is_empty():
		tonight.append_array(news)
		if not Goals.is_trial:
			var petals := 0
			for goal: Goals.Goal in news:
				petals += goal.petals
			Memory.keep_daily(_to_dictionary(true), Goals.gold_of(news), petals)
			_has_news = false
	return news


## Call it now and then, and at the end of a night.
static func keep() -> void:
	if _has_news and not Goals.is_trial:
		Memory.keep_daily(_to_dictionary(true), 0, 0)
		_has_news = false


static func has(goal: Goals.Goal) -> bool:
	return goal.id in _reached


static func progress(goal: Goals.Goal) -> int:
	return _counts.get(goal.id, 0)


## The closest to done first; equal ones the easiest first.
static func left() -> Array[Goals.Goal]:
	var found: Array[Goals.Goal] = []
	found.assign(today.filter(func(goal: Goals.Goal) -> bool: return not has(goal)))
	found.sort_custom(func(one: Goals.Goal, other: Goals.Goal) -> bool:
		if is_equal_approx(Goals.part(one), Goals.part(other)):
			return today.find(one) < today.find(other)
		return Goals.part(one) > Goals.part(other))
	return found


## Whether there are some that you haven't looked at on the notice board.
static func is_news() -> bool:
	return not today.is_empty() and not Memory.daily.get("seen", true)


static func look() -> void:
	if is_news():
		Memory.keep_daily(_to_dictionary(true), 0, 0)


## How long until the next ones, in words.
static func time_left() -> String:
	var now := Time.get_time_dict_from_system()
	var minutes := 24 * 60 - int(now.hour) * 60 - int(now.minute)
	return "New ones in %s" % words(minutes)


static func words(minutes: int) -> String:
	if minutes < 60:
		return "%d minute%s" % [minutes, "" if minutes == 1 else "s"]
	var hours := roundi(minutes / 60.0)
	return "%d hour%s" % [hours, "" if hours == 1 else "s"]


## The day that today's goals belong to.
static func day() -> int:
	return _day


## Days since 1970, by the clock of the phone.
static func _date() -> int:
	if tried_day > 0:
		return tried_day
	return int(Time.get_unix_time_from_datetime_dict(Time.get_date_dict_from_system())) / DAY


static func _to_dictionary(is_seen: bool) -> Dictionary:
	var counts: Dictionary = {}
	for id: StringName in _counts:
		counts[String(id)] = _counts[id]
	return {"day": _day, "goals": today.map(func(goal: Goals.Goal) -> String: return String(goal.id)), "counts": counts,
		"reached": _reached.map(func(id: StringName) -> String: return String(id)), "seen": is_seen}


static func _find(id: StringName) -> Goals.Goal:
	for goals: Array in _sizes:
		for goal: Goals.Goal in goals:
			if goal.id == id:
				return goal
	return null


static func _load_all() -> Array[Array]:
	var found: Array[Array] = []
	var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(FILE))
	for size: Dictionary in data.sizes:
		var goals: Array = []
		for entry: Dictionary in size.goals:
			var goal := Goals.read(entry)
			goal.is_daily = true
			goal.heading = "Daily goal!"
			goal.gold = int(size.gold)
			goal.petals = int(size.petals)
			goals.append(goal)
		found.append(goals)
	return found
