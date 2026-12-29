class_name BossRush
extends RefCounted
## All the bosses you have ever beaten, one after the other in one round clearing, each tougher than the last. Between
## two fights come three level-ups and some health. You play as yourself, with your garlic plant. The time is the score.
##
## Every boss gives gold. Beating them all gives golden petals too, once for every new number of bosses. The numbers
## are in data/boss_rush.json.

const FILE := "res://data/boss_rush.json"
const ARENA := &"arena"
const NIGHTMARE := &"nightmare"

class Result:
	var beaten: int
	var total: int
	var seconds: float
	var best: float  ## of this many bosses, before this one; 0: none
	var petals: int
	var is_finished: bool

static var now: BossRush = null  # the one that is being played

static var _data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(FILE))

var bosses: Array[StringName] = []
var beaten: int = 0


## It opens after your first dawn, or with the test buttons on.
static func is_open() -> bool:
	return Memory.can_be_hard() or Settings.tests


static func order() -> Array[StringName]:
	var all: Array[StringName] = []
	all.assign(_data.order)
	return all


static func has_beaten(boss: StringName) -> bool:
	return Memory.counted.get(boss, 0) > 0 or (boss == NIGHTMARE and Memory.can_be_hard())


## Those that come. While you test it's all of them, if you haven't seen a dawn yet.
static func known() -> Array[StringName]:
	return order().filter(func(boss: StringName) -> bool: return has_beaten(boss) or not Memory.can_be_hard())


static func start() -> void:
	now = BossRush.new()
	now.bosses = known()


static func stop() -> void:
	now = null


static func levels() -> int:
	return int(_data.levels)


static func heals() -> float:
	return _data.heals


static func gold() -> int:
	return int(_data.gold)


static func petals() -> int:
	return int(_data.petals)


## Your best time for so many bosses, or 0.
static func best_of(count: int) -> float:
	return float(Memory.rush.get("bests", {}).get(str(count), 0.0))


## Whether beating so many has given its petals.
static func has_paid(count: int) -> bool:
	return int(Memory.rush.get("paid", 0)) >= count


## Nobody comes by themselves: the field calls each boss when you are ready.
func waves_data() -> Dictionary:
	var kinds := EnemyKind.load_all()
	var data := {"ceiling": 100, "has_dawn": false, "endless": {"from_minute": 1000, "health": 0.0, "speed": 0.0, "most_speed": 1.0},
		"waves": [{"minute": 0, "crowd": 0, "per_second": 0.0, "health": 1.0, "enemies": {"slime_blue": 1}}], "bosses": []}
	for number: int in bosses.size():
		var usual := kinds[EnemyKind.find(kinds, bosses[number])].health
		data.bosses.append({"enemy": String(bosses[number]), "at": INF, "calm": 0.0, "health": float(_data.health[number]) / usual})
	return data


## The next one hits harder than the last, and who it brings along lives longer.
func prepare(waves: Waves) -> void:
	waves.waves[0].damage = _data.damage[beaten]
	waves.waves[0].health = _data.small_health[beaten]


func is_over() -> bool:
	return beaten >= bosses.size()


func finish(seconds: float, counts: bool) -> Result:
	var result := Result.new()
	result.beaten = beaten
	result.total = bosses.size()
	result.seconds = seconds
	result.is_finished = is_over()
	result.best = best_of(bosses.size())
	if not counts or not result.is_finished:
		return result
	var kept := Memory.rush.duplicate(true)
	if not has_paid(result.total):
		result.petals = petals()
		kept.paid = result.total
	if is_record(result):
		var bests: Dictionary = kept.get("bests", {})
		bests[str(result.total)] = seconds
		kept.bests = bests
	Memory.keep_rush(kept, result.petals)
	Ranks.add_rush(result.total, seconds)
	return result


## Whole seconds count, because that's what you see.
static func is_record(result: Result) -> bool:
	return result.is_finished and (result.best <= 0.0 or Night.whole_seconds(result.seconds) < Night.whole_seconds(result.best))
