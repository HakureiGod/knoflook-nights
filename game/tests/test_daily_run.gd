extends TestCase
## The short run that is new every day.

const TRY := "user://test_daily_run.cfg"
const DAY := 20815


func _begin() -> void:
	Memory.file = TRY
	Memory.wipe()
	Memory.is_new = false
	Memory._keep("nights", "is_new", false)
	Daily.is_on = true
	Daily.tried_day = DAY
	Goals.begin_night()


func _end() -> void:
	DailyRun.stop()
	Daily.is_on = false
	Daily.tried_day = 0
	Memory.wipe()
	Memory.file = Memory.FILE
	Memory.load_all()
	Goals.begin_night()
	Daily.refresh()


func _open() -> TestField:
	var tree := Engine.get_main_loop() as SceneTree
	var field: TestField = load("res://features/menus/game.tscn").instantiate()
	tree.root.add_child(field)
	await tree.process_frame
	field._sky.free()
	field._go_to_camp()
	return field


## A run on a day with this rule.
func _day_with(rule: StringName) -> int:
	for day: int in range(DAY, DAY + 40):
		if DailyRun.of_day(day).rule.id == rule:
			return day
	return 0


func test_every_day_is_another() -> void:
	var before: DailyRun.Plan = null
	var seen: Dictionary = {}
	for day: int in range(DAY, DAY + 105):
		var plan := DailyRun.of_day(day)
		check_equal(DailyRun.of_day(day).luck(), plan.luck(), "the same for everyone")
		for one: Variant in [plan.place, plan.hero, plan.rule]:
			seen[one] = seen.get(one, 0) + 1
		if before != null:
			check(plan.place != before.place and plan.hero != before.hero and plan.rule != before.rule, "day %d is all new" % day)
		before = plan
	check_equal(seen.size(), Places.all.size() + DailyRun.rules.size() \
			+ Characters.all.filter(func(one: Characters.Character) -> bool: return not one.is_coming).size(), "everything has its turn")
	Memory.gold = 0


func test_the_enemies_of_a_run() -> void:
	for place: Places.Place in Places.all:
		var waves := Waves.new(DailyRun.waves_of(place.id), EnemyKind.load_all())
		check(waves.errors.is_empty(), "%s: %s" % [place.id, ", ".join(waves.errors)])
		check_equal(waves.bosses.size(), 1, "one boss in " + place.id)
		check_near(waves.bosses[0].at, 300.0, 0.1, "at five minutes")
		check(not waves.is_last_boss(waves.bosses[0].kind), "it doesn't bring the dawn")


func test_the_reward_comes_once_a_day() -> void:
	_begin()
	check(DailyRun.is_open() and DailyRun.is_news(), "there is one today")
	DailyRun.look()
	check(not DailyRun.is_news(), "you have seen it")
	DailyRun.start(DailyRun.today())
	var lost := DailyRun.finish(120, -1.0, true)
	check(lost.score == 120 and lost.gold == 0 and not lost.is_finished, "a lost one only has a score")
	var won := DailyRun.finish(300, 40.0, true)
	check_equal(won.score, 300 + 50 * 5, "a quick fight gives more")
	check(won.gold == 100 and won.petals == 3 and won.best == 120, "the reward")
	var again := DailyRun.finish(200, 200.0, true)
	check(again.gold == 0 and again.bonus == 0 and again.best == 550, "only once")
	Memory.load_all()
	check(Memory.gold == 100 and Memory.petals == 3, "kept")
	check(DailyRun.is_done_today() and DailyRun.best_today() == 550, "and the score")
	check(not DailyRun.finish(999, 1.0, false).gold > 0 and DailyRun.best_today() == 550, "a test keeps nothing")
	Daily.tried_day = DAY + 1
	check(DailyRun.is_news() and not DailyRun.is_done_today() and DailyRun.best_today() == 0, "tomorrow all is new")
	_end()


func test_from_the_card_and_back() -> void:
	_begin()
	Memory.keep_plant({Plant.paths[0].upgrades[0].id: 10} as Dictionary[StringName, int], 0)
	var field := await _open()
	var plan := DailyRun.today()
	field._bar.picked.emit(CampBar.DAILY)
	check(field._daily_screen.visible, "the card")
	field._daily_screen.wants_to_run.emit()
	check(field._run_intro.visible and field._is_in_camp, "first it gets dark")
	field._begin_run()
	check(field._place == plan.place and Characters.current().id == plan.hero, "another place and somebody else")
	check(not field._is_in_camp and not field._menu.visible and not field._bar.visible, "it has begun")
	check(not field._is_test_night and field._hidden.weapon == null, "a real one")
	check(field._level_up.build.locked.is_empty(), "every weapon comes")
	check_equal(field._level_up.build.lasting.size(), Characters.current().boosts.size() + int(plan.rule.cloves > 0.0), "no help from the plant")
	var world := field._map._seed
	field._begin_night()
	check_equal(field._map._seed, world, "again is the same world")
	Memory.counted.clear()
	field._count_goal(&"giant_toad")
	check_equal(Goals._counts.get(&"giant_toad", 0), 0, "nothing of what is still ahead of you")
	field._killed = 50
	field._waves.seconds = 330.0
	field._boss_since = 300.0
	field._win_run()
	check(field._run_result.is_finished and Memory.gold == 100, "won")
	field._night_end._open()
	field._leave()
	check(DailyRun.now == null and field._place == Places.FIRST and field._is_in_camp, "back home")
	check(Memory.place == Places.FIRST and Memory.best == null, "and nothing else has changed")
	check_equal(Characters.current().id, Characters.FIRST, "it's you again")
	field.free()
	_end()


func test_the_rules() -> void:
	_begin()
	var field := await _open()
	for rule: DailyRun.Rule in DailyRun.rules:
		Daily.tried_day = _day_with(rule.id)
		field._begin_run()
		var build := field._level_up.build
		var usual := Health.START + int(Characters.current().boosts.get(&"health", 0))
		check_equal(field._health.most, maxi(70, usual / 2) if rule.id == DailyRun.GREEDY else usual, "the health with " + rule.id)
		check_near(build.boost(&"cloves"), 2.0 if rule.id == DailyRun.GREEDY else 1.0, 0.01, "the cloves with " + rule.id)
		check_near(field._pace(), 1.3 if rule.id == DailyRun.FAST else 1.0, 0.01, "the pace with " + rule.id)
		var slime := EnemyKind.find(field._horde_kinds, &"slime_blue")
		check_near(field._horde_kinds[slime].size, 2.0 if rule.id == DailyRun.GIANTS else 1.0, 0.01, "the size with " + rule.id)
		if rule.id == DailyRun.TWO_WEAPONS:
			build.choose(&"garlic_cloud")
			build.choose(&"pickaxe")
			while build.weapons().size() > 2:
				build._levels.erase(build.weapons()[-1].id)
			for turn: int in 30:
				for card: Build.Card in build.offer():
					check(build.level_of(card.id) > 0 or WeaponKind.find(WeaponKind.load_all(), card.id) == null, "no third weapon")
		field._leave()
	var slime := EnemyKind.find(field._horde_kinds, &"slime_blue")
	check_equal(field._horde_kinds[slime].health, EnemyKind.load_all()[slime].health, "small again")
	field.free()
	_end()
