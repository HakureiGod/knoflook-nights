extends TestCase
## The charms that do more than make a number bigger.

var _doubles: int = 0


func test_every_level_has_its_text() -> void:
	for charm: Dictionary in Build.new()._charms:
		var build := Build.new()
		for level: int in Build.MOST_CHARM_LEVEL:
			var card := build._card(charm, level + 1)
			check(card.text != "" and card.text.length() <= 40, "%s %d" % [charm.id, level + 1])
			build.choose(card.id)
	var build := Build.new()
	build.choose(&"garlic_tea")
	check(absf(build.extra(&"mending") - 1.0 / 6.0) < 0.001, "one in 6 seconds")
	for more: int in 4:
		build.choose(&"garlic_tea")
	check(absf(build.extra(&"mending") - 0.5) < 0.001, "one in 2 seconds")


func test_less_hurt_and_further_away() -> void:
	var build := Build.new(1, &"frying_pan")
	var before := build.weapon(&"frying_pan").knockback
	build.choose(&"onion_skin")
	build.choose(&"heavy_boots")
	check(is_equal_approx(build.boost(&"harm"), 0.92), "a hit hurts less")
	check(is_equal_approx(build.weapon(&"frying_pan").knockback, before * 1.2), "pushes further")


func test_a_double_hit() -> void:
	var horde := _horde([Vector2(2.0, 0.0)])
	horde.hurt_double.connect(func(_place: Vector2, _damage: int) -> void: _doubles += 1)
	horde.health[0] = 1000
	horde.lucky = 1.0
	horde.wound(0, Vector2.ZERO, 10, &"sword")
	check_equal([horde.health[0], _doubles], [980, 1], "twice as much")
	horde.wound(0, Vector2.ZERO, 10)
	check_equal([horde.health[0], _doubles], [970, 1], "not by a bomb")


func test_small_hits_notice_a_small_part() -> void:
	var horde := _horde([Vector2(2.0, 0.0)])
	horde.health[0] = 100000
	horde.damage_part = 1.15
	for turn: int in 2000:
		horde.wound(0, Vector2.ZERO, 2, &"sword")
	check(absf((100000 - horde.health[0]) / 2000.0 - 2.3) < 0.06, "%d" % (100000 - horde.health[0]))


func test_the_stick_and_the_egg() -> void:
	var horde := _horde([])
	var build := Build.new()
	var work := CharmWork.new()
	var hero := Vector2.ZERO
	build.choose(&"walking_stick")
	build.choose(&"cracked_egg")
	for tick: int in 100:
		hero.x += 0.1
		work.tick(build, horde, hero, 1.0)
	check(is_equal_approx(horde.damage_part, 1.15), "after a walk")
	work.tick(build, horde, hero, 0.39)
	check(horde.damage_part > 1.4, "and almost dead")
	for tick: int in 20:
		work.tick(build, horde, hero, 1.0)
	check(is_equal_approx(horde.damage_part, 1.0), "nothing when you stand still")


func test_honey_only_slows_who_can_be_slowed() -> void:
	var kinds := EnemyKind.load_all()
	var horde := _horde([Vector2(3.0, 0.0), Vector2(-3.0, 0.0)])
	horde.kind[1] = EnemyKind.find(kinds, &"treant")
	horde.health[0] = 1000
	horde.health[1] = 1000
	horde.honey = 0.1
	horde.wound(0, Vector2.ZERO, 1, &"sword")
	horde.wound(1, Vector2.ZERO, 1, &"sword")
	check(is_equal_approx(horde._slow_part[0], 0.9) and horde._slow_until[0] > horde._ticks, "slower")
	check_equal(horde._slow_until[1], 0, "not a boss")
	horde._slow_part[0] = 0.5
	horde.wound(0, Vector2.ZERO, 1, &"sword")
	check(is_equal_approx(horde._slow_part[0], 0.5), "what is slower stays slower")


func test_the_rose_pricks_who_touches() -> void:
	var horde := _horde([Vector2(0.6, 0.0), Vector2(5.0, 0.0)])
	horde.health[0] = 1000
	horde.health[1] = 1000
	var build := Build.new()
	var work := CharmWork.new()
	work.tick(build, horde, Vector2.ZERO, 1.0)
	check_equal(horde.health[0], 1000, "not without a rose")
	build.choose(CharmWork.ROSE)
	for tick: int in CharmWork.ROSE_TICKS:
		work.tick(build, horde, Vector2.ZERO, 1.0)
	check_equal([horde.health[0], horde.health[1]], [960, 1000], "once, and only who is close")


func test_twin_clove() -> void:
	var build := Build.new(1, &"sword")
	build.choose(&"twin_clove")
	check(is_equal_approx(build.weapon(&"sword").again_chance, 0.1), "for a sword")
	check_equal(build.weapon(&"garlic_cloud").again_chance, 0.0, "a cloud never stops anyway")
	var weapon := Weapon.new()
	weapon.kind = build.weapon(&"sword")
	weapon.kind.again_chance = 1.0
	check_equal([weapon.pause(), weapon.pause(), weapon.pause()], [Weapon.AGAIN_SECONDS, weapon.kind.seconds, Weapon.AGAIN_SECONDS], "twice, never three times")
	weapon.free()


func _horde(places: Array[Vector2]) -> Horde:
	var horde := Horde.new(EnemyKind.load_all(), GroundMap.from_rows(["."]), 1)
	horde.clear()
	for place: Vector2 in places:
		horde.add_at(0, 10, place, Vector2.RIGHT)
	return horde


func test_the_glass_finds_kings_too() -> void:
	var kinds := EnemyKind.load_all()
	for id: StringName in [&"treant", &"slime_king", &"slime_blue"]:
		var horde := _horde([Vector2(3.0, 0.0)])
		horde.kind[0] = EnemyKind.find(kinds, id)
		horde.health[0] = 1000
		horde.boss_part = 2.0
		horde.wound(0, Vector2.ZERO, 10, &"sword")
		check_equal(horde.health[0], 990 if id == &"slime_blue" else 980, "%s" % id)
