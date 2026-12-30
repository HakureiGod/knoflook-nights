extends TestCase
## Who can play, and what makes each of them different.

const TRY := "user://test_crew.cfg"


func _begin(gold: int) -> void:
	Memory.file = TRY
	Memory.wipe()
	Memory.add_gold(gold)
	Characters.tried = &""
	Goals.begin_night()


func _end() -> void:
	Characters.tried = &""
	Memory.wipe()
	Memory.file = Memory.FILE
	Memory.load_all()
	Goals.begin_night()


func test_everybody_is_whole() -> void:
	var weapons := WeaponKind.load_all()
	for one: Characters.Character in Characters.all:
		check(ResourceLoader.exists(ShopScreen.ART + one.picture + ".png"), "%s has a picture" % one.id)
		if one.is_coming:
			continue
		check(WeaponKind.find(weapons, one.weapon) != null, "%s has a weapon" % one.id)
		check(one.id == Characters.FIRST or Goals.all.any(func(goal: Goals.Goal) -> bool: return goal.character == one.id),
			"%s has a goal" % one.id)
	for goal: Goals.Goal in Goals.all:
		check(goal.character == &"" or Characters.find(goal.character) != null, "%s is in the list" % goal.character)


func test_a_goal_then_gold_then_play() -> void:
	_begin(150)
	var miner := Characters.find(&"miner")
	check(not Characters.buy(miner), "not before the goal")
	Goals.count(&"saved", 3)
	check(Characters.has_come(miner) and Characters.buy(miner), "then for gold")
	check_equal(Memory.gold, 50, "paid once")
	check(not Characters.buy(miner), "not twice")
	Characters.choose(miner)
	Characters.choose(Characters.find(&"cook"))
	Memory.load_all()
	check(Characters.current() == miner, "still the Miner, who doesn't have the Cook")
	check_equal(Memory.gold, 50, "and the gold is right")
	Memory.remember_night(Night.from({"seconds": 300.0}), &"kid")
	Memory.remember_night(Night.from({"seconds": 200.0}), &"miner")
	Memory.load_all()
	check_near(Memory.best.seconds, 300.0, 0.01, "the best of all")
	check_near(Memory.bests[&"miner"].seconds, 200.0, 0.01, "and of each")
	_end()


func test_the_fishing_line_comes_later() -> void:
	var build := Build.new(3, &"pickaxe")
	check(build.level_of(&"garlic_cloud") == 0 and build.level_of(&"pickaxe") == 1, "another start")
	build.locked = [&"fishing_line"] as Array[StringName]
	var ids := build._possible().map(func(card: Build.Card) -> StringName: return card.id)
	check(&"garlic_cloud" in ids and &"fishing_line" not in ids, "the locked one doesn't come")
	build.choose(&"fishing_line")
	ids = build._possible().map(func(card: Build.Card) -> StringName: return card.id)
	check(&"fishing_line" in ids, "but goes on when you have it")


func test_a_pickaxe_flies_on() -> void:
	for more: int in [0, 1]:
		var map := GroundMap.from_file("res://data/places/greenwood.json")
		var horde := Horde.new(EnemyKind.load_all(), map, 1)
		var hero := Vector2(map.start) + Vector2(0.5, 0.5)
		for number: int in 3:
			horde.add(0, 1000, hero, Vector2.ZERO)
			horde.x[number] = hero.x + 3.0 + 2.0 * number
			horde.z[number] = hero.y
			horde.old_x[number] = horde.x[number]
			horde.old_z[number] = horde.z[number]
		var build := Build.new(1, &"pickaxe")
		build.lasting = {&"pierce": more}
		var axe := ThrownWeapon.new()
		axe.use(build.weapon(&"pickaxe"))
		for tick: int in 32:
			axe.tick(horde, hero)
		var hit := range(3).filter(func(number: int) -> bool: return horde.health[number] < 1000).size()
		check_equal(hit, 1 + more, "with %d more" % more)
		axe.free()


