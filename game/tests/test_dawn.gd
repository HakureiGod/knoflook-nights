extends TestCase
## The end of a night: the sky, the sunlight, and the Nightmare.

const HERO := Vector2(20.0, 20.0)

var _kinds := EnemyKind.load_all()


func _horde() -> Horde:
	var horde := Horde.new(_kinds, GroundMap.from_rows(["."]), 7)
	horde.clear()
	return horde


func _fight(horde: Horde, health: int = 1000) -> Nightmare:
	var boss := Nightmare.new(EnemyKind.find(_kinds, &"nightmare"), EnemyKind.find(_kinds, &"nightmare_small"))
	boss.most_health = 1000
	horde.add_at(boss.kind, health, HERO + Vector2(0.0, -8.0), Vector2.ZERO)
	return boss


func test_the_sky_is_the_clock() -> void:
	var dusk := NightLight.sky(0.0)
	var night := NightLight.sky(500.0)
	var dawn := NightLight.sky(720.0)
	check(dusk.r > dusk.b and dusk.a < night.a, "warm at first")
	check(night.b > night.r, "then blue")
	check(dawn.r > dawn.b * 2.0, "red at the end")


func test_the_nightmare_comes_at_dawn_and_nobody_else() -> void:
	var waves := Waves.from_file("res://data/waves/greenwood.json", _kinds)
	var called: Array[int] = []
	waves.boss_due.connect(func(kind: int) -> void: called.append(kind))
	for boss: Waves.BossTime in waves.bosses.slice(0, -1):
		boss.is_called = true
	waves.seconds = 719.9
	var horde := _horde()
	for tick: int in 10:
		waves.tick(horde, HERO, Vector2.ZERO)
	check(called.size() == 1 and waves.is_last_boss(called[0]), "at 12:00")
	horde.clear()
	waves.is_quiet = true
	for tick: int in 300:
		waves.tick(horde, HERO, Vector2.ZERO)
	check_equal(horde.count, 0, "nobody comes")


func test_sunlight_takes_everyone() -> void:
	var horde := _horde()
	for number: int in 40:
		horde.add(0, 10, HERO, Vector2.ZERO)
	var burnt: Array[int] = [0]
	var sunrise := Sunrise.new(HERO.y)
	sunrise.burnt.connect(func(_place: Vector2, _kind: int) -> void: burnt[0] += 1)
	var ticks := 0
	while not sunrise.tick(horde):
		ticks += 1
	check_equal(horde.count, 0, "nobody is left")
	check_equal(burnt[0], 40, "each of them once")
	check(ticks > 30, "from the top to the bottom, not all at once")


func test_every_row_leaves_a_way_through() -> void:
	for luck: int in 12:
		var horde := _horde()
		var boss := _fight(horde)
		boss._luck.seed = luck
		boss._spit(horde, HERO + Vector2(0.0, -6.0), HERO)
		var least := INF
		# Standing in the middle of the gap, wherever that is.
		var free := -INF
		for step: int in range(-60, 61):
			var hero := HERO + Vector2(step * 0.1, 0.0)
			least = INF
			for i: int in range(1, horde.count):
				var way := Vector2(horde.aim_x[i], horde.aim_z[i])
				var at := Vector2(horde.x[i], horde.z[i]) + way * (hero.y - horde.z[i])
				least = minf(least, at.distance_to(hero) - Horde.HERO_RADIUS - Horde.TOUCH - horde.radius_of(i))
			free = maxf(free, least)
		check(free > 0.6, "row %d has room (%.2f m)" % [luck, free])


func test_the_slam_warns_and_then_it_is_in_reach() -> void:
	var horde := _horde()
	var boss := _fight(horde)
	boss._attacks = 2
	var warned := -1
	var hurt := -1
	var reached := 0
	for tick: int in 30 * 7:
		horde.tick(HERO, Vector2.ZERO)
		if boss.tick(horde, HERO) > 0 and hurt < 0:
			hurt = tick
		if warned < 0 and not boss.roots.is_empty():
			warned = tick
		if boss.is_down():
			reached += 1
			check(Vector2(horde.x[0], horde.z[0]).distance_to(HERO) < 1.0 and boss.height < 0.5, "it lies where the hero stood")
	check(warned >= 0 and hurt - warned >= 24, "a red spot comes well before it")
	check(reached >= 80, "it lies there for a while (%d ticks)" % reached)


func test_it_stays_ahead_of_a_hero_who_walks() -> void:
	var horde := _horde()
	var boss := _fight(horde)
	var hero := HERO
	for tick: int in 30 * 40:
		hero.x += 0.13
		horde.tick(hero, Vector2.RIGHT)
		boss.tick(horde, hero)
		var me := boss.find(horde)
		check(Vector2(horde.x[me], horde.z[me]).distance_to(hero) < 20.0, "it never loses the hero")
