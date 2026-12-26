extends TestCase
## Who lives in the Misty Marsh: the frog, the leech, the mushroom, the bog ghoul and the mosquitoes.

const HERO := Vector2(20.0, 20.0)

var _kinds := EnemyKind.load_all()


func _horde(map: GroundMap = null) -> Horde:
	var horde := Horde.new(_kinds, map if map != null else GroundMap.from_rows(["."]), 7)
	horde.clear()
	return horde


func _put(horde: Horde, id: StringName, place: Vector2, health: int = 1000) -> int:
	horde.add_at(EnemyKind.find(_kinds, id), health, place, Vector2.ZERO)
	return horde.count - 1


func _marsh(world: int) -> EndlessMap:
	var map := GroundMap.from_file("res://data/places/marsh.json") as EndlessMap
	map.begin(world)
	return map


## A square near the start with this ground this far to all sides.
func _find(map: EndlessMap, ground: String, room: int = 1) -> Vector2:
	for away: int in range(6, 90):
		for part: int in away * 6:
			var square := map.start + Vector2i(Vector2.from_angle(TAU * part / (away * 6.0)) * away)
			var fits := true
			for side: Vector2i in [Vector2i.ZERO, Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
				fits = fits and map.ground_at(square.x + side.x * room, square.y + side.y * room) == ground
			if fits:
				return Vector2(square) + Vector2(0.5, 0.5)
	return Vector2.INF


func test_a_frog_ducks_and_lands_where_you_were() -> void:
	var horde := _horde()
	_put(horde, &"frog", HERO + Vector2(4.0, 0.0))
	horde.timer[0] = 0.1
	var ducked := 0
	var hero := HERO
	var was_touched := false
	for tick: int in 60:
		horde.tick(hero, Vector2.ZERO)
		if horde.mood[0] == Flight.READY:
			ducked += 1
			check_equal(Vector2(horde.aim_x[0], horde.aim_z[0]), HERO, "it looks at where you are now")
			hero.y += 4.0 * Horde.TICK  # and you walk on
		elif horde.mood[0] == Flight.DIVE:
			hero.y += 4.0 * Horde.TICK
		elif ducked > 0:
			break
		was_touched = was_touched or horde.touch_damage(hero) > 0
	check(ducked >= 13, "a warning of %d ticks" % ducked)
	check_near(horde.x[0], HERO.x, 0.01, "it lands there")
	check_near(horde.z[0], HERO.y, 0.01, "exactly")
	check(not was_touched, "whoever walks on isn't hit")


func test_a_frog_hits_who_stands_still() -> void:
	var horde := _horde()
	_put(horde, &"frog", HERO + Vector2(4.0, 0.0))
	var hit := false
	for tick: int in 30 * 5:
		horde.tick(HERO, Vector2.ZERO)
		hit = hit or horde.touch_damage(HERO) > 0
	check(hit, "it lands on you")


func test_frogs_get_over_water_and_never_land_in_it() -> void:
	for world: int in range(1, 4):
		var map := _marsh(world)
		var hero := _find(map, GroundMap.GRASS)
		var horde := _horde(map)
		for number: int in 20:
			_put(horde, &"frog", map.nearest_walkable(hero + Vector2.from_angle(number) * 9.0))
		for tick: int in 30 * 12:
			horde.tick(hero, Vector2.ZERO)
			for i: int in horde.count:
				if horde.mood[i] != Flight.DIVE and not map.can_walk(Vector2(horde.x[i], horde.z[i])):
					check(false, "a frog sits in deep water")
					return
		var near := 0
		for i: int in horde.count:
			near += int(Vector2(horde.x[i], horde.z[i]).distance_to(hero) < 5.0)
		check(near >= 15, "world %d: %d of 20 got to the hero" % [world, near])


func test_a_leech_is_fast_in_water_and_slow_on_land() -> void:
	var map := _marsh(2)
	var went: Dictionary[String, float] = {}
	for ground: String in [GroundMap.GRASS, GroundMap.SHALLOW, GroundMap.WATER]:
		var horde := _horde(map)
		var from := _find(map, ground)
		check(from != Vector2.INF, "there is some of %s" % ground)
		_put(horde, &"leech", from)
		for tick: int in 6:
			horde.tick(from + Vector2(6.0, 0.0), Vector2.ZERO)
		went[ground] = Vector2(horde.x[0], horde.z[0]).distance_to(from) * 5.0
		check_equal(horde.mood[0] == Flight.SWIM, ground != GroundMap.GRASS, "it swims in the water only")
	check(went[GroundMap.GRASS] < 1.5, "%.1f metres a second on land" % went[GroundMap.GRASS])
	check(went[GroundMap.SHALLOW] > 4.0 * 0.65, "%.1f in shallow water: faster than the hero there" % went[GroundMap.SHALLOW])
	check(went[GroundMap.SHALLOW] < 4.0, "but not faster than on land")
	check_near(went[GroundMap.WATER], went[GroundMap.SHALLOW], 0.1, "deep water doesn't stop it")


func test_a_mushroom_swells_up_and_then_poisons() -> void:
	var horde := _horde()
	horde.kill(_put(horde, &"mushroom", HERO), HERO)
	check_equal(horde.count, 0, "it is dead")
	check_equal(horde.spores.all.size(), 1, "but not all of it")
	var bursts := [0]
	horde.spores.burst.connect(func(_place: Vector2) -> void: bursts[0] += 1)
	var safe := 0
	while horde.touch_damage(HERO) == 0 and safe < 100:
		horde.tick(HERO, Vector2.ZERO)
		safe += 1
	check(safe >= 22, "time to step away: %d ticks" % safe)
	check_equal(bursts[0], 1, "one burst")
	check_equal(horde.touch_damage(HERO), Spores.DAMAGE, "it hurts in there")
	check_equal(horde.touch_damage(HERO + Vector2(Spores.RADIUS + 0.1, 0.0)), 0, "not beside it")
	for tick: int in 30 * 5:
		horde.tick(HERO, Vector2.ZERO)
	check(horde.spores.all.is_empty(), "and it goes away")


func test_never_too_many_clouds() -> void:
	var horde := _horde()
	for number: int in 30:
		horde.kill(_put(horde, &"mushroom", HERO), HERO)
	check_equal(horde.spores.all.size(), Spores.MOST, "the rest just dies")
	horde.clear()
	check(horde.spores.all.is_empty(), "a new night begins clean")


func test_a_bog_ghoul_comes_up_out_of_the_water() -> void:
	var map := _marsh(3)
	var horde := _horde(map)
	var waves := Waves.from_file("res://data/waves/marsh.json", _kinds, 3)
	var ghoul := EnemyKind.find(_kinds, &"bog_ghoul")
	var hero := _find(map, GroundMap.SHALLOW, 2)
	waves.send(ghoul, horde, hero, Vector2.ZERO)
	check_equal(horde.count, 0, "nobody yet")
	check_equal(waves.diggers.waiting(), 1, "only bubbles")
	var digger := waves.diggers.all[0]
	check(digger.is_wet and map.is_shallow(floori(digger.place.x), floori(digger.place.y)), "in the water")
	check(digger.place.distance_to(hero) >= Waves.RISE_AWAY.x, "not under your feet")
	for tick: int in 40:
		waves.diggers.tick(horde)
	check_equal(horde.count, 1, "then it's there")
	var dry := _horde()
	waves.send(ghoul, dry, HERO, Vector2.ZERO)
	check_equal(dry.count, 1, "without water it walks in")


func test_mosquitoes_keep_whirling_round_and_dart_in() -> void:
	var horde := _horde()
	_put(horde, &"mosquitoes", HERO + Vector2(9.0, 0.0))
	var turned := 0.0
	var before := 0.0
	var darts := 0
	var last := Flight.CIRCLE
	var furthest := 0.0
	for tick: int in 30 * 25:
		horde.tick(HERO, Vector2.ZERO)
		var away := Vector2(horde.x[0], horde.z[0]) - HERO
		if tick > 90:
			turned += wrapf(away.angle() - before, -PI, PI) if horde.mood[0] == Flight.CIRCLE else 0.0
			furthest = maxf(furthest, away.length())
		before = away.angle()
		darts += int(horde.mood[0] == Flight.DIVE and last != Flight.DIVE)
		last = horde.mood[0]
	check(absf(turned) > TAU * 3.0, "%.1f times round" % (turned / TAU))
	check(darts >= 3 and darts <= 9, "%d times straight at you" % darts)
	check(furthest < 8.0, "and never far away")


func test_everyone_comes_in_the_marsh() -> void:
	var waves := Waves.from_file("res://data/waves/marsh.json", _kinds)
	check(waves.errors.is_empty(), "the waves are right: %s" % waves.errors)
	for id: StringName in [&"frog", &"leech", &"mushroom", &"bog_ghoul"]:
		var kind := EnemyKind.find(_kinds, id)
		check(waves.waves.any(func(wave: Waves.Wave) -> bool: return wave.enemies[kind] > 0), "%s comes" % id)
	check_equal(waves.flocks._staying, &"mosquitoes", "and so do the mosquitoes")
	check_equal(_kinds[waves._simplest()].id, &"slime_blue", "a ring is made of slimes")


func test_they_manage_inside_too() -> void:
	var map := _marsh(5)
	var pillars: Array[Vector2i] = []
	var room := DungeonRoom.new(map.start, pillars)
	map.indoors = room
	room.is_closed = true
	var horde := _horde(map)
	horde.park()
	var hero := Vector2(room.area.get_center())
	for id: StringName in [&"frog", &"leech", &"mushroom", &"bog_ghoul"]:
		for number: int in 4:
			_put(horde, id, hero + Vector2.from_angle(number * 1.7) * 2.5)
	for tick: int in 30 * 15:
		horde.tick(hero, Vector2.ZERO)
		for i: int in horde.count:
			if not room.is_floor(Vector2i(floori(horde.x[i]), floori(horde.z[i]))):
				check(false, "%s left the room" % _kinds[horde.kind[i]].id)
				return
	check_equal(horde.count, 16, "everybody is still there")
