class_name Memory
extends RefCounted
## What the game remembers from one night to the next, kept on the phone: who you have met, your best night,
## the gold of all nights, and which hints you have had.
##
## Every change is first written to a new file, and the last good one stays as a spare. So when the phone stops
## halfway, nothing is lost.

const FILE := "user://memory.cfg"
const SPARE := ".spare"
const NEW := ".new"
enum {HARD_NEW = -1, HARD_OFF, HARD_ON}  # new: never tried the switch

const REAL_NIGHT := 60.0  # seconds; a shorter one doesn't use up the gentle first night

static var file: String = FILE  # tests use another one
static var met: Array[StringName] = []  # their looks
static var hints: Array[StringName] = []
static var best: Night = null
static var is_new: bool = true  # nobody has played here for a whole minute yet
static var gold: int = 0  # of all nights, without what the plant has cost
static var grown: Dictionary[StringName, int] = {}  # upgrades of the garlic plant, with what you paid for each
static var counted: Dictionary[StringName, int] = {}  # for the goals, over all nights
static var reached: Array[StringName] = []  # goals
static var heroes: Array[StringName] = []  # who you have bought
static var hero: StringName = Characters.FIRST  # who plays
static var bests: Dictionary[StringName, Night] = {}  # the best night of each of them
static var looked_at: int = 0  # how many goals you have seen on the notice board
static var recipes: Array[StringName] = []  # evolutions and fusions you have made, the oldest first
static var weapons: Array[StringName] = []  # those you have found in the world
static var hard: int = HARD_NEW  # whether the next night is a hard one
static var read_recipes: int = 0  # how many of those you have seen in the book


static var daily: Dictionary = {}  # today's goals and how far you are: Daily knows what is in it
static var run: Dictionary = {}  # the daily run of the last day you played or looked: DailyRun knows what is in it
static var rush: Dictionary = {}  # your times in the boss rush: BossRush knows what is in it
static var visited: int = 0  ## the last day that you were in the village
static var looks: Dictionary = {}  # hats and colours: Wardrobe knows what is in it
static var petals: int = 0  # golden ones, for looks
static var mail: Array = []  # letters: Mail knows what is in them
static var had_mail: Array[StringName] = []  # which letters have come, also those that are gone
static var place: StringName = Places.FIRST  # where the next night is
static var been: Array[StringName] = []  # places you have visited while they were open
static var place_bests: Dictionary[StringName, Night] = {}  # the best night in each of them, but the first


static func _static_init() -> void:
	load_all()


static func load_all() -> void:
	met.clear()
	hints.clear()
	best = null
	gold = 0
	grown.clear()
	counted.clear()
	reached.clear()
	heroes.clear()
	bests.clear()
	recipes.clear()
	weapons.clear()
	been.clear()
	place_bests.clear()
	daily = {}
	run = {}
	rush = {}
	visited = 0
	looks = {}
	mail = []
	had_mail.clear()
	is_new = true
	var saved := _read()
	_read_names(saved.get_value("people", "met", []), met)
	_read_names(saved.get_value("hints", "had", []), hints)
	gold = maxi(0, int(saved.get_value("nights", "gold", 0)))
	_read_plant(saved.get_value("plant", "grown", {}))
	_read_names(saved.get_value("goals", "reached", []), reached)
	looked_at = int(saved.get_value("goals", "looked_at", 0))
	var counts: Variant = saved.get_value("goals", "counted", {})
	if counts is Dictionary:
		for what: Variant in counts:
			counted[StringName(str(what))] = int(counts[what])
	_read_names(saved.get_value("recipes", "found", []), recipes)
	_read_names(saved.get_value("weapons", "found", []), weapons)
	hard = int(saved.get_value("nights", "hard", HARD_NEW))
	petals = maxi(0, int(saved.get_value("daily", "petals", 0)))
	var today: Variant = saved.get_value("daily", "today", {})
	if today is Dictionary:
		daily = today
	visited = int(saved.get_value("daily", "visited", 0))
	var kept_run: Variant = saved.get_value("daily", "run", {})
	if kept_run is Dictionary:
		run = kept_run
	var kept_rush: Variant = saved.get_value("daily", "rush", {})
	if kept_rush is Dictionary:
		rush = kept_rush
	var kept_looks: Variant = saved.get_value("heroes", "looks", {})
	if kept_looks is Dictionary:
		looks = kept_looks
	var kept_mail: Variant = saved.get_value("mail", "letters", [])
	if kept_mail is Array:
		mail = kept_mail
	_read_names(saved.get_value("mail", "had", []), had_mail)
	read_recipes = int(saved.get_value("recipes", "read", 0))
	_read_names(saved.get_value("heroes", "bought", []), heroes)
	hero = StringName(str(saved.get_value("heroes", "plays", Characters.FIRST)))
	place = StringName(str(saved.get_value("places", "last", Places.FIRST)))
	_read_names(saved.get_value("places", "been", []), been)
	var elsewhere: Variant = saved.get_value("places", "bests", {})
	if elsewhere is Dictionary:
		for id: Variant in elsewhere:
			if elsewhere[id] is Dictionary:
				place_bests[StringName(str(id))] = Night.from(elsewhere[id])
	var purse := int(saved.get_value("nights", "purse", 0))
	var night: Variant = saved.get_value("nights", "best", {})  # a save without one is fine
	if night is Dictionary and not night.is_empty():
		best = Night.from(night)
	var nights: Variant = saved.get_value("heroes", "bests", {})
	if nights is Dictionary:
		for id: Variant in nights:
			if nights[id] is Dictionary:
				bests[StringName(str(id))] = Night.from(nights[id])
	if bests.is_empty() and best != null:  # from before there were others
		bests[Characters.FIRST] = best
	is_new = bool(saved.get_value("nights", "is_new", best == null or best.seconds < REAL_NIGHT))
	if purse > 0:  # the app was closed in the middle of a night
		add_gold(purse)


