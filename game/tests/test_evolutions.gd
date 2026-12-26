extends TestCase
## Weapons that evolve: what it takes, and what they become.

const HERO := Vector2(20.0, 20.0)


func _complete(build: Build, weapon: StringName) -> void:
	while build.level_of(weapon) < 6:
		build.choose(weapon)


func _slimes(places: Array[Vector2], health: int) -> Horde:
	var horde := Horde.new(EnemyKind.load_all(), GroundMap.from_rows(["."]), 7)
	horde.clear()
	for i: int in places.size():
		horde.add(0, health, HERO, Vector2.ZERO)
		horde.x[i] = HERO.x + places[i].x
		horde.z[i] = HERO.y + places[i].y
	return horde


func test_it_takes_a_complete_weapon_and_its_charm() -> void:
	var build := Build.new()
	_complete(build, &"garlic_cloud")
	check(build.ready_to_evolve().is_empty() and build.evolve() == null, "not without the charm")
	build.choose(&"whetstone")
	check(build.ready_to_evolve().is_empty(), "nor with another charm")
	build.choose(&"olive_oil")
	check_equal(build.ready_to_evolve(), [&"garlic_cloud"] as Array[StringName], "ready")
	var card := build.evolve()
	check(card != null and card.id == &"golden_aioli" and card.is_evolution, "evolved")
	check_equal(build.level_of(&"garlic_cloud"), 0, "the old weapon is gone")
	check_equal(build.weapons().size(), 1, "in the same slot")
	check(build.evolve() == null, "only once")


func test_evolutions_only_come_as_cards_to_make_them_better() -> void:
	var build := Build.new()
	_complete(build, &"garlic_cloud")
	build.choose(&"olive_oil")
	build.evolve()
	for card: Build.Card in build._possible():
		check(card.id not in [&"garlic_cloud", &"drill_storm"], "%s is a normal card" % card.id)
		check(card.id != &"golden_aioli" or card.level == 2, "its next level")
	build.improve(60)
	check(build.is_complete(&"golden_aioli"), "it can be made complete")


func test_levels_above_the_sixth_are_not_lost() -> void:
	var build := Build.new()
	_complete(build, &"garlic_cloud")
	build.choose(&"garlic_cloud")
	build.choose(&"garlic_cloud")
	build.choose(&"olive_oil")
	check_equal(build.evolve().level, 1, "the card says it's new")
	check_equal(build.level_of(&"golden_aioli"), 3, "but it begins higher")


func test_a_charm_shows_what_it_evolves() -> void:
	var build := Build.new()
	for card: Build.Card in build._possible():
		check_equal(card.evolves, &"garlic_cloud" if card.id == &"olive_oil" else &"", "%s" % card.id)


func test_an_evolution_is_stronger() -> void:
	for evolution: WeaponKind in WeaponKind.load_all():
		if evolution.evolves_from == &"":
			continue
		for old: WeaponKind in WeaponKind.load_all():
			if old.id == evolution.evolves_from:
				check(evolution.damage > old.at_level(WeaponKind.EVOLVES_AT).damage, "%s hits harder" % evolution.id)
				check(evolution.at_level(3).damage > old.at_level(8).damage, "%s also after two more levels" % evolution.id)
		check(ResourceLoader.exists("res://assets/art/icons/" + evolution.needs + ".png"), "%s needs a charm that exists" % evolution.id)


func test_golden_aioli_heals_for_kills_inside() -> void:
	var places: Array[Vector2] = []
	for i: int in 25:
		places.append(Vector2.from_angle(i) * 1.9)
	places.append(Vector2(9.0, 0.0))
	var horde := _slimes(places, 1)
	var cloud := GarlicCloud.new()
	var build := Build.new()
	cloud.use(build.evolution_of(&"garlic_cloud"))
	var healed: Array[int] = [0]
	cloud.healed.connect(func(health: int) -> void: healed[0] += health)
	for step: int in 7:
		cloud.trail.follow(HERO + Vector2(step - 3.0, 0.0), cloud.kind)
	for tick: int in 10:
		horde._ticks += 1
		cloud.tick(horde, HERO + Vector2(3.0, 0.0))
	check_equal(horde.count, 1, "all inside are gone")
	check_equal(healed[0], 2, "one health for every twelve")
	cloud.free()


