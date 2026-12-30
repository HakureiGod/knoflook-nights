extends TestCase
## The village: a place without nights.

const TRY := "user://test_village.cfg"
const FILE := "res://data/places/village.json"

var _tests_before: bool


func _open_game() -> TestField:
	_tests_before = Settings.tests
	Settings.tests = false
	Memory.file = TRY
	Memory.wipe()
	Memory.is_new = false
	Daily.tried_day = 20000
	var tree := Engine.get_main_loop() as SceneTree
	var field: TestField = load("res://features/menus/game.tscn").instantiate()
	tree.root.add_child(field)
	field._sky.free()
	field._menu.open()
	field._menu.show_place(field._place)
	return field


func _close(field: TestField) -> void:
	field.free()
	Daily.tried_day = 0
	Memory.wipe()
	Memory.file = Memory.FILE
	Memory.place = Places.FIRST
	Memory.load_all()
	Settings.tests = _tests_before


func _fly(field: TestField, step: int) -> void:
	field._fly(step)
	for frame: int in 1200:
		if field._journey == null:
			return
		field._process(1.0 / 60.0)
		field._journey._process(1.0 / 60.0)


func _wait(field: TestField, seconds: float) -> void:
	for frame: int in int(seconds * 60.0):
		field._process(1.0 / 60.0)


func test_no_nights_there() -> void:
	check(Places.village not in Places.all, "no list, run or prize is about it")
	check_equal(Places.find(Places.VILLAGE), Places.village, "but it is a place")
	check_equal(Places.beside(Places.FIRST, -1), Places.village, "left of Greenwood")
	check_equal(Places.beside(Places.VILLAGE, 1).id, Places.FIRST, "and back")
	check(Places.beside(Places.VILLAGE, -1) == null, "the last one on that side")


func test_always_the_same() -> void:
	var map := GroundMap.from_file(FILE) as WorldMap
	check(map.errors.is_empty(), "a good recipe")
	var before := ""
	for luck: int in [3, 99]:
		map.begin(luck)
		var now := ""
		for row: int in range(-26, 27):
			for column: int in range(-26, 27):
				now += map.ground_at(column, row) + map.thing_at(column, row)
		check(before == "" or now == before, "whatever the luck")
		before = now
	check(before.contains(GroundMap.WATER), "a pond")


func test_you_can_get_everywhere() -> void:
	var map := GroundMap.from_file(FILE) as WorldMap
	var seen: Dictionary[Vector2i, bool] = {map.start: true}
	var next: Array[Vector2i] = [map.start]
	while not next.is_empty():
		var at: Vector2i = next.pop_back()
		for way: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
			if not seen.has(at + way) and map.can_walk(Vector2(at + way) + Vector2(0.5, 0.5)):
				seen[at + way] = true
				next.append(at + way)
	check(seen.size() > 900 and seen.size() < 2600, "a village with an end: %d squares" % seen.size())
	for stop: Vector3 in map.stops():
		check(seen.has(Vector2i(Vector2(stop.x, stop.y).floor())), "somebody can stand at %s" % stop)
	for one: WorldMap.Built in map.built:
		check(not map.can_walk(one.foot - Vector2(0.0, 0.5)), "you can't walk through the %s" % one.picture)
		check(not map.is_water(one.area.position.x, one.area.position.y), "nor does it stand in the water")


func test_nobody_stays_or_gets_stuck() -> void:
	var map := GroundMap.from_file(FILE) as WorldMap
	var people := Villagers.new()
	people.use(map)
	for who: Characters.Character in Characters.all:
		if not people.all.any(func(one: Villagers.Villager) -> bool: return one.who == who):
			people._come(who)
	var walked: Array[float] = []
	walked.resize(people.all.size())
	walked.fill(0.0)
	for frame: int in 60 * 60 * 2:
		for number: int in people.all.size():
			var before := people.all[number].place
			people._live(people.all[number], Vector2.INF, 1.0 / 60.0)
			walked[number] += before.distance_to(people.all[number].place)
			if frame % 10 == 0 and map.nearest_walkable(people.all[number].place).distance_to(people.all[number].place) > 0.6:
				check(false, "somebody walks through something at %s" % people.all[number].place)
	check(walked.min() > 5.0, "everybody walks: %s" % [walked])
	var one := people.all[0]
	one.goal = one.place + Vector2(0.5, 0.0)
	var place := one.place
	people._live(one, place + Vector2(-1.0, 0.0), 0.1)
	check(one.place == place and not one.looks_right, "they stop for you, and look at you")
	people.free()


func test_a_visit() -> void:
	var field := _open_game()
	await field.get_tree().process_frame
	check(not field._village_view.visible and not field._villagers.visible, "no village in the forest")
	check(field._menu._arrows[-1].has_news, "it's new")
	_fly(field, -1)
	check_equal(field._place, Places.VILLAGE, "in the village")
	check_equal(Memory.place, Places.FIRST, "the game still opens where you play")
	check(not Places.is_news(Places.VILLAGE), "no longer new")
	check(field._village_view.visible and field._villagers.all.size() >= 1, "the Merchant is always there")
	check_equal(field._menu._play.text, "Visit", "a visit")
	check(not field._menu._trophy.visible and not field._menu._hard.visible and field._menu._next_goal.disabled, "nothing about nights")
	check(not field._camp.is_lit and not field._crowd_view.visible, "only the big fire")
	field._set_out()
	_wait(field, 2.5)
	check(field._is_visiting and not field._is_in_camp and field._visit_bar.visible, "walking around")
	check(field._waves == null and field._horde.count == 0, "no enemies")
	check(not field.get_node("Margin").visible and not field._arsenal.visible and not field._pointers.visible, "nothing of a night on the screen")
	check(field._hero.place.distance_to(Vector2(0.5, 0.5)) > 2.0, "away from the stump")
	check_equal(Memory.petals, 1, "a petal")
	field._pause()
	field.notification(Node.NOTIFICATION_APPLICATION_PAUSED)
	check(not field.get_tree().paused, "nothing to pause")
	field.notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST)
	check(field._is_in_camp and not field._is_visiting and not field._visit_bar.visible and field._menu.visible, "the back button goes to the menu")
	check(field._hero.place == Vector2(0.5, 0.5), "on the stump again")
	field._menu._slide.custom_step(2.0)
	field._set_out()
	_wait(field, 1.0)
	check(field._is_visiting and Memory.petals == 1, "one petal a day")
	field._end_visit()
	field._menu._slide.custom_step(2.0)
	Daily.tried_day += 1
	field._set_out()
	_wait(field, 1.0)
	check_equal(Memory.petals, 2, "and tomorrow another")
	field._end_visit()
	field._menu._slide.custom_step(2.0)
	_fly(field, 1)
	check(field._place == Places.FIRST and not field._village_view.visible and field._villagers.all.is_empty(), "back in Greenwood")
	check_equal(field._menu._play.text, "Play", "to play")
	field._set_out()
	_wait(field, 1.0)
	check(field._waves != null and field.get_node("Margin").visible and field._arsenal.visible and not field._is_visiting, "a night like always")
	check(Memory.best == null, "and nothing was counted")
	_close(field)


func test_a_run_from_the_village() -> void:
	var field := _open_game()
	await field.get_tree().process_frame
	_fly(field, -1)
	field._begin_run()
	check(field._place != Places.VILLAGE and field._waves != null and not field._village_view.visible, "the daily run")
	field._leave()
	check(field._place == Places.VILLAGE and field._village_view.visible and field._is_in_camp, "and back in the village")
	_close(field)