## Forgets everything.
static func wipe() -> void:
	for path: String in [file, file + SPARE, file + NEW]:
		if FileAccess.file_exists(path):
			DirAccess.remove_absolute(path)
	load_all()


static func remember(look: StringName) -> void:
	if look in met:
		return
	met.append(look)
	_keep("people", "met", _as_text(met))


## At the end of a night.
static func add_gold(found: int) -> void:
	gold += maxi(0, found)
	var saved := _read()
	saved.set_value("nights", "gold", gold)
	saved.set_value("nights", "purse", 0)
	_write(saved)


## What you have of the garlic plant, and the gold that is left: always together, so neither gets lost.
static func keep_plant(upgrades: Dictionary[StringName, int], gold_left: int) -> void:
	grown = upgrades
	gold = gold_left
	var saved := _read()
	saved.set_value("nights", "gold", gold)
	var paid: Dictionary = {}
	for id: StringName in grown:
		paid[String(id)] = grown[id]
	saved.set_value("plant", "grown", paid)
	_write(saved)


## Goals and the gold they gave: always together, so you get it exactly once.
static func keep_goals(counts: Dictionary[StringName, int], goals: Array[StringName], extra_gold: int) -> void:
	counted = counts.duplicate()
	reached = goals.duplicate()
	gold += extra_gold
	var saved := _read()
	var numbers: Dictionary = {}
	for what: StringName in counted:
		numbers[String(what)] = counted[what]
	saved.set_value("goals", "counted", numbers)
	saved.set_value("goals", "reached", _as_text(reached))
	saved.set_value("nights", "gold", gold)
	_write(saved)


## A new recipe and the gold it gave: always together, so you get it exactly once.
static func keep_recipe(id: StringName, extra_gold: int) -> void:
	recipes.append(id)
	gold += extra_gold
	var saved := _read()
	saved.set_value("recipes", "found", _as_text(recipes))
	saved.set_value("nights", "gold", gold)
	_write(saved)


## Today's goals and what they gave: always together, so you get it exactly once.
static func keep_daily(today: Dictionary, extra_gold: int, extra_petals: int) -> void:
	daily = today
	gold += extra_gold
	petals += extra_petals
	var saved := _read()
	saved.set_value("daily", "today", daily)
	saved.set_value("daily", "petals", petals)
	saved.set_value("nights", "gold", gold)
	_write(saved)


## The daily run and what it gave: always together, so you get it exactly once.
static func keep_run(today: Dictionary, extra_gold: int, extra_petals: int) -> void:
	run = today
	gold += extra_gold
	petals += extra_petals
	var saved := _read()
	saved.set_value("daily", "run", run)
	saved.set_value("daily", "petals", petals)
	saved.set_value("nights", "gold", gold)
	_write(saved)


## Your times in the boss rush, and the petals they gave.
static func keep_rush(times: Dictionary, extra_petals: int) -> void:
	rush = times
	petals += extra_petals
	var saved := _read()
	saved.set_value("daily", "rush", rush)
	saved.set_value("daily", "petals", petals)
	_write(saved)


## The first visit to the village of a day gives something. Returns whether this was it.
static func visit(day: int, extra_petals: int) -> bool:
	if visited == day:
		return false
	visited = day
	petals += extra_petals
	var saved := _read()
	saved.set_value("daily", "visited", visited)
	saved.set_value("daily", "petals", petals)
	_write(saved)
	return true


## What everybody wears and what you have bought, and the petals that are left: always together.
static func keep_looks(new_looks: Dictionary, petals_left: int) -> void:
	looks = new_looks
	petals = petals_left
	var saved := _read()
	saved.set_value("heroes", "looks", looks)
	saved.set_value("daily", "petals", petals)
	_write(saved)


## The letters, and the gift out of one: always together, so you get it exactly once.
static func keep_mail(letters: Array, had: Array[StringName], extra_gold: int, extra_petals: int) -> void:
	mail = letters
	had_mail = had.duplicate()
	gold += extra_gold
	petals += extra_petals
	var saved := _read()
	saved.set_value("mail", "letters", mail)
	saved.set_value("mail", "had", _as_text(had_mail))
	saved.set_value("daily", "petals", petals)
	saved.set_value("nights", "gold", gold)
	_write(saved)


