extends TestCase
## Who lives in the Old Mine, their webs, and the mine carts.

const HERO := Vector2(20.0, 20.0)
const MINE := "res://data/places/mine.json"

var _kinds := EnemyKind.load_all()


func _horde(map: GroundMap = null) -> Horde:
	var horde := Horde.new(_kinds, map if map != null else GroundMap.from_rows(["."]), 7)
	horde.clear()
	return horde


func _put(horde: Horde, id: StringName, place: Vector2, health: int = 1000) -> int:
	horde.add_at(EnemyKind.find(_kinds, id), health, place, Vector2.ZERO)
	return horde.count - 1


func _mine(world: int) -> WorldMap:
	var map := GroundMap.from_file(MINE) as WorldMap
	map.begin(world)
	return map


func _some_line(map: WorldMap) -> Rails.Line:
	for y: int in range(-3, 4):
		for x: int in range(-3, 4):
			if map.rails_in(Vector2i(x, y)) != null:
				return map.rails_in(Vector2i(x, y))
	return null


func test_a_mole_digs_shakes_and_comes_up() -> void:
	var horde := _horde()
	_put(horde, &"mole", HERO + Vector2(9.0, 0.0), 77)
	var was_under := false
	var shook := 0
	var hurt_early := false
	var came_up := false
	for tick: int in 30 * 9:
		horde.tick(HERO, Vector2.ZERO)
		if not horde.burrows.all.is_empty():
			was_under = true
			check_equal(horde.count, 0, "nobody can hit it now")
			check_equal(horde.crowd(), 1, "but it counts")
			shook += int(horde.burrows.all[0].shakes > 0.0)
			hurt_early = hurt_early or horde.touch_damage(HERO) > 0
		elif was_under and horde.count == 1 and horde.rising[0] == 0.0:
			came_up = true
			break
	check(was_under and came_up, "down and up again")
	check(shook >= 20, "with a warning (%d ticks)" % shook)
	check(not hurt_early, "it hurts nobody from below")
	check_equal(horde.health[0], 77, "it keeps its health")
	check(Vector2(horde.x[0], horde.z[0]).distance_to(HERO) < 2.0, "right by the hero")


func test_a_mole_looks_at_the_hero() -> void:
	var horde := _horde()
	var i := _put(horde, &"mole", HERO, 10)
	var view := HordeView.new(horde, _kinds, 10)
	view.show_horde(1.0, HERO.x - 3.0)
	var at := i * HordeView.FLOATS + 12
	var left := view._numbers.slice(at, at + 4)
	view.show_horde(1.0, HERO.x + 3.0)
	check(left != view._numbers.slice(at, at + 4), "it has a picture for either side")
	view.free()


func test_moles_dig_through_rock_and_come_up_on_the_floor() -> void:
	var map := _mine(2)
	var horde := _horde(map)
	var hero := Vector2(0.5, 0.5)
	for number: int in 8:
		horde.burrows.add(EnemyKind.find(_kinds, &"mole"), 1000, hero + Vector2.from_angle(number) * 25.0)
	for tick: int in 30 * 12:
		horde.tick(hero, Vector2.ZERO)
		for i: int in horde.count:
			check(not horde.is_in_rock(i), "never in the rock")
	check_equal(horde.crowd(), 8, "nobody got lost")


func test_a_rock_slime_splits_once() -> void:
	var horde := _horde()
	horde.health_part = 3.0
	var i := _put(horde, &"rock_slime", HERO + Vector2(3.0, 0.0), 1)
	horde.wound(i, HERO, 5)
	check_equal(horde.count, 0, "it is gone")
	horde.tick(HERO, Vector2.ZERO)
	check_equal(horde.count, 2, "and there are two")
	for half: int in 2:
		check_equal(_kinds[horde.kind[half]].id, &"rock_small", "small ones")
		check_equal(horde.health[half], 27, "as strong as this minute asks")
	horde.kill(1, HERO)
	horde.kill(0, HERO)
	horde.tick(HERO, Vector2.ZERO)
	check_equal(horde.count, 0, "which don't split again")


func test_a_crystal_bat_shows_itself_long_before_it_dives() -> void:
	var horde := _horde()
	_put(horde, &"crystal_bat", HERO + Vector2(5.0, 0.0))
	var ready := 0
	for tick: int in 30 * 8:
		horde.tick(HERO, Vector2.ZERO)
		ready += int(horde.mood[0] == Flight.READY)
		if horde.mood[0] == Flight.DIVE:
			break
	check(ready >= 24, "%d ticks of light" % ready)


func test_a_spider_lays_webs_and_then_attacks() -> void:
	var horde := _horde()
	_put(horde, &"spider", HERO + Vector2(6.0, 0.0))
	var most := 0
	var is_near := false
	for tick: int in 30 * 20:
		horde.tick(HERO, Vector2.ZERO)
		most = maxi(most, horde.webs.all.size())
		if horde.touch_damage(HERO) > 0:
			is_near = true
			break
	check_equal(most, Horde.WEBS, "its webs")
	check(is_near, "then it comes for the hero")


