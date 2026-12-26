extends TestCase
## The X in the ground, and what is under it.


func _dig(treasure: TreasureMap) -> int:
	var hero := treasure.place()
	for tick: int in 100:
		if treasure.tick(hero, true):
			return tick + 1
	return 100


func test_digging_takes_a_moment() -> void:
	var hero := Vector2(0.0, 30.0)
	var treasure := TreasureMap.new()
	treasure.add(Vector2(2.0, 8.0))
	treasure.add(Vector2(-60.0, 8.0))
	treasure.tick(Vector2(-50.0, 0.0), true)
	check_equal(treasure.place(), Vector2(-60.0, 8.0), "the arrow shows the nearest")
	treasure.tick(hero, true)
	var place := treasure.place()
	check_equal(place, Vector2(2.0, 8.0), "wherever you are")
	var scoops := [0]
	treasure.scooped.connect(func(_place: Vector2) -> void: scoops[0] += 1)
	for tick: int in 60:
		treasure.tick(place + Vector2(TreasureMap.REACH + 0.2, 0.0), true)
		treasure.tick(place, false)
	check_equal(treasure.nearest.dug, 0, "not from the side, and not during a level-up")
	for tick: int in 15:
		treasure.tick(place, true)
	var before := treasure.nearest.dug
	treasure.tick(hero, true)
	check_equal(treasure.nearest.dug, before, "it stays when you step off")
	var ticks := _dig(treasure) + 15
	check(ticks == TreasureMap.SCOOPS * TreasureMap.SCOOP_TICKS, "%d ticks" % ticks)
	check_equal(scoops[0], TreasureMap.SCOOPS, "every scoop is told")
	check_equal(treasure.count, 1, "one")
	check_equal(treasure.holes.size(), 1, "a hole stays")
	check_equal(treasure.marks.size(), 1, "gone, and the other one is still there")
	check_equal(treasure.place(), Vector2(-60.0, 8.0), "so that is where you go")
	_dig(treasure)
	check_equal(treasure.place(), Vector2.INF, "and then there are none")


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


func test_the_hint_goes_once_you_dug() -> void:
	var hints := Hints.new([Hints.MOVE, Hints.CLOVES, Hints.CHEST] as Array[StringName])
	hints.tick(1.0, 0.0, false, false, false)
	check_equal(hints.showing, &"", "nothing to see yet")
	hints.tick(0.1, 0.0, false, false, true)
	check_equal(hints.showing, Hints.TREASURE, "close to an X")
	check(hints.has_opened(Hints.TREASURE), "learned")
	check(hints.is_over() and hints.showing == &"", "never again")