static func keep_weapon(id: StringName) -> void:
	if id not in weapons:
		weapons.append(id)
		_keep("weapons", "found", _as_text(weapons))


static func look_at_recipes() -> void:
	if read_recipes != recipes.size():
		read_recipes = recipes.size()
		_keep("recipes", "read", read_recipes)


## Somebody new, and the gold that is left: always together.
static func keep_hero(id: StringName, gold_left: int) -> void:
	heroes.append(id)
	gold = gold_left
	var saved := _read()
	saved.set_value("heroes", "bought", _as_text(heroes))
	saved.set_value("nights", "gold", gold)
	_write(saved)


## The hard night is there for whoever has reached dawn.
static func can_be_hard() -> bool:
	return &"dawn" in reached or counted.get(&"dawn", 0) > 0


static func is_hard() -> bool:
	return can_be_hard() and hard == HARD_ON


static func switch_hard() -> void:
	hard = HARD_OFF if hard == HARD_ON else HARD_ON
	_keep("nights", "hard", hard)


static func play_as(id: StringName) -> void:
	if hero != id:
		hero = id
		_keep("heroes", "plays", String(id))


static func go_to(id: StringName) -> void:
	if place != id and id != Places.VILLAGE:  # the game opens where you play
		place = id
		_keep("places", "last", String(id))
	if Places.is_open(id) and id not in been:
		been.append(id)
		_keep("places", "been", _as_text(been))


static func best_in(id: StringName) -> Night:
	return best if id == Places.FIRST else place_bests.get(id)


static func look_at_goals() -> void:
	if looked_at != reached.size():
		looked_at = reached.size()
		_keep("goals", "looked_at", looked_at)


## What the hero carries in a night that isn't over. When the app is closed halfway, it's added the next time.
static func keep_purse(found: int) -> void:
	_keep("nights", "purse", maxi(0, found))


## Keeps the night if it's the best so far, and returns whether it was. Also if it's the best of who played.
static func remember_night(night: Night, played: StringName = Characters.FIRST,
		where: StringName = Places.FIRST) -> bool:
	if is_new and night.seconds >= REAL_NIGHT:
		is_new = false
		_keep("nights", "is_new", false)
	if night.beats(bests.get(played)):
		bests[played] = night
		var nights: Dictionary = {}
		for id: StringName in bests:
			nights[String(id)] = bests[id].to_dictionary()
		_keep("heroes", "bests", nights)
	if not night.beats(best_in(where)):
		return false
	if where != Places.FIRST:
		place_bests[where] = night
		var elsewhere: Dictionary = {}
		for id: StringName in place_bests:
			elsewhere[String(id)] = place_bests[id].to_dictionary()
		_keep("places", "bests", elsewhere)
		return true
	best = night
	_keep("nights", "best", night.to_dictionary())
	return true


static func remember_hint(hint: StringName) -> void:
	if hint in hints:
		return
	hints.append(hint)
	_keep("hints", "had", _as_text(hints))


## As if the game was never played: the hints and the gentle first night come back. The best night stays.
static func start_afresh() -> void:
	is_new = true
	_keep("nights", "is_new", true)
	hints.clear()
	_keep("hints", "had", [])


static func _read_names(saved: Variant, names: Array[StringName]) -> void:
	if saved is Array:
		for one: Variant in saved:
			names.append(StringName(str(one)))


## An upgrade that is no longer in the game gives its gold back.
static func _read_plant(saved: Variant) -> void:
	if not saved is Dictionary:
		return
	var known := Plant.ids()
	var has_changed := false
	for id: Variant in saved:
		if StringName(str(id)) in known:
			grown[StringName(str(id))] = int(saved[id])
		else:
			gold += int(saved[id])
			has_changed = true
	if has_changed:
		keep_plant(grown, gold)  # so it does that only once


static func _as_text(names: Array[StringName]) -> Array:
	return names.map(func(one: StringName) -> String: return String(one))


static func _keep(section: String, key: String, value: Variant) -> void:
	var saved := _read()
	saved.set_value(section, key, value)
	_write(saved)


## The save, or the spare one when the save is broken. A whole file ends with a mark; saves from before the mark
## have no spare either.
static func _read() -> ConfigFile:
	var found := ConfigFile.new()
	for path: String in [file, file + SPARE]:
		var saved := ConfigFile.new()
		if not FileAccess.file_exists(path) or saved.load(path) != OK:
			continue
		if saved.get_value("end", "whole", false):
			return saved
		if path == file:
			found = saved
	return found


static func _write(saved: ConfigFile) -> void:
	if saved.has_section("end"):
		saved.erase_section("end")
	saved.set_value("end", "whole", true)  # always the last line
	var problem := saved.save(file + NEW)
	if problem == OK and _is_whole(file):
		problem = DirAccess.copy_absolute(file, file + SPARE)
	if problem == OK:
		problem = DirAccess.rename_absolute(file + NEW, file)
	if problem != OK:
		push_warning("The memory wasn't kept: %s" % error_string(problem))


static func _is_whole(path: String) -> bool:
	var saved := ConfigFile.new()
	return FileAccess.file_exists(path) and saved.load(path) == OK and saved.get_value("end", "whole", false)
