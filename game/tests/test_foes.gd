extends TestCase
## Bats and ghouls.

const HERO := Vector2(20.0, 20.0)

var _kinds := EnemyKind.load_all()


func _horde() -> Horde:
	var horde := Horde.new(_kinds, GroundMap.from_rows(["."]), 7)
	horde.clear()
	return horde


func _put(horde: Horde, id: StringName, away: Vector2) -> void:
	horde.add(EnemyKind.find(_kinds, id), 1000, HERO, Vector2.ZERO)
	var i := horde.count - 1
	horde.x[i] = HERO.x + away.x
	horde.z[i] = HERO.y + away.y
	horde.old_x[i] = horde.x[i]
	horde.old_z[i] = horde.z[i]


func _weapon(id: StringName) -> WeaponKind:
	for kind: WeaponKind in WeaponKind.load_all():
		if kind.id == id:
			return kind
	return null


func _send_flock(is_staying: bool, horde: Horde) -> Waves:
	var waves := Waves.new({"ceiling": 100, "endless": {"from_minute": 99, "health": 0, "speed": 0, "most_speed": 1},
		"waves": [{"minute": 0, "crowd": 0, "per_second": 0.0, "health": 1.0, "enemies": {"slime_blue": 1}}]}, _kinds, 3)
	waves.flocks.call_flock(is_staying)
	return waves


func test_all_pictures_exist() -> void:
	for kind: EnemyKind in _kinds:
		for picture: StringName in kind.pictures:
			check(ResourceLoader.exists(HordeView.ART + picture + ".png"), "%s exists" % picture)


func test_a_flock_warns_then_flies_over_and_is_gone() -> void:
	var horde := _horde()
	var waves := _send_flock(false, horde)
	var died: Array[int] = [0]
	horde.died.connect(func(_place: Vector2, _kind: int) -> void: died[0] += 1)
	for tick: int in 30:
		waves.tick(horde, HERO, Vector2.ZERO)
	check_equal(horde.count, 0, "first only the warning")
	for tick: int in 14:
		waves.tick(horde, HERO, Vector2.ZERO)
	check_equal(horde.count, 8, "then the flock")
	var nearest := INF
	for tick: int in 30 * 12:
		horde.tick(HERO, Vector2.ZERO)
		for i: int in horde.count:
			nearest = minf(nearest, Vector2(horde.x[i], horde.z[i]).distance_to(HERO))
	check(nearest < 2.0, "it comes over the hero (%.1f)" % nearest)
	check_equal(horde.count, 0, "and is gone")
	check_equal(died[0], 0, "without dying: no cloves for free")


func test_a_flock_appears_out_of_sight() -> void:
	for turn: int in 16:
		var horde := _horde()
		var way := Vector2.from_angle(turn * TAU / 16.0)
		check(not horde._sight.is_seen(way * horde.out_of_sight(way)), "direction %d" % turn)


func test_staying_bats_circle_and_dive() -> void:
	var horde := _horde()
	var waves := _send_flock(true, horde)
	for tick: int in 60:
		waves.tick(horde, HERO, Vector2.ZERO)
	check_equal(horde.count, 4, "half a flock")
	var hits := 0
	var ready := 0
	for tick: int in 30 * 20:
		horde.tick(HERO, Vector2.ZERO)
		hits += 1 if horde.touch_damage(HERO) > 0 else 0
		ready += horde.mood.slice(0, horde.count).count(Flight.READY)
	check_equal(horde.count, 4, "they stay")
	check(ready > 0, "they hang still before a dive")
	check(hits > 5 and hits < 300, "they dive, but aren't always on you (%d ticks)" % hits)


func test_bats_hurt_half_as_much_as_a_slime() -> void:
	var slime := _kinds[EnemyKind.find(_kinds, &"slime_blue")]
	for id: StringName in [&"bat", &"bat_diver"]:
		check_equal(_kinds[EnemyKind.find(_kinds, id)].damage * 2, slime.damage, id)


func test_a_ghoul_stops_the_pickaxe() -> void:
	var horde := _horde()
	_put(horde, &"slime_blue", Vector2(5.0, 0.0))
	_put(horde, &"ghoul", Vector2(6.0, 0.0))
	var weapon := ThrownWeapon.new()
	weapon.use(_weapon(&"pickaxe"))
	for tick: int in 25:
		weapon.tick(horde, HERO)
	check(horde.health[0] < 1000, "a slime in front of it isn't safe")
	horde = _horde()
	_put(horde, &"ghoul", Vector2(3.0, 0.3))
	check_equal(Strikes.blocker(horde, HERO, HERO + Vector2(6.0, 0.0)), 0, "in the way")
	check_equal(Strikes.blocker(horde, HERO, HERO + Vector2(0.0, 6.0)), -1, "not on another side")
	check_equal(Strikes.blocker(horde, HERO, HERO + Vector2(1.0, 0.0)), -1, "not further on")
	weapon.free()


func test_a_ghoul_stops_the_fishing_line_but_not_the_cloud() -> void:
	var horde := _horde()
	_put(horde, &"ghoul", Vector2(1.8, 0.0))
	_put(horde, &"slime_blue", Vector2(5.0, 0.0))
	_put(horde, &"slime_blue", Vector2(2.0, 0.6))
	var weapon := CastWeapon.new()
	weapon.use(_weapon(&"fishing_line"))
	for tick: int in 14:
		weapon.tick(horde, HERO)
	check(horde.health[0] < 1000, "the ghoul is hit")
	check_equal(horde.health[1], 1000, "the slime behind it isn't")
	weapon.free()
	var before := horde.health[2]
	horde.hurt_round(HERO, _weapon(&"garlic_cloud"))
	check(horde.health[2] < before, "garlic goes round it")


func test_a_ghoul_hardly_moves() -> void:
	var horde := _horde()
	_put(horde, &"ghoul", Vector2(2.0, 0.0))
	_put(horde, &"slime_blue", Vector2(-2.0, 0.0))
	horde.push_back(HERO, 5.0, 2.0)
	horde.tick(HERO, Vector2.ZERO)
	check(horde.x[0] - HERO.x - 2.0 < 0.3, "the ghoul")
	check(HERO.x - 2.0 - horde.x[1] > 0.7, "a slime flies")


func test_the_warning_stays_on_the_screen() -> void:
	var screen := Vector2(216.0, 480.0)
	for turn: int in 16:
		var at := FlockWarning.edge_place(screen / 2.0, Vector2.from_angle(turn * TAU / 16.0), screen)
		check(Rect2(Vector2.ZERO, screen).grow(-10.0).has_point(at), "direction %d at %s" % [turn, at])
