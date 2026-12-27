extends TestCase
## The night comes in peaks, and from every side.

const FILE := "res://data/waves/greenwood.json"
const HERO := Vector2(40.0, 40.0)

var _kinds := EnemyKind.load_all()


func _horde() -> Horde:
	var horde := Horde.new(_kinds, GroundMap.from_rows(["."]), 7)
	horde.clear()
	horde.set_view(6.75, 0.0257, 11.0, 41.0)
	return horde


func _places(horde: Horde) -> Array[Vector2]:
	var places: Array[Vector2] = []
	for i: int in horde.count:
		places.append(Vector2(horde.x[i], horde.z[i]) - HERO)
	return places


func test_some_come_from_the_north() -> void:
	var horde := _horde()
	for number: int in 300:
		horde.add(0, 10, HERO, Vector2.ZERO)
	var north := _places(horde).filter(func(at: Vector2) -> bool: return at.y < -40.0).size()
	check(north > 25 and north < 80, "a bit fewer than from the other sides (%d of 300)" % north)
	horde.clear()
	for number: int in 300:
		horde.add(0, 10, HERO, Vector2.UP)
	north = _places(horde).filter(func(at: Vector2) -> bool: return at.y < -40.0).size()
	check(north > 120, "more when the hero goes there (%d of 300)" % north)
	horde.tick(HERO, Vector2.UP)
	check(_places(horde).filter(func(at: Vector2) -> bool: return at.y < -40.0).size() > 120, "and they aren't left behind")


func test_whoever_walks_north_meets_someone() -> void:
	var horde := _horde()
	var waves := Waves.from_file(FILE, _kinds, 3)
	waves.seconds = 40.0
	var hero := HERO
	var met := 0
	for tick: int in 30 * 30:
		hero.y -= Horde.TICK * Hero.SPEED
		waves.tick(horde, hero, Vector2.UP)
		horde.tick(hero, Vector2.UP)
		for i: int in range(horde.count - 1, -1, -1):
			var away := Vector2(horde.x[i], horde.z[i]) - hero
			if away.length() < 3.5 and away.y < 0.0:
				met += 1
				horde.take_away(i)
	check(met >= 12, "%d came from the front in half a minute" % met)


func test_the_soil_moves_before_someone_comes_up() -> void:
	var horde := _horde()
	var diggers := Diggers.new()
	diggers.dig(HERO, 0, 10)
	var ticks := 0
	while horde.count == 0 and ticks < 90:
		diggers.tick(horde)
		ticks += 1
	check(ticks >= 30, "a second to get away (%d ticks)" % ticks)
	check_equal(horde.touch_damage(HERO), 0, "no harm while it climbs out")
	for tick: int in 15:
		horde.tick(HERO, Vector2.ZERO)
	check(horde.touch_damage(HERO) > 0, "then it's like the others")
	for tick: int in 60:
		diggers.tick(horde)
	check(diggers.all.is_empty(), "the soil settles")


func test_a_ring_has_a_way_out() -> void:
	for luck: int in 6:
		var horde := _horde()
		var waves := Waves.from_file(FILE, _kinds, luck)
		waves.begin_moment(&"ring", 16, horde, HERO)
		var angles: Array[float] = []
		for one: Diggers.Digger in waves.diggers.all:
			check_near(one.place.distance_to(HERO), Waves.RING, 0.01, "all round")
			angles.append(fposmod((one.place - HERO).angle(), TAU))
		check_equal(angles.size(), 16, "everyone")
		angles.sort()
		var widest := angles[0] + TAU - angles[-1]
		for number: int in range(1, angles.size()):
			widest = maxf(widest, angles[number] - angles[number - 1])
		check(widest > 1.2, "with a gap (%.2f)" % widest)


func test_a_wall_warns_and_then_comes_from_one_side() -> void:
	for luck: int in 8:
		var horde := _horde()
		var waves := Waves.from_file(FILE, _kinds, luck)
		var ways: Array[Vector2] = []
		waves.wall_comes.connect(func(way: Vector2) -> void: ways.append(way))
		waves.begin_moment(&"wall", 16, horde, HERO)
		waves.is_quiet = false
		waves.waves[0].per_second = 0.0
		for tick: int in 30:
			waves.tick(horde, HERO, Vector2.ZERO)
		check_equal(horde.count, 0, "first a warning")
		for tick: int in 60:
			waves.tick(horde, HERO, Vector2.ZERO)
		check_equal(horde.count, 16, "all of them")
		for place: Vector2 in _places(horde):
			check(place.dot(ways[0]) > 6.0, "from that side")


func test_the_edge_of_the_world_is_no_shelter() -> void:
	var map := GroundMap.from_file("res://data/places/greenwood.json") as WorldMap
	map.begin(4)
	var middle := Vector2(map.start)
	for side: int in 8:
		var hero := map.nearest_walkable(middle + Vector2.from_angle(side * TAU / 8.0) * 200.0)
		var horde := Horde.new(_kinds, map, side)
		horde.set_view(6.75, 0.0257, 11.0, 41.0)
		var waves := Waves.from_file(FILE, _kinds, side)
		waves.begin_moment(&"ring", 16, horde, hero)
		check(waves.diggers.all.size() >= 10, "side %d: most of a ring (%d)" % [side, waves.diggers.all.size()])
		waves.wall_comes.connect(func(way: Vector2) -> void:
			var free := 16 - Array(waves._wall_places(way, 16, horde, hero)).filter(horde.is_past_edge).size()
			check(free >= 11, "side %d: a wall with room to come (%d)" % [side, free]))
		waves.begin_moment(&"wall", 16, horde, hero)


func test_peaks_are_followed_by_a_rest() -> void:
	var waves := Waves.from_file(FILE, _kinds)
	check(waves.errors.is_empty(), "the file is right")
	var before := 0.0
	for peak: Waves.Peak in waves.peaks:
		check(peak.at > before, "in order")
		before = peak.at + peak.seconds
		waves.seconds = peak.at - 1.0
		check_equal(waves.flow(), 1.0, "as usual before it")
		waves.seconds = peak.at + 1.0
		check(waves.flow() > 1.1, "more in it")
		waves.seconds = before + 1.0
		check(waves.flow() < 0.5, "few after it")
		for boss: Waves.BossTime in waves.bosses:
			check(boss.at < peak.at or boss.at > before, "no boss in the middle of a peak")


func test_the_endless_night_keeps_its_peaks() -> void:
	var waves := Waves.from_file(FILE, _kinds)
	for boss: Waves.BossTime in waves.bosses:
		boss.is_called = true
	var horde := _horde()
	var rings: Array[int] = [0]
	var walls: Array[int] = [0]
	waves.ring_came.connect(func() -> void: rings[0] += 1)
	waves.wall_comes.connect(func(_way: Vector2) -> void: walls[0] += 1)
	waves.seconds = 725.0
	for tick: int in 30 * 230:
		horde.clear()
		waves.tick(horde, HERO, Vector2.ZERO)
	check(rings[0] == 2 and walls[0] == 2, "one a minute, in turn (%d and %d)" % [rings[0], walls[0]])


func test_every_boss_is_tougher_than_the_one_before() -> void:
	var waves := Waves.from_file(FILE, _kinds)
	var horde := _horde()
	var before := 0
	for number: int in waves.bosses.size():
		waves.seconds = waves.bosses[number].at
		waves.call_boss(number)
		var health := waves.send_boss(waves.bosses[number].kind, horde, HERO)
		check(health > before * 2, "number %d has %d" % [number, health])
		before = health
