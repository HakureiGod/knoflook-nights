extends TestCase
## The Old Mine: caves and tunnels without an end, where nobody gets stuck.

const AROUND := 80  # squares to every side
const WALKED := 130  # further than that, because the way to a cave may lead round
const WORLDS := 3
const MINE := "res://data/places/mine.json"


func _mine(world: int) -> EndlessMap:
	var map := GroundMap.from_file(MINE) as EndlessMap
	map.begin(world)
	return map


func test_the_recipe_is_right() -> void:
	var map := _mine(1)
	check_equal(map.errors.size(), 0, "no errors")
	check(map.is_underground(), "it lies in a mountain")
	map.travel("res://data/places/greenwood.json")
	map.begin(1)
	check(not map.is_underground() and map.errors.is_empty(), "and back to the forest")
	check(not map.is_rock(20, 20), "without rock")


func test_every_cave_can_be_reached() -> void:
	for world: int in range(1, WORLDS + 1):
		var map := _mine(world)
		var reached: Dictionary[Vector2i, bool] = {map.start: true}
		var queue: Array[Vector2i] = [map.start]
		while not queue.is_empty():
			var square: Vector2i = queue.pop_back()
			for side: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
				var next := square + side
				if maxi(absi(next.x), absi(next.y)) <= WALKED and not reached.has(next) and not map.is_blocked(next.x, next.y):
					reached[next] = true
					queue.append(next)
		var open := 0
		var missed := 0
		for row: int in range(-AROUND, AROUND + 1):
			for column: int in range(-AROUND, AROUND + 1):
				if not map.is_rock(column, row):
					open += 1
					missed += int(not reached.has(Vector2i(column, row)) and maxi(absi(column), absi(row)) < 50)
		check_equal(missed, 0, "world %d: squares you can't get to" % world)
		var part := open / pow(AROUND * 2 + 1, 2)
		check(part > 0.3 and part < 0.65, "world %d is part rock, part caves (%.2f)" % [world, part])


func test_there_is_room_for_the_fire() -> void:
	for world: int in range(1, 9):
		var map := _mine(world)
		for row: int in range(-4, 7):
			for column: int in range(-5, 6):
				if map.is_blocked(column, row):
					check(false, "world %d: rock at %d, %d" % [world, column, row])
					return
	check(true, "the hero's fire stands in an open cave")


func test_it_comes_back_the_same() -> void:
	var map := _mine(5)
	var before := ""
	for row: int in range(-20, 20):
		for column: int in range(-20, 20):
			before += map.ground_at(column, row) + map.thing_at(column, row)
	map.ground_at(2000, 2000)
	map.forget_far(Vector2(2000.0, 2000.0))
	var after := ""
	for row: int in range(19, -21, -1):  # in another order
		var line := ""
		for column: int in range(-20, 20):
			line += map.ground_at(column, row) + map.thing_at(column, row)
		after = line + after
	check(before == after, "the same rock and the same lamps")


func test_things_stand_on_the_floor() -> void:
	var map := _mine(3)
	var lamps := 0
	var crystals := 0
	for row: int in range(-AROUND, AROUND):
		for column: int in range(-AROUND, AROUND):
			var letter := map.thing_at(column, row)
			if letter.is_empty():
				continue
			if map.is_rock(column, row):
				check(false, "%s in the rock at %d, %d" % [letter, column, row])
				return
			if letter == Caves.LAMP:
				lamps += 1
				check(RockMesh.height_at(map, column, row - 1) == Caves.HIGH, "a lamp hangs on a high wall")
			crystals += int(letter in Caves.CRYSTALS)
	check(lamps > 40 and crystals > 40, "there is light (%d lamps, %d crystals)" % [lamps, crystals])
	for y: int in range(-4, 4):
		for x: int in range(-4, 4):
			var object := map.object_in(Vector2i(x, y))
			check(object.is_empty() or map.can_walk(object.place), "what breaks stands where you can reach it")


func test_enemies_find_you() -> void:
	var kinds := EnemyKind.load_all()
	for world: int in range(1, 4):
		var map := _mine(world)
		var horde := Horde.new(kinds, map, world)
		var slime := EnemyKind.find(kinds, &"slime_blue")
		var circles := map._caves._hall(Vector2i.ZERO)
		var hero := Vector2(circles[-8].x, circles[-8].y)  # in a tunnel
		horde._way_finder.tick(hero, true)
		for number: int in 40:
			horde.add(slime, 1000, hero, Vector2.ZERO)
		var near := 0
		for tick: int in 30 * 25:
			horde.tick(hero, Vector2.ZERO)
		for i: int in horde.count:
			near += int(Vector2(horde.x[i], horde.z[i]).distance_to(hero) < 6.0)
			check(not map.is_blocked(floori(horde.x[i]), floori(horde.z[i])), "nobody stands in the rock")
		check(near >= 32, "world %d: %d of 40 have found you" % [world, near])


func test_nothing_is_in_the_way_of_the_camera() -> void:
	for world: int in range(1, 5):
		var map := GroundMap.from_file(MINE) as EndlessMap
		map.begin(world)
		var rocks := 0
		for row: int in range(-49, -13):
			for column: int in range(-3, 4):
				rocks += int(map.is_rock(column, row))
		check_equal(rocks, 0, "world %d: the way to the tunnel is free" % world)
