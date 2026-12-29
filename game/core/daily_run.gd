class_name DailyRun
extends RefCounted
## One short night that is new every day: a place, somebody to play as and a special rule, the same for everyone. After
## five minutes a boss comes, and beating it finishes the run. You can play it as often as you like, but only the first
## time that you finish it each day gives gold and golden petals. Missing a day costs nothing.
##
## Everything is chosen by the date alone, never by what you have, so that one day we can compare scores. For the same
## reason the garlic plant doesn't help, and every weapon comes as a card. The numbers are in data/daily_run.json.

const FILE := "res://data/daily_run.json"
const FAST := &"fast"
const GREEDY := &"greedy"
const TWO_WEAPONS := &"two_weapons"
const GIANTS := &"giants"
const FOG := &"fog"

class Rule:
	var id: StringName
	var name: String
	var text: String
	var icon: String  ## in assets/art, without .png
	var pace: float = 1.0  ## of everything
	var cloves: float = 0.0  ## that count more
	var health: float = 1.0  ## times the usual
	var weapons: int = Build.WEAPON_SLOTS
	var crowd: float = 1.0  ## times the usual

class Plan:
	var day: int
	var place: StringName
	var hero: StringName
	var rule: Rule

	## The same luck for everyone, every time.
	func luck() -> int:
		return hash([day, "daily run"])

class Result:
	var score: int
	var bonus: int  ## of that, for a quick fight
	var best: int  ## today, before this one; 0: none
	var is_finished: bool
	var gold: int  ## the reward, the first time today
	var petals: int
	var rule: String
	var counts: bool

static var now: Plan = null  # the run that is being played

static var _data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(FILE))
static var rules: Array[Rule] = _load_rules()


static func is_open() -> bool:
	return Daily.is_open()


static func today() -> Plan:
	return of_day(Daily.date())


static func of_day(day: int) -> Plan:
	var plan := Plan.new()
	plan.day = day
	plan.place = _turn("place", day, Places.all.map(func(one: Places.Place) -> StringName: return one.id))
	plan.hero = _turn("hero", day, Characters.all.filter(func(one: Characters.Character) -> bool: return not one.is_coming) \
			.map(func(one: Characters.Character) -> StringName: return one.id))
	plan.rule = _turn("rule", day, rules)
	return plan


## Begins it; the field asks has_rule() and now from here on.
static func start(plan: Plan) -> void:
	now = plan
	Characters.lent = plan.hero


static func stop() -> void:
	now = null
	Characters.lent = &""


static func rule() -> Rule:
	return now.rule if now != null else null


static func has_rule(id: StringName) -> bool:
	return now != null and now.rule.id == id


## Whoever starts with less than others doesn't lose half of that too.
static func health_with(one: Rule, usual: int) -> int:
	return mini(usual, maxi(roundi(Health.START * one.health), roundi(usual * one.health)))


static func boss_of(place: StringName) -> StringName:
	return StringName(_data.places[String(place)].boss)


static func gold() -> int:
	return int(_data.gold)


static func petals() -> int:
	return int(_data.petals)


static func best_today() -> int:
	return int(_kept(Daily.date()).get("best", 0))


static func is_done_today() -> bool:
	return bool(_kept(Daily.date()).get("is_done", false))


## Whether you haven't looked at today's yet.
static func is_news() -> bool:
	return is_open() and not _kept(Daily.date()).get("seen", false)


static func look() -> void:
	if is_news():
		var kept := _kept(Daily.date())
		kept.seen = true
		Memory.keep_run(kept, 0, 0)


## At the end of a run, or as its boss falls. boss_seconds: how long that fight took, or below 0 when it wasn't won.
static func finish(killed: int, boss_seconds: float, counts: bool) -> Result:
	var kept := _kept(now.day)
	var result := Result.new()
	result.rule = now.rule.name
	result.counts = counts
	result.is_finished = boss_seconds >= 0.0
	result.bonus = bonus_for(boss_seconds)
	result.score = killed + result.bonus
	result.best = int(kept.get("best", 0))
	if not counts:
		return result
	if result.is_finished and not kept.get("is_done", false):
		result.gold = gold()
		result.petals = petals()
		kept.is_done = true
	kept.best = maxi(result.best, result.score)
	Memory.keep_run(kept, result.gold, result.petals)
	Ranks.add_daily(now.day, result.score)
	return result


static func bonus_for(boss_seconds: float) -> int:
	if boss_seconds < 0.0:
		return 0
	return int(_data.bonus.points) * maxi(0, int(_data.bonus.seconds) - Night.whole_seconds(boss_seconds))


## The enemies: those of the place, but the hours go by faster and its boss comes at the end.
static func waves_of(place: StringName) -> Dictionary:
	var night: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/waves/%s.json" % place))
	var run: Dictionary = _data.waves.duplicate(true)
	run.ceiling = night.ceiling
	run.has_dawn = false
	run.waves = []
	for minute: int in _data.minutes.size():
		var wave: Dictionary = night.waves[int(_data.minutes[minute])].duplicate(true)
		wave.minute = minute
		wave.damage = float(wave.get("damage", 1.0)) * float(_data.damage)  # nobody has upgrades here
		run.waves.append(wave)
	run.flocks = []
	for number: int in mini(night.flocks.size(), _data.flock_minutes.size()):
		var line: Dictionary = night.flocks[number].duplicate()
		line.minute = _data.flock_minutes[number]
		run.flocks.append(line)
	var boss: Dictionary = _data.places[String(place)]
	run.bosses = [{"enemy": boss.boss, "at": _data.boss_at, "calm": 0.35, "health": boss.health}]
	return run


## What Memory has of that day; another day begins with nothing.
static func _kept(day: int) -> Dictionary:
	return Memory.run.duplicate() if int(Memory.run.get("day", 0)) == day else {"day": day}


## Everything in a list has its turn, in another order each round, and never two days in a row.
static func _turn(what: String, day: int, list: Array) -> Variant:
	var order := _order(what, day / list.size(), list.size())
	if list.size() > 2 and order[0] == _order(what, day / list.size() - 1, list.size())[-1]:
		order[0] = order[1]
		order[1] = _order(what, day / list.size(), list.size())[0]
	return list[order[day % list.size()]]


static func _order(what: String, turn: int, size: int) -> Array:
	var order := range(size)
	var luck := RandomNumberGenerator.new()
	luck.seed = hash([what, turn])
	for number: int in range(size - 1, 0, -1):
		var other := luck.randi_range(0, number)
		var kept: int = order[number]
		order[number] = order[other]
		order[other] = kept
	return order


static func _load_rules() -> Array[Rule]:
	var found: Array[Rule] = []
	for entry: Dictionary in _data.rules:
		var one := Rule.new()
		one.id = StringName(entry.id)
		one.name = entry.name
		one.text = entry.text
		one.icon = entry.icon
		one.pace = entry.get("pace", 1.0)
		one.cloves = entry.get("cloves", 0.0)
		one.health = entry.get("health", 1.0)
		one.weapons = int(entry.get("weapons", Build.WEAPON_SLOTS))
		one.crowd = entry.get("crowd", 1.0)
		found.append(one)
	return found
