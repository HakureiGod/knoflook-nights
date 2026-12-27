extends TestCase
## Everything a night has lies there from the start, all over the world.

const PLACES: Array[StringName] = [&"greenwood", &"mine", &"marsh"]


func _world(place: StringName, night: int) -> WorldMap:
	var map := GroundMap.from_file("res://data/places/%s.json" % place) as WorldMap
	map.begin(night)
	return map


## Everything in it, settled: kind to places.
func _settle(map: WorldMap, night: int, budget: int = 1000000) -> Dictionary[StringName, PackedVector2Array]:
	var found: Dictionary[StringName, PackedVector2Array] = {}
	var left_out: Array[StringName] = []
	if map.is_underground():
		left_out.append(Layout.DUNGEON)
	var layout := Layout.new(map, night, left_out)
	layout.dungeon = Dungeon.new(map, night)
	layout.settled.connect(func(kind: StringName, place: Vector2) -> void:
		var places: PackedVector2Array = found.get(kind, PackedVector2Array())
		places.append(place)
		found[kind] = places)
	var turns := 0
	while not layout.is_done() and turns < 20000:
		layout.work(budget)
		turns += 1
	check(layout.is_done(), "all of it found a place")
	return found


func _reached(map: WorldMap) -> Dictionary[Vector2i, bool]:
	var reached: Dictionary[Vector2i, bool] = {map.start: true}
	var queue: Array[Vector2i] = [map.start]
	while not queue.is_empty():
		var square: Vector2i = queue.pop_back()
		for side: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
			var next := square + side
			if not reached.has(next) and not map.is_blocked(next.x, next.y):
				reached[next] = true
				queue.append(next)
	return reached


func test_everything_is_there_and_you_can_get_to_it() -> void:
	for where: StringName in PLACES:
		for night: int in [1, 2]:
			var map := _world(where, night)
			var found := _settle(map, night)
			check_equal(found.has(Layout.DUNGEON), where != &"mine", "%s: a dungeon, but not in the mine" % where)
			check_equal(found[Layout.TREASURE].size(), 10, "treasures")
			check_equal(found[Layout.CHEST].size(), 6, "chests")
			check_equal(found[Spots.SHRINE].size(), 5, "shrines")
			check_equal(found[Spots.CAMPFIRE].size(), 4, "campfires")
			check_equal(found[Layout.WEAPON].size(), 1, "a weapon")
			if found.has(Layout.DUNGEON):
				var away := found[Layout.DUNGEON][0].distance_to(Vector2(map.start))
				check(away > 25.0 and away < 85.0, "%s %d: the dungeon isn't at the end of the world (%.0f metres)" % [where, night, away])
			var reached := _reached(map)
			for kind: StringName in found:
				for place: Vector2 in found[kind]:
					check(reached.has(Vector2i(place.floor())), "%s %d: you can get to the %s at %s" % [where, night, kind, place])


func test_well_spread_and_something_near() -> void:
	for where: StringName in PLACES:
		var quarters: Dictionary[Vector2i, bool] = {}
		for night: int in range(1, 5):
			var map := _world(where, night)
			var start := Vector2(map.start)
			var layout := Layout.new(map, night)
			var least := INF
			for one: Layout.Thing in layout.things:
				quarters[Vector2i((one.spot - start).sign())] = true
				for other: Layout.Thing in layout.things:
					if one != other:
						least = minf(least, one.spot.distance_to(other.spot))
			check(least > 12.0, "%s: room between them (%.0f metres)" % [where, least])
			var near := layout.things[0].spot.distance_to(start)
			check(near < (45.0 if map.is_underground() else 15.0), "%s: an X is near (%.0f metres)" % [where, near])
			var spots := layout.things.map(func(one: Layout.Thing) -> Vector2: return one.spot)
			var others := Layout.new(map, night + 50).things.map(func(one: Layout.Thing) -> Vector2: return one.spot)
			check(spots != others, "by luck")
		check(quarters.size() >= 4, "in every direction")


func test_a_bit_at_a_time_gives_the_same() -> void:
	var at_once := _settle(_world(&"marsh", 6), 6)
	var bit_by_bit := _settle(_world(&"marsh", 6), 6, 1)
	check_equal(bit_by_bit, at_once, "the same places")


func test_a_night_has_it_all() -> void:
	var tree := Engine.get_main_loop() as SceneTree
	var field: TestField = load("res://features/world/test_field.tscn").instantiate()
	tree.root.add_child(field)
	await tree.process_frame
	while not field._layout.is_done():
		field._layout.work(100000)
	check(field._dungeon.is_there(), "the dungeon")
	check_equal(field._treasure.marks.size(), 10, "every X")
	check_equal(field._spots.all.size(), 9, "shrines and fires")
	check_equal(field._chests.lying.size(), 6, "and chests")
	for chest: Chests.Chest in field._chests.lying:
		check(not chest.is_found, "that no arrow tells about yet")
	var chest: Chests.Chest = field._chests.lying[0]
	field._chests.tick(chest.place + Vector2(Chests.SEEN - 1.0, 0.0))
	check(chest.is_found, "until you were near")
	field.free()
