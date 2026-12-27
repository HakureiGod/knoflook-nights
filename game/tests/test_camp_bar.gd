extends TestCase
## The bar at the bottom of the start screen.

const TRY := "user://test_camp_bar.cfg"


func _begin() -> void:
	Memory.file = TRY
	Memory.wipe()
	Goals.begin_night()


func _end() -> void:
	Memory.wipe()
	Memory.file = Memory.FILE
	Memory.load_all()
	Goals.begin_night()


func _open() -> TestField:
	var tree := Engine.get_main_loop() as SceneTree
	var field: TestField = load("res://features/menus/game.tscn").instantiate()
	tree.root.add_child(field)
	await tree.process_frame
	return field


func test_from_one_screen_to_the_next() -> void:
	_begin()
	var field := await _open()
	var bar := field._bar
	check(bar.visible and not bar.may_tap, "it waits for the sky")
	field._sky.free()
	field._go_to_camp()
	field._menu.set_deferred(&"size", Vector2(720.0, 1560.0))
	await (Engine.get_main_loop() as SceneTree).process_frame
	check(bar.may_tap, "now you can tap")
	bar.picked.emit(CampBar.GOALS)
	check(field._goals_screen.visible and bar.open == CampBar.GOALS, "the goals")
	check_near(field._goals_screen.get_global_rect().end.y, bar.get_global_rect().position.y, 1.0, "they end at the bar")
	bar.picked.emit(CampBar.PLANT)
	check(field._plant_screen.visible and not field._goals_screen.visible, "straight to the plant")
	check_equal(bar.open, CampBar.PLANT, "it shows which")
	bar.picked.emit(CampBar.PLANT)
	check(not field._plant_screen.visible and bar.open == &"", "tapping it again closes it")
	bar.picked.emit(CampBar.RECIPES)
	field._book_screen.close()
	check_equal(bar.open, &"", "closing it another way")
	field._menu.size.y = 1280.0
	bar.picked.emit(CampBar.GOALS)
	check(not bar.visible and field._goals_screen.offset_bottom == 0.0, "a short screen has no room for both")
	field._goals_screen.close()
	check(bar.visible, "but it comes back")
	check(field._settings_screen.get_index() > bar.get_index(), "the settings cover the bar")
	field._menu.close()
	check(not bar.may_tap, "not while you set out")
	field._menu._slide.custom_step(2.0)
	check(not bar.visible, "nor in the night")
	field._begin_night()
	field._pause()
	field._pause_screen.wants_recipes.emit()
	check_equal(field._book_screen.offset_bottom, 0.0, "the book is whole there")
	field.free()
	(Engine.get_main_loop() as SceneTree).paused = false
	_end()


func test_red_dots() -> void:
	_begin()
	var bar := CampBar.new()
	bar.refresh()
	for what: StringName in CampBar.NAMES:
		check(not bar._dots[what].visible, "nothing new: " + what)
	Memory.gold = 5000
	Memory.recipes.append(&"dragon_skillet")
	bar.refresh()
	check(bar._dots[CampBar.PLANT].visible, "something to buy")
	check(bar._dots[CampBar.RECIPES].visible, "a new recipe")
	bar.show_open(CampBar.PLANT)
	check(not bar._dots[CampBar.PLANT].visible, "not on what you look at")
	bar.free()
	_end()
