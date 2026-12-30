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
	_begin(20000)
	for path: Plant.Path in Plant.paths:
		for upgrade: Plant.Upgrade in path.upgrades:
			check(Plant.buy(upgrade), upgrade.name)
	check_equal(Plant.size(), Plant.ids().size(), "everything")
	check(not Plant.can_buy_something(), "nothing left")
	Plant.take_back()
	Memory.load_all()
	check_equal(Memory.gold, 20000, "every coin")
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
			check(upgrade.boosts in [&"damage", &"pace", &"reach", &"health", &"walking", &"level_heal", &"pickup", &"gold", &"reroll", &"skip", &"banish", &"chests", &"merchant", &"cards", &"revive", &"second_weapon"], "known: %s" % upgrade.boosts)
			check(ResourceLoader.exists("res://assets/art/" + upgrade.icon + ".png"), "has a picture: %s" % upgrade.icon)
			check(upgrade.price > 0 and upgrade.part > 0.0, "price and part")


func test_small_boosts_are_not_lost_in_rounding() -> void:
	var build := Build.new(1)
	build.lasting = {&"gold": 0.1, &"damage": 0.05}
	for coin: int in 100:
		build.earn(1)
	check_equal(build.gold, 110, "10% more of single coins")
	var cloud := build.weapon(Build.START_WEAPON)
	check_near(cloud.damage + cloud.damage_rest, 8.4, 0.001, "5% more of 8")
	check_near(Build.new(1).weapon(Build.START_WEAPON).damage_rest, 0.0, 0.001, "nothing extra without")


func test_a_night_begins_with_what_the_plant_gives() -> void:
	_begin(20000)
	var tree := Engine.get_main_loop() as SceneTree
	var game: TestField = load("res://features/menus/game.tscn").instantiate()
	tree.root.add_child(game)
	await tree.process_frame
	check_equal(game._health.most, Health.START, "as always")
	for upgrade: Plant.Upgrade in Plant.paths[1].upgrades:
		Plant.buy(upgrade)
	game._plant_screen.changed.emit()
	check_equal(game._health.most, Health.START + 30, "at once")
	check_equal(game._health.left, Health.START + 30, "and full")
	game._begin_night()
	check_equal(game._health.most, Health.START + 30, "every night")
	check_near(game._hero.speed, Hero.SPEED * 1.06, 0.001, "faster")
	check_equal(game._level_heal, Health.LEVEL_HEAL + 6, "more at a level-up")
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


func test_the_big_ones_at_work() -> void:
	_begin(20000)
	for path: Plant.Path in Plant.paths:
		check(path.upgrades.back().is_big, "a big one on top of %s" % path.name)
		for upgrade: Plant.Upgrade in path.upgrades:
			Plant.buy(upgrade)
	var tree := Engine.get_main_loop() as SceneTree
	var game: TestField = load("res://features/world/test_field.tscn").instantiate()
	tree.root.add_child(game)
	await tree.process_frame
	check(not game._level_up.is_busy(), "the night begins first")
	game._waves.seconds = 1.0
	game._look_for_second_weapon()
	check(game._level_up.is_busy(), "then it asks for a weapon")
	game._level_up._release(&"pickaxe")
	check_equal(game._level_up.build.weapons().size(), 2, "two weapons")
	check_equal(game._level_up.build.level, 1, "and still the first level")
	game._look_for_second_weapon()
	check(not game._level_up.is_busy(), "only once")
	check_equal(game._level_up.build.offer().size(), 4, "four cards")
	check(game._chests.luck > 1.0, "better chests")
	game._health.left = 0
	game._get_up()
	check_equal(game._health.left, ceili(game._health.most / 2.0), "up again")
	check(game._health.is_safe(), "with a moment to get away")
	check_equal(game._lives_left, 0, "only once a night")
	game.free()
	_end()


func test_other_cards() -> void:
	for number: int in 20:
		var build := Build.new(number)
		build.rerolls = 2
		var old := build.offer()
		var fresh := build.swap(old)
		check_equal(fresh.size(), Build.CARDS, "as many")
		check_equal(build.rerolls, 1, "costs one")
		for card: Build.Card in fresh:
			check(not old.any(func(one: Build.Card) -> bool: return one.id == card.id), "%s is another one" % card.id)
	var weapons := Build.new(1).offer_weapons()
	check(weapons.size() == 3 and weapons.all(func(card: Build.Card) -> bool: return card.level == 1 and card.id != Build.START_WEAPON), "three new weapons to begin with")


func test_the_merchant_comes_early() -> void:
	var map := GroundMap.from_file("res://data/places/greenwood.json") as WorldMap
	var hero := Vector2(map.start)
	var visitors := Visitors.new(3)
	visitors.tick(Visitors.FRIEND_AT + 1.0, hero, map, true)
	check(visitors.guest == null, "not without the upgrade")
	visitors.expects_friend = true
	visitors.tick(Visitors.FRIEND_AT + 1.0, hero, map, true)
	check(visitors.guest != null and visitors.guest.is_friend and visitors.guest.kind.id == Visitors.MERCHANT, "there he is")
	visitors.send_away()
	visitors.tick(Visitors.FRIEND_AT + 2.0, hero, map, true)
	check(visitors.guest == null, "once")
	var shop := Shop.new(Build.new(1), 3)
	var before := shop.goods[0].price
	shop.lower_prices(0.5)
	check_equal(shop.goods[0].price, roundi(before * 0.5), "at half the price")


func test_better_chests() -> void:
	var usual := Chests.new(7)
	var better := Chests.new(7)
	better.luck = 2.0
	var full := [0, 0]
	for number: int in 4000:
		full[0] += int(usual.roll() > 1)
		full[1] += int(better.roll() > 1)
	check_near(float(full[1]) / full[0], 2.0, 0.25, "twice as often more than one")
