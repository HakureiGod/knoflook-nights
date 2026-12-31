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
		check_equal(kind.most_levels(), 5 if kind.is_special() else 8, "%s has all its levels" % kind.id)
		check(kind.at_level(6).seconds > 0.1, "%s never gets absurdly fast" % kind.id)
		check(ResourceLoader.exists("res://assets/art/icons/" + kind.id + ".png"), "%s has an icon" % kind.id)
		if kind.attack in [&"thrown", &"swung"]:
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


func test_frying_pan_hits_in_front_and_knocks_back() -> void:
	var horde := _horde([1.5, 2.2, -2.0, 5.0])
	var weapon := SwungWeapon.new()
	weapon.use(_kind(&"frying_pan"))
	weapon.tick(horde, HERO)
	check(horde.health[0] < 1000 and horde.health[1] < 1000, "both in front")
	check_equal(horde.health[2], 1000, "not behind")
	check_equal(horde.health[3], 1000, "not far away")
	var from := horde.x[0]
	horde.tick(HERO, Vector2.ZERO)
	horde.tick(HERO, Vector2.ZERO)
	check(horde.x[0] > from + 0.5, "it flies back")
	weapon.free()


func test_a_better_pan_swings_behind_too() -> void:
	var horde := _horde([1.5, -2.0])
	var weapon := SwungWeapon.new()
	weapon.use(_kind(&"frying_pan").at_level(4))
	weapon.tick(horde, HERO)
	check(horde.health[0] < 1000 and horde.health[1] < 1000, "on both sides")
	weapon.free()


func test_pan_points_where_it_goes() -> void:
	var weapon := SwungWeapon.new()
	weapon.use(_kind(&"frying_pan"))
	check_equal(weapon.picture_towards(0.0), &"frying_pan_0", "right")
	check_equal(weapon.picture_towards(TAU / 8.0), &"frying_pan_diagonal_0", "right and down")
	check_equal(weapon.picture_towards(-TAU / 4.0), &"frying_pan_3", "up")
	weapon.free()


func test_fishing_line_hits_all_up_to_the_farthest() -> void:
	var horde := _horde([2.0, 4.0, 6.0, 9.0, -3.0])
	var weapon := CastWeapon.new()
	weapon.use(_kind(&"fishing_line"))
	for tick: int in ceili(RodThrow.LANDS * Horde.TICKS_PER_SECOND) + 2:
		weapon.tick(horde, HERO)
	for i: int in 3:
		check(horde.health[i] < 1000, "enemy %d is on the way" % i)
	check_equal(horde.health[3], 1000, "out of reach")
	check_equal(horde.health[4], 1000, "on the other side")
	weapon.free()


func test_the_float_really_gets_there_and_comes_back() -> void:
	var foot := Vector3(HERO.x, 0.0, HERO.y)
	for away: Vector2 in [Vector2(6.0, 0.0), Vector2(-2.0, 0.0), Vector2(0.0, -5.0)]:
		var throw := RodThrow.new(foot, HERO + away)
		var highest := 0.0
		for frame: int in 60:
			throw.go_on(minf(frame / 60.0, RodThrow.LANDS + 0.02), foot)
			highest = maxf(highest, throw.float_place().y)
		var there := Vector2(throw.float_place().x, throw.float_place().z)
		check(there.distance_to(HERO + away) < 0.05, "it lands at the target")
		check(highest > 1.0, "through the air")
		for frame: int in 30:
			throw.go_on(RodThrow.LANDS + frame / 60.0, foot)
		check(throw.float_place().distance_to(foot) < 3.0, "reeled in: %s" % throw.float_place().distance_to(foot))
		check(throw.float_place().is_finite(), "the line never goes wild")


func test_a_hiccup_does_not_break_the_line() -> void:
	var foot := Vector3(HERO.x, 0.0, HERO.y)
	var throw := RodThrow.new(foot, HERO + Vector2(5.0, 0.0))
	throw.go_on(0.05, foot)
	throw.go_on(RodThrow.SECONDS, foot + Vector3.RIGHT)
	check(throw.float_place().distance_to(foot) < 8.0, "still near")


func test_more_lines_go_other_ways() -> void:
	var horde := _horde([4.0, 6.0, -3.0])
	var weapon := CastWeapon.new()
	weapon.use(_kind(&"fishing_line").at_level(4))
	check_equal(weapon.farthest(horde, HERO, 2).size(), 2, "two directions")
	check_equal(weapon.farthest(horde, HERO, 3).size(), 2, "there is no third")
	weapon.free()


