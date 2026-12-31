extends TestCase
## What the Snowball, the Boomerang and the Bees become.

const HERO := Vector2(20.0, 20.0)


func _horde(places: Array[Vector2], health: int = 100000) -> Horde:
	var horde := Horde.new(EnemyKind.load_all(), GroundMap.from_rows(["."]), 7)
	horde.clear()
	for place: Vector2 in places:
		horde.add_at(0, health, HERO + place, Vector2.ZERO)
	return horde


func _kind(id: StringName) -> WeaponKind:
	return WeaponKind.find(WeaponKind.load_all(), id)


func test_what_they_become() -> void:
	for pair: Array in [[&"snowball", &"magnifying_glass", &"blizzard"], [&"boomerang", &"twin_clove", &"whirlwind"],
			[&"bees", &"honey_jar", &"queen_bee"]]:
		var build := Build.new(1, pair[0], WeaponKind.EVOLVES_AT)
		check(build.ready_to_evolve().is_empty(), "%s not yet" % pair[0])
		build.choose(pair[1])
		check_equal(build.evolve().id, pair[2], "%s" % pair[0])


func test_blizzard_goes_to_the_crowd() -> void:
	seed(5)
	var horde := _horde([Vector2(-3.0, 0.0), Vector2(5.0, 0.0), Vector2(5.4, 0.3), Vector2(5.2, -0.4), Vector2(5.7, 0.0)])
	var weapon := BlizzardWeapon.new()
	weapon.use(_kind(&"blizzard"))
	weapon.kind.count = 1
	var has_frozen := false
	for tick: int in 90:
		horde._ticks += 1
		weapon.tick(horde, HERO)
		has_frozen = has_frozen or (horde.is_frozen(1) and horde.is_frozen(2) and horde.is_frozen(3))
	check_equal(weapon.storms.size(), 1, "one storm")
	check(weapon.storms[0].place.distance_to(HERO + Vector2(5.3, 0.0)) < 1.2, "it is where most of them are")
	check(has_frozen and horde.health[1] < 100000, "they are ice, and hurt")
	check_equal(horde.health[0], 100000, "not the one on the other side")
	for tick: int in 40:
		weapon._wait = 9.0
		weapon.tick(horde, HERO)
	check(weapon.storms.is_empty(), "then it is over")
	weapon.free()


func test_whirlwind_sweeps_them_away_from_you() -> void:
	var horde := _horde([Vector2(2.5, 0.0), Vector2(-2.0, 1.0), Vector2(0.0, -2.5)])
	var weapon := WhirlwindWeapon.new()
	weapon.use(_kind(&"whirlwind"))
	var before: Array[float] = []
	for i: int in 3:
		before.append(Vector2(horde.x[i], horde.z[i]).distance_to(HERO))
	var idle := 0
	for tick: int in 120:
		horde._ticks += 1
		weapon.tick(horde, HERO)
		idle += 1 if weapon.flying.is_empty() else 0
		for i: int in 3:  # only the push, not their own way
			horde.x[i] += horde._push_x[i]
			horde.z[i] += horde._push_z[i]
			horde._push_x[i] *= Horde.PUSH_KEPT
			horde._push_z[i] *= Horde.PUSH_KEPT
	check(idle < 20, "it hardly ever rests (%d)" % idle)
	for i: int in 3:
		check(Vector2(horde.x[i], horde.z[i]).distance_to(HERO) > before[i] + 0.5, "%d is further away" % i)
		check(horde.health[i] < 100000, "and hurt")
	weapon.free()


func test_the_queen_makes_new_bees() -> void:
	var horde := _horde([Vector2(3.0, 0.0)], 100)
	var kind := _kind(&"queen_bee")
	var weapon := QueenWeapon.new()
	weapon.use(kind)
	weapon.tick(horde, HERO)
	check_equal(weapon.bees.filter(func(bee: BeeWeapon.Bee) -> bool: return bee.is_queen).size(), 1, "one Queen")
	weapon._sting(weapon.bees[1], 0, horde, HERO)
	check_equal(horde.count, 1, "a bee alone doesn't beat it")
	weapon._sting(weapon.bees[0], 0, horde, HERO)
	check_equal(horde.count, 0, "the Queen does")
	weapon.tick(horde, HERO)
	check_equal(weapon.bees.size(), kind.count + 1, "and there is a new one")
	check(not weapon.bees[-1].is_queen, "not another Queen")
	weapon.use(kind.at_level(4))
	weapon.tick(horde, HERO)
	check_equal(weapon.bees.size(), kind.count + 3, "two more of her own")
	check(weapon.bees[-1].left < INF, "the guest is still the last")
	for tick: int in ceili(kind.stay_seconds * 30.0) + 5:
		weapon.tick(horde, HERO)
	check_equal(weapon.bees.size(), kind.count + 2, "it leaves after a while")
	weapon.free()