func test_drills_reach_everyone_around() -> void:
	var places: Array[Vector2] = []
	for i: int in 16:
		places.append(Vector2.from_angle(TAU * i / 16.0) * (2.3 if i % 2 else 4.0))
	var horde := _slimes(places, 100000)
	var drills := CirclingWeapon.new()
	drills.use(Build.new().evolution_of(&"pickaxe"))
	for tick: int in 30 * 6:
		horde._ticks += 1
		drills.tick(horde, HERO)
	for i: int in 16:
		check(horde.health[i] < 100000, "enemy %d is hit" % i)
	check(horde.health.slice(0, 16).count(100000) == 0 and 100000 - horde.health[0] < 34 * 40, "but not every tick")
	drills.free()


func test_the_show_is_shorter_the_second_time() -> void:
	var tree := Engine.get_main_loop() as SceneTree
	var sounds := Sounds.new()
	tree.root.add_child(sounds)
	var evolution := Build.new().evolution_of(&"pickaxe")
	var show := EvolutionShow.new(sounds)
	tree.root.add_child(show)
	EvolutionShow.seen.clear()
	show.begin(evolution)
	check_near(show._end() - show._age, 4.0, 0.01, "seconds, the first time")
	show.stop()
	show.begin(evolution)
	check_near(show._end() - show._age, 2.0, 0.01, "seconds, the second time")
	show._skip()
	check_near(show._age, EvolutionShow.BURST, 0.01, "a tap goes to the new form")
	show._skip()
	var ended: Array[bool] = [false]
	show.finished.connect(func() -> void: ended[0] = true)
	for frame: int in 300:  # frames, not seconds: a slow machine may skip time
		if ended[0]:
			break
		await tree.process_frame
	check(ended[0] and not show.visible, "and another one ends it")
	show.free()
	sounds.free()


func test_every_weapon_can_evolve() -> void:
	var build := Build.new()
	var evolved: Array[StringName] = []
	for weapon: StringName in [&"garlic_cloud", &"pickaxe", &"frying_pan", &"fishing_line", &"fireball"]:
		_complete(build, weapon)
		build.choose(build.evolution_of(weapon).needs)
		evolved.append(build.evolve().id)
	check_equal(evolved, [&"golden_aioli", &"drill_storm", &"dragon_skillet", &"leviathan_lash", &"phoenix"] as Array[StringName], "all five")
	check_equal(build.weapons().size(), 5, "each in the place of the old one")


func test_the_skillet_leaves_fire_that_goes_out() -> void:
	var horde := _slimes([Vector2(2.0, 0.0), Vector2(0.0, 9.0)], 100000)
	var pan := BurningWeapon.new()
	var kind := Build.new().evolution_of(&"frying_pan")
	kind.seconds = 100.0  # only one swing
	pan.use(kind)
	horde._ticks += 1
	pan.tick(horde, HERO)
	var after_swing := horde.health[0]
	horde.x[1] = HERO.x + 2.0  # someone else walks into it
	horde.z[1] = HERO.y + 0.5
	for tick: int in 30 * 5:
		horde._ticks += 1
		pan.tick(horde, HERO)
	var burnt := after_swing - horde.health[0]
	check(burnt >= 13 * 4 and burnt <= 15 * 7, "it burns about twice a second (%d)" % burnt)
	check(horde.health[1] < 100000, "whoever walks in burns too")
	check(pan._fires.is_empty(), "then the fire is out")
	pan.free()


func test_the_monster_bites_everyone_on_its_way_once() -> void:
	var horde := _slimes([Vector2(7.0, 0.0), Vector2(4.0, 0.6), Vector2(2.0, 0.0), Vector2(0.0, 6.0)], 100000)
	var line := LeapingWeapon.new()
	var kind := Build.new().evolution_of(&"fishing_line")
	kind.count = 1
	kind.seconds = 100.0
	line.use(kind)
	for tick: int in 45:
		horde._ticks += 1
		line.tick(horde, HERO)
	for i: int in 3:
		var lost := 100000 - horde.health[i]
		check(lost >= 52 and lost <= 64, "enemy %d is bitten once (%d)" % [i, lost])
	check_equal(horde.health[3], 100000, "not the one in another direction")
	line.free()


func test_the_monster_turns_after_the_hero() -> void:
	var leap := LeapingWeapon.Leap.new()
	leap.from = Vector2(7.0, 0.0)
	leap.side = 1.0
	var hero := Vector2.ZERO
	for tick: int in LeapingWeapon.WAIT + LeapingWeapon.LEAP:
		hero.y += 0.1
		leap.go_on(hero)
	check(leap.mouth().distance_to(hero) < LeapingWeapon.BEFORE + 0.05, "it dives where the hero is now")
	check_equal(leap.trail.size(), LeapingWeapon.LEAP + 1, "its body knows the whole way")
	check(absf(leap.trail[-1].y) < 0.01, "its mouth is on the ground again")
