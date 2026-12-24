extends TestCase
## What the result screen tells, and the hints of the first night.

const TRY := "user://test_result.cfg"


func _night(seconds: float, killed: int = 0) -> Night:
	return Night.from({"seconds": seconds, "level": 5, "killed": killed, "gold": 7})


func test_the_best_night_is_kept() -> void:
	Memory.file = TRY
	DirAccess.remove_absolute(TRY)
	Memory.remember(&"stranger")  # a save from before there were nights in it
	Memory.load_all()
	check(Memory.best == null, "no night yet")
	check(Memory.remember_night(_night(300.0, 50)), "the first is the best")
	check(not Memory.remember_night(_night(200.0, 900)), "a shorter one isn't")
	check(not Memory.remember_night(_night(300.4, 50)), "nor the same one again")
	check(Memory.remember_night(_night(300.2, 51)), "the same time but more killed is")
	Memory.remember(&"worker")
	Memory.remember_hint(Hints.MOVE)
	Memory.add_gold(30)
	Memory.add_gold(12)
	Memory.load_all()
	check_equal(Memory.best.to_dictionary(), _night(300.2, 51).to_dictionary(), "it's still there")
	check_equal(Memory.gold, 42, "the gold of every night together")
	check_equal(Memory.hints, [Hints.MOVE] as Array[StringName], "and so is the rest")
	check_equal(Memory.met, [&"stranger", &"worker"] as Array[StringName], "of everything")
	DirAccess.remove_absolute(TRY)
	Memory.file = Memory.FILE
	Memory.load_all()


func test_only_the_first_real_night_is_gentle() -> void:
	Memory.file = TRY
	DirAccess.remove_absolute(TRY)
	Memory.load_all()
	Memory.remember_night(_night(20.0))
	Memory.load_all()
	check(Memory.is_new, "twenty seconds don't count")
	Memory.remember_night(_night(61.0))
	Memory.load_all()
	check(not Memory.is_new, "now they know the game")
	Memory.start_afresh()
	Memory.load_all()
	check(Memory.is_new and Memory.best != null, "asked for, it comes back")
	DirAccess.remove_absolute(TRY)
	Memory.file = Memory.FILE
	Memory.load_all()
	var waves := Waves.from_file("res://data/waves/greenwood.json", EnemyKind.load_all())
	var usual := waves.speed_part()
	check_equal(waves.damage_part(), 1.0, "a usual night")
	waves.is_first_night = true
	check(waves.damage_part() < 0.7 and waves.speed_part() < usual, "gentle at first")
	waves.seconds = 270.0
	check(waves.damage_part() > 0.6 and waves.damage_part() < 1.0, "less and less")
	waves.seconds = 400.0
	check_equal(waves.damage_part(), 1.0, "and then it's over")


func test_damage_moves_on_to_what_a_weapon_became() -> void:
	var build := Build.new(1)
	var tally := Tally.new()
	tally.add(&"garlic_cloud", 100)
	build.choose(&"pickaxe")
	tally.add(&"pickaxe", 150)
	check_equal(tally.rows(build)[0].id, &"pickaxe", "the strongest first")
	build._levels.erase(&"garlic_cloud")
	build._levels[&"golden_aioli"] = 1
	tally.add(&"golden_aioli", 80)
	var rows := tally.rows(build)
	check_equal(rows.size(), 2, "what the hero carries now")
	check_equal(rows[0].id, &"golden_aioli", "it counts on")
	check_equal(rows[0].damage, 180, "with what it did before")


func test_only_real_damage_counts() -> void:
	var rows: Array = []
	rows.resize(20)
	rows.fill(".".repeat(20))
	var kinds := EnemyKind.load_all()
	var horde := Horde.new(kinds, GroundMap.from_rows(rows), 1)
	horde.clear()
	var tally := Tally.new()
	horde.hit_by.connect(func(weapon: StringName, damage: int) -> void: tally.add(weapon, damage))
	var build := Build.new(1)
	var hero := Vector2(10.0, 10.0)
	horde.add_at(0, 3, hero + Vector2(1.0, 0.0), Vector2.ZERO)
	horde.hurt_one(0, hero, build.weapon(&"garlic_cloud"))
	check_equal(tally.rows(build)[0].damage, 3, "never more than it had left")
	horde.add_at(EnemyKind.find(kinds, Grove.ASLEEP), 500, hero + Vector2(1.0, 0.0), Vector2.ZERO)
	horde.hurt_one(0, hero, build.weapon(&"garlic_cloud"))
	check_equal(tally.rows(build)[0].damage, 3, "things that stand there don't count")


func test_big_numbers_are_short() -> void:
	for pair: Array in [[0, "0"], [950, "950"], [1000, "1.0K"], [12345, "12.3K"], [99949, "99.9K"], [99950, "100K"],
			[999499, "999K"], [999500, "1.00M"], [1252287, "1.25M"]]:
		check_equal(Tally.short(pair[0]), pair[1], "short")


func test_hints_wait_for_you_and_go() -> void:
	var hints := Hints.new()
	for frame: int in 60 * 10:
		hints.tick(1.0 / 60.0, 0.0, true, true)
	check_equal(hints.showing, Hints.MOVE, "it waits until you walk")
	check_equal(hints.tick(1.0, 3.0, true, false), Hints.MOVE, "learned")
	check_equal(hints.showing, &"", "gone")
	hints.tick(1.0, 0.0, false, false)
	check_equal(hints.showing, &"", "nothing to pick up yet")
	hints.tick(0.1, 0.0, true, false)
	check_equal(hints.showing, Hints.CLOVES, "now there is")
	hints.has_gathered()
	check_equal(hints.tick(1.0, 0.0, false, false), &"", "time to read it")
	check_equal(hints.tick(3.0, 0.0, false, false), Hints.CLOVES, "learned")
	hints.tick(1.0, 0.0, false, true)
	check_equal(hints.showing, Hints.CHEST, "the first chest")
	check(hints.has_opened(), "learned")
	check(not hints.has_opened(), "only once")
	check(hints.is_over() and hints.showing == &"", "never again")
