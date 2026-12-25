extends TestCase
## The Lost Miner, the ghost from the mine whose id is flint, and what the mine pays.

const TRY := "user://test_flint.cfg"


func _open_mine() -> TestField:
	Memory.file = TRY
	Memory.wipe()
	Characters.tried = &""
	Memory.keep_goals({&"dawn": 1} as Dictionary[StringName, int], [&"dawn"] as Array[StringName], 0)
	Memory.go_to(Places.MINE)
	var tree := Engine.get_main_loop() as SceneTree
	var field: TestField = load("res://features/menus/game.tscn").instantiate()
	tree.root.add_child(field)
	await tree.process_frame
	return field


func _close(field: TestField) -> void:
	field.get_tree().paused = false
	field.free()
	Characters.tried = &""
	Memory.wipe()
	Memory.file = Memory.FILE
	Memory.place = Places.FIRST
	Memory.load_all()
	Goals.begin_night()


func test_beating_echowing_brings_flint_for_free() -> void:
	var field: TestField = await _open_mine()
	var flint := Characters.find(&"flint")
	field._begin_night()
	check(not Characters.has(flint), "not yet")
	field._count_goal(&"giant_bat")
	check(Characters.has(flint), "then for nothing")
	Characters.choose(flint)
	field._begin_night()
	check_equal(field._level_up.build.level_of(&"lantern"), 1, "with a Lantern")
	check(&"lantern" in field._level_up.build.locked, "but the one in the mine is still to be found")
	check(field._hidden.weapon != null and field._hidden.weapon.id == &"lantern", "and lies there")
	field._take_weapon(&"lantern")
	check_equal(field._level_up.build.level_of(&"lantern"), 2, "which makes it better")
	check(Goals.has_id(&"lantern"), "and is a goal")
	_close(field)


func test_flints_light_is_faster_and_longer() -> void:
	var flint := Characters.find(&"flint")
	for id: StringName in [&"lantern", &"lighthouse"]:
		var build := Build.new(1, id)
		var normal := build.weapon(id)
		build.lasting = flint.boosts
		check_near(build.weapon(id).turn_seconds, normal.turn_seconds / 1.3, 0.01, "%s turns faster" % id)
		check_near(build.weapon(id).reach, normal.reach * 1.2, 0.01, "%s reaches further" % id)
	var other := Build.new(1, &"frying_pan")
	var before := other.weapon(&"frying_pan").reach
	other.lasting = flint.boosts
	check_near(other.weapon(&"frying_pan").reach, before, 0.001, "nothing else does")


func test_only_a_ghost_hovers() -> void:
	for one: Characters.Character in Characters.all:
		var heights := range(30).map(func(tenth: int) -> float: return one.hover(tenth / 10.0))
		if one.id == &"flint":
			var pictures := Hero.pictures_of(one)
			check_equal(pictures.size(), 8, "four pictures, both ways")
			for tenth: int in 20:
				for is_left: bool in [true, false]:
					check(pictures.has(Hero.picture_of(one, is_left, tenth > 9, tenth / 10.0)), "each is there")
			check(heights.min() > 0.02 and heights.max() - heights.min() > 0.1, "up and down, never in the ground")
		else:
			check(heights.max() == 0.0, "%s stands" % one.id)


func test_the_mine_pays_more() -> void:
	var field: TestField = await _open_mine()
	field._begin_night()
	check_near(field._level_up.build.gold_part, 1.25, 0.001, "a quarter more")
	Memory.switch_hard()
	field._begin_night()
	check_near(field._level_up.build.gold_part, 1.25 * TestField.HARD_GOLD, 0.001, "on top of a hard night")
	check(field._menu._pays.text == "Pays 25% more", "the menu says so")
	field._menu.show_place(Places.FIRST)
	check(field._menu._pays.text == "", "not in the forest")
	_close(field)


func test_carts_count_whom_they_hit() -> void:
	var field: TestField = await _open_mine()
	field._begin_night()
	field._carts.ran_over.emit(24)
	check(not Goals.has_id(&"carts"), "24 is not enough")
	field._carts.ran_over.emit(1)
	check(Goals.has_id(&"carts"), "25 is")
	field._horde.clear()
	var at := field._hero.place
	for number: int in 3:
		field._horde.add_at(0, 1000, at + Vector2(0.2 * number, 0.0), Vector2.ZERO)
	check_equal(field._horde.run_over(at, Vector2.RIGHT, Vector2(1.1, 0.75), 5, 0.25, 1.0, at), 3, "three at once")
	check_equal(field._horde.run_over(at, Vector2.RIGHT, Vector2(1.1, 0.75), 5, 0.25, 1.0, at), 0, "each once by a cart")
	_close(field)
