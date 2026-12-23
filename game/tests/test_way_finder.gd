extends TestCase
## Finding the way round the water to the hero.

const HERO := Vector2(20.5, 20.5)


## A lake of 13 by 7 squares right above the hero, with a bridge or without.
func _lake(has_bridge: bool) -> GroundMap:
	var rows: PackedStringArray = []
	for row: int in 41:
		var line := ".".repeat(41)
		if row >= 10 and row <= 16:
			line = ".".repeat(14) + "~".repeat(13) + ".".repeat(14)
			if has_bridge:
				line[24] = GroundMap.PLANKS
		rows.append(line)
	return GroundMap.from_rows(rows)


func test_straight_on_when_nothing_is_in_between() -> void:
	var finder := WayFinder.new(_lake(false))
	finder.tick(HERO, true)
	check_equal(finder.way(Vector2(5.5, 25.5)), Vector2.ZERO, "over the grass")
	check(finder.way(Vector2(20.5, 5.5)) != Vector2.ZERO, "not over the lake")


func test_everyone_gets_round_a_lake() -> void:
	for has_bridge: bool in [false, true]:
		var map := _lake(has_bridge)
		var horde := Horde.new(EnemyKind.load_all(), map, 7)
		horde.set_view(6.75, 0.0257, 11.0)
		var over_bridge := 0
		for number: int in 12:
			horde.add_at(0, 100, Vector2(15.0 + number, 7.0), Vector2.ZERO)
		for tick: int in 30 * 25:
			horde.tick(HERO, Vector2.ZERO)
			for i: int in horde.count:
				over_bridge += int(map.ground_at(floori(horde.x[i]), floori(horde.z[i])) == GroundMap.PLANKS)
		var near := 0
		for i: int in horde.count:
			near += int(Vector2(horde.x[i], horde.z[i]).distance_to(HERO) < 3.5)
		check_equal(near, 12, "arrived, with a bridge: %s" % has_bridge)
		check_equal(over_bridge > 0, has_bridge, "over the bridge when there is one")


func test_the_treant_goes_round_too() -> void:
	var map := _lake(false)
	var kinds := EnemyKind.load_all()
	var horde := Horde.new(kinds, map, 7)
	horde.set_view(6.75, 0.0257, 11.0)
	horde.add_at(EnemyKind.find(kinds, &"treant"), 100, Vector2(20.5, 8.5), Vector2.ZERO)
	for tick: int in 30 * 30:
		horde.tick(HERO, Vector2.ZERO)
		if map.is_water(floori(horde.x[0]), floori(horde.z[0])):
			check(false, "it stands in the water")
			return
	check(Vector2(horde.x[0], horde.z[0]).distance_to(HERO) < 3.0, "it arrives")


func test_a_new_map_takes_a_few_ticks() -> void:
	var finder := WayFinder.new(_lake(false))
	var ticks := 0
	while finder.way(Vector2(20.5, 5.5)) == Vector2.ZERO and ticks < 100:
		finder.tick(HERO)
		ticks += 1
	check(ticks > 5 and ticks < 20, "%d ticks" % ticks)
