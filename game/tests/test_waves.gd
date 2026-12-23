extends TestCase
## The waves of a night: from the file, up to the ceiling, and on without end.

const FILE := "res://data/waves/greenwood.json"
const HERO := Vector2(20.0, 20.0)


func _waves(ceiling: int = 50) -> Waves:
	return Waves.new({
		"ceiling": ceiling,
		"endless": {"from_minute": 2, "health": 0.5, "speed": 0.1, "damage": 0.1, "most_speed": 1.5},
		"waves": [
			{"minute": 0, "crowd": 5, "per_second": 1.0, "health": 1.0, "enemies": {"slime_blue": 1}},
			{"minute": 1, "crowd": 50, "per_second": 10.0, "health": 2.0, "enemies": {"slime_green": 1}}],
	}, EnemyKind.load_all())


func _horde() -> Horde:
	return Horde.new(EnemyKind.load_all(), GroundMap.from_rows(["."]), 7)


func _run(waves: Waves, horde: Horde, seconds: float) -> void:
	for tick: int in roundi(seconds * Horde.TICKS_PER_SECOND):
		waves.tick(horde, HERO, Vector2.ZERO)


func test_the_file_is_right() -> void:
	var waves := Waves.from_file(FILE, EnemyKind.load_all())
	check(waves.errors.is_empty(), "no unknown enemies: %s" % ", ".join(waves.errors))
	check_equal(waves.waves[0].minute, 0, "the night starts right away")
	var before := -1
	for wave: Waves.Wave in waves.waves:
		check(wave.minute > before, "minute %d comes after %d" % [wave.minute, before])
		check(wave.crowd <= waves.ceiling, "minute %d fits under the ceiling" % wave.minute)
		check(wave.per_second > 0.0 and wave.health > 0.0, "minute %d has enemies" % wave.minute)
		before = wave.minute
	check(waves.ceiling <= HordeMeasure.SIZES.max(), "the view has room for everyone")


func test_waves_follow_the_clock() -> void:
	var waves := _waves()
	var horde := _horde()
	_run(waves, horde, 3.0)
	check(horde.count >= 5 and horde.count <= 9, "quickly up to the crowd (%d)" % horde.count)
	check_equal(horde.kind[0], 0, "blue ones first")
	waves.seconds = 60.0
	horde.clear()
	_run(waves, horde, 1.0)
	check_equal(horde.kind[0], 1, "then green ones")
	check_equal(horde.health[0], EnemyKind.load_all()[1].health * 2, "twice as tough")
	check_equal(waves.clock_text(), "1:01", "the clock")


func test_ceiling_makes_them_tougher_instead_of_more() -> void:
	var waves := _waves(20)
	var horde := _horde()
	waves.seconds = 60.0
	_run(waves, horde, 5.0)
	check_equal(horde.count, 20, "never more than the ceiling")
	check(waves.waiting > 0, "the rest wait")
	horde.clear()
	_run(waves, horde, 0.5)
	check_equal(horde.health[0], EnemyKind.load_all()[1].health * 4, "a newcomer has the health of two")


func test_endless_night_gets_tougher() -> void:
	var waves := _waves()
	waves.seconds = 119.0
	check_near(waves.health_part(), 2.0, 0.001, "the last wave")
	waves.seconds = 120.0
	check_near(waves.health_part(), 3.0, 0.001, "half as much again in the first endless minute")
	waves.seconds = 60.0 * 60.0
	check_near(waves.speed_part(), 1.5, 0.001, "never too fast to escape")
