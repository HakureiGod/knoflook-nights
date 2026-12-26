extends TestCase
## The X in the ground, and what is under it.


func _place(name: String, world: int) -> EndlessMap:
	var map := GroundMap.from_file("res://data/places/%s.json" % name) as EndlessMap
	map.begin(world)
	return map


func _wait_for_x(treasure: TreasureMap, hero: Vector2, most: int = 3000) -> int:
	for tick: int in most:
		if treasure.is_there():
			return tick
		treasure.tick(hero, true)
	return most


func _dig(treasure: TreasureMap) -> int:
	var hero := treasure.place
	for tick: int in 100:
		if treasure.tick(hero, true):
			return tick + 1
	return 100


## Whether you can walk from here to there.
func _has_way(map: EndlessMap, from: Vector2, to: Vector2) -> bool:
	var goal := Vector2i(to.floor())
	var area := Rect2(from, Vector2.ZERO).expand(to).grow(45.0)
	var found: Dictionary = {Vector2i(from.floor()): true}
	var edge: Array[Vector2i] = [Vector2i(from.floor())]
	while not edge.is_empty():
		var square: Vector2i = edge.pop_back()
		if square == goal:
			return true
		for side: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
			var next := square + side
			if not found.has(next) and area.has_point(next) and map.can_walk(Vector2(next) + Vector2(0.5, 0.5)):
				found[next] = true
				edge.append(next)
	return false


func test_the_first_is_near_and_you_can_get_there() -> void:
	for name: String in ["greenwood", "mine", "marsh"]:
		for world: int in 4:
			var map := _place(name, world)
			var hero := map.nearest_walkable(Vector2(map.start) + Vector2(0.5, 0.5))
			var treasure := TreasureMap.new(map, world)
			for number: int in 3:
				var ticks := _wait_for_x(treasure, hero)
				if number == 0:
					check(ticks < 90, "%s: there within three seconds, %d ticks" % [name, ticks])
				if name == "greenwood":
					var away := treasure.place.distance_to(hero)
					check(absf(away - TreasureMap.away(number)) < TreasureMap.ROOM + 2.0, "number %d: %.0f metres" % [number, away])
				check(_has_way(map, hero, treasure.place), "%s %d, number %d: there is a way" % [name, world, number])
				hero = treasure.place
				_dig(treasure)


func test_digging_takes_a_moment() -> void:
	var map := _place("greenwood", 2)
	var hero := Vector2(map.start)
	var treasure := TreasureMap.new(map, 5)
	_wait_for_x(treasure, hero)
	var scoops := [0]
	treasure.scooped.connect(func(_place: Vector2) -> void: scoops[0] += 1)
	for tick: int in 60:
		treasure.tick(treasure.place + Vector2(TreasureMap.REACH + 0.2, 0.0), true)
		treasure.tick(treasure.place, false)
	check_equal(treasure.dug, 0, "not from the side, and not during a level-up")
	for tick: int in 15:
		treasure.tick(treasure.place, true)
	var before := treasure.dug
	treasure.tick(hero, true)
	check_equal(treasure.dug, before, "it stays when you step off")
	var ticks := _dig(treasure) + 15
	check(ticks == TreasureMap.SCOOPS * TreasureMap.SCOOP_TICKS, "%d ticks" % ticks)
	check_equal(scoops[0], TreasureMap.SCOOPS, "every scoop is told")
	check_equal(treasure.count, 1, "one")
	check_equal(treasure.holes.size(), 1, "a hole stays")
	check(not treasure.is_there(), "gone")


func test_the_next_one_is_later_and_further() -> void:
	check_equal(TreasureMap.wait(0), 0.0, "the first is there at once")
	for number: int in 8:
		check(TreasureMap.wait(number + 1) >= TreasureMap.wait(number) and TreasureMap.away(number + 1) >= TreasureMap.away(number), "number %d" % number)
	check(TreasureMap.wait(50) <= TreasureMap.LONGEST and TreasureMap.away(50) <= TreasureMap.FURTHEST, "not for ever")


func test_three_gifts() -> void:
	var build := Build.new(3)
	var gifts := build.offer_gifts(0)
	check_equal(gifts.size(), 3, "three")
	check(gifts[0].id in WeaponKind.load_all().map(func(one: WeaponKind) -> StringName: return one.id) and gifts[0].level == 1, "a new weapon")
	check(Build.name_of_charm(gifts[1].id) != "", "a charm")
	check_equal(gifts[2].id, Build.GOLD, "and gold")
	check_equal(gifts[2].name, "%d gold" % Build.FIRST_GOLD, "that much")
	build.choose(Build.GOLD)
	check_equal(build.gold, Build.FIRST_GOLD, "in the purse")
	check_equal(build.level_of(Build.GOLD), 0, "it's no weapon or charm")
	check_equal(build.charm_ids().size(), 0, "and takes no slot")


func test_there_is_always_a_choice_and_the_card_tells_the_truth() -> void:
	var build := Build.new(4)
	build.gold_part = 1.5
	for turn: int in 90:  # until nothing is left to improve
		var gifts := build.offer_gifts(turn)
		check(gifts.size() == 3 or (gifts.size() == 2 and turn > 40), "turn %d: %d" % [turn, gifts.size()])
		if turn % 10 == 0:
			var before := build.gold
			build.choose(Build.GOLD)
			check(absi(build.gold - before - int(gifts[-1].name)) <= 1, "%s, and it was %d" % [gifts[-1].name, build.gold - before])
		build.choose(gifts[turn % 2].id)


func test_a_shrine_comes_early() -> void:
	var map := _place("greenwood", 3)
	var hero := Vector2(map.start)
	var spots := Spots.new(map, 3)
	check(spots.look_for_early(10.0, hero) == null, "not at once")
	var shrine := spots.look_for_early(Spots.EARLY_AT, hero)
	check(shrine != null and shrine.kind == Spots.SHRINE, "within the first minute")
	check(shrine.place.distance_to(hero) < Spots.FELT, "an arrow shows it")
	spots.tick(hero, false)
	check(shrine in spots.near, "it is really there")
	check(spots.look_for_early(200.0, hero) == null, "only one")


func test_the_hint_goes_once_you_dug() -> void:
	var hints := Hints.new([Hints.MOVE, Hints.CLOVES, Hints.CHEST] as Array[StringName])
	hints.tick(1.0, 0.0, false, false, false)
	check_equal(hints.showing, &"", "nothing to see yet")
	hints.tick(0.1, 0.0, false, false, true)
	check_equal(hints.showing, Hints.TREASURE, "close to an X")
	check(hints.has_opened(Hints.TREASURE), "learned")
	check(hints.is_over() and hints.showing == &"", "never again")
