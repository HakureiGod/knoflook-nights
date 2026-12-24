extends TestCase
## The merchant's shop.


func test_three_different_things() -> void:
	var seen: Dictionary = {}
	for number: int in 80:
		var shop := Shop.new(Build.new(1), number)
		check_equal(shop.goods.size(), 3, "three things")
		var ids := shop.goods.map(func(good: Shop.Good) -> StringName: return good.id)
		for id: StringName in ids:
			seen[id] = true
			check_equal(ids.count(id), 1, "%s only once" % id)
		for good: Shop.Good in shop.goods:
			check(good.price > 0 and good.name != "" and good.text != "", "%s has a price and words" % good.id)
			check(ResourceLoader.exists(ShopScreen.ART + good.icon + ".png"), "%s has a picture" % good.id)
	check_equal(seen.size(), 6, "everything comes by some time")


func test_paying() -> void:
	var build := Build.new(1)
	var shop := Shop.new(build, 3)
	var good := shop.goods[0]
	build.gold = good.price - 1
	check(not shop.buy(good, build), "too little gold")
	check_equal(build.gold, good.price - 1, "so nothing is paid")
	build.gold = good.price + 5
	check(shop.buy(good, build), "enough")
	check_equal(build.gold, 5, "paid")
	build.gold = 500
	check(not shop.buy(good, build), "only once")
	check(not shop.is_sold_out(), "two left")


func test_dearer_later() -> void:
	var early := Shop.new(Build.new(1), 3)
	var late := Shop.new(Build.new(1), 3, 600.0)
	for number: int in 3:
		check_equal(late.goods[number].price, early.goods[number].price * 2, "double after ten minutes")


func test_no_level_for_a_complete_weapon() -> void:
	var build := Build.new(1)
	while not build.next_weapon_levels().is_empty():
		build.choose(build.next_weapon_levels()[0].id)
	for number: int in 40:
		var shop := Shop.new(build, number)
		check_equal(shop.goods.size(), 3, "still three things")
		check(shop.goods.all(func(good: Shop.Good) -> bool: return good.does != &"level"), "but no level")


func test_the_merchant_stays_and_opens_again() -> void:
	var map := GroundMap.from_file("res://data/places/greenwood.json") as EndlessMap
	map.begin(3)
	var visitors := Visitors.new(4)
	var talks: Array[int] = [0]
	visitors.was_met.connect(func(_guest: Visitors.Guest) -> void: talks[0] += 1)
	visitors.invite(Vector2(map.start), map, &"merchant")
	var place := visitors.guest.place
	for tick: int in 60:
		visitors.tick(0.0, place, map, true, false)
	check_equal(talks[0], 0, "not during a level-up")
	for tick: int in 60:
		visitors.tick(0.0, place, map, true)
	check_equal(talks[0], 1, "once while you stand there")
	for tick: int in 30:
		visitors.tick(0.0, place + Vector2(5.0, 0.0), map, true)
	visitors.tick(0.0, place, map, true)
	check_equal(talks[0], 2, "again after a walk")
	check(visitors.guest != null and visitors.guest.left > 30.0, "with all the time they had")
	visitors.say_goodbye()
	for tick: int in 90:
		visitors.tick(0.0, place, map, true)
	check(visitors.guest == null, "gone when all is sold")
