extends TestCase
## All your bosses in a row, and starting over from the settings.

const TRY := "user://test_boss_rush.cfg"

var _tests_before: bool


func _begin() -> void:
	_tests_before = Settings.tests
	Settings.tests = false
	Memory.file = TRY
	Memory.wipe()
	Goals.begin_night()


func _end() -> void:
	BossRush.stop()
	Memory.wipe()
	Memory.file = Memory.FILE
	Memory.load_all()
	Settings.tests = _tests_before
	Goals.begin_night()


func _open() -> TestField:
	var tree := Engine.get_main_loop() as SceneTree
	var field: TestField = load("res://features/menus/game.tscn").instantiate()
	tree.root.add_child(field)
	await tree.process_frame
	if field._sky != null:  # the mine has none
		field._sky.free()
	field._go_to_camp()
	return field


func test_who_comes() -> void:
	_begin()
	check(not BossRush.is_open(), "not before the first dawn")
	Memory.keep_goals({&"dawn": 1, &"treant": 2} as Dictionary[StringName, int], [&"dawn"] as Array[StringName], 0)
	check(BossRush.is_open(), "after it")
	check_equal(BossRush.known(), [&"treant", &"nightmare"] as Array[StringName], "only those you have beaten")
	BossRush.start()
	var waves := Waves.new(BossRush.now.waves_data(), EnemyKind.load_all())
	check(waves.errors.is_empty(), "the enemies are right")
	check(waves.bosses[1].health * EnemyKind.load_all()[waves.bosses[1].kind].health > waves.bosses[0].health * EnemyKind.load_all()[waves.bosses[0].kind].health, "each tougher")
	check(not waves.is_last_boss(waves.bosses[1].kind), "no dawn here")
	_end()


func test_times_and_petals() -> void:
	_begin()
	Memory.keep_goals({&"dawn": 1, &"treant": 2} as Dictionary[StringName, int], [&"dawn"] as Array[StringName], 0)
	BossRush.start()
	BossRush.now.beaten = 1
	check(not BossRush.now.finish(50.0, true).is_finished and Memory.petals == 0, "one isn't all")
	BossRush.now.beaten = 2
	var first := BossRush.now.finish(90.0, true)
	check(first.petals == 5 and BossRush.is_record(first), "the first time")
	var slower := BossRush.now.finish(95.0, true)
	check(slower.petals == 0 and not BossRush.is_record(slower) and slower.best == 90.0, "no petals again")
	BossRush.now.finish(10.0, false)
	Memory.load_all()
	check(BossRush.best_of(2) == 90.0 and Memory.petals == 5 and BossRush.has_paid(2), "kept, but not from a test")
	check(BossRush.best_of(3) == 0.0 and not BossRush.has_paid(3), "a new boss makes it another rush")
	_end()


func test_a_whole_rush() -> void:
	_begin()
	Memory.keep_goals({&"dawn": 1, &"treant": 1, &"gravekeeper": 1, &"giant_bat": 1, &"giant_toad": 1} as Dictionary[StringName, int], [&"dawn"] as Array[StringName], 0)
	var field := await _open()
	field._go_on_rush()
	field._begin_rush()
	check(field._place == BossRush.ARENA and not field._small_map.visible and not field._is_in_camp, "in the arena")
	check(field._layout.is_done() and not field._waves.is_hard, "nothing else is there")
	for number: int in 5:
		field._rush_wait = 0.0
		field._look_for_rush()
		check(field._level_up.is_busy(), "first the levels")
		field._level_up._to_choose = 0
		field._level_up._stop_show()
		field._rush_wait = 0.0
		field._look_for_rush()
		check_equal(field._kinds[field._boss_due].id, BossRush.order()[number], "then the boss")
		field._send_boss()
		field._level_up._stop_show()
		check(field._boss.find(field._horde) >= 0 and field._boss.most_health >= 600, "it's there")
		var at := field._boss.find(field._horde)
		check(field._map.can_walk(Vector2(field._horde.x[at], field._horde.z[at])), "on open ground")
		field._end_boss(field._hero.place)
		field._end_rush_boss()
		check_equal(BossRush.now.beaten if BossRush.now != null else -1, number + 1, "one more")
	check(field._rush_result.is_finished and Memory.petals == 5, "all of them")
	check_equal(field._level_up.build.level, 16, "three levels before each")
	field._night_end._open()
	field._leave()
	check(BossRush.now == null and field._place == Places.FIRST and Memory.place == Places.FIRST, "back home")
	check(Memory.best == null and field._small_map.visible, "it wasn't a night")
	field.free()
	(Engine.get_main_loop() as SceneTree).paused = false
	_end()


func test_delete_the_save() -> void:
	_begin()
	Memory.keep_goals({&"dawn": 1} as Dictionary[StringName, int], [&"dawn"] as Array[StringName], 500)
	Memory.keep_rush({"paid": 1}, 5)
	Memory.go_to(Places.MINE)
	var field := await _open()
	field._menu.wants_settings.emit()
	var ask: Button = field._settings_screen._list.get_children().filter(func(one: Node) -> bool: return one is Button and one.text == "Delete save")[0]
	field._settings_screen._open_since = -9999
	ask.pressed.emit()
	check(field._settings_screen.visible and Memory.gold == 500, "first it asks")
	field._settings_screen._open_since = -9999
	var sure: Button = field._settings_screen._list.get_children().filter(func(one: Node) -> bool: return one is Button)[1]
	sure.pressed.emit()
	check(Memory.gold == 0 and Memory.petals == 0 and Memory.reached.is_empty() and Memory.is_new and Memory.rush.is_empty(), "all gone")
	check(field._place == Places.FIRST and field._is_in_camp and field._sky != null, "at the first fire, from the sky")
	check(not field._settings_screen.visible, "the settings are closed")
	Memory.load_all()
	check(Memory.gold == 0 and not FileAccess.file_exists(TRY + Memory.SPARE) or Memory.gold == 0, "also after closing the app")
	field._begin_night()
	field._pause_screen.wants_settings.emit()
	check(field._settings_screen._list.get_children().filter(func(one: Node) -> bool: return one is Button and one.text == "Delete save").is_empty(), "not in a night")
	field.free()
	_end()