func test_the_dead_do_not_confuse_a_strike() -> void:
	for id: StringName in [&"frying_pan", &"fishing_line"]:
		var horde := _horde([1.0, 1.5, 2.0, 2.4])
		for i: int in 4:
			horde.health[i] = 1
		var kind := _kind(id)
		var hits := Strikes.fan(horde, HERO, 0.0, kind) if id == &"frying_pan" \
				else Strikes.line(horde, HERO, HERO + Vector2(4.0, 0.0), kind)
		check_equal(hits, 4, "%s hits each once" % id)
		check_equal(horde.count, 0, "all gone")


func test_arsenal_takes_up_and_puts_away() -> void:
	var arsenal := Arsenal.new()
	var build := Build.new()
	arsenal.use(build.weapons())
	check_equal(arsenal._weapons.size(), 1, "only the cloud")
	build.choose(&"pickaxe")
	build.choose(&"pickaxe")
	arsenal.use(build.weapons())
	check_equal(arsenal._weapons.size(), 2, "and the pickaxe")
	arsenal.use(Build.new().weapons())
	check_equal(arsenal._weapons.size(), 1, "a new night starts with the cloud alone")
	arsenal.free()


func test_sword_cuts_twice_close_by() -> void:
	var horde := _horde([1.5, 5.0])
	var weapon := CuttingWeapon.new()
	weapon.use(_kind(&"sword"))
	weapon.tick(horde, HERO)
	var once := 1000 - horde.health[0]
	check(once > 0, "the first cut")
	for tick: int in roundi(0.6 * Horde.TICKS_PER_SECOND):
		weapon.tick(horde, HERO)
	check(1000 - horde.health[0] > once * 1.5 and 1000 - horde.health[0] < once * 2.6, "and one more right after it")
	check_equal(horde.health[1], 1000, "not the one further on")
	weapon.free()


func test_pike_stabs_where_you_walk() -> void:
	var horde := _horde([1.5, 3.0, -2.0])
	var weapon := StabbingWeapon.new()
	weapon.use(_kind(&"pike"))
	weapon.tick(horde, HERO + Vector2(0.0, 0.1))
	horde.health[0] = 1000
	horde.health[1] = 1000
	weapon.tick(horde, HERO)
	check_equal(weapon.direction, Vector2.UP, "you walked up")
	for tick: int in 60:
		weapon.tick(horde, HERO)
	check_equal([horde.health[0], horde.health[1]], [1000, 1000], "nobody there, so it waits")
	weapon.tick(horde, HERO + Vector2(0.05, 0.0))
	check(horde.health[0] < 1000 and horde.health[1] < 1000, "through the whole row")
	check_equal(horde.health[2], 1000, "not behind you")
	weapon.use(_kind(&"pike").at_level(2))
	for tick: int in 60:
		weapon.tick(horde, HERO + Vector2(0.05, 0.0))
	check(horde.health[2] < 1000, "later that too")
	weapon.free()


func test_only_what_can_evolve_says_so() -> void:
	for id: StringName in [&"pickaxe", &"sword"]:
		var build := Build.new(1, id, WeaponKind.EVOLVES_AT - 1)
		for card: Build.Card in build.next_weapon_levels():
			check_equal(card.can_evolve, build.evolution_of(id) != null, String(id))


func test_shield_circles_and_stops_a_hit() -> void:
	var horde := _horde([1.6, 5.0])
	var weapon := GuardingWeapon.new()
	weapon.use(_kind(&"shield"))
	check(weapon.block(), "it stops one")
	check(not weapon.block(), "not the next")
	for tick: int in roundi(2.5 * Horde.TICKS_PER_SECOND):
		weapon.tick(horde, HERO)
	check(horde.health[0] < 1000 and horde.health[1] == 1000, "it hits who is close")
	for tick: int in roundi(13.0 * Horde.TICKS_PER_SECOND):
		weapon.tick(horde, HERO)
	check(weapon.block(), "and later it can again")
	weapon.free()
	var arsenal := Arsenal.new()
	arsenal.use([_kind(&"pickaxe")] as Array[WeaponKind])
	check(not arsenal.block(), "nothing else does")
	arsenal.free()


