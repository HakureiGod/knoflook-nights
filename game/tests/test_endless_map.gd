extends TestCase
## The world without an end: you can never get stuck, and it stays the same when you come back.

const AROUND := 80  # squares to every side
const WORLDS := 4


func _greenwood(world: int) -> EndlessMap:
	var map := GroundMap.from_file("res://data/places/greenwood.json") as EndlessMap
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
	var before := _drawing(map, Vector2i(200, -300))
	check(before != _drawing(map, Vector2i(-200, 300)), "it's different elsewhere")
	map.forget_far(Vector2(5000.0, 5000.0))
	check(before == _drawing(map, Vector2i(200, -300)), "the same after a long walk")
	map.begin(6)
	check(before != _drawing(map, Vector2i(200, -300)), "another night, another world")
	map.begin(5)
	# From another side: the order in which blocks are made may not matter.
	map.ground_at(260, -240)
	check(before == _drawing(map, Vector2i(200, -300)), "the same seed gives the same world")


func test_recipes_with_mistakes_are_refused() -> void:
	var map := EndlessMap.new()
	map._read({"paths": {}, "ponds": {}})
	check(not map.errors.is_empty(), "parts are missing")


func _drawing(map: EndlessMap, corner: Vector2i) -> String:
	var drawing := ""
	for row: int in 48:
		for column: int in 48:
			drawing += map.ground_at(corner.x + column, corner.y + row) + map.thing_at(corner.x + column, corner.y + row)
	return drawing
