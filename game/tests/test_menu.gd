extends TestCase
## The camp where every night begins, and who comes by.

const TRY := "user://test_memory.cfg"


func test_people_are_remembered() -> void:
	Memory.file = TRY
	Memory.wipe()
	check(Memory.met.is_empty(), "nobody yet")
	Memory.remember(&"worker")
	Memory.remember(&"stranger")
	Memory.remember(&"worker")
	Memory.load_all()
	check_equal(Memory.met, [&"worker", &"stranger"] as Array[StringName], "each of them once")
	Memory.wipe()
	Memory.file = Memory.FILE
	Memory.load_all()


func test_only_friends_come_by() -> void:
	var camp := Camp.new()
	camp.build_up(Vector2(10.0, 10.0))
	for frame: int in 60 * 20:
		camp.show_camp(camp.start, 6.75, 1.0 / 60.0)
	check(camp._look == &"", "nobody met, nobody comes")
	camp.friends = [&"gone_from_the_game", &"worker"]
	var came := 0
	var rested := 0
	var before := &""
	for frame: int in 60 * 60:
		camp.show_camp(camp.start, 6.75, 1.0 / 60.0)
		if camp._look != before:
			before = camp._look
			came += int(before == &"worker")
		rested += int(is_equal_approx(absf(camp._x), Camp.STOP))
	check(came >= 2 and came <= 6, "a friend came %d times in a minute" % came)
	check(rested > came * 60, "and stood at the fire")
	camp.free()


func test_play_begins_the_night_in_the_same_world() -> void:
	var tree := Engine.get_main_loop() as SceneTree
	var field: TestField = load("res://features/menus/game.tscn").instantiate()
	tree.root.add_child(field)
	await tree.process_frame
	check(field._is_in_camp and field._waves == null and field._menu.visible, "the menu")
	field._pause()
	check(not tree.paused, "nothing to pause yet")
	field._menu.wants_to_play.emit()
	for frame: int in 60:
		field._process(1.0 / 60.0)
	check(field._waves != null and not field._is_in_camp and field._arsenal.visible, "the night began")
	check(field._hero.place.distance_to(field._camp.start) > 1.5, "and the garlic sets out by itself")
	field._steering.press(0, Vector2(300.0, 300.0))
	field._steering.drag(Vector2(400.0, 300.0))
	var x := field._hero.place.x
	for frame: int in 20:
		field._process(1.0 / 60.0)
	check(field._hero.place.x > x + 0.5, "until you steer")
	field._leave()
	check(field._is_in_camp and field._waves == null and field._horde.count == field._horde.standing, "back at the fire")
	field.free()


func test_the_sky_comes_down_once_and_a_tap_makes_it_hurry() -> void:
	var tree := Engine.get_main_loop() as SceneTree
	var game: TestField = load("res://features/menus/game.tscn").instantiate()
	tree.root.add_child(game)
	check(game._sky.is_warming() and game._menu._curtain.color.a == 1.0, "in the dark everything is drawn once")
	for frame: int in NightSky.WARM_FRAMES + 1:
		await tree.process_frame
	var sky := game._sky
	var waiting := game._layout._waiting.size()
	check(sky != null and sky.part() < 0.01, "it begins with the sky")
	check(game._camera.rotation.x > 0.0, "the camera really looks up")
	var play := game._menu._play
	check_equal(play.mouse_filter, Control.MOUSE_FILTER_IGNORE, "nothing to press yet")
	var tap := InputEventMouseButton.new()
	tap.pressed = true
	sky._gui_input(tap)
	for frame: int in 400:
		if game._sky == null:
			break
		await tree.process_frame
		check_equal(game._layout._waiting.size(), waiting, "no heavy work while the camera moves")
	check(game._sky == null, "it's over")
	check_equal(play.mouse_filter, Control.MOUSE_FILTER_STOP, "now you can play")
	check_equal(game._land.extra_above, TestField.CAMP_FURTHER, "and the world is no larger than needed")
	check_near(game._camera.rotation.x, -FieldCamera.TILT, 0.0001, "the camera looks at the fire as always")
	game._go_to_camp()
	check(game._sky == null and play.mouse_filter == Control.MOUSE_FILTER_STOP, "not again after a night")
	game.free()