func test_club_stuns_all_round() -> void:
	var horde := _horde([1.5, -1.5, 6.0])
	var weapon := SmashingWeapon.new()
	weapon.use(_kind(&"club"))
	weapon.tick(horde, HERO)
	check_equal(horde.health[0], 1000, "first it goes up")
	for tick: int in 12:
		weapon.tick(horde, HERO)
	check(horde.health[0] < 1000 and horde.health[1] < 1000 and horde.health[2] == 1000, "then it hits both sides")
	check(horde.is_dazed(0) and horde.is_dazed(1) and not horde.is_dazed(2), "and they are dazed")
	horde.x[0] = HERO.x + 0.6
	horde.x[1] = HERO.x - 9.0
	check_equal(horde.touch_damage(HERO), 0, "who is dazed hurts nobody")
	for tick: int in 30:
		horde.tick(HERO, Vector2.ZERO)
	check(not horde.is_dazed(0) and horde.touch_damage(HERO) > 0, "until it's over")
	weapon.free()


func test_who_beat_the_treant_has_the_club() -> void:
	Goals.begin_night()
	var had := Goals._reached.duplicate()
	Goals._reached.erase(&"treant")
	check(not _kind(&"club").is_unlocked(), "not before")
	Goals._reached.append(&"treant")
	check(_kind(&"club").is_unlocked(), "after it")
	Goals._reached.assign(had)


func test_snowball_freezes_a_group() -> void:
	var horde := _horde([3.0, 3.6, 6.5])
	var kind := _kind(&"snowball")
	var weapon := SnowWeapon.new()
	weapon.use(kind)
	for tick: int in 30:
		weapon.tick(horde, HERO)
	check(horde.is_frozen(0) and horde.is_frozen(1) and not horde.is_frozen(2), "who is close together")
	var place := horde.x[0]
	horde.x[1] = HERO.x + 0.6
	horde.tick(HERO, Vector2.ZERO)
	check(absf(horde.x[0] - place) < 0.1 and horde.touch_damage(HERO) == 0, "ice stands still and hurts nobody")
	for tick: int in 40:
		horde.tick(HERO, Vector2.ZERO)
	check(not horde.is_frozen(0) and horde.touch_damage(HERO) > 0, "until it thaws")
	horde.freeze_at(Vector2(horde.x[0], horde.z[0]), kind)
	check(not horde.is_frozen(0), "never twice in a row")
	for tick: int in Horde.FREEZE_AGAIN:
		horde.tick(HERO, Vector2.ZERO)
	horde.freeze_at(Vector2(horde.x[0], horde.z[0]), kind)
	check(horde.is_frozen(0), "but later it can again")
	check(kind.at_level(3).freeze_seconds > kind.freeze_seconds, "longer with its levels")
	weapon.free()


func test_nobody_freezes_a_boss() -> void:
	var horde := _horde([3.0])
	var kinds := EnemyKind.load_all()
	for i: int in kinds.size():
		if kinds[i].is_boss or kinds[i].stands():
			horde.turn_into(0, i, 1000)
			horde.freeze_at(Vector2(horde.x[0], horde.z[0]), _kind(&"snowball"))
			check(not horde.is_frozen(0), "not %s" % kinds[i].id)


func test_boomerang_comes_back() -> void:
	var horde := _horde([2.4])
	var weapon := ReturningWeapon.new()
	weapon.use(_kind(&"boomerang"))
	weapon.tick(horde, HERO)
	check_equal(weapon.flying.size(), 1, "it's on its way")
	var hits: Array[int] = [0]
	horde.hurt.connect(func(_place: Vector2, _damage: int) -> void: hits[0] += 1)
	var furthest := 0.0
	var walked := HERO + Vector2(0.0, 1.5)
	var last := Vector2.ZERO
	for tick: int in 60:
		horde._ticks += 1
		weapon._wait = 9.0
		weapon.tick(horde, HERO.lerp(walked, minf(1.0, tick / 20.0)))
		if weapon.flying.is_empty():
			break
		last = weapon.flying[0].place
		furthest = maxf(furthest, last.distance_to(HERO))
	check(weapon.flying.is_empty() and last.distance_to(walked) < 1.0, "back in your hand, wherever you are")
	check(absf(furthest - weapon.kind.reach) < 0.6, "as far as its reach")
	check(hits[0] >= 1 and hits[0] <= 3, "it hit on its way (%d)" % hits[0])
	weapon.use(_kind(&"boomerang").at_level(6))
	weapon._wait = 0.0
	for tick: int in 12:
		weapon.tick(horde, HERO)
	check_equal(weapon.flying.size(), 3, "three at level 6")
	check(weapon.flying[0].way.dot(weapon.flying[1].way) < 0.9, "each its own way")
	weapon.free()


