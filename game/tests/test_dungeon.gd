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
			check(absf(pillar.x + 0.5 - room.door().x) > 1.6, "but not in the way to the door")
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
	field._level_up.build.level = 40  # so the cloves never give a level-up, which holds the door
	check(field._dungeon.look_for_place(field._hero.place, Vector2(12.0, 60.0), 2000), "there is room")
	field._hero.place = field._dungeon.door()
	for number: int in 12:
		field._horde.add(0, 5000, field._hero.place, Vector2.ZERO)
	_walk(field, Vector2.UP, 90)
	check(field._is_inside, "walked in")
	check(field._horde.count == field._horde.standing, "nobody there but candles")
	var waiting: int = field._horde._parked[&"count"]
	check(waiting >= 12, "%d wait outside" % waiting)
	field._dungeon.fight.state = DungeonFight.WON  # only walking, here
	field._dungeon.room.is_closed = false
	field._horde.count = 0
	field._horde.standing = 0
	field._dungeon.fight.coming.clear()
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
	check(field._horde.count - field._horde.standing >= 12, "they are still there")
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


func test_candles_break_for_good() -> void:
	var tree := Engine.get_main_loop() as SceneTree
	var field: TestField = load("res://features/world/test_field.tscn").instantiate()
	tree.root.add_child(field)
	await tree.process_frame
	field._health.keep_safe(1000.0)
	field._level_up.build.level = 40  # so the cloves from the candles never give a level-up, which holds the door
	field._waves.is_quiet = true
	var dungeon := field._dungeon
	check(dungeon.look_for_place(field._hero.place, Vector2(12.0, 60.0), 2000), "there is room")
	field._hero.place = dungeon.door() + Vector2(0.0, 1.0)
	_walk(field, Vector2.ZERO, 300)  # the garlic cloud reaches them
	check(dungeon.light_at_door() == 0.0, "all four at the gate are broken")
	check(_candles_of(field) == 0, "and gone")
	field._hero.place = dungeon.door() - Vector2(0.0, 0.3)
	field._waves.is_quiet = false
	_walk(field, Vector2.ZERO, 60)
	check(field._is_inside, "inside")
	check(_candles_of(field) >= 6, "%d candles burn inside" % _candles_of(field))
	field._hero.place = dungeon.room.candle_places()[0] + Vector2(0.0, 1.0)
	_walk(field, Vector2.ZERO, 300)
	var left := dungeon.candles.filter(func(candle: Dungeon.Candle) -> bool: return candle.is_inside and not candle.is_broken)
	check(left.size() == 7, "one broke, %d burn" % left.size())
	check(not field._horde.has_at(field._candle, dungeon.room.candle_places()[0]), "and it doesn't come back")
	tree.paused = false
	field.free()


func _candles_of(field: TestField) -> int:
	var found := 0
	for i: int in field._horde.count:
		found += int(field._horde.kind[i] == field._candle)
	return found


func test_the_fight() -> void:
	var map := _greenwood(3)
	var dungeon := Dungeon.new(map, 3)
	check(dungeon.look_for_place(Vector2(map.start), Vector2(30.0, 60.0), 2000), "there is room")
	var kinds := EnemyKind.load_all()
	var waves := Waves.from_file("res://data/waves/greenwood.json", kinds)
	waves.seconds = 480.0
	var horde := Horde.new(kinds, map, 1)
	var room := dungeon.room
	var fight := dungeon.fight
	map.indoors = room
	horde.park()
	var began: Array[int] = []
	fight.wave_began.connect(func(number: int) -> void: began.append(number))
	var hero := room.inside()
	fight.tick(horde, hero, waves)
	check(not room.is_closed, "it waits until the hero is in")
	hero = Vector2(room.area.get_center())
	var sizes := PackedInt32Array([0, 0, 0])
	var seen: Dictionary = {}
	for tick: int in 30 * 60:
		fight.tick(horde, hero, waves)
		for one: DungeonFight.Coming in fight.coming:
			if not seen.has(one):
				seen[one] = true
				sizes[fight.wave - 1] += 1
				check(map.can_walk(one.place), "on the floor")
				check(one.place.distance_to(hero) >= DungeonFight.AWAY, "not on top of the hero")
				check(not kinds[one.kind].flies() and not kinds[one.kind].is_boss, "someone who walks")
		horde.tick(hero, Vector2.ZERO)
		if tick == 60:
			check(room.is_closed and not map.can_walk(room.door() + Vector2(0.0, 0.5)), "nobody gets out")
		for i: int in horde.count:
			if not room.is_floor(Vector2i(floori(horde.x[i]), floori(horde.z[i]))):
				check(false, "nobody walks through a wall")
		if tick % 150 == 149:
			horde.count = 0
			horde.standing = 0
		if fight.state == DungeonFight.BOSS:
			break
	check_equal(began, [1, 2, 3] as Array[int], "three waves")
	check(sizes[0] >= 8 and sizes[1] > sizes[0] and sizes[2] >= sizes[1] and sizes[2] <= 75, "bigger and bigger: %s" % sizes)
	check(fight.state == DungeonFight.BOSS and room.is_closed, "then the mini-boss, with the door closed")
	check(map.can_walk(fight.boss_place(hero)) and fight.boss_place(hero).distance_to(hero) >= DungeonFight.AWAY, "not on top of the hero")
	fight.boss_is_beaten()
	check(fight.state == DungeonFight.WON and not room.is_closed, "then the door opens")
	fight.tick(horde, hero, waves)
	check(fight.coming.is_empty(), "and it stays quiet")


func test_the_lantern_of_the_gravekeeper() -> void:
	var looks: Array[Texture2D] = [load(LanternView.PICTURE)]
	var bursts := Bursts.new(looks)
	var lantern := LanternView.new(bursts, 0)
	lantern.circle(Vector2.INF, 0.1)
	check_equal(lantern.light, 0.0, "nothing before he is there")
	for number: int in 120:
		lantern.circle(Vector2(10.0, 10.0), 0.05)
		check(Vector2(lantern.place.x, lantern.place.z).distance_to(Vector2(10.0, 10.0)) <= LanternView.ROUND.x + 0.01, "it stays with him")
	check_equal(lantern.light, 1.0, "it burns")
	for number: int in 20:
		lantern.circle(Vector2.INF, 0.05)
	check_near(lantern.light, LanternView.DIM, 0.01, "dim while he is in the floor")
	lantern.fall()
	lantern._process(BossFall.SHAKE_SECONDS + 0.1)
	check(bursts._bits.size() > 100, "it crumbles")
	lantern._process(Bursts.CRUMBLE_SECONDS)
	check(lantern.light == 0.0 and lantern.multimesh.visible_instance_count == 0, "and is gone")
	lantern.free()
	bursts.free()