func test_changing_places_at_the_fire() -> void:
	_begin(500)
	Goals.count(&"opened", 10)
	var tree := Engine.get_main_loop() as SceneTree
	var field: TestField = load("res://features/menus/game.tscn").instantiate()
	tree.root.add_child(field)
	await tree.process_frame
	field._bar.picked.emit(CampBar.HEROES)
	var screen := field._characters_screen
	check(screen.visible, "the bar opens the list")
	screen._shown = Characters.find(&"cook")
	screen._buy()
	screen._choose()
	check(not screen.visible and field._hero._look == &"cook", "the Cook sits down")
	check_equal(field._level_up.build.level_of(&"frying_pan"), 2, "with a good pan")
	check_equal(field._level_up.build.level_of(&"garlic_cloud"), 0, "and no cloud")
	check(&"fishing_line" in field._level_up.build.locked, "the Fishing Line waits")
	field._begin_night()
	field._health.left = 5
	field._finds.drop(Finds.FOOD, field._hero.place)
	for tick: int in 40:
		field._look_for_finds()
	check_equal(field._health.left, 5 + mini(95, Finds.FOOD_HEALS * 2), "food counts double")
	field._count_goal(&"evolved")
	check(&"fishing_line" not in field._level_up.build.locked, "the goal opens it at once")
	check(not field._is_test_night, "a real night")
	Characters.try_out(Characters.find(&"angler"))
	field._begin_night()
	check(field._is_test_night and field._hero._look == &"angler", "trying somebody is a test night")
	field.free()
	tree.paused = false
	_end()


func test_the_knight() -> void:
	_begin(600)
	var knight := Characters.find(&"knight")
	check(not Characters.has_come(knight), "not yet")
	Goals.count(&"found_shield")
	check(Characters.buy(knight) and Memory.gold == 100, "whoever finds the Shield can buy the Knight")
	Characters.choose(knight)
	var tree := Engine.get_main_loop() as SceneTree
	var field: TestField = load("res://features/menus/game.tscn").instantiate()
	tree.root.add_child(field)
	await tree.process_frame
	field._begin_night()
	var build := field._level_up.build
	check_equal([build.level_of(&"sword"), build.level_of(&"shield"), build.weapons().size()], [1, 1, 2], "two weapons at once")
	check_near(build.boost(&"harm"), 0.85, 0.001, "hits hurt less")
	check_near(field._hero.speed, Hero.SPEED * 0.9, 0.001, "but the armour is heavy")
	var steps := [0]
	field._hero.stepped.connect(func() -> void: steps[0] += 1)
	for frame: int in 120:
		field._hero.walk(Vector2.LEFT, 1.0 / 60.0)
	check(steps[0] in [3, 4, 5], "you hear every hop: %d" % steps[0])
	field._hero.become(&"kid")
	steps[0] = 0
	for frame: int in 120:
		field._hero.walk(Vector2.LEFT, 1.0 / 60.0)
	check_equal(steps[0], 0, "the others are quiet")
	field.free()
	tree.paused = false
	_end()


func test_fast_forward() -> void:
	var tree := Engine.get_main_loop() as SceneTree
	var field: TestField = load("res://features/menus/game.tscn").instantiate()
	tree.root.add_child(field)
	await tree.process_frame
	field._begin_night()
	var went: Array[float] = []
	for turn: int in 2:
		var before := field._waves.seconds
		for frame: int in 60:
			field._process(1.0 / 60.0)
		went.append(field._waves.seconds - before)
		field._fast_button.pressed.emit()
	check_near(went[1], went[0] * 2.0, 0.1, "twice as fast")
	check_near(field._pace(), 1.0, 0.01, "and back")
	field._fast_button.pressed.emit()
	field._level_up.gather(ceili(field._level_up.build.needed()))
	check_near(field._pace(), 1.0, 0.01, "not during a level-up")
	field.free()
	tree.paused = false
	Engine.time_scale = 1.0


func test_only_who_came_strolls_round_the_fire() -> void:
	_begin(0)
	var crowd := CrowdView.new()
	crowd.show_crowd(0.1)
	check(crowd.strollers.is_empty(), "nobody in the beginning")
	Goals.count(&"saved", 3)
	Goals.count(&"opened", 10)
	Goals.count(&"evolved")
	crowd.show_crowd(0.0)
	check_equal(crowd.strollers.size(), 3, "three came, and nobody who is still coming")
	var went: Array[float] = [0.0, 0.0, 0.0]
	var closest := INF
	var beside := INF
	for frame: int in 60 * 120:
		var before := crowd.strollers.map(func(one: CrowdView.Stroller) -> Vector2: return one.place)
		crowd.show_crowd(1.0 / 60.0)
		for number: int in 3:
			var place := crowd.strollers[number].place
			went[number] += place.distance_to(before[number])
			if place == before[number]:
				beside = minf(beside, absf(place.x))
			for thing: Vector2 in CrowdView.IN_THE_WAY:
				closest = minf(closest, place.distance_to(thing))
	check(went.min() > 1.5, "everybody walks: %s" % str(went))
	check(beside >= CrowdView.BESIDE, "nobody stops behind the hero: %.2f" % beside)
	check(closest > 1.0, "never through the fire: %.2f" % closest)
	crowd.free()
	_end()
