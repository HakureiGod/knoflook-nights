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


func test_every_room_can_be_walked_through() -> void:
	var map := _greenwood(3)
	for look: Dungeon.Look in Dungeon.new(map).looks:
		var room := DungeonRoom.new(Vector2i(5, 5), look.pillars)
		map.indoors = room
		check(look.pillars.size() >= 4, "%s has pillars" % look.id)
		for pillar: Vector2i in room.pillars:
			check(room.area.grow(-1).has_point(pillar), "they stand free of the wall")
			check(not map.can_walk(Vector2(pillar) + Vector2(0.5, 0.5)), "and in the way")
			check(absf(pillar.x + 0.5 - room.door().x) > 1.6, "but not on the carpet")
		check(map.can_walk(room.inside()) and map.can_walk(room.door() + Vector2(0.0, 0.5)), "in and out")
		check(not map.can_walk(room.door() + Vector2(3.0, 0.5)), "not through the wall")
		check(not map.can_walk(room.door() + Vector2(0.0, 1.5)), "nor past the door")


func test_the_gate() -> void:
	var map := _greenwood(3)
	var dungeon := Dungeon.new(map, 3)
	check(dungeon.look_for_place(Vector2(map.start), Vector2(30.0, 60.0), 2000), "there is room")
	var hero := dungeon.door() - Vector2(0.0, 0.3)
	for tick: int in 60:
		dungeon.move_gate(hero, false)
	check(not dungeon.is_entering(hero), "closed during a boss fight")
	dungeon.move_gate(hero, true)
	check(not dungeon.is_entering(hero), "it has to go up first")
	for tick: int in 30:
		dungeon.move_gate(hero, true)
	check(dungeon.is_entering(hero), "open")
	check(not dungeon.is_entering(hero + Vector2(2.0, 0.0)), "only through the gate")
	for tick: int in 30:
		dungeon.move_gate(hero + Vector2(0.0, 12.0), true)
	check(dungeon.gate == 0.0, "and it closes behind you")


func test_in_and_out() -> void:
	var tree := Engine.get_main_loop() as SceneTree
	var field: TestField = load("res://features/world/test_field.tscn").instantiate()
	tree.root.add_child(field)
	await tree.process_frame
	field._health.keep_safe(1000.0)
	check(field._dungeon.look_for_place(field._hero.place, Vector2(12.0, 60.0), 2000), "there is room")
	field._hero.place = field._dungeon.door()
	for number: int in 12:
		field._horde.add(0, 5000, field._hero.place, Vector2.ZERO)
	_walk(field, Vector2.UP, 90)
	check(field._is_inside, "walked in")
	check(field._horde.count == 0, "alone")
	var waiting: int = field._horde._parked[&"count"]
	check(waiting >= 12, "%d wait outside" % waiting)
	var seconds := field._waves.seconds
	field._waves.seconds = 299.0  # a boss is due while the hero is inside
	_walk(field, Vector2.LEFT, 240)
	check(field._waves.seconds > 302.0 and seconds < 299.0, "the clock goes on")
	check(Rect2(field._dungeon.room.area).has_point(field._hero.place), "the walls hold")
	check(field._boss == null and field._boss_due < 0, "the boss waits too")
	field._hero.place = field._dungeon.room.inside()
	field._level_up.build.gold = 7
	_walk(field, Vector2.DOWN, 60)
	check(not field._is_inside and field._map.indoors == null, "walked out")
	check(field._hero.place.distance_to(field._dungeon.door()) < 6.0, "at the gate")
	check(field._horde.count >= waiting, "they are still there")
	field._hero.place = field._dungeon.door()
	field._waves.is_quiet = false
	field._begin_night()
	check(not field._is_inside and field._land.visible and not field._room_view.visible, "a new night begins outside")
	tree.paused = false
	field.free()


func _walk(field: TestField, way: Vector2, frames: int) -> void:
	field._steering.press(0, Vector2(300.0, 300.0))
	field._steering.drag(Vector2(300.0, 300.0) + way * 100.0)
	for frame: int in frames:
		field._process(1.0 / 60.0)
	field._steering.release()
