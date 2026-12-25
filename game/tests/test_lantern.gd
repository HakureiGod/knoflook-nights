extends TestCase
## The Lantern and the Lighthouse, and weapons that lie hidden in the world.

const HERO := Vector2(20.0, 20.0)
const TRY := "user://test_lantern.cfg"

var _kinds := EnemyKind.load_all()


func _begin() -> void:
	Memory.file = TRY
	Memory.wipe()
	Goals.begin_night()


func _end() -> void:
	Memory.wipe()
	Memory.file = Memory.FILE
	Memory.load_all()
	Goals.begin_night()


func _horde(places: Array[Vector2], map: GroundMap = GroundMap.from_rows(["."])) -> Horde:
	var horde := Horde.new(_kinds, map, 7)
	horde.clear()
	for place: Vector2 in places:
		horde.add_at(0, 100000, HERO + place, Vector2.ZERO)
	return horde


func _weapon(id: StringName, level: int = 1) -> LightWeapon:
	var weapon := LightWeapon.new()
	weapon.use(WeaponKind.find(WeaponKind.load_all(), id).at_level(level))
	return weapon


func test_the_beam_comes_by_everyone_and_leaves_them_burning() -> void:
	var places: Array[Vector2] = []
	for number: int in 8:
		places.append(Vector2.from_angle(TAU * number / 8.0) * 3.0)
	places.append(Vector2(9.0, 0.0))
	var horde := _horde(places)
	var weapon := _weapon(&"lantern")
	weapon.tick(horde, HERO)
	weapon.tick(horde, HERO)
	check(horde.health[0] < 100000 and horde.is_burning(0), "where it points it hurts at once")
	check_equal(horde.health[4], 100000, "not behind the hero")
	for tick: int in ceili(weapon.kind.turn_seconds * 30.0):
		horde._ticks += 1
		weapon.tick(horde, HERO)
	for number: int in 8:
		check(horde.health[number] < 100000, "number %d had its turn" % number)
	check_equal(horde.health[8], 100000, "but not from too far away")
	weapon.free()


func test_more_beams_and_wider_ones() -> void:
	var first := WeaponKind.find(WeaponKind.load_all(), &"lantern")
	var last := first.at_level(first.most_levels())
	check_equal(last.count, 3, "three beams")
	check(last.width > first.width and last.reach > first.reach + 1.0, "wider and longer")
	check(last.count * last.width < 360.0, "with dark in between")
	var light := Light.new()
	light.count = 3
	light.half = 0.3
	light.reach = 5.0
	for number: int in 3:
		check(light.touches(Vector2.from_angle(TAU * number / 3.0) * 3.0, 0.1), "beam %d" % number)
		check(not light.touches(Vector2.from_angle(TAU * (number + 0.5) / 3.0) * 3.0, 0.1), "and not beside it")


func test_rock_stops_the_light() -> void:
	var map := GroundMap.from_file("res://data/places/mine.json") as EndlessMap
	map.begin(2)
	var light := Light.new()
	light.reach = 14.0
	var from := Vector2(0.5, 0.5)
	light.look(map, from, true)
	var stopped := 0
	for number: int in Light.TURNS:
		var way := Vector2.from_angle(TAU * number / Light.TURNS)
		var end := light.ends[number] - Light.INTO_ROCK
		if light.ends[number] >= 15.0:
			continue
		stopped += 1
		var last := from + way * (end + 0.01)
		check(map.is_rock(floori(last.x), floori(last.y)), "it ends at rock")
		var step := 0.0
		while step < end - 0.02:
			var at := from + way * step
			check(not map.is_rock(floori(at.x), floori(at.y)), "and not before")
			step += 0.1
	check(stopped > 60, "most of the cave's wall is near (%d)" % stopped)
	var open := Light.new()
	open.reach = 10.0
	open.look(GroundMap.from_rows(["."]), from)
	check(open.gets_to(1.0, 10.0), "outside nothing stops it")