func test_a_web_slows_the_hero_and_tears() -> void:
	var webs := Webs.new()
	check(webs.lay(HERO), "there is room for one")
	check(not webs.lay(HERO + Vector2(0.5, 0.0)), "but not for another right there")
	webs.tick(HERO + Vector2(5.0, 0.0))
	check_equal(webs.hero_part(), 1.0, "it's nowhere near")
	webs.tick(HERO)
	check_equal(webs.hero_part(), Webs.SLOW, "now the hero is in it")
	for tick: int in 30:
		webs.tick(HERO)
	check_equal(webs.hero_part(), 1.0, "it tore")
	for tick: int in 30:
		webs.tick(HERO)
	check(webs.all.is_empty(), "and is gone")


func test_a_ghost_goes_through_rock() -> void:
	var map := _mine(1)
	var hero := Vector2(0.5, 0.5)
	var from := Vector2.INF
	for number: int in 64:  # behind a wall
		var place := hero + Vector2.from_angle(TAU * number / 64.0) * 15.0
		if map.is_rock(floori(place.x), floori(place.y)):
			from = place
	var horde := _horde(map)
	_put(horde, &"ghost_miner", from)
	check(horde.is_in_rock(0), "it begins in the rock")
	for tick: int in 30 * 14:
		horde.tick(hero, Vector2.ZERO)
	check(horde.touch_damage(hero) > 0, "and comes straight at the hero")


func test_rails_go_from_wall_to_wall() -> void:
	var found := 0
	for world: int in range(1, 4):
		var map := _mine(world)
		check(map.rails_in(Vector2i.ZERO) == null, "none at the fire")
		for y: int in range(-3, 4):
			for x: int in range(-3, 4):
				var line := map.rails_in(Vector2i(x, y))
				if line == null:
					continue
				found += 1
				var squares := line.squares()
				for row: int in range(squares.position.y, squares.end.y):
					for column: int in range(squares.position.x, squares.end.x):
						check(not map.is_rock(column, row), "rails on the floor")
						check_equal(map.thing_at(column, row), "", "with nothing on them")
				for end: Vector2 in [line.from - line.way(), line.to + line.way()]:
					check(map.is_rock(floori(end.x), floori(end.y)), "and rock at both ends")
	check(found > 50, "many caves have rails (%d of 147)" % found)


func test_a_cart_warns_then_hits_everyone_on_the_rails() -> void:
	var map := _mine(1)
	var line := _some_line(map)
	var middle := (line.from + line.to) * 0.5
	var beside := middle + line.way().orthogonal() * 1.5
	var horde := _horde(map)
	var on_rails := _put(horde, &"rock_small", middle)
	var bat := _put(horde, &"crystal_bat", middle)
	var ghost := _put(horde, &"ghost_miner", middle + line.way())
	var carts := Carts.new(map)
	carts.send(line)
	var cart := carts.all[0]
	var hit_at := -1
	var beside_hit := false
	for tick: int in 200:
		if carts.all.is_empty():
			break
		if carts.tick(horde, middle) > 0 and hit_at < 0:
			hit_at = tick
		beside_hit = beside_hit or carts._touches(cart, beside, Horde.HERO_RADIUS)
	check(hit_at > Carts.WARNING * 30, "first a warning, then the hit (tick %d)" % hit_at)
	check(not beside_hit, "a step aside is enough")
	check_equal(horde.health[on_rails], 940, "the slime was hit once")
	check_equal(horde.health[bat], 1000, "the bat flies above it")
	check_equal(horde.health[ghost], 1000, "and it goes through a ghost")
	check(carts.all.is_empty() or not cart in carts.all, "it's gone into the rock")


func test_carts_come_by_themselves_near_rails() -> void:
	var map := _mine(1)
	var line := _some_line(map)
	var horde := _horde(map)
	var carts := Carts.new(map)
	var came: Array[int] = [0]
	carts.rolled.connect(func(_line: Rails.Line) -> void: came[0] += 1)
	carts.look_round(line.from)
	check(line in carts.lines, "it knows these rails")
	for tick: int in 30 * 40:
		carts.tick(horde, line.from)
	check(came[0] >= 2 and came[0] <= 12, "%d carts in 40 seconds" % came[0])


func test_every_enemy_of_the_mine_exists() -> void:
	var waves := Waves.from_file("res://data/waves/mine.json", _kinds)
	check(waves.errors.is_empty(), "the waves are right: %s" % waves.errors)
	var seen: Dictionary = {}
	for wave: Waves.Wave in waves.waves:
		for kind: int in wave.enemies.size():
			if wave.enemies[kind] > 0:
				seen[_kinds[kind].id] = true
	for id: StringName in [&"rock_small", &"rock_slime", &"mole", &"spider", &"ghost_miner"]:
		check(seen.has(id), "%s comes" % id)
	check_equal(waves.flocks._staying, &"crystal_bat", "and so do the crystal bats")


func test_rings_are_made_of_who_lives_there() -> void:
	for place: String in ["greenwood", "mine"]:
		var waves := Waves.from_file("res://data/waves/%s.json" % place, _kinds)
		check_equal(_kinds[waves._simplest()].id, &"rock_small" if place == "mine" else &"slime_blue", place)


func test_nothing_stays_behind() -> void:
	var horde := _horde()
	horde.burrows.add(0, 5, HERO)
	horde.webs.lay(HERO)
	horde.kill(_put(horde, &"rock_slime", HERO + Vector2.RIGHT), HERO)
	horde.clear()
	horde.tick(HERO, Vector2.ZERO)
	check(horde.crowd() == 0 and horde.webs.all.is_empty(), "a new night begins empty")
