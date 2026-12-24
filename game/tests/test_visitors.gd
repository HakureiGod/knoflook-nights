extends TestCase
## The friendly ones who come by.


func _greenwood(world: int) -> EndlessMap:
	var map := GroundMap.from_file("res://data/places/greenwood.json") as EndlessMap
	map.begin(world)
	return map


func test_two_or_three_a_night() -> void:
	var counts: Dictionary = {}
	for number: int in 60:
		var moments := Visitors.new(number).moments
		counts[moments.size()] = counts.get(moments.size(), 0) + 1
		check(moments.size() in [2, 3], "%d tonight" % moments.size())
	check_equal(counts.size(), 2, "some nights two, some three")


func test_you_can_walk_there() -> void:
	for world: int in 8:
		var map := _greenwood(world)
		var luck := RandomNumberGenerator.new()
		luck.seed = world
		var hero := Vector2(map.start) + Vector2(0.5, 0.5)
		var reached := _within_reach(map, map.start, 60)
		for number: int in 12:
			var place := map.open_place(hero, 26.0, 34.0, luck)
			var away := place.distance_to(hero)
			check(away > 25.0 and away < 35.5, "%.0f metres away" % away)
			check(reached.has(Vector2i(place.floor())), "world %d: there is a way to %s" % [world, place])


## Every square you can walk to from here, at most this far to each side.
func _within_reach(map: EndlessMap, from: Vector2i, most: int) -> Dictionary:
	var found: Dictionary = {from: true}
	var edge: Array[Vector2i] = [from]
	while not edge.is_empty():
		var square: Vector2i = edge.pop_back()
		for side: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
			var next := square + side
			if found.has(next) or absi(next.x - from.x) > most or absi(next.y - from.y) > most:
				continue
			if not map.is_wet(next.x, next.y):
				found[next] = true
				edge.append(next)
	return found


func test_they_come_wait_and_go() -> void:
	var map := _greenwood(3)
	var hero := Vector2(map.start)
	var visitors := Visitors.new(4)
	var first := visitors.moments[0]
	visitors.tick(first - 1.0, hero, map, true)
	check(visitors.guest == null, "not yet")
	visitors.tick(first + 1.0, hero, map, false)
	check(visitors.guest == null, "not during a boss fight")
	visitors.tick(first + 2.0, hero, map, true)
	check(visitors.guest != null, "but right after it")
	for tick: int in 30 * 44:
		visitors.tick(first, hero, map, true)
	check(not visitors.is_in_a_hurry(), "no hurry yet")
	for tick: int in 30 * 2:
		visitors.tick(first, hero, map, true)
	check(visitors.is_in_a_hurry(), "the last 15 seconds")
	for tick: int in 30 * 15:
		visitors.tick(first, hero, map, true)
	check(visitors.guest == null, "gone after a minute")


func test_everyone_gets_a_turn() -> void:
	var map := _greenwood(3)
	var visitors := Visitors.new(4)
	var met: Array[StringName] = []
	visitors.was_met.connect(func(guest: Visitors.Guest) -> void: met.append(guest.kind.id))
	for number: int in visitors.kinds.size():
		visitors.invite(Vector2(map.start), map)
		for tick: int in 20:
			visitors.tick(0.0, visitors.guest.place, map, true)
		visitors.say_goodbye()
		check(visitors.pointed_at() == Vector2.INF, "no arrow any more")
		for tick: int in 90:
			visitors.tick(0.0, Vector2(map.start), map, true)
		check(visitors.guest == null, "gone after saying goodbye")
	met.sort()
	check_equal(met.size(), visitors.kinds.size(), "each met once")
	for kind: Visitors.Kind in visitors.kinds:
		check(kind.id in met, "%s came" % kind.id)