func test_the_lighthouse_flashes_after_a_turn() -> void:
	var horde := _horde([Vector2(3.0, 1.0)])
	var weapon := _weapon(&"lighthouse")
	var flashes: Array[int] = [0]
	weapon.struck.connect(func(_sound: StringName) -> void: flashes[0] += 1)
	for tick: int in ceili(weapon.kind.turn_seconds * 30.0 * 2.0) + 2:
		weapon.tick(horde, HERO)
	check_equal(flashes[0], 2, "once a turn")
	weapon.free()


func test_a_hot_fire_is_not_put_out_by_a_small_one() -> void:
	var horde := _horde([Vector2(3.0, 0.0)])
	var weapons := WeaponKind.load_all()
	horde.ignite(HERO + Vector2(3.0, 0.0), WeaponKind.find(weapons, &"fireball").at_level(8))
	var hot := horde._burns_for[0]
	horde._set_on_fire(0, WeaponKind.find(weapons, &"lantern"))
	check_equal(horde._burns_for[0], hot, "still as hot")
	check_equal(horde._burners[horde._burns_by[0]], &"fireball", "and still the Fireball's")


func test_what_lies_hidden_where() -> void:
	_begin()
	check_equal(Hidden.wanted(Places.MINE).id, &"lantern", "the Lantern in the mine")
	check_equal(Hidden.wanted(Places.FIRST).id, &"fishing_line", "the Fishing Line in Greenwood")
	Memory.keep_weapon(&"fishing_line")
	Memory.load_all()
	check_equal(Hidden.wanted(Places.FIRST).id, &"fireball", "then the Fireball")
	Goals.count(&"dawn")
	check_equal(Hidden.wanted(Places.FIRST), null, "a goal opens it as well")
	for weapon: WeaponKind in WeaponKind.load_all():
		check(weapon.found_in == &"" or not weapon.is_special(), "%s is no evolution" % weapon.id)
	_end()


func test_you_can_walk_to_it() -> void:
	_begin()
	for where: StringName in [Places.FIRST, Places.MINE]:
		for seed_number: int in [1, 2, 3, 4]:
			var map := GroundMap.from_file("res://data/places/%s.json" % where) as EndlessMap
			map.begin(seed_number)
			var hidden := Hidden.new(map, where, seed_number)
			var calls := 0
			while not hidden.settle() and calls < 500:
				calls += 1
			check(calls > 3 and calls < 500, "in small steps (%d)" % calls)
			check(map.can_walk(hidden.place), "it lies on the ground")
			var away := hidden.place.distance_to(Vector2(map.start))
			check(away > 14.0 and away < 80.0, "a walk away (%.0f metres)" % away)
			check(_can_get_there(map, hidden.place), "%s %d: you can get there" % [where, seed_number])
	_end()


func _can_get_there(map: EndlessMap, place: Vector2) -> bool:
	var goal := Vector2i(place.floor())
	var seen: Dictionary[Vector2i, bool] = {map.start: true}
	var rim: Array[Vector2i] = [map.start]
	while not rim.is_empty() and seen.size() < 20000:
		var next_rim: Array[Vector2i] = []
		for square: Vector2i in rim:
			for way: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
				var next := square + way
				if next == goal:
					return true
				if not seen.has(next) and not map.is_blocked(next.x, next.y):
					seen[next] = true
					next_rim.append(next)
		rim = next_rim
	return false


func test_finding_it_in_a_night() -> void:
	_begin()
	var tests := Settings.tests
	Settings.tests = true
	var tree := Engine.get_main_loop() as SceneTree
	var field: TestField = load("res://features/menus/game.tscn").instantiate()
	tree.root.add_child(field)
	await tree.process_frame
	field._travel(Places.MINE)
	field._begin_night()
	var build := field._level_up.build
	check(&"lantern" in build.locked, "no card yet")
	field._take_weapon(&"lantern")
	check(field._treasure_show.visible, "it is shown")
	check(build.level_of(&"lantern") == 1 and &"lantern" not in build.locked, "you have it at once")
	check(field._arsenal._weapons.has(&"lantern"), "and it shines")
	check(&"lantern" in Memory.weapons, "for good")
	field._begin_night()
	check(&"lantern" not in field._level_up.build.locked, "the next night it's a card")
	check_equal(field._hidden.weapon, null, "and lies there no more")
	field.free()
	tree.paused = false
	Settings.tests = tests
	_end()
