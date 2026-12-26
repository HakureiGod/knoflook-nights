extends TestCase
## Hitting, knocking back and dying.

const HERO := Vector2(20.0, 20.0)


func _weapon(damage: int, knockback: float = 0.0) -> WeaponKind:
	var weapon := WeaponKind.new()
	weapon.damage = damage
	weapon.reach = 2.0
	weapon.knockback = knockback
	return weapon


## Two blue slimes: one beside the hero, one out of reach.
func _horde() -> Horde:
	var horde := Horde.new(EnemyKind.load_all(), GroundMap.from_rows(["."]), 7)
	horde.set_count(2, HERO)
	for i: int in 2:
		horde.kind[i] = 0
		horde.health[i] = 10
		horde.x[i] = HERO.x + (1.5 if i == 0 else 6.0)
		horde.z[i] = HERO.y
	return horde


func test_only_those_in_reach_are_hurt() -> void:
	var horde := _horde()
	var numbers: Array[int] = []
	horde.hurt.connect(func(_place: Vector2, damage: int) -> void: numbers.append(damage))
	horde.hurt_round(HERO, _weapon(4))
	check_equal(horde.health[0], 6, "the near one lost 4")
	check_equal(horde.health[1], 10, "the far one lost nothing")
	check_equal(numbers, [4] as Array[int], "one number pops up")
	check(horde.flash[0] > 0.0 and horde.flash[1] <= 0.0, "only the near one flashes")
	for tick: int in 5:
		horde.tick(HERO, Vector2.ZERO)
	check(horde.flash[0] <= 0.0, "the flash is over quickly")


func test_knockback_pushes_away() -> void:
	var horde := _horde()
	horde.hurt_round(HERO, _weapon(1, 0.4))
	for tick: int in 4:
		horde.tick(HERO, Vector2.ZERO)
	check(horde.x[0] > HERO.x + 1.6, "pushed away from the hero (%.2f)" % (horde.x[0] - HERO.x))


func test_dead_enemies_are_gone() -> void:
	var horde := _horde()
	horde.replaces_dead = false
	horde.health[1] = 7
	horde.hurt_round(HERO, _weapon(10))
	check_equal(horde.count, 1, "one left")
	check_equal(horde.health[0], 7, "and it's the other one")
	check_near(horde.x[0], HERO.x + 6.0, 0.001, "still in its own place")


func test_a_test_crowd_keeps_its_size() -> void:
	var horde := _horde()
	var places: Array[Vector2] = []
	horde.died.connect(func(place: Vector2, _kind: int) -> void: places.append(place))
	horde.hurt_round(HERO, _weapon(10))
	check_equal(places, [HERO + Vector2(1.5, 0.0)] as Array[Vector2], "it died where it stood")
	check_equal(horde.count, 2, "the crowd keeps its size")
	check(horde.health[0] > 0, "the new one is healthy")
	check(Vector2(horde.x[0], horde.z[0]).distance_to(HERO) > 6.0, "and far away")


func test_garlic_cloud_hits_on_time() -> void:
	var horde := _horde()
	horde.health[0] = 1000
	var hits: Array[int] = []
	horde.hurt.connect(func(_place: Vector2, damage: int) -> void: hits.append(damage))
	var cloud := GarlicCloud.new()
	cloud.use(WeaponKind.load_all()[0])
	for tick: int in 61:
		horde.tick(HERO, Vector2.ZERO)
		horde.x[0] = HERO.x + 1.5
		horde.z[0] = HERO.y
		horde.x[1] = HERO.x + 9.0
		cloud.tick(horde, HERO)
	check(hits.size() >= 4 and hits.size() <= 6, "right away, then about two hits a second (%d)" % hits.size())
	for damage: int in hits:
		check(absi(damage - roundi(cloud.kind.damage * cloud.kind.cloud_part)) <= cloud.kind.damage_spread, "half as much round who stands still")
	cloud.free()


func test_every_enemy_can_be_killed() -> void:
	for kind: EnemyKind in EnemyKind.load_all():
		check(kind.health > 0, "%s has health" % kind.id)
		var image := (load(HordeView.ART + kind.pictures[0] + ".png") as Texture2D).get_image()
		check(Bursts.main_colours(image).size() >= 2, "%s bursts in its own colours" % kind.id)


func test_numbers_fade_in_and_out() -> void:
	check_near(DamageNumbers.strength(0.0), 0.0, 0.001, "invisible at first")
	check_near(DamageNumbers.strength(DamageNumbers.SECONDS * 0.4), 1.0, 0.001, "clear in the middle")
	check(DamageNumbers.strength(DamageNumbers.SECONDS - 0.1) < 0.5, "fading at the end")
	check_near(DamageNumbers.strength(DamageNumbers.SECONDS), 0.0, 0.001, "gone")
