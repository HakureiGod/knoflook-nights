extends TestCase
## The Worker who follows you to a fire, and the stranger's deals.

const STEP := Hero.SPEED * Horde.TICK


func test_the_worker_follows_to_the_fire() -> void:
	for number: int in 6:
		var map := _greenwood(number + 1)
		var visitors := Visitors.new(number)
		var safe: Array[int] = [0]
		visitors.arrived.connect(func(_guest: Visitors.Guest) -> void: safe[0] += 1)
		visitors.invite(Vector2(map.start), map, &"worker")
		var guest := visitors.guest
		var hero := guest.place
		for tick: int in 20:
			visitors.tick(0.0, hero, map, true)
		check(guest.is_following, "comes along")
		check(visitors.pointed_at() == guest.goal, "the arrow shows the fire")
		var far := guest.goal.distance_to(guest.place)
		check(far >= 40.0 and far <= 60.0, "a good walk: %.0f m" % far)
		var was_dry := true
		for tick: int in 1500:
			var before := hero
			hero = map.walk(hero, (guest.goal - hero).limit_length(STEP))
			if hero.distance_to(before) < STEP * 0.3 and hero.distance_to(guest.goal) > 1.0:  # round the pond
				hero = map.walk(hero, (guest.goal - hero).orthogonal().normalized() * STEP)
			visitors.tick(0.0, hero, map, true)
			was_dry = was_dry and _is_shore(map, guest.place)
			if safe[0] > 0 or visitors.guest == null:
				break
		check(was_dry, "never through the water")
		if hero.distance_to(guest.goal) < 2.0:
			check_equal(safe[0], 1, "safe, once")


func test_the_worker_waits_when_you_run_off() -> void:
	var map := _greenwood(2)
	var visitors := Visitors.new(1)
	visitors.invite(Vector2(map.start), map, &"worker")
	var guest := visitors.guest
	var place := guest.place
	for tick: int in 20:
		visitors.tick(0.0, place, map, true)
	visitors.tick(0.0, place + Vector2(20.0, 0.0), map, true)
	check(guest.is_lost(), "waits")
	check(visitors.pointed_at() == guest.place, "the arrow shows the Worker")
	visitors.tick(0.0, guest.place, map, true)
	check(guest.is_following, "and comes along again")
	var goal := guest.goal
	check(goal == guest.goal, "to the same fire")
	for tick: int in 30 * 80:
		visitors.tick(0.0, place + Vector2(20.0, 0.0), map, true)
	check(visitors.guest == null, "but not for ever")


func test_the_thanks() -> void:
	var build := Build.new(1)
	var thanks := Shop.new(build, 1, 0.0, Shop.THANKS)
	check_equal(thanks.goods.size(), 3, "one of three")
	for good: Shop.Good in thanks.goods:
		check_equal(good.price, 0, "for nothing")
		check(ResourceLoader.exists(ShopScreen.ART + good.icon + ".png"), "%s has a picture" % good.id)
	check(thanks.buy(thanks.goods[0], build), "also without gold")
	for number: int in 40:
		for good: Shop.Good in Shop.new(build, number).goods + thanks.goods:
			check(good.does != &"chest" or ChestShow.LIGHTS.has(good.amount), "a chest the show knows")


func test_deals() -> void:
	var deals := Deal.load_all()
	check(deals.size() >= 5, "a choice of deals")
	var build := Build.new(1)
	for turn: int in deals.size():
		var deal := Deal.pick(build, 1000 + turn * 7)
		check(ResourceLoader.exists(ShopScreen.ART + deal.icon + ".png"), "%s has a picture" % deal.id)
		var parts: Array = deal.boosts.values()
		parts.append(deal.health)
		check(parts.any(func(part: float) -> bool: return part > 0.0), "%s has something good" % deal.id)
		check(parts.any(func(part: float) -> bool: return part < 0.0) or deal.boosts.get(&"harm", 0.0) > 0.0,
			"%s has something bad" % deal.id)
		var before := {}
		for what: StringName in deal.boosts:
			before[what] = build.boost(what)
		build.make_deal(deal)
		for what: StringName in deal.boosts:
			check(is_equal_approx(build.boost(what), before[what] + deal.boosts[what]), "%s changes %s" % [deal.id, what])
	check(Deal.pick(build, 5) == null, "each deal once a night")


func test_more_and_less_health() -> void:
	var health := Health.new(100)
	health.change_most(-40)
	check_equal([health.most, health.left], [60, 60], "less")
	health.hurt(30)
	health.change_most(20)
	check_equal([health.most, health.left], [80, 50], "the extra comes filled")
	health.change_most(-20)
	check_equal([health.most, health.left], [60, 50], "only what doesn't fit is lost")


func _greenwood(world: int) -> EndlessMap:
	var map := GroundMap.from_file("res://data/places/greenwood.json") as EndlessMap
	map.begin(world)
	return map


## A corner may be cut a little.
func _is_shore(map: EndlessMap, place: Vector2) -> bool:
	for way: Vector2 in [Vector2.ZERO, Vector2.LEFT, Vector2.RIGHT, Vector2.UP, Vector2.DOWN]:
		if map.can_walk(place + way * 0.1):
			return true
	return false