func test_bees_pick_their_own_enemy() -> void:
	var horde := _horde([3.0, -3.0, 12.0])
	var weapon := BeeWeapon.new()
	weapon.use(_kind(&"bees"))
	for tick: int in 45:
		horde._ticks += 1
		weapon.tick(horde, HERO)
	check_equal(weapon.bees.size(), 3, "three of them")
	check(horde.health[0] < 1000 and horde.health[1] < 1000, "not all at the same one")
	check_equal(horde.health[2], 1000, "nobody far away")
	horde.clear()
	for tick: int in 90:
		weapon.tick(horde, HERO)
	for bee: BeeWeapon.Bee in weapon.bees:
		check(bee.place.distance_to(HERO) < 2.0, "with nobody left they fly round you")
	weapon.tick(horde, HERO + Vector2(200.0, 0.0))
	check(weapon.bees[0].place.distance_to(HERO) > 190.0, "they come along through a door")
	weapon.use(_kind(&"bees").at_level(8))
	weapon.tick(horde, HERO)
	check_equal(weapon.bees.size(), 8, "a whole swarm")
	weapon.free()


func test_whip_hits_harder_with_its_tip() -> void:
	var horde := _horde([1.2, 3.5, -2.0])
	var kind := _kind(&"whip")
	var weapon := WhipWeapon.new()
	weapon.use(kind)
	for tick: int in 12:
		weapon.tick(horde, HERO)
	var near := 1000 - horde.health[0]
	var far := 1000 - horde.health[1]
	check(absi(near - kind.damage) <= kind.damage_spread, "the middle (%d)" % near)
	check(absi(far - kind.damage * 2) <= kind.damage_spread, "the tip twice as hard (%d)" % far)
	check_equal(horde.health[2], 1000, "nobody behind you")
	weapon.use(kind.at_level(3))
	for tick: int in 60:
		weapon.tick(horde, HERO)
	check(horde.health[2] < 1000, "from level 3 it does")
	weapon.free()


func test_bomb_goes_off_where_you_dropped_it() -> void:
	var horde := _horde([1.0, 5.5])
	var kind := _kind(&"bomb")
	var weapon := BombWeapon.new()
	weapon.use(kind)
	weapon.tick(horde, HERO)
	check_equal(weapon.bombs.size(), 1, "one on the ground")
	var walked := HERO + Vector2(5.0, 0.0)
	for tick: int in 12:
		weapon.tick(horde, walked)
	check_equal(horde.health[0], 1000, "it takes a moment")
	for tick: int in 5:
		weapon.tick(horde, walked)
	check(weapon.bombs.is_empty() and horde.health[0] < 1000, "then it goes off")
	check_equal(horde.health[1], 1000, "but not where you are now")
	check(horde._push_x[0] > 0.0, "away from the bomb")
	weapon.use(kind.at_level(6))
	weapon._wait = 0.0
	var dropped: Array[Vector2] = []
	for tick: int in 40:
		weapon.tick(horde, walked + Vector2(tick * 0.09, 0.0))
		for bomb: BombWeapon.Dropped in weapon.bombs:
			if bomb.place not in dropped:
				dropped.append(bomb.place)
	check_equal(dropped.size(), 3, "three at level 6")
	check(dropped[0].distance_to(dropped[-1]) > 1.5, "in a row while you walk")
	weapon.free()


func test_woodaxe_spins_outwards() -> void:
	var horde := _horde([1.5, 3.6, 8.0])
	var kind := _kind(&"woodaxe")
	var weapon := SpiralWeapon.new()
	weapon.use(kind)
	weapon.tick(horde, HERO)
	check_equal(weapon.axes.size(), 1, "one axe")
	var furthest := 0.0
	for tick: int in 60:
		horde._ticks += 1
		weapon._wait = 9.0
		weapon.tick(horde, HERO)
		if weapon.axes.is_empty():
			break
		check(weapon.axes[0].place.distance_to(HERO) > furthest, "always further")
		furthest = weapon.axes[0].place.distance_to(HERO)
	check(weapon.axes.is_empty() and absf(furthest - kind.reach) < 0.2, "until its reach")
	check(horde.health[0] < 1000 and horde.health[1] < 1000, "near and far")
	check_equal(horde.health[2], 1000, "nobody out of reach")
	weapon.free()


func test_wood_feels_the_axe_twice() -> void:
	var kind := _kind(&"woodaxe")
	var kinds := EnemyKind.load_all()
	var wooden := 0
	for i: int in kinds.size():
		if not kinds[i].is_wooden:
			continue
		wooden += 1
		var horde := _horde([2.0])
		horde.turn_into(0, i, 1000)
		horde.hurt_one(0, HERO, kind)
		check(absi(1000 - horde.health[0] - kind.damage * 2) <= kind.damage_spread * 2, "%s" % kinds[i].id)
	check_equal(wooden, 4, "three Treants and the crate")
