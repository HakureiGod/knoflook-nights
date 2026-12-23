extends TestCase
## The map rules, and the places in data/places.


func test_walking_stops_at_water_and_edges() -> void:
	var map := GroundMap.from_rows(["..~", ".=~", "..."])
	check(map.errors.is_empty(), "the map is fine (%s)" % map.errors)
	check(map.can_walk(Vector2(1.5, 1.5)), "bridges can be walked on")
	check(not map.can_walk(Vector2(2.5, 0.5)), "water can't")
	check(not map.can_walk(Vector2(-0.1, 0.5)), "nor outside the map")
	check_equal(map.walk(Vector2(1.9, 0.5), Vector2(0.2, 0.2)), Vector2(1.9, 0.7), "you slide along the water")
	check_equal(map.walk(Vector2(0.1, 0.1), Vector2(-0.2, -0.2)), Vector2(0.1, 0.1), "you stop in a corner")


func test_deep_water_is_far_from_the_shore() -> void:
	var map := GroundMap.from_rows([".....", ".~~~.", ".~~~.", ".~~~.", "....."])
	check_equal(map.depth_at(0, 0, 6), 0, "land")
	check_equal(map.depth_at(1, 1, 6), 1, "next to land")
	check_equal(map.depth_at(2, 2, 6), 2, "the middle")
	check_equal(map.depth_at(2, 2, 1), 1, "never more than you ask for")


func test_planks_lie_across_the_way() -> void:
	var map := GroundMap.from_rows(["..:..", "~~=~~", "~~=~~", "..:.."])
	check(map.bridge_runs_down(2, 1), "from top to bottom")
	map = GroundMap.from_rows([".~~.", ":==:", ".~~."])
	check(not map.bridge_runs_down(1, 1), "from left to right")


func test_uneven_maps_are_refused() -> void:
	check(not GroundMap.from_rows(["...", ".."]).errors.is_empty(), "rows of different lengths")
	check(not GroundMap.from_file("res://data/places/nowhere.json").errors.is_empty(), "a missing file")


func test_every_place_is_fine() -> void:
	var found := 0
	for file: String in DirAccess.get_files_at("res://data/places"):
		if file.get_extension() == "json":
			found += 1
			var map := GroundMap.from_file("res://data/places/" + file)
			check(map.errors.is_empty(), "%s: %s" % [file, map.errors])
	check(found > 0, "found the places")
