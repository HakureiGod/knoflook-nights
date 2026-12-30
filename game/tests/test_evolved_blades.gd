extends TestCase
## What the Sword, the Shield, the Club and the Pike become.

const HERO := Vector2(20.0, 20.0)


func test_each_needs_its_charm() -> void:
	for pair: Array in [[&"sword", &"lucky_clover", &"moonblade"], [&"shield", &"onion_skin", &"castle_wall"],
			[&"club", &"heavy_boots", &"earthshaker"], [&"pike", &"walking_stick", &"dragon_lance"]]:
		var build := Build.new(1, pair[0], WeaponKind.EVOLVES_AT)
		check(build.ready_to_evolve().is_empty(), "%s not yet" % pair[0])
		build.choose(pair[1])
		check_equal(build.evolve().id, pair[2], "%s" % pair[0])


func test_a_crescent_flies_through_everyone_once() -> void:
	var horde := _horde([Vector2(2.0, 0.0), Vector2(5.0, 0.3), Vector2(8.0, -0.3), Vector2(6.0, 4.0), Vector2(-5.0, 0.0)])
	var blade := _weapon(&"moonblade") as MoonWeapon
	blade.kind.count = 1
	blade.tick(horde, HERO)
	check_equal(blade.crescents.size(), 1, "one for one cut")
	for tick: int in 26:
		horde._ticks += 1
		blade.tick(horde, HERO)
	check(blade.crescents.is_empty(), "gone at the end")
	for i: int in [1, 2]:
		check(1000 - horde.health[i] in range(15, 22), "%d once" % i)
	check_equal([horde.health[3], horde.health[4]], [1000, 1000], "nobody beside or behind it")
	blade.free()


func test_the_wall_stops_a_hit_every_five_seconds() -> void:
	var wall := _weapon(&"castle_wall")
	var horde := _horde([])
	check(wall.block() and not wall.block(), "one hit")
	for tick: int in 149:
		wall.tick(horde, HERO)
	check(not wall.block(), "not yet")
	for tick: int in 3:
		wall.tick(horde, HERO)
	check(wall.block(), "again")
	wall.free()


func test_three_waves_each_wider() -> void:
	var horde := _horde([Vector2(1.0, 0.0), Vector2(3.3, 0.0), Vector2(4.5, 0.0), Vector2(7.0, 0.0)])
	var quake := _weapon(&"earthshaker") as QuakingWeapon
	quake.kind.knockback = 0.0
	quake.kind.damage_spread = 0
	for tick: int in 30:
		quake.tick(horde, HERO)
	check_equal(Array(horde.health.slice(0, 4)), [850, 900, 950, 1000], "the closer, the more")
	check(horde.is_dazed(2) and not horde.is_dazed(3), "and they are stunned")
	quake.free()


func test_the_lance_sets_on_fire() -> void:
	var horde := _horde([Vector2(5.0, 0.0), Vector2(-5.0, 0.0), Vector2(0.0, 5.0)])
	var lance := _weapon(&"dragon_lance")
	lance.tick(horde, HERO)
	check(horde.is_burning(0) and horde.is_burning(1) and not horde.is_burning(2), "ahead and behind")
	check(horde.health[0] < 1000 and horde.health[2] == 1000, "and it hurts")
	lance.free()


func _weapon(id: StringName) -> Weapon:
	var kind := WeaponKind.find(WeaponKind.load_all(), id).at_level(1)
	var weapon: Weapon = Arsenal.attacks[kind.attack].new()
	weapon.use(kind)
	return weapon


func _horde(places: Array[Vector2]) -> Horde:
	var horde := Horde.new(EnemyKind.load_all(), GroundMap.from_rows(["."]), 7)
	horde.clear()
	for place: Vector2 in places:
		horde.add_at(0, 1000, HERO + place, Vector2.RIGHT)
	return horde
