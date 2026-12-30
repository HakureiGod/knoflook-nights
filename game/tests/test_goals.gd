extends TestCase
## Goals: counted over all nights, and what they give.

const TRY := "user://test_goals.cfg"


func _begin() -> void:
	Memory.file = TRY
	Memory.wipe()
	Goals.begin_night()


func _end() -> void:
	Memory.wipe()
	Memory.file = Memory.FILE
	Memory.load_all()
	Goals.begin_night()


func _find(id: StringName) -> Goals.Goal:
	for goal: Goals.Goal in Goals.all:
		if goal.id == id:
			return goal
	return null


func test_the_list_is_whole() -> void:
	check_equal(Goals.total(), 26, "to see")
	check_equal(Goals.all.size(), 28, "with the secret ones")
	var ids: Array[StringName] = []
	for goal: Goals.Goal in Goals.all:
		check(goal.id not in ids, "%s is there once" % goal.id)
		ids.append(goal.id)
		check((goal.gold > 0) != (goal.character != &""), "%s gives gold or somebody" % goal.id)
		check(ResourceLoader.exists(ShopScreen.ART + goal.icon + ".png"), "%s has a picture" % goal.id)
		if goal.character != &"":
			check(ResourceLoader.exists(ShopScreen.ART + "heroes/" + goal.character + ".png"), "%s too" % goal.character)
	var code := FileAccess.get_file_as_string("res://features/world/test_field.gd")
	for goal: Goals.Goal in Goals.all:
		var what := String(goal.counts)
		for start: String in ["found_", "made_", "dawn_"]:
			if what.begins_with(start):
				check(code.contains('_count_goal(StringName("%s"' % start), "somebody counts '%s'" % what)
				check(start != "found_" or WeaponKind.find(WeaponKind.load_all(), what.trim_prefix(start)).found_in != &"", "%s lies hidden" % what)
				check(start != "made_" or WeaponKind.find(WeaponKind.load_all(), what.trim_prefix(start)).is_special(), "%s is a recipe" % what)
				what = ""
		if what != "" and goal.counts not in [&"treant", &"gravekeeper", &"giant_bat", &"giant_toad"]:  # bosses count by their own name
			check(code.contains('_count_goal(&"%s"' % goal.counts), "somebody counts '%s'" % goal.counts)


func test_goals_count_over_several_nights() -> void:
	_begin()
	check(Goals.count(&"eaten", 6).is_empty(), "not yet")
	check_equal(Goals.closest(1)[0].id, &"food", "but it's the closest")
	Goals.keep()
	Memory.load_all()
	Goals.begin_night()
	check_equal(Goals.count(&"eaten", 4), [_find(&"food")] as Array[Goals.Goal], "reached")
	check(Goals.count(&"eaten", 4).is_empty(), "only once")
	check_equal(Memory.gold, 40, "and it gave its gold")
	Memory.load_all()
	check_equal(Memory.gold, 40, "which is kept right away")
	Goals.begin_night()
	check(Goals.has(_find(&"food")) and Goals.tonight.is_empty(), "like the goal")
	check_equal(Goals.closest().size(), 25, "the others are left")
	_end()


func test_the_most_in_one_night() -> void:
	_begin()
	Goals.count(&"seconds", 100)
	Goals.begin_night()
	Goals.count(&"seconds", 90)
	Goals.count(&"seconds", 170)
	check(not Goals.has(_find(&"time_3")), "nights don't add up")
	check_equal(Goals.progress(_find(&"time_3")), 170, "the longest one counts")
	check_equal(Goals.count(&"seconds", 400).size(), 2, "both goals about time at once")
	_end()


func test_somebody_comes_and_a_test_night_keeps_nothing() -> void:
	_begin()
	Goals.is_trial = true
	check_equal(Goals.count(&"dawn").size(), 1, "it can be seen")
	Goals.count(&"killed", 600)
	Goals.keep()
	check_equal(Memory.gold, 0, "but gives nothing")
	Goals.begin_night()
	check(not Goals.has_character(&"nora"), "and is gone afterwards")
	Goals.count(&"dawn")
	Memory.load_all()
	Goals.begin_night()
	check(Goals.has_character(&"nora"), "in a real night she comes")
	_end()


