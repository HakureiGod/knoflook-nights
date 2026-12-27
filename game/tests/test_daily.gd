extends TestCase
## The three goals of every day, and the golden petals they give.

const TRY := "user://test_daily.cfg"
const DAY := 20800


func _begin(reached: Array[StringName] = []) -> void:
	Memory.file = TRY
	Memory.wipe()
	Memory.is_new = false
	Memory._keep("nights", "is_new", false)
	Memory.keep_goals({} as Dictionary[StringName, int], reached, 0)
	Daily.is_on = true
	Daily.tried_day = DAY
	Goals.begin_night()
	Daily.refresh()


func _end() -> void:
	Daily.is_on = false
	Daily.tried_day = 0
	Goals.is_trial = false
	Memory.wipe()
	Memory.file = Memory.FILE
	Memory.load_all()
	Goals.begin_night()
	Daily.refresh()


func _ids(goals: Array[Goals.Goal]) -> Array:
	return goals.map(func(goal: Goals.Goal) -> String: return String(goal.id))


func _do(goal: Goals.Goal) -> Array[Goals.Goal]:
	return Daily.count(goal.counts, goal.need)


func test_the_list_is_whole() -> void:
	var code := FileAccess.get_file_as_string("res://features/world/test_field.gd")
	var seen: Array[StringName] = []
	for goals: Array in Daily._sizes:
		check(goals.any(func(goal: Goals.Goal) -> bool: return goal.after == &""), "something a new player can do")
		for goal: Goals.Goal in goals:
			check(goal.id not in seen, "%s once" % goal.id)
			seen.append(goal.id)
			check(ResourceLoader.exists(ShopScreen.ART + goal.icon + ".png"), "%s has a picture" % goal.id)
			check(goal.after == &"" or Goals.all.any(func(one: Goals.Goal) -> bool: return one.id == goal.after), "%s waits for a goal" % goal.id)
			check(goal.gold > 0 and goal.petals > 0, "%s gives something" % goal.id)
			check(goal.counts in [&"gravekeeper", &"giant_bat", &"giant_toad"] or code.contains('ount_goal(&"%s"' % goal.counts) or code.contains('Daily.count(&"%s"' % goal.counts),
				"somebody counts '%s'" % goal.counts)
	check(ResourceLoader.exists(ShopScreen.ART + Purse.PETAL + ".png"), "a petal")


func test_every_day_three_others() -> void:
	for reached: Array in [[], [&"dawn", &"dawn_mine", &"gravekeeper"]]:
		var names: Array[StringName] = []
		names.assign(reached)
		_begin(names)
		var all := {}
		var again := 0
		for day: int in 200:
			var goals := Daily.choose(DAY + day)
			check_equal(goals.size(), 3, "three on day %d" % day)
			check_equal(_ids(goals), _ids(Daily.choose(DAY + day)), "the same for the whole day")
			var before := _ids(Daily.choose(DAY + day - 1))
			for goal: Goals.Goal in goals:
				all[goal.id] = true
				again += int(String(goal.id) in before)
				check(goal.after == &"" or goal.after in names, "%s can be done" % goal.id)
			check(goals[0].counts != goals[1].counts and goals[1].counts != goals[2].counts and goals[0].counts != goals[2].counts, "three different things")
		check(again < 12, "seldom the same two days in a row (%d of 600)" % again)
		check(all.size() > 18, "%d different ones" % all.size())
	_end()


func test_a_goal_gives_gold_and_petals_once() -> void:
	_begin()
	var goal := Daily.today[2]
	check_equal(_do(goal), [goal] as Array[Goals.Goal], "reached")
	check(_do(goal).is_empty(), "once")
	check_equal([Memory.gold, Memory.petals], [goal.gold, goal.petals], "and it gave both")
	Memory.load_all()
	Goals.begin_night()
	Daily.refresh()
	check_equal([Memory.gold, Memory.petals], [goal.gold, goal.petals], "also after closing the game")
	check(Goals.has(goal) and _do(goal).is_empty(), "but not again")
	check_equal(Daily.left().size(), 2, "two left")
	_do(Daily.today[0])
	_do(Daily.today[1])
	check_equal([Memory.gold, Memory.petals], [300, 10], "a whole day")
	Daily.tried_day += 1
	Daily.refresh()
	check_equal(Daily.left().size(), 3, "tomorrow three new ones")
	check_equal(Memory.petals, 10, "and you keep your petals")
	_end()


func test_counts_go_on_over_the_day() -> void:
	_begin()
	for day: int in 30:
		Daily.tried_day = DAY + day
		Daily.refresh()
		if Daily.today[0].id == &"killed":
			break
	var goal := Daily.today[0]
	check_equal(goal.id, &"killed", "beat 200")
	Daily.count(&"killed", 120)
	Daily.keep()
	Memory.load_all()
	Daily.refresh()
	check_equal(Goals.progress(goal), 120, "kept")
	check_equal(Daily.left()[0], goal, "the closest is first")
	check_equal(Daily.count(&"killed", 80).size(), 1, "in two nights")
	_end()


func test_a_test_night_keeps_nothing() -> void:
	_begin()
	Goals.is_trial = true
	check_equal(_do(Daily.today[0]).size(), 1, "it can be seen")
	Daily.keep()
	check(Memory.petals == 0 and Memory.gold == 0, "but isn't kept")
	Goals.begin_night()
	Daily.refresh()
	check_equal(Daily.left().size(), 3, "and is gone afterwards")
	_end()


func test_a_new_player_has_none() -> void:
	_begin()
	Memory.is_new = true
	Daily.refresh()
	check(Daily.today.is_empty() and not Daily.is_news(), "first a night")
	_end()


func test_new_ones_are_news_until_you_look() -> void:
	_begin()
	check(Daily.is_news(), "news")
	Daily.look()
	check(not Daily.is_news(), "seen")
	Memory.load_all()
	Daily.refresh()
	check(not Daily.is_news(), "also later")
	Daily.tried_day += 1
	Daily.refresh()
	check(Daily.is_news(), "tomorrow again")
	_end()


func test_words_for_the_time() -> void:
	check_equal(Daily.words(1), "1 minute", "one")
	check_equal(Daily.words(59), "59 minutes", "more")
	check_equal(Daily.words(61), "1 hour", "an hour")
	check_equal(Daily.words(1439), "24 hours", "a day")


func test_a_night_with_a_daily_goal() -> void:
	_begin([&"time_3", &"time_6"] as Array[StringName])
	for day: int in 60:
		Daily.tried_day = DAY + day
		Daily.refresh()
		if Daily.today[0].id == &"seconds":
			break
	var goal := Daily.today[0]
	check_equal(goal.id, &"seconds", "hold out")
	var tree := Engine.get_main_loop() as SceneTree
	var field: TestField = load("res://features/menus/game.tscn").instantiate()
	tree.root.add_child(field)
	await tree.process_frame
	field._begin_night()
	field._waves.seconds = 245.0
	field._move_horde(Horde.TICK)
	check(field._goal_banner.visible, "a banner")
	check_equal(Memory.petals, goal.petals, "petals")
	var counted: Dictionary = Memory.counted
	check(not counted.has(&"level"), "levels aren't added up")
	field._end_night(NightEnd.STOPPED, 0.0)
	check_equal(field._night_end._saved_before, 0, "the gold from before")
	check(goal in field._night_end._goals, "and the show tells it")
	field._go_to_camp()
	field._menu.wants_goals.emit()
	check_equal(field._goals_screen._list.get_child_count(), Goals.all.size() + 5, "three cards and two titles more")
	field._goals_screen.close()
	field.free()
	tree.paused = false
	_end()
