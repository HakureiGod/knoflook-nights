extends TestCase
## The will-o'-the-wisps of the marsh.


func _marsh(world: int) -> EndlessMap:
	var map := GroundMap.from_file("res://data/places/marsh.json") as EndlessMap
	map.begin(world)
	return map


## Until it's in this state, with a hero who stands still. Returns whether it got there.
func _wait_for(wisps: Wisps, state: int, hero: Vector2, seconds: float = 40.0) -> bool:
	for tick: int in int(seconds * 30.0):
		if wisps.state == state:
			return true
		wisps.tick(hero, true, true)
	return wisps.state == state


func test_it_leads_along_a_way_you_can_walk() -> void:
	for world: int in range(1, 9):
		var map := _marsh(world)
		var hero := Vector2(map.start) + Vector2(0.5, 0.5)
		var wisps := Wisps.new(map, world)
		var ends: Array = []
		wisps.ended.connect(func(place: Vector2, is_trap: bool) -> void: ends.append([place, is_trap]))
		wisps.call_one(hero, world % 2 == 0)
		check(_wait_for(wisps, Wisps.WAITS, hero), "world %d: one comes" % world)
		check(wisps.place.distance_to(hero) < 9.0, "near the hero")
		var from := hero
		var ticks := 0
		while ends.is_empty() and ticks < 30 * 60:
			ticks += 1
			var way := wisps.place - hero  # someone who simply walks at it
			hero = map.walk(hero, way.limit_length(4.0 * Horde.TICK * (0.65 if map.is_shallow(floori(hero.x), floori(hero.y)) else 1.0)))
			wisps.tick(hero, true, true)
		check_equal(ends.size(), 1, "world %d: you get there, in %d seconds" % [world, ticks / 30])
		if ends.is_empty():
			continue
		check_equal(ends[0][1], world % 2 == 0, "with what its colour said")
		check(from.distance_to(ends[0][0]) > 12.0, "far away")
		check(map.can_walk(ends[0][0]), "on ground where a chest can lie")


func test_it_waits_and_gives_up() -> void:
	var map := _marsh(3)
	var hero := Vector2(map.start) + Vector2(0.5, 0.5)
	var wisps := Wisps.new(map, 3)
	wisps.call_one(hero, false)
	_wait_for(wisps, Wisps.WAITS, hero)
	var place := wisps.place
	for tick: int in 60:
		wisps.tick(hero, true, true)
	check_equal(wisps.place, place, "it waits for you")
	check(_wait_for(wisps, Wisps.GOES, hero), "but not forever")
	check(_wait_for(wisps, Wisps.WAITS, hero, 80.0), "and later another comes")
	hero = wisps.place
	check(_wait_for(wisps, Wisps.LEADS, hero, 1.0), "now it leads")
	for tick: int in 60:
		wisps.tick(hero, true, true)
	check(wisps.place.distance_to(hero) < Wisps.AHEAD + 0.5, "it doesn't run away from you")
	check_equal(wisps.state, Wisps.LEADS, "still there")
	hero += Vector2(40.0, 0.0)
	check(_wait_for(wisps, Wisps.GOES, hero, 6.0), "gone when you walk away")


func test_both_colours_come_and_never_three_alike() -> void:
	var map := _marsh(2)
	var hero := Vector2(map.start) + Vector2(0.5, 0.5)
	var wisps := Wisps.new(map, 5)
	var colours: Array[bool] = []
	wisps.came.connect(func(is_trap: bool) -> void: colours.append(is_trap))
	for tick: int in 30 * 60 * 14:
		wisps.tick(hero, true, true)
	check(colours.size() >= 9, "%d came" % colours.size())
	check_equal(colours.slice(0, 2), [false, true] as Array[bool], "golden first, then violet")
	for number: int in range(2, colours.size()):
		check(not (colours[number] == colours[number - 1] and colours[number] == colours[number - 2]), "never three alike")


func test_none_during_a_boss() -> void:
	var map := _marsh(2)
	var hero := Vector2(map.start) + Vector2(0.5, 0.5)
	var wisps := Wisps.new(map, 5)
	for tick: int in 30 * 60:
		wisps.tick(hero, false, true)
	check_equal(wisps.state, Wisps.AWAY, "it stays away")
	check(_wait_for(wisps, Wisps.WAITS, hero), "until it's over")
	wisps.tick(hero, false, true)
	check_equal(wisps.state, Wisps.GOES, "and goes out when one comes")


func test_a_chest_or_a_trap_at_the_end() -> void:
	var tree := Engine.get_main_loop() as SceneTree
	var field: TestField = load("res://features/world/test_field.tscn").instantiate()
	tree.root.add_child(field)
	await tree.process_frame
	field._travel(Places.MARSH)
	field._begin_night()
	field._end_wisp(field._hero.place + Vector2(2.0, 0.0), false)
	check_equal(field._chests.lying.size(), 1, "a chest")
	check_equal(field._waves.diggers.waiting(), 0, "and nobody")
	field._end_wisp(field._hero.place + Vector2(2.0, 0.0), true)
	check_equal(field._chests.lying.size(), 1, "no chest in a trap")
	check(field._waves.diggers.waiting() >= 4, "they come from all sides")
	check_equal(field._coins.count, TestField.BAIT * 2, "gold for both")
	field.free()
