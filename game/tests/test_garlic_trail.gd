extends TestCase
## The trail of garlic where the hero has walked.

const HERO := Vector2(20.0, 20.0)


func _slimes(places: Array[Vector2], health: int) -> Horde:
	var horde := Horde.new(EnemyKind.load_all(), GroundMap.from_rows(["."]), 7)
	horde.clear()
	horde.speed_part = 0.0
	for place: Vector2 in places:
		horde.add_at(0, health, HERO + place, Vector2.ZERO)
	return horde


func _kind(id: StringName, level: int = 1) -> WeaponKind:
	return WeaponKind.find(WeaponKind.load_all(), id).at_level(level)


## Walks this far to the right, and returns where the hero is then.
func _walk(cloud: GarlicCloud, horde: Horde, metres: float) -> Vector2:
	var at := HERO
	for tick: int in roundi(metres / 4.0 * Horde.TICKS_PER_SECOND):
		at.x += 4.0 * Horde.TICK
		horde._ticks += 1
		cloud.tick(horde, at)
	return at


func test_walking_leaves_puffs_that_go_away() -> void:
	var trail := GarlicTrail.new()
	var kind := _kind(&"garlic_cloud")
	for tick: int in 60:
		trail.follow(HERO, kind)
	check(trail.puffs.is_empty(), "none for who stands still")
	var at := HERO
	for tick: int in 300:
		at.x += 4.0 * Horde.TICK
		trail.follow(at, kind)
	check(trail.puffs.size() >= 8 and trail.puffs.size() <= 12, "two seconds of them: %d" % trail.puffs.size())
	check(trail.touches(at - Vector2(5.0, 0.0), 0.3), "it reaches back")
	check(not trail.touches(at - Vector2(12.0, 0.0), 0.3), "but not for ever")
	trail.follow(at + Vector2(50.0, 0.0), kind)
	check(trail.puffs.is_empty(), "another world, another trail")
	for tick: int in 90:
		trail.follow(at + Vector2(50.0, 0.0), kind)
	check(trail.puffs.is_empty(), "nothing appears afterwards")


func test_even_the_longest_fits_in_the_shader() -> void:
	var most := 0
	for id: StringName in [&"garlic_cloud", &"golden_aioli", &"garlic_sizzler"]:
		var kind := WeaponKind.find(WeaponKind.load_all(), id)
		var trail := GarlicTrail.new()
		var at := HERO
		for tick: int in 300:
			at.x += Hero.SPEED * 1.5 * Horde.TICK
			trail.follow(at, kind.at_level(kind.most_levels()))
		most = maxi(most, trail.puffs.size())
	check(most <= GarlicTrail.MOST, "%d puffs" % most)
	check(FileAccess.get_file_as_string("res://assets/shaders/cloud.gdshader").contains("MOST = %d;" % GarlicTrail.MOST), "the shader knows as many")


func test_the_trail_hurts_more_than_standing() -> void:
	var walked := _slimes([Vector2(2.0, 0.6)], 100000)
	var cloud := GarlicCloud.new()
	cloud.use(_kind(&"garlic_cloud"))
	var at := _walk(cloud, walked, 6.0)
	for tick: int in 20:
		walked._ticks += 1
		cloud.tick(walked, at)
	var stood := _slimes([Vector2(1.0, 0.6)], 100000)
	var still := GarlicCloud.new()
	still.use(_kind(&"garlic_cloud"))
	for tick: int in 65:
		stood._ticks += 1
		still.tick(stood, HERO)
	var by_walking := 100000 - walked.health[0]
	var by_standing := 100000 - stood.health[0]
	check(by_standing > 0 and by_walking > by_standing, "%d and %d" % [by_walking, by_standing])
	cloud.free()
	still.free()


func test_puffs_burst_from_level_six() -> void:
	for level: int in [5, 6]:
		var horde := _slimes([Vector2(1.5, 2.6)], 100000)  # just outside the trail
		var cloud := GarlicCloud.new()
		var kind := _kind(&"garlic_cloud", level)
		kind.reach = 0.1
		kind.splash = 1.8
		cloud.use(kind)
		var at := _walk(cloud, horde, 12.0)
		for tick: int in 150:
			horde._ticks += 1
			cloud.tick(horde, at)
		check((horde.health[0] < 100000) == (level == 6), "level %d" % level)
		cloud.free()


func test_golden_puddles_slow_them_down() -> void:
	var went: Array[float] = []
	for id: StringName in [&"garlic_cloud", &"golden_aioli"]:
		var horde := _slimes([Vector2(2.0, 0.4)], 100000)
		var cloud := GarlicCloud.new()
		var kind := _kind(id)
		kind.knockback = 0.0
		cloud.use(kind)
		var at := _walk(cloud, horde, 9.0)
		horde.speed_part = 1.0
		var from := horde.x[0]
		for tick: int in 30:
			horde.tick(at, Vector2.ZERO)
			cloud.tick(horde, at)
		went.append(horde.x[0] - from)
		cloud.free()
	check(went[0] > 0.3 and went[1] < went[0] * 0.8, "%.2f and %.2f metres" % went)


func test_every_puff_of_the_sizzler_spits() -> void:
	var horde := _slimes([Vector2(-5.5, 0.0)], 100000)  # near the beginning of the trail, too far from the hero
	var cloud := SizzlingCloud.new()
	cloud.use(_kind(&"garlic_sizzler"))
	_walk(cloud, horde, 6.0)
	check(cloud._spit.hands.size() > 4, "it is thrown from the trail")
	for tick: int in 20:
		horde._ticks += 1
		cloud.tick(horde, HERO + Vector2(1.0, 0.0))
	check(horde.health[0] < 100000, "and hits")
	cloud.free()
