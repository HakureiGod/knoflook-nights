extends TestCase
## The garlic plant: upgrades that stay.

const TRY := "user://test_plant.cfg"


func _begin(gold: int) -> void:
	Memory.file = TRY
	Memory.wipe()
	Memory.add_gold(gold)


func _end() -> void:
	Memory.wipe()
	Memory.file = Memory.FILE
	Memory.load_all()


func test_buying_goes_from_the_bottom_up() -> void:
	_begin(100)
	var path := Plant.paths[0]
	check(not Plant.can_buy(path.upgrades[1]), "not the second one first")
	check(not Plant.buy(path.upgrades[1]), "and it isn't sold")
	check(Plant.buy(path.upgrades[0]), "the first one")
	check(not Plant.buy(path.upgrades[0]), "only once")
	check_equal(Memory.gold, 100 - path.upgrades[0].price, "paid")
	Memory.load_all()
	check(Plant.has(path.upgrades[0].id) and Plant.size() == 1, "still there the next time")
	check_equal(Memory.gold, 100 - path.upgrades[0].price, "and so is the gold")
	_end()


func test_too_little_gold() -> void:
	_begin(3)
	check(not Plant.can_buy_something(), "nothing for 3 gold")
	check(not Plant.buy(Plant.paths[0].upgrades[0]), "not sold")
	check_equal(Memory.gold, 3, "nothing paid")
	_end()


func test_all_gold_comes_back() -> void:
	_begin(5000)
	for path: Plant.Path in Plant.paths:
		for upgrade: Plant.Upgrade in path.upgrades:
			check(Plant.buy(upgrade), upgrade.name)
	check_equal(Plant.size(), Plant.ids().size(), "everything")
	check(not Plant.can_buy_something(), "nothing left")
	Plant.take_back()
	Memory.load_all()
	check_equal(Memory.gold, 5000, "every coin")
	check_equal(Plant.size(), 0, "a sprout again")
	check(Plant.gifts().is_empty(), "it gives nothing")
	_end()


func test_upgrades_that_left_the_game_give_their_gold_back() -> void:
	_begin(10)
	Memory.keep_plant({&"gone": 40, &"damage_1": 7} as Dictionary[StringName, int], 10)
	Memory.load_all()
	check_equal(Memory.gold, 50, "the price of the one that is gone")
	check_equal(Plant.spent_gold(), 7, "the other counts for what you paid then")
	Memory.add_gold(0)
	Memory.load_all()
	check_equal(Memory.gold, 50, "only once")
	_end()


func test_every_upgrade_does_something() -> void:
	var seen: Array[StringName] = []
	for path: Plant.Path in Plant.paths:
		for upgrade: Plant.Upgrade in path.upgrades:
			check(upgrade.id not in seen, "one of a kind: %s" % upgrade.id)
			seen.append(upgrade.id)
			check(upgrade.boosts in [&"damage", &"pace", &"reach", &"health", &"walking", &"level_heal", &"pickup", &"gold"], "known: %s" % upgrade.boosts)
			check(ResourceLoader.exists("res://assets/art/" + upgrade.icon + ".png"), "has a picture: %s" % upgrade.icon)
			check(upgrade.price > 0 and upgrade.part > 0.0, "price and part")


func test_small_boosts_are_not_lost_in_rounding() -> void:
	var build := Build.new(1)
	build.lasting = {&"gold": 0.1, &"damage": 0.05}
	for coin: int in 100:
		build.earn(1)
	check_equal(build.gold, 110, "10% more of single coins")
	var cloud := build.weapon(Build.START_WEAPON)
	check_near(cloud.damage + cloud.damage_rest, 5.25, 0.001, "5% more of 5")
	check_near(Build.new(1).weapon(Build.START_WEAPON).damage_rest, 0.0, 0.001, "nothing extra without")


func test_a_night_begins_with_what_the_plant_gives() -> void:
	_begin(1000)
	var tree := Engine.get_main_loop() as SceneTree
	var game: TestField = load("res://features/menus/game.tscn").instantiate()
	tree.root.add_child(game)
	await tree.process_frame
	check_equal(game._health.most, Health.START, "as always")
	for upgrade: Plant.Upgrade in Plant.paths[1].upgrades:
		Plant.buy(upgrade)
	game._plant_screen.changed.emit()
	check_equal(game._health.most, Health.START + 10, "at once")
	check_equal(game._health.left, Health.START + 10, "and full")
	game._begin_night()
	check_equal(game._health.most, Health.START + 10, "every night")
	check_near(game._hero.speed, Hero.SPEED * 1.03, 0.001, "faster")
	check_equal(game._level_heal, Health.LEVEL_HEAL + 3, "more at a level-up")
	game.free()
	_end()


func test_the_screen_buys_and_gives_back() -> void:
	_begin(60)
	var tree := Engine.get_main_loop() as SceneTree
	var sounds := Sounds.new()
	var screen := PlantScreen.new(sounds)
	tree.root.add_child(sounds)
	tree.root.add_child(screen)
	screen.begin()
	screen._open_since = -10000
	screen._tap_knot(screen._knots[0])
	screen._tap_buy()
	check_equal(Plant.size(), 1, "bought")
	screen._tap_back()
	check_equal(Plant.size(), 1, "not while it grows")
	screen._process(1.0)
	check(screen._knots[0].is_grown, "it has grown")
	screen._tap_back()
	check_equal(Plant.size(), 1, "it asks first")
	screen._tap_back()
	check_equal(Plant.size(), 0, "then it does")
	check_equal(Memory.gold, 60, "all of it")
	screen.free()
	sounds.free()
	_end()
