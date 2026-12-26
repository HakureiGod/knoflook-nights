extends TestCase
## Flying from fire to fire, and what you find there.

const TRY := "user://test_travel.cfg"

var _tests_before: bool


func _open_game(has_seen_dawn: bool) -> TestField:
	_tests_before = Settings.tests
	Settings.tests = false
	Memory.file = TRY
	Memory.wipe()
	if has_seen_dawn:
		Memory.keep_goals({&"dawn": 1} as Dictionary[StringName, int], [&"dawn"] as Array[StringName], 0)
	return _again()


func _again() -> TestField:
	var tree := Engine.get_main_loop() as SceneTree
	var field: TestField = load("res://features/menus/game.tscn").instantiate()
	tree.root.add_child(field)
	if field._sky != null:
		field._sky.free()
		field._menu.open()
		field._menu.show_place(field._place)
	return field


func _close(field: TestField) -> void:
	field.free()
	Memory.wipe()
	Memory.file = Memory.FILE
	Memory.place = Places.FIRST
	Memory.load_all()
	Settings.tests = _tests_before


## Until it has landed, at 60 frames a second.
func _fly(field: TestField) -> int:
	var frames := 0
	while field._journey != null and frames < 1200:
		field._process(1.0 / 60.0)
		field._journey._process(1.0 / 60.0)
		frames += 1
	return frames


func test_to_the_mine_and_back() -> void:
	var field := _open_game(true)
	await field.get_tree().process_frame
	check(Places.is_news(Places.MINE) and field._menu._arrows[1].has_news, "the mine is new")
	check(field._menu._arrows[1].visible and not field._menu._arrows[-1].visible, "there is only something to the right")
	field._fly(-1)
	check(field._journey == null, "nothing to the left")
	field._fly(1)
	check(field._journey != null and field._gate.visible, "to the gate in the mountain")
	field._set_out()
	check(field._hop_left == 0.0, "no playing on the way")
	check(_fly(field) < 1200, "it arrives")
	check(field._place == Places.MINE and field._map.is_underground() and not field._gate.visible, "in the mine")
	check_equal(Memory.place, Places.MINE, "and that is kept")
	check(not Places.is_news(Places.MINE), "no longer new")
	check_equal(field._clouds.part, 0.0, "nothing hides it")
	check_equal(field._menu._name.text, "The Old Mine", "its name")
	check(field._land.block_count() > 3, "the land is there")
	field._fly(1)
	_fly(field)
	check(field._place == Places.MARSH and field._clouds.part == Clouds.LOCKED, "the marsh is still closed")
	check(field._map.has_shallows() and not field._map.is_underground(), "but it's there")
	field._fly(1)
	check(field._journey == null, "nothing further on yet")
	field._fly(-1)
	_fly(field)
	check(field._place == Places.MINE, "back in the mine")
	field._fly(-1)
	_fly(field)
	check(field._place == Places.FIRST and not field._map.is_underground(), "and back")
	check(field._camera.rotation.x < -0.8, "the camera looks down again")
	_close(field)


func test_you_play_where_you_are() -> void:
	var field := _open_game(true)
	await field.get_tree().process_frame
	field._fly(1)
	_fly(field)
	field._set_out()
	for frame: int in 60:
		field._process(1.0 / 60.0)
	check(field._waves != null and field._map.is_underground() and not field._is_test_night, "a real night in the mine")
	check(field._grove == null and field._land.extra_above == 0.0, "without trees")
	field._waves.seconds = 200.0
	field._end_night(NightEnd.STOPPED, 0.0)
	check(Memory.best == null and Memory.best_in(Places.MINE) != null, "each place has its own best night")
	field._leave()
	check(field._is_in_camp and field._place == Places.MINE, "you come back to its fire")
	field.free()
	Memory.load_all()
	check_near(Memory.best_in(Places.MINE).seconds, 200.0, 0.1, "the best night is kept")
	field = _again()
	await field.get_tree().process_frame
	check(field._place == Places.MINE and field._sky == null, "and the game opens there")
	_close(field)


func test_a_locked_place_can_only_be_seen() -> void:
	var field := _open_game(false)
	await field.get_tree().process_frame
	check(not field._menu._arrows[1].has_news, "nothing new")
	field._fly(1)
	_fly(field)
	check(field._place == Places.MINE and field._clouds.part == Clouds.LOCKED, "it stays dark")
	check(not field._menu._play.visible and field._menu._lock.visible, "it says what you need")
	check(not field._camp.is_lit and not field._plant_view.visible, "nobody has made a fire")
	field._set_out()
	check(field._hop_left == 0.0, "no playing")
	field.free()
	field = _again()
	await field.get_tree().process_frame
	check_equal(field._place, Places.FIRST, "the game opens where you can play")
	_close(field)


func test_a_swipe_is_not_a_tap() -> void:
	var field := _open_game(true)
	await field.get_tree().process_frame
	var menu := field._menu
	menu._place(0.0)
	var ways: Array[int] = []
	menu.wants_to_travel.disconnect(field._fly)
	menu.wants_to_travel.connect(func(step: int) -> void: ways.append(step))
	for way: Vector2 in [Vector2(-90.0, 10.0), Vector2(90.0, -10.0), Vector2(-90.0, 90.0), Vector2(-40.0, 0.0)]:
		var touch := InputEventScreenTouch.new()
		touch.pressed = true
		touch.position = Vector2(360.0, 900.0)
		menu._input(touch)
		var drag := InputEventScreenDrag.new()
		for part: float in [0.5, 1.0]:
			drag.position = touch.position + way * part
			menu._input(drag)
		touch.pressed = false
		menu._input(touch)
	check_equal(ways, [1, -1] as Array[int], "to the left is on, to the right is back; not down, not a little")
	_close(field)


func test_out_of_the_mine_through_a_tunnel() -> void:
	var field := _open_game(true)
	await field.get_tree().process_frame
	field._fly(1)
	check(field._gate.visible, "into the rock")
	while field._journey.stage == Journey.LEAVES:
		field._journey._process(1.0 / 60.0)
	check(field._journey._tunnel == null, "that way is only dark")
	_fly(field)
	for step: int in [1, -1]:
		field._fly(step)
		check(field._gate.visible, "an opening in the rock")
		while field._journey.stage == Journey.LEAVES:
			field._journey._process(1.0 / 60.0)
		var tunnel: Tunnel = field._journey._tunnel
		check(tunnel != null and tunnel.visible and tunnel.is_inside_tree(), "and a tunnel behind it")
		check(not field._gate.visible, "the opening is behind you")
		for frame: int in 300:
			field._journey._process(1.0 / 60.0)
		check(not tunnel.is_out, "it goes on until the world outside is ready")
		if step == 1:
			field._process(1.0 / 60.0)
			check(field._mist._veil > 0.9, "everything out there is in the fog")
		check(_fly(field) < 1200, "then you come out")
		await field.get_tree().process_frame
		check(not is_instance_valid(tunnel), "and the tunnel is gone")
		if step == 1:
			check(field._place == Places.MARSH, "in the marsh")
			field._fly(-1)
			check(field._gate.visible, "and back into the rock")
			_fly(field)
	check_equal(field._place, Places.FIRST, "or in Greenwood")
	_close(field)


func test_the_curtain_never_stays() -> void:
	var field := _open_game(true)
	await field.get_tree().process_frame
	check(field._menu._curtain.color.a > 0.5, "it has just opened")
	field._fly(1)
	field._menu._slide.custom_step(1.0)
	check_equal(field._menu._curtain.color.a, 0.0, "gone")
	_close(field)
