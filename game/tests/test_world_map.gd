extends TestCase
## The world of a night: you can never get stuck, it stays the same when you come back, and it ends.

const AROUND := 80  # squares to every side
const WORLDS := 4


func _greenwood(world: int) -> WorldMap:
	var map := GroundMap.from_file("res://data/places/greenwood.json") as WorldMap
	map.begin(world)
	return map


func test_everywhere_can_be_reached() -> void:
	var bridges := 0
	for world: int in range(1, WORLDS + 1):
		var map := _greenwood(world)
		check(map.can_walk(Vector2(map.start) + Vector2(0.5, 0.5)), "the hero starts on land")
		var reached: Dictionary[Vector2i, bool] = {map.start: true}
		var queue: Array[Vector2i] = [map.start]
		while not queue.is_empty():
			var square: Vector2i = queue.pop_back()
			for side: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
				var next := square + side
				if (maxi(absi(next.x), absi(next.y)) <= AROUND and not reached.has(next)
						and not map.is_water(next.x, next.y)):
					reached[next] = true
					queue.append(next)
		var water := 0
		var missed := 0
		for row: int in range(-AROUND, AROUND + 1):
			for column: int in range(-AROUND, AROUND + 1):
				if map.is_water(column, row):
					water += 1
				elif not reached.has(Vector2i(column, row)) and maxi(absi(column), absi(row)) < AROUND - 12:
					missed += 1
				if map.ground_at(column, row) == GroundMap.PLANKS:
					bridges += 1
		check_equal(missed, 0, "world %d: squares you can't get to" % world)
		check(water > 200, "world %d has water (%d squares)" % [world, water])
	check(bridges > 20, "there are bridges")


func test_things_stand_on_grass() -> void:
	var map := _greenwood(3)
	var trees := 0
	for row: int in range(-AROUND, AROUND):
		for column: int in range(-AROUND, AROUND):
			var letter := map.thing_at(column, row)
			if letter.is_empty():
				continue
			if map.ground_at(column, row) != GroundMap.GRASS:
				check(false, "%s at %d, %d" % [letter, column, row])
				return
			trees += int(letter in ["o", "w", "m", "y", "e"])
	check(trees > 500, "and there are trees (%d)" % trees)


func test_a_world_comes_back_the_same() -> void:
	var map := _greenwood(5)
	var before := _drawing(map, Vector2i(40, -110))
	check(before != _drawing(map, Vector2i(-90, 50)), "it's different elsewhere")
	map.forget_far(Vector2(5000.0, 5000.0))
	check(before == _drawing(map, Vector2i(40, -110)), "the same after a long walk")
	map.begin(6)
	check(before != _drawing(map, Vector2i(40, -110)), "another night, another world")
	map.begin(5)
	# From another side: the order in which blocks are made may not matter.
	map.ground_at(100, -50)
	check(before == _drawing(map, Vector2i(40, -110)), "the same seed gives the same world")


## Every square of it: whether you can stand there, you can also get there, and nobody gets out.
func test_every_world_ends() -> void:
	for place: StringName in [&"greenwood", &"mine", &"marsh"]:
		for world: int in 2:
			var map := GroundMap.from_file("res://data/places/%s.json" % place) as WorldMap
			map.begin(world + 11)
			var most := int(map.edge.half + Edge.WAVY) + 3
			var reached: Dictionary[Vector2i, bool] = {map.start: true}
			var queue: Array[Vector2i] = [map.start]
			var widest := Rect2i(map.start, Vector2i.ZERO)
			while not queue.is_empty():
				var square: Vector2i = queue.pop_back()
				widest = widest.expand(square)
				for side: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
					var next := square + side
					if maxi(absi(next.x), absi(next.y)) <= most and not reached.has(next) and not map.is_blocked(next.x, next.y):
						reached[next] = true
						queue.append(next)
			check(maxi(absi(widest.position.x), absi(widest.end.x)) < most - 2, "%s: you can't walk out" % place)
			check(mini(widest.size.x, widest.size.y) > 190, "%s is large (%s)" % [place, widest.size])
			var missed := 0
			for row: int in range(-most, most + 1):
				for column: int in range(-most, most + 1):
					missed += int(not map.is_water(column, row) and not map.is_blocked(column, row) and not reached.has(Vector2i(column, row)))
			check(missed <= int(place == &"marsh") * 4, "%s: %d squares you can't get to" % [place, missed])


func test_nothing_ends_up_outside() -> void:
	for place: StringName in [&"greenwood", &"mine", &"marsh"]:
		var map := GroundMap.from_file("res://data/places/%s.json" % place) as WorldMap
		map.begin(4)
		var luck := RandomNumberGenerator.new()
		for turn: int in 40:
			var corner := Vector2.from_angle(turn * 0.7) * 150.0
			check(map.can_walk(map.nearest_walkable(corner)), "%s: a place to stand near %s" % [place, corner])
			check(map.nearest_walkable(corner).length() > 60.0, "and not back at the fire")
			var here := map.nearest_walkable(corner)
			check(map.can_walk(map.open_place(here, 20.0, 30.0, luck)), "room for a visitor near the edge")
			check(map.edge.has_inside(map.edge.spot_inside(here, 45.0, 7.0, luck), 7.0), "and for a treasure")


func test_enemies_come_at_the_edge() -> void:
	for place: StringName in [&"greenwood", &"mine", &"marsh"]:
		var map := GroundMap.from_file("res://data/places/%s.json" % place) as WorldMap
		map.begin(6)
		for corner: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1), Vector2(0, 1), Vector2(1, 0)]:
			var hero := map.nearest_walkable(corner * 200.0)
			var horde := Horde.new(EnemyKind.load_all(), map, 3)
			for tick: int in 60:  # the way to the hero is drawn bit by bit
				horde.tick(hero, Vector2.ZERO)
			for number: int in 30:
				horde.add(0, 5, hero, Vector2.ZERO)
			var stuck := 0
			for i: int in horde.count:
				stuck += int(not map.can_walk(Vector2(horde.x[i], horde.z[i])))
			check_equal(stuck, 0, "%s %s: all of them can walk" % [place, corner])


func test_recipes_with_mistakes_are_refused() -> void:
	var map := WorldMap.new()
	map._read({"paths": {}, "ponds": {}})
	check(not map.errors.is_empty(), "parts are missing")


func _drawing(map: WorldMap, corner: Vector2i) -> String:
	var drawing := ""
	for row: int in 48:
		for column: int in 48:
			drawing += map.ground_at(corner.x + column, corner.y + row) + map.thing_at(corner.x + column, corner.y + row)
	return drawing
