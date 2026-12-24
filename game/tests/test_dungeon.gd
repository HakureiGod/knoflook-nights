extends TestCase
## The old building in the forest: how often, where, and that it's in the way.


func test_how_often_and_where() -> void:
	var nights := 60
	var came := 0
	for night: int in nights:
		var map := _greenwood(night + 1)
		var dungeon := Dungeon.new(map, night + 1)
		var hero := Vector2(map.start) + Vector2(night, 0.0)
		dungeon.tick(100.0, hero)
		check(not dungeon.is_there(), "not right at the beginning")
		if dungeon.comes_at == INF:
			continue
		came += 1
		var ticks := 0
		while not dungeon.is_there() and ticks < 900:
			dungeon.tick(600.0, hero)
			ticks += 1
		check(dungeon.is_there(), "it finds a place, night %d" % night)
		check(dungeon.door().distance_to(hero) > 30.0, "out of sight")
		check(map.can_walk(dungeon.door()), "you can stand at the door")
		for row: int in dungeon.area.size.y:
			for column: int in dungeon.area.size.x:
				var square := dungeon.area.position + Vector2i(column, row)
				check(not map.is_wet(square.x, square.y) and not map.is_path(square.x, square.y), "on grass")
				check(not map.can_walk(Vector2(square) + Vector2(0.5, 0.5)), "nobody walks through it")
	check(came > nights * 0.5 and came < nights * 0.85, "about two in three nights: %d of %d" % [came, nights])


func test_enemies_walk_round_it() -> void:
	var map := _greenwood(3)
	var dungeon := Dungeon.new(map, 3)
	check(dungeon.look_for_place(Vector2(map.start), Vector2(30.0, 60.0), 2000), "there is room")
	var kinds := EnemyKind.load_all()
	var horde := Horde.new(kinds, map, 1)
	var hero := dungeon.door() + Vector2(0.0, 1.0)
	horde.add_at(0, 1000, Vector2(dungeon.door().x, dungeon.area.position.y - 2.0), Vector2.ZERO)
	horde.add_at(0, 1000, Vector2(dungeon.area.get_center()), Vector2.ZERO)
	horde.make_way(Rect2(dungeon.area))
	check(map.can_walk(Vector2(horde.x[1], horde.z[1])), "nobody gets walled in")
	var nearest := INF
	for tick: int in 30 * 40:
		horde.tick(hero, Vector2.ZERO)
		var place := Vector2(horde.x[0], horde.z[0])
		if Rect2(dungeon.area).has_point(place):
			check(false, "never inside the walls")
		nearest = minf(nearest, place.distance_to(hero))
	check(nearest < 1.5, "it gets to the hero: %.1f m" % nearest)


func test_the_forest_grows_back() -> void:
	var map := _greenwood(5)
	var dungeon := Dungeon.new(map, 5)
	check(dungeon.look_for_place(Vector2(map.start), Vector2(30.0, 60.0), 2000), "there is room")
	var yard := Dungeon.yard_of(dungeon.area)
	check(map.is_cleared(yard.position.x, yard.position.y), "nothing grows there")
	var block := Rect2i(EndlessMap.block_of(Vector2(dungeon.area.position)) * EndlessMap.BLOCK, Vector2i.ONE * EndlessMap.BLOCK)
	for item: Dictionary in Scenery.items_in(map, block):
		check(not Rect2(yard).grow(-0.5).has_point(Vector2(item.foot.x, item.foot.z)), "no tree in the yard")
	map.begin(6)
	check(not map.is_cleared(yard.position.x, yard.position.y), "gone in another night")


func _greenwood(world: int) -> EndlessMap:
	var map := GroundMap.from_file("res://data/places/greenwood.json") as EndlessMap
	map.begin(world)
	return map
