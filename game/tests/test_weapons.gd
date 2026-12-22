extends TestCase
## Weapons are only data plus one kind of attack.

const HERO := Vector2(20.0, 20.0)


## Slimes that stand still at these distances to the right of the hero.
func _horde(distances: Array[float]) -> Horde:
	var horde := Horde.new(EnemyKind.load_all(), GroundMap.from_rows(["."]), 7)
	horde.clear()
	for i: int in distances.size():
		horde.add(0, 1000, HERO, Vector2.ZERO)
		horde.x[i] = HERO.x + distances[i]
		horde.z[i] = HERO.y
		horde.old_x[i] = horde.x[i]
		horde.old_z[i] = horde.z[i]
	return horde


func _kind(id: StringName) -> WeaponKind:
	for kind: WeaponKind in WeaponKind.load_all():
		if kind.id == id:
			return kind
	return null


func _throw(kind: WeaponKind, horde: Horde, seconds: float) -> Array[Vector2]:
	var weapon := ThrownWeapon.new()
	weapon.use(kind)
	var places: Array[Vector2] = []
	weapon.landed.connect(func(place: Vector2) -> void: places.append(place))
	for tick: int in roundi(seconds * Horde.TICKS_PER_SECOND):
		weapon.tick(horde, HERO)
	weapon.free()
	return places


func test_every_weapon_is_complete() -> void:
	for kind: WeaponKind in WeaponKind.load_all():
		check(Arsenal.attacks.has(kind.attack), "%s has an attack that exists" % kind.id)
		check_equal(kind.most_levels(), 6, "%s has six levels" % kind.id)
		check(kind.at_level(6).seconds > 0.1, "%s never gets absurdly fast" % kind.id)
		if kind.attack == &"thrown":
			check(ResourceLoader.exists(ThrownWeapon.ART + kind.id + ".png"), "%s has a picture" % kind.id)


func test_pickaxe_hits_the_nearest() -> void:
	var horde := _horde([5.0, 3.0, 6.5])
	var places := _throw(_kind(&"pickaxe"), horde, 1.0)
	check_equal(places.size(), 1, "one throw")
	check(horde.health[1] < 1000, "the nearest is hurt")
	check(horde.health[0] == 1000 and horde.health[2] == 1000, "the others aren't")


func test_nobody_near_means_no_throw() -> void:
	check(_throw(_kind(&"pickaxe"), _horde([12.0]), 3.0).is_empty(), "it waits")


func test_more_pickaxes_go_to_different_enemies() -> void:
	var horde := _horde([3.0, 5.0, 7.0, -4.0])
	_throw(_kind(&"pickaxe").at_level(6), horde, 1.0)
	for i: int in 4:
		check(horde.health[i] < 1000, "enemy %d is hurt" % i)


func test_one_landing_hurts_the_group() -> void:
	var horde := _horde([3.0, 3.6, 6.0])
	_throw(_kind(&"pickaxe"), horde, 1.0)
	check(horde.health[0] < 1000 and horde.health[1] < 1000, "both in the group")
	check_equal(horde.health[2], 1000, "not the one further on")


func test_arsenal_takes_up_and_puts_away() -> void:
	var arsenal := Arsenal.new()
	var build := Build.new()
	arsenal.use(build.weapons())
	check_equal(arsenal.get_child_count(), 1, "only the cloud")
	build.choose(&"pickaxe")
	build.choose(&"pickaxe")
	arsenal.use(build.weapons())
	check_equal(arsenal.get_child_count(), 2, "and the pickaxe")
	arsenal.use(Build.new().weapons())
	check_equal(arsenal.get_child_count(), 1, "a new night starts with the cloud alone")
	arsenal.free()
