extends TestCase
## What a dungeon gives: a golden chest, now and then the Grave Candle, and what that does.

const HERO := Vector2(20.0, 20.0)

var _kinds := EnemyKind.load_all()


func test_one_in_four_has_something_unique() -> void:
	var map := GroundMap.from_file("res://data/places/greenwood.json") as EndlessMap
	map.begin(3)
	var dungeon := Dungeon.new(map, 5)
	check_equal(dungeon.chest_items(), 3, "three upgrades")
	check(dungeon.look_for_place(Vector2(map.start), Vector2(30.0, 60.0), 2000), "there is room")
	var found := 0
	for number: int in 400:
		dungeon._furnish()
		found += int(dungeon.treasure == Finds.GRAVE_CANDLE)
	check(found > 70 and found < 130, "about one in four: %d of 400" % found)


func test_it_takes_no_slot_and_never_comes_as_a_card() -> void:
	var build := Build.new(4)
	for level: int in 200:
		var cards := build.offer()
		check(cards.all(func(card: Build.Card) -> bool: return card.id != Finds.GRAVE_CANDLE), "not from a level")
		build.choose(cards[0].id)
		if level == 10:
			var before := build.charm_ids().size()
			var card := build.take_treasure(Finds.GRAVE_CANDLE)
			check(card.name != "" and card.text != "", "it says what it does")
			check_equal(build.charm_ids().size(), before + 1, "it is among the charms")
	check_equal(build.charm_ids().size(), Build.CHARM_SLOTS + 1, "on top of the four others")
	check_equal(build.level_of(Finds.GRAVE_CANDLE), 1, "it has one level")


func test_a_soul_hits_another_enemy() -> void:
	var horde := Horde.new(_kinds, GroundMap.from_rows(["."]), 7)
	horde.clear()
	var candle := EnemyKind.find(_kinds, &"candle")
	horde.add_at(candle, 12, HERO + Vector2(1.0, 0.0), Vector2.ZERO)
	horde.add_at(0, 100, HERO + Vector2(5.0, 0.0), Vector2.ZERO)
	var hunt := SoulHunt.new(2)
	hunt.release(HERO, 40)
	var hits := 0
	for tick: int in 60:
		hits += hunt.tick(horde, HERO)
	check_equal(hits, 1, "it hits once")
	check(hunt.souls.is_empty(), "and is gone")
	check_equal(horde.health[horde.kind.find(0)], 60, "that much")
	check_equal(horde.health[horde.kind.find(candle)], 12, "a real candle is left alone")
	hunt.release(HERO + Vector2(100.0, 0.0), 40)
	for tick: int in 120:
		hunt.tick(horde, HERO)
	check(hunt.souls.is_empty(), "alone, it goes out")


func test_souls_can_follow_one_another() -> void:
	var horde := Horde.new(_kinds, GroundMap.from_rows(["."]), 7)
	horde.clear()
	for number: int in 60:
		horde.add_at(0, 10, HERO + Vector2.from_angle(number) * (2.0 + number * 0.08), Vector2.ZERO)
	var hunt := SoulHunt.new(2)
	horde.died.connect(func(place: Vector2, _kind: int) -> void: hunt.has_died(place, 20.0))
	for number: int in 10:
		hunt.release(HERO, 40)
	for tick: int in 300:
		hunt.tick(horde, HERO)
		check(hunt.souls.size() <= SoulHunt.MOST, "never too many")
	check(horde.count <= 50 and horde.count > 0, "%d are left" % horde.count)
