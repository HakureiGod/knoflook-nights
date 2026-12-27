extends TestCase
## The map of the world: a fog that goes where you have been, and what it shows.


func _world(place: StringName) -> WorldMap:
	var map := GroundMap.from_file("res://data/places/%s.json" % place) as WorldMap
	map.begin(3)
	return map


func _finish(explored: Explored) -> void:
	while not explored.is_done():
		explored.work()


func test_the_fog_goes_where_you_have_been() -> void:
	for where: StringName in [&"greenwood", &"mine", &"marsh"]:
		var map := _world(where)
		var explored := Explored.new(map)
		var start := explored.middle()
		check(explored.sees(start + Vector2(12.0, 0.0)), "%s: round the fire" % where)
		var far := start + Vector2(40.0, 0.0)
		check(not explored.sees(far), "not further away")
		explored.look(far)
		check(explored.sees(far) and explored.sees(far + Vector2(0.0, 8.0)), "until you were there")
		check(not explored.sees(far + Vector2(0.0, Explored.SIGHT + 1.0)), "but not past what you can see")
		explored.look(start)
		check(explored.sees(far), "and it stays")
		_finish(explored)
		var drawn := 0
		for y: int in Explored.SIZE:
			for x: int in Explored.SIZE:
				var place := Vector2(x, y) + start.floor() - Vector2.ONE * Explored.SIZE / 2.0 + Vector2(0.5, 0.5)
				var is_drawn := explored.picture.get_pixel(x, y).a > 0.5
				drawn += int(is_drawn)
				if is_drawn != explored.sees(place):
					check(false, "drawn is what was seen: %d, %d" % [x, y])
					return
		check(drawn > 1000, "a good part (%d)" % drawn)


func test_the_whole_world_fits() -> void:
	var map := _world(&"greenwood")
	var explored := Explored.new(map)
	check(map.edge.half * 2.0 + Edge.WAVY * 2.0 <= MapScreen.ACROSS, "on the large map")
	for corner: Vector2 in [Vector2(-1.0, -1.0), Vector2(1.0, 1.0)]:
		explored.look(explored.middle() + corner * map.edge.half)  # as far as anyone can come
	check(MapScreen.ACROSS + SmallMap.ACROSS <= Explored.SIZE, "and the small one never shows past the picture")
	check(not explored.sees(Vector2(9000.0, 0.0)), "a dungeon's room is nowhere on it")


func test_visitors_come_where_you_have_been() -> void:
	var map := _world(&"greenwood")
	var explored := Explored.new(map)
	var hero := explored.middle()
	for step: int in 40:
		hero = map.nearest_walkable(hero + Vector2(1.0, 0.0))
		explored.look(hero)
	var known := 0
	for luck: int in 20:
		var visitors := Visitors.new(luck)
		visitors.explored = explored
		visitors.invite(hero, map)
		known += int(explored.sees(visitors.guest.place))
	check(known >= 15, "nearly always (%d of 20)" % known)


func _open_field() -> TestField:
	var tree := Engine.get_main_loop() as SceneTree
	var field: TestField = load("res://features/world/test_field.tscn").instantiate()
	tree.root.add_child(field)
	await tree.process_frame
	while not field._layout.is_done():
		field._layout.work(100000)
	return field


func test_only_what_you_found_is_on_it() -> void:
	var field := await _open_field()
	var hidden := 0
	for mark: TreasureMap.Mark in field._treasure.marks:
		hidden += int(not field._explored.sees(mark.place) and not mark.is_known)
	check(hidden >= 5, "most lie in the fog")
	check_equal(field._things_found()[&"treasure"].size(), 10 - hidden, "and are not on the map")
	check(field._treasure.marks[0].is_known and field._treasure.marks.filter(func(mark: TreasureMap.Mark) -> bool: return mark.is_known).size() == 1,
		"only the first X is known from the start")
	check(not field._things_found().has(&"dungeon"), "nor is the dungeon")
	field._explored.look(field._dungeon.door())
	check(field._things_found().has(&"dungeon"), "until you were near")
	for mark: TreasureMap.Mark in field._treasure.marks:
		field._explored.look(mark.place)
	check_equal(field._things_found()[&"treasure"].size(), 10, "all of them")
	check_equal(field._nearest_of(field._seen_treasures()).size(), 1, "and one arrow")
	field.free()


func test_a_tap_opens_it_and_the_night_waits() -> void:
	var field := await _open_field()
	var tree := field.get_tree()
	field._small_map.pressed.emit()
	check(field._map_screen.visible and tree.paused, "the game stands still")
	field._pause()
	check(not field._pause_screen.visible, "nothing on top of it")
	field._map_screen.close()
	check(not field._map_screen.visible, "closed")
	check(field._pause_screen.is_counting() and tree.paused, "first the countdown")
	field._pause_screen.stop()
	field._pause_screen.went_on.emit()
	check(not tree.paused, "and on it goes")
	field.free()
