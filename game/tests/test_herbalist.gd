extends TestCase
## The Herbalist, who heals slowly, and the goals of the Misty Marsh.

const TRY := "user://test_herbalist.cfg"


func _open_marsh() -> TestField:
	Memory.file = TRY
	Memory.wipe()
	Characters.tried = &""
	Memory.keep_goals({&"dawn": 1, &"dawn_mine": 1} as Dictionary[StringName, int], [&"dawn", &"dawn_mine"] as Array[StringName], 0)
	Memory.go_to(Places.MARSH)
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


func test_health_that_mends() -> void:
	var health := Health.new(100)
	health.mending = 0.25
	health.left = 50
	for tick: int in 30 * 40 + 1:
		health.tick()
	check_equal(health.left, 60, "ten in forty seconds")
	health.left = 99
	for tick: int in 30 * 60:
		health.tick()
	check_equal(health.left, 100, "never too much")
	health.left = 0
	for tick: int in 30 * 60:
		health.tick()
	check_equal(health.left, 0, "the fallen stay down")
	var normal := Health.new(100)
	normal.left = 50
	for tick: int in 30 * 60:
		normal.tick()
	check_equal(normal.left, 50, "nobody else mends")


func test_beating_the_toad_brings_the_herbalist() -> void:
	var field: TestField = await _open_marsh()
	var herbalist := Characters.find(&"herbalist")
	field._begin_night()
	check_equal(field._health.most, Health.START, "the kid has all the health")
	check(not Characters.has(herbalist), "not yet")
	field._count_goal(&"giant_toad")
	check(Characters.has(herbalist), "then for nothing")
	Characters.choose(herbalist)
	field._begin_night()
	check_equal(field._level_up.build.level_of(&"potion"), 1, "with a Potion")
	check(field._hidden.weapon != null and field._hidden.weapon.id == &"potion", "the one in the marsh is still to be found")
	check_equal(field._health.most, Health.START - 40, "less health")
	check_near(field._health.mending, 0.25, 0.001, "that comes back")
	field._health.left = 30
	for tick: int in 130:
		field._health.tick()
	check_equal(field._health.left, 31, "one in four seconds")
	_close(field)


func test_the_goals_of_the_marsh() -> void:
	var field: TestField = await _open_marsh()
	field._begin_night()
	field._end_wisp(field._hero.place, true)
	check(not Goals.has_id(&"wisp"), "a violet one is no treasure")
	field._end_wisp(field._hero.place, false)
	check(Goals.has_id(&"wisp"), "a golden one is")
	field._take_weapon(&"potion")
	check(Goals.has_id(&"potion"), "the Potion")
	field._find_recipe(WeaponKind.find(WeaponKind.load_all(), &"witchs_cauldron"))
	check(Goals.has_id(&"cauldron"), "the Cauldron")
	field._count_goal(StringName("dawn_" + Places.MARSH))
	check(Goals.has_id(&"dawn_marsh"), "and dawn")
	for goal: Goals.Goal in Goals.all:
		check(ResourceLoader.exists("res://assets/art/" + goal.icon + ".png"), "%s has a picture" % goal.id)
	_close(field)