func test_everything_done() -> void:
	_begin()
	for goal: Goals.Goal in Goals.all:
		if not goal.is_secret:
			Goals.count(goal.counts, goal.need)
	check(Goals.is_all_done() and Goals.closest().is_empty(), "without the secret ones")
	check_equal(Memory.gold, 1800, "all the gold")
	var menu := Menu.new()
	menu.show_goal()
	check(not menu._next_goal.visible, "the menu has nothing left to show")
	menu.free()
	_end()


func test_a_night_with_goals() -> void:
	_begin()
	var tree := Engine.get_main_loop() as SceneTree
	var field: TestField = load("res://features/menus/game.tscn").instantiate()
	tree.root.add_child(field)
	await tree.process_frame
	field._begin_night()
	field._waves.seconds = 185.0
	field._move_horde(Horde.TICK)
	check(field._goal_banner.visible, "a banner")
	check_equal(Memory.gold, 30, "gold")
	field._end_night(NightEnd.STOPPED, 0.0)
	for frame: int in 200:
		if not field._night_end.visible:
			await tree.process_frame
	var show: GoalShow = field._night_end._goal_show
	check(field._night_end.visible and show != null and show.visible, "first the goals")
	check(not field._goal_banner.visible and not field._night_end._count.is_running(), "the numbers wait")
	show._age = show._end() + 1.0
	show._process(0.0)
	check(not show.visible and field._night_end._count.is_running(), "and then they count")
	check_equal(field._night_end._saved_before, 0, "from before the goals")
	field._go_to_camp()
	field._menu.wants_goals.emit()
	check(field._goals_screen.visible, "the notice board")
	check_equal(field._goals_screen._list.get_child_count(), Goals.all.size(), "with every goal")
	check_equal(Memory.looked_at, 1, "you have seen it")
	field.free()
	tree.paused = false
	_end()


func test_nothing_hides_the_board() -> void:
	var map := GroundMap.from_file(TestField.PLACE % Places.FIRST) as WorldMap
	for number: int in 40:
		map.begin(number)
		for row: int in range(-1, 4):
			for column: int in range(-4, 6):
				check(not map.thing_at(map.start.x + column, map.start.y + row) in GroundMap.THINGS.keys().filter(
					func(letter: String) -> bool: return Scenery._is_tree(GroundMap.THINGS[letter][0])),
					"world %d has a tree in front of the camp" % number)
		for row: int in range(4, 7):
			for column: int in range(-4, 1):
				check(not Scenery._is_tree(GroundMap.THINGS.get(map.thing_at(map.start.x + column, map.start.y + row), [&""])[0]),
					"world %d has a tree in front of the book" % number)
		for place: Vector2 in [BoardView.PLACE, PlantView.PLACE, BoardView.STATUE_PLACE, BookView.PLACE]:
			var square := Vector2i((Vector2(map.start) + Vector2(0.5, 0.5) + place).floor())
			check(not map.is_water(square.x, square.y), "world %d has water there" % number)


func test_what_you_did_before_the_goal_was_there_counts() -> void:
	_begin()
	Memory.keep_weapon(&"lantern")
	Memory.keep_goals({&"giant_bat": 2} as Dictionary[StringName, int], [] as Array[StringName], 0)
	Goals.begin_night()
	Goals.is_trial = true
	Goals.catch_up()
	check(Memory.reached.is_empty() and Memory.gold == 0, "a test night keeps nothing")
	Goals.begin_night()
	check_equal(Goals.catch_up().size(), 2, "the Lantern and the bat")
	check(Goals.catch_up().is_empty(), "once")
	Goals.begin_night()
	check(Goals.catch_up().is_empty(), "also the next night")
	check_equal(Memory.gold, 60, "and its gold once")
	check(Characters.has(Characters.find(&"flint")), "and Flint is there")
	_end()
