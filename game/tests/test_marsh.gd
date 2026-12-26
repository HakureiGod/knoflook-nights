extends TestCase
## Misty Marsh: water you can wade through, walkways, and fog.

var _kinds := EnemyKind.load_all()


func _marsh(world: int) -> WorldMap:
	var map := GroundMap.from_file("res://data/places/marsh.json") as WorldMap
	map.begin(world)
	return map


## The first square near the start with this ground, and the same ground on all sides.
func _find(map: WorldMap, ground: String) -> Vector2i:
	for away: int in range(6, 90):
		for part: int in away * 6:
			var square := map.start + Vector2i(Vector2.from_angle(TAU * part / (away * 6.0)) * away)
			var fits := true
			for side: Vector2i in [Vector2i.ZERO, Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
				fits = fits and map.ground_at(square.x + side.x, square.y + side.y) == ground
			if fits:
				return square
	return Vector2i(1 << 20, 0)


func test_there_is_water_to_wade_through_and_water_that_stops_you() -> void:
	for world: int in range(1, 6):
		var map := _marsh(world)
		check_equal(map.errors.size(), 0, "a good recipe")
		var counts: Dictionary[String, int] = {}
		for row: int in range(-60, 60):
			for column: int in range(-60, 60):
				var ground := map.ground_at(column, row)
				counts[ground] = counts.get(ground, 0) + 1
				if ground == GroundMap.SHALLOW and not map.can_walk(Vector2(column + 0.5, row + 0.5)):
					check(false, "you can walk in shallow water")
				if ground == GroundMap.WATER and map.can_walk(Vector2(column + 0.5, row + 0.5)):
					check(false, "but not in deep water")
				if ground != GroundMap.GRASS and ground != GroundMap.DIRT and Vector2(Vector2i(column, row) - map.start).length() < 8.0:
					check(false, "the fire is on dry land")
		var all := 14400.0
		check(counts[GroundMap.SHALLOW] / all > 0.12 and counts[GroundMap.SHALLOW] / all < 0.4,
			"world %d: %.2f of it is shallow" % [world, counts[GroundMap.SHALLOW] / all])
		check(counts[GroundMap.WATER] / all > 0.04 and counts[GroundMap.WATER] / all < 0.25,
			"world %d: %.2f of it is deep" % [world, counts[GroundMap.WATER] / all])
		check(counts[GroundMap.PLANKS] > 60, "walkways")


func test_it_comes_back_the_same() -> void:
	var one := _marsh(4)
	var other := _marsh(4)
	other.ground_at(300, 300)
	for row: int in range(-40, 40):
		for column: int in range(-40, 40):
			if one.ground_at(column, row) != other.ground_at(column, row) or one.thing_at(column, row) != other.thing_at(column, row):
				check(false, "square %d, %d is another" % [column, row])
				return


func test_you_can_get_everywhere() -> void:
	for world: int in range(1, 6):
		var map := _marsh(world)
		var area := Rect2i(-60, -60, 120, 120)
		var found: Dictionary[Vector2i, bool] = {map.start: true}
		var edge: Array[Vector2i] = [map.start]
		while not edge.is_empty():
			var square: Vector2i = edge.pop_back()
			for side: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
				var next := square + side
				if area.has_point(next) and not found.has(next) and not map.is_blocked(next.x, next.y):
					found[next] = true
					edge.append(next)
		var lost := 0
		for row: int in range(-45, 45):
			for column: int in range(-45, 45):
				if not map.is_blocked(column, row) and not found.has(Vector2i(column, row)):
					lost += 1
		check(lost < 6, "world %d: %d squares nobody can reach" % [world, lost])


func test_wading_slows_who_walks_but_not_who_flies() -> void:
	var map := _marsh(2)
	var places := {"dry": _find(map, GroundMap.GRASS), "wet": _find(map, GroundMap.SHALLOW)}
	for id: StringName in [&"ghoul", &"bat"]:
		var went: Dictionary[String, float] = {}
		for where: String in places:
			var horde := Horde.new(_kinds, map, 7)
			horde.clear()
			var from := Vector2(places[where]) + Vector2(0.5, 0.5)
			horde.add_at(EnemyKind.find(_kinds, id), 1000, from, Vector2.RIGHT)
			for tick: int in 6:
				horde.tick(from + Vector2(6.0, 0.0), Vector2.ZERO)
			went[where] = Vector2(horde.x[0], horde.z[0]).distance_to(from)
		if id == &"bat":
			check_near(went.wet, went.dry, 0.05, "a bat doesn't care")
		else:
			check_near(went.wet / went.dry, 0.6, 0.05, "a ghoul wades")


func test_what_the_night_needs_finds_room() -> void:
	for world: int in range(1, 9):
		var map := _marsh(world)
		var hero := Vector2(map.start) + Vector2(0.5, 0.5)
		var dungeon := Dungeon.new(map, world)
		check(dungeon.look_for_place(hero, Vector2(38.0, 52.0), 2000), "world %d: a dungeon" % world)
		var luck := RandomNumberGenerator.new()
		luck.seed = world
		var place := map.open_place(hero, 12.0, 20.0, luck)
		check(not map.is_wet(floori(place.x), floori(place.y)), "world %d: a dry open place" % world)


func test_only_after_dawn_in_the_mine() -> void:
	var tests_before := Settings.tests
	Settings.tests = false
	Memory.file = "user://test_marsh.cfg"
	Memory.wipe()
	Memory.keep_goals({&"dawn": 1} as Dictionary[StringName, int], [&"dawn"] as Array[StringName], 0)
	check(Places.is_open(Places.MINE) and not Places.is_open(Places.MARSH), "dawn in Greenwood opens the mine")
	Memory.keep_goals({&"dawn": 2, &"dawn_mine": 1} as Dictionary[StringName, int], [&"dawn"] as Array[StringName], 0)
	check(Places.is_open(Places.MARSH) and Places.is_news(Places.MARSH), "dawn in the mine opens the marsh")
	Memory.wipe()
	Memory.file = Memory.FILE
	Memory.load_all()
	Settings.tests = tests_before


func test_the_fog_drifts_and_stays_away_from_the_fire() -> void:
	var mist := Mist.new()
	mist.start_over(3, Edge.new(240.0, Vector2.ZERO, 3))
	var before := mist._drift
	mist.blow(1.0, true, true)
	check_near(mist._clear, Mist.CLEAR_AT_CAMP, 0.01, "you see the whole camp")
	for step: int in 600:
		mist.blow(1.0 / 60.0, true, false)
	check_near(mist._clear, Mist.CLEAR, 0.1, "in the night it comes near")
	check(mist._drift.distance_to(before) > 7.0, "and it drifts")
	mist.blow(0.0, false, false)


func test_its_waves_are_good() -> void:
	var waves := Waves.from_file("res://data/waves/marsh.json", _kinds)
	check_equal(waves.errors.size(), 0, "no mistakes")
