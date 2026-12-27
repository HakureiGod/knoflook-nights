extends TestCase
## The Potion, the Witch's Cauldron, the Toxic Trail, and how poison goes round.

const HERO := Vector2(20.0, 20.0)

var _kinds := EnemyKind.load_all()
var _weapons := WeaponKind.load_all()


func _horde(places: Array[Vector2], health: int = 100000) -> Horde:
	var horde := Horde.new(_kinds, GroundMap.from_rows(["."]), 7)
	horde.clear()
	for place: Vector2 in places:
		horde.add_at(0, health, HERO + place, Vector2.ZERO)
	return horde


func _kind(id: StringName, level: int = 1) -> WeaponKind:
	return WeaponKind.find(_weapons, id).at_level(level)


## Only the poison, without anybody walking.
func _wait(horde: Horde, seconds: float) -> void:
	for tick: int in roundi(seconds * Horde.TICKS_PER_SECOND):
		horde._ticks += 1
		horde._ail(HERO)


func test_poison_hurts_for_a_while() -> void:
	var potion := _kind(&"potion")
	var horde := _horde([Vector2(3.0, 0.0), Vector2(3.5, 0.0), Vector2(7.0, 0.0)])
	horde.poison_at(HERO + Vector2(3.2, 0.0), potion)
	check(horde.is_poisoned(0) and horde.is_poisoned(1) and not horde.is_poisoned(2), "only who stood in the splash")
	_wait(horde, potion.poison_seconds + 1.0)
	var each := roundi(potion.damage * potion.poison_part)
	check_near((100000 - horde.health[0]) / float(each), potion.poison_seconds * 2.0, 1.1, "twice a second")
	check(not horde.is_poisoned(0) and not horde.has_poisoned(), "then it's over")
	check_equal(horde.health[2], 100000, "and the other never felt it")


func test_poison_jumps_on_when_somebody_dies() -> void:
	var potion := _kind(&"potion")
	var horde := _horde([Vector2(3.0, 0.0), Vector2(4.5, 0.0), Vector2(5.5, 0.0), Vector2(3.0, 9.0)])
	var jumps: Array[Vector2] = []
	horde.poison_jumped.connect(func(_from: Vector2, to: Vector2) -> void: jumps.append(to))
	horde._poison(0, potion, 1)
	horde.kill(0, HERO)
	check(not range(3).any(horde.is_poisoned), "not in the same moment")
	_wait(horde, 0.05)
	check_equal(jumps, [HERO + Vector2(4.5, 0.0)] as Array[Vector2], "to the nearest, and one is enough")
	var ill := range(3).filter(horde.is_poisoned)
	check_equal(ill.size(), 1, "it has it now")
	horde.kill(ill[0], HERO)
	_wait(horde, 0.05)
	check_equal(jumps.size(), 1, "it can't go on for ever")


func test_with_the_cauldron_they_burst() -> void:
	var cauldron := _kind(&"witchs_cauldron")
	var horde := _horde([Vector2(3.0, 0.0), Vector2(4.0, 0.0), Vector2(3.0, 1.0), Vector2(9.0, 0.0)])
	horde._poison(0, cauldron, 2)
	horde.kill(0, HERO)
	_wait(horde, 0.05)
	var hurt := range(3).filter(func(i: int) -> bool: return horde.health[i] < 100000 and horde.is_poisoned(i))
	check_equal(hurt.size(), 2, "both that were near are hurt and poisoned")


func test_a_burst_that_kills_goes_on_until_all_are_gone() -> void:
	var places: Array[Vector2] = []
	for number: int in 120:
		places.append(Vector2(number % 12, number / 12) * 0.7)
	var horde := _horde(places, 5)
	horde.poison_at(HERO, _kind(&"witchs_cauldron", 5))
	_wait(horde, 8.0)
	check(horde.count < 90, "a good part of the crowd went (%d left)" % horde.count)
	check(horde._jumping.is_empty(), "and nothing is left to do")


func test_things_dont_get_ill_and_bosses_do() -> void:
	var horde := _horde([])
	horde.add_at(EnemyKind.find(_kinds, &"pumpkin"), 10, HERO, Vector2.ZERO)
	horde.add_at(EnemyKind.find(_kinds, &"giant_toad"), 1000, HERO, Vector2.ZERO)
	horde.poison_at(HERO, _kind(&"potion"))
	check(not horde.is_poisoned(0) and horde.is_poisoned(1), "a pumpkin has nothing to poison")


