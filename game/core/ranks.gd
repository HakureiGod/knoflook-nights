class_name Ranks
extends RefCounted
## Your scores for the lists of all players. They wait on the phone until the server has them, for a week at most.
##
## A list is called after its rules: "rush.1". When a change makes the game much easier or harder, give its rules
## another number here, and a new list begins.

const DAILY := "daily.1"
const RUSH := "rush.1"
const NIGHT := ".1"  # after the name of a place
const NIGHT_SECOND := 100000  # points; every enemy adds one
const HARD := "hard"  # after the look, for a hard night
const RUSH_BOSS := 100000  # points for each boss; every second takes one off. The server counts the same way
const DAYS := 7  # that the server still takes them
const PRIZES := "1st 30, 2nd 20, 3rd 15, top ten 10, everybody else 3"  # golden petals; the server decides, see prizes.js
const CLOSES := 12 * 3600  # seconds into Monday, server time: then a week is over, and there are prizes

## One line of a list.
class Line:
	var place: int
	var id: String
	var name: String
	var points: int
	var look: String  ## who they played as, with a hat and a colour
	var is_hard: bool  ## a hard night
	var medal: int  ## 1 to 3 for whoever won one last week, or 0


static func add_daily(day: int, score: int) -> void:
	_add(DAILY, day, score)


static func add_rush(bosses: int, seconds: float) -> void:
	_add(RUSH, Daily.date(), rush_points(bosses, seconds))


## The longest night wins, and then who beat more enemies.
static func add_night(place: StringName, night: Night) -> void:
	_add(night_list(place), Daily.date(), night_points(night), Characters.current().id, night.is_hard)


static func night_list(place: StringName) -> String:
	return place + NIGHT


static func night_points(night: Night) -> int:
	return Night.whole_seconds(night.seconds) * NIGHT_SECOND + mini(night.killed, NIGHT_SECOND - 1)


static func night_seconds(points: int) -> int:
	return points / NIGHT_SECOND


static func night_killed(points: int) -> int:
	return points % NIGHT_SECOND


## The list to look at after a night there: of this week, or of today.
static func path_now(list: String) -> String:
	return "%s/%s" % [list, str(Daily.date()) if list == DAILY else "week"]


## "Greenwood", "The Old Mine" or "the boss rush".
static func name_of(list: String) -> String:
	var kind := list.get_slice(".", 0)
	for place: Places.Place in Places.all:
		if place.id == StringName(kind):
			return place.name
	return "the boss rush" if kind == RUSH.get_slice(".", 0) else "the best players"


## The last week with prizes, by the clock of the server. Weeks begin on Monday; 1 January 1970 was a Thursday.
static func closed_week(now: float = Time.get_unix_time_from_system()) -> int:
	return (int(now - CLOSES) / 86400 + 3) / 7 - 1


## How long this week still lasts, in words.
static func week_left(now: float = Time.get_unix_time_from_system()) -> String:
	var hours := 7 * 24 - (int(now) / 3600 + 3 * 24) % (7 * 24)
	if hours <= 24:
		return "%d hour%s" % [hours, "" if hours == 1 else "s"]
	return "%d days" % ceili(hours / 24.0)


## 1st, 2nd, 3rd, 4th.
static func ordinal(place: int) -> String:
	var ending: String = "th" if place % 100 in [11, 12, 13] else {1: "st", 2: "nd", 3: "rd"}.get(place % 10, "th")
	return str(place) + ending


## More bosses always beats fewer, and then the time counts.
static func rush_points(bosses: int, seconds: float) -> int:
	return bosses * RUSH_BOSS - Night.whole_seconds(seconds)


static func rush_bosses(points: int) -> int:
	return ceili(float(points) / RUSH_BOSS)


static func rush_seconds(points: int) -> int:
	return rush_bosses(points) * RUSH_BOSS - points


## What you did before there were lists, or before you had a name. Nobody knows on which day the rush was.
static func add_old() -> void:
	var most := 0
	var bests: Dictionary = Memory.rush.get("bests", {})
	for count: String in bests:
		most = maxi(most, int(count))
	if most > 0:
		_add(RUSH, 0, rush_points(most, bests[str(most)]))
	if DailyRun.best_today() > 0:
		_add(DAILY, Daily.date(), DailyRun.best_today(), DailyRun.today().hero)


## Your best night in every place, from before there were lists for those.
static func add_old_nights() -> void:
	for place: Places.Place in Places.all:
		var night := Memory.best_in(place.id)
		if night == null or Memory.is_new:
			continue
		var who := Characters.FIRST
		for id: StringName in Memory.bests:
			if not Memory.bests[id].beats(night) and not night.beats(Memory.bests[id]):
				who = id
		_add(night_list(place.id), 0, night_points(night), who, night.is_hard)


## The next one the server has to hear, or {}.
static func next() -> Dictionary:
	_forget_old()
	return Account.scores[0] if not Account.scores.is_empty() else {}


static func has_told(told: Dictionary) -> void:
	Account.scores.erase(told)  # not when a better one took its place meanwhile
	Account.keep()


static func read_line(sent: Dictionary) -> Line:
	var line := Line.new()
	line.place = int(sent.get("place", 0))
	line.id = str(sent.get("id", ""))
	line.name = str(sent.get("name", ""))
	line.points = int(sent.get("points", 0))
	line.look = str(sent.get("look", "")).trim_suffix("/" + HARD)
	line.medal = clampi(int(sent.get("medal", 0)), 0, 3)
	line.is_hard = str(sent.get("look", "")).ends_with("/" + HARD)
	return line


## Only the best of each day waits.
static func _add(list: String, day: int, points: int, hero: StringName = &"", is_hard: bool = false) -> void:
	if not Account.is_on or points <= 0:
		return
	var who := Characters.current() if hero == &"" else Characters.find(hero)
	for old: Dictionary in Account.scores.duplicate():
		if old.list == list and int(old.day) == day:
			if int(old.points) >= points:
				return
			Account.scores.erase(old)
	Account.scores.append({"list": list, "day": day, "points": points, "look": Wardrobe.key_of(who) + ("/" + HARD if is_hard else "")})
	Account.keep()


static func _forget_old() -> void:
	for one: Dictionary in Account.scores.duplicate():
		if int(one.day) > 0 and int(one.day) < Daily.date() - DAYS:
			Account.scores.erase(one)
