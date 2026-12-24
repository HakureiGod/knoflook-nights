extends TestCase
## Getting hurt, dying, and playing again.

const HERO := Vector2(20.0, 20.0)


func test_a_hit_gives_a_safe_moment() -> void:
	var health := Health.new()
	check(health.hurt(1), "the first hit hurts")
	check(not health.hurt(1), "the next one right after doesn't")
	for tick: int in roundi(Health.SAFE_SECONDS * Horde.TICKS_PER_SECOND) + 1:
		health.tick()
	check(health.hurt(1), "later it hurts again")
	check_equal(health.left, Health.START - 2, "two hits")
	health.heal(1000)
	check_equal(health.left, Health.START, "never more than full")


func test_half_of_the_lost_health_comes_back() -> void:
	var health := Health.new()
	health.hurt(60)
	health.recover(0.5)
	check_equal(health.left, Health.START - 30, "half of what was lost")
	health.left = 0
	health.recover(0.5)
	check_equal(health.left, 0, "but not for the dead")


func test_a_few_hits_are_too_many() -> void:
	for kind: EnemyKind in EnemyKind.load_all():
		if kind.flies() or kind.stands():
			continue
		var health := Health.new()
		var hits := 0
		while health.left > 0:
			health.hurt(kind.damage)
			health._safe = 0.0
			hits += 1
		check(hits == 4 or hits == 5, "%d hits from %s" % [hits, kind.id])
	check_equal(Health.new(150).left, 150, "ready for lasting upgrades")


func test_only_touching_hurts() -> void:
	var kinds := EnemyKind.load_all()
	var horde := Horde.new(kinds, GroundMap.from_rows(["."]), 7)
	horde.clear()
	for kind: int in 2:
		horde.add(kind, 10, HERO, Vector2.ZERO)
	check_equal(horde.touch_damage(HERO), 0, "nobody near")
	horde.x[0] = HERO.x + 1.0
	horde.z[0] = HERO.y
	check_equal(horde.touch_damage(HERO), kinds[0].damage, "the blue one touches")
	horde.x[1] = HERO.x - 1.2
	horde.z[1] = HERO.y
	check_equal(horde.touch_damage(HERO), kinds[1].damage, "only the strongest counts")


func test_slimes_really_reach_the_hero() -> void:
	var horde := Horde.new(EnemyKind.load_all(), GroundMap.from_rows(["."]), 7)
	horde.set_count(30, HERO)
	for tick: int in 30 * 25:
		horde.tick(HERO, Vector2.ZERO)
	check(horde.touch_damage(HERO) > 0, "standing still is dangerous")


## Dies and plays again for real, and measures how long that takes.
func test_from_dying_to_playing_in_under_three_seconds() -> void:
	Memory.file = "user://test_night.cfg"
	Memory.load_all()
	var tree := Engine.get_main_loop() as SceneTree
	var field: TestField = load("res://features/world/test_field.tscn").instantiate()
	tree.root.add_child(field)
	for frame: int in 3:
		await tree.process_frame
	field._waves.seconds = 125.0
	field._health.left = 1
	field._horde.add(0, 1000, field._hero.place, Vector2.ZERO)
	var last := field._horde.count - 1
	field._horde.x[last] = field._hero.place.x + 0.9
	field._horde.z[last] = field._hero.place.y
	var died := Time.get_ticks_msec()
	field._touch_hero()
	check_equal(field._health.left, 0, "dead")
	check(Engine.time_scale < 1.0, "slow motion")
	var end := field._night_end
	while not end.visible and Time.get_ticks_msec() - died < 3000:
		await tree.process_frame
	check(end.visible and tree.paused, "the result is shown")
	end.hurry()
	check_equal(end._time.text, "2:05", "with the time, without waiting for the counting")
	check_equal(Memory.best.to_dictionary().seconds, 125.0, "the first night is the best one")
	end.get_node("%AgainButton").pressed.emit()
	check(end.visible, "a tap right away doesn't count")
	await tree.create_timer(NightEnd.GUARD_SECONDS + 0.05, true, false, true).timeout
	end.get_node("%AgainButton").pressed.emit()
	await tree.process_frame
	var seconds := (Time.get_ticks_msec() - died) / 1000.0
	check(seconds < 3.0, "playing again after %.1f seconds" % seconds)
	check(not tree.paused and not end.visible and is_equal_approx(Engine.time_scale, 1.0), "at full speed")
	check_equal(field._health.left, Health.START, "healthy")
	check(field._waves.seconds < 2.0 and field._horde.count < 5, "a new night")
	check(field._hero.visible and field._arsenal.visible, "the hero is back")
	field.free()
	DirAccess.remove_absolute(Memory.file)
	Memory.file = Memory.FILE
	Memory.load_all()