func test_the_bottle_goes_to_the_biggest_group() -> void:
	var horde := _horde([Vector2(1.5, 0.0), Vector2(-5.0, 0.0), Vector2(-5.2, 0.3), Vector2(-4.8, -0.2), Vector2(0.0, 4.0), Vector2(0.2, 4.2)])
	var weapon := BottleWeapon.new()
	weapon.use(_kind(&"potion"))
	check(weapon._pick(horde, HERO, 0) in [1, 2, 3], "not to the nearest")
	check(weapon._pick(horde, HERO, 1) in [4, 5], "the second one to another group")
	horde.poison_at(HERO + Vector2(-5.0, 0.0), weapon.kind)
	check(weapon._pick(horde, HERO, 0) in [4, 5], "and then to those who aren't ill yet")
	horde.clear()
	check_equal(weapon._pick(horde, HERO, 0), -1, "nobody there")
	horde.add_at(EnemyKind.find(_kinds, &"pumpkin"), 10, HERO + Vector2(2.0, 0.0), Vector2.ZERO)
	check_equal(weapon._pick(horde, HERO, 0), 0, "or else a pumpkin")
	weapon.free()


func test_a_bottle_flies_breaks_and_poisons() -> void:
	for id: StringName in [&"potion", &"witchs_cauldron"]:
		var horde := _horde([Vector2(4.0, 0.0), Vector2(4.4, 0.2)])
		var weapon := BottleWeapon.new()
		weapon.use(_kind(id))
		for tick: int in 30:
			horde._ticks += 1
			weapon.tick(horde, HERO)
		check(horde.is_poisoned(0) and horde.is_poisoned(1), "%s: both are poisoned" % id)
		weapon.free()


func test_the_toxic_trail_poisons_who_walks_in_it() -> void:
	var horde := _horde([Vector2(-2.0, 0.0), Vector2(6.0, 6.0)])
	var weapon := GarlicCloud.new()
	weapon.use(_kind(&"toxic_trail"))
	for tick: int in 40:
		horde._ticks += 1
		weapon.tick(horde, HERO + Vector2(-3.0 + tick * 0.12, 0.0))
	check(horde.is_poisoned(0) and not horde.is_poisoned(1), "only who is on the trail")
	weapon.free()


func test_the_mushroom_cap_makes_it_last() -> void:
	var build := Build.new()
	build.take_weapon(&"potion")
	build.take_weapon(&"lantern")
	var before := {}
	for weapon: WeaponKind in build.weapons():
		before[weapon.id] = weapon.poison_seconds + weapon.burn_seconds + weapon.stay_seconds
	build.choose(&"mushroom_cap")
	for weapon: WeaponKind in build.weapons():
		check_near((weapon.poison_seconds + weapon.burn_seconds + weapon.stay_seconds) / before[weapon.id], 1.15, 0.001, "%s lasts longer" % weapon.id)
		check(&"staying" in weapon.helped_by.map(func(one: String) -> StringName: return StringName(one)), "and its card says so")


func test_it_evolves_and_fuses() -> void:
	var build := Build.new()
	while build.level_of(&"potion") < WeaponKind.EVOLVES_AT:
		build.choose(&"potion")
	check(build.ready_to_evolve().is_empty(), "not without the Mushroom Cap")
	while build.level_of(&"garlic_cloud") < WeaponKind.EVOLVES_AT:
		build.choose(&"garlic_cloud")
	check_equal(build.ready_to_fuse().map(func(one: WeaponKind) -> StringName: return one.id), [&"toxic_trail"], "with the garlic it can fuse")
	build.fuse(&"toxic_trail")
	check_equal(build.weapons().size(), 1, "two became one")
	check(not build._possible().any(func(card: Build.Card) -> bool: return card.id in [&"potion", &"garlic_cloud"]), "and don't come back")
	var other := Build.new(1, &"potion", WeaponKind.EVOLVES_AT)
	other.choose(&"mushroom_cap")
	check_equal(other.evolve().id, &"witchs_cauldron", "a cauldron")


func test_the_anvil_shows_what_is_closest() -> void:
	var build := Build.new()
	build.choose(&"potion")
	build.choose(&"potion")
	check_equal(AnvilHint._closest(build).id, &"toxic_trail", "you have the Potion, not the pan")
	build.locked.clear()
	for turn: int in 4:
		build.choose(&"frying_pan")
	check_equal(AnvilHint._closest(build).id, &"garlic_sizzler", "now the pan is further")


func test_it_lies_hidden_in_the_marsh() -> void:
	Memory.file = "user://test_potion.cfg"
	Memory.wipe()
	check_equal(Hidden.wanted(&"marsh").id, &"potion", "there it is")
	check(not WeaponKind.find(_weapons, &"potion").is_unlocked(), "and doesn't come as a card before")
	Memory.wipe()
	Memory.file = Memory.FILE
	Memory.load_all()


func test_a_full_trail_drops_its_oldest_puff() -> void:
	var trail := GarlicTrail.new()
	var weapon := _kind(&"golden_aioli")
	weapon.stay_seconds = 60.0
	for tick: int in 400:
		trail.follow(HERO + Vector2(tick * 0.2, 0.0), weapon)
	check_equal(trail.puffs.size(), GarlicTrail.MOST, "never too many")
	check(trail.puffs[-1].place.x > HERO.x + 78.0, "and it still follows the hero")
