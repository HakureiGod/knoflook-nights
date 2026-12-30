extends TestCase
## Chests: who brings them, what is in them, and opening them.

const HERO := Vector2(20.0, 20.0)


func test_a_slime_king_comes_about_every_two_minutes() -> void:
	var kinds := EnemyKind.load_all()
	var king := EnemyKind.find(kinds, &"slime_king")
	check(kinds[king].has_chest, "the slime king has a chest")
	var horde := Horde.new(kinds, GroundMap.from_rows(["."]), 7)
	horde.clear()
	var waves := Waves.from_file("res://data/waves/greenwood.json", kinds, 3)
	check(waves.errors.is_empty(), "no mistakes in the file")
	var came: Array[int] = []
	for tick: int in 30 * 60 * 6:
		horde.clear()
		waves.tick(horde, HERO, Vector2.ZERO)
		if horde.kind.slice(0, horde.count).has(king):
			came.append(roundi(waves.seconds))
	check_equal(came, [90, 210, 330] as Array[int], "seconds at which one came")


func test_a_chest_waits_until_the_hero_walks_over_it() -> void:
	var chests := Chests.new()
	chests.drop(HERO, 3)
	check(chests.tick(HERO) == null, "it has to land first")
	for tick: int in 300:
		check(chests.tick(HERO + Vector2(5.0, 0.0)) == null, "too far away")
	var opened := chests.tick(HERO)
	check(opened != null and opened.items == 3, "reached")
	check(chests.lying.is_empty(), "and gone from the ground")


func test_most_chests_hold_one_upgrade() -> void:
	var chests := Chests.new(5)
	var counts := {1: 0, 3: 0, 5: 0}
	for turn: int in 4800:
		counts[chests.roll()] += 1
	check(absi(counts[3] - 1200) < 150, "three in 1 of 4 (%d of 4800)" % counts[3])
	check(absi(counts[5] - 400) < 90, "five in 1 of 12 (%d of 4800)" % counts[5])


func test_a_chest_only_improves_what_you_carry() -> void:
	var build := Build.new(3)
	build.choose(&"pickaxe")
	var improved := build.improve(5)
	check_equal(improved.size(), 5, "five upgrades")
	check_equal(build.weapons().size(), 2, "no new weapons")
	check(build.charm_ids().is_empty(), "no new charms")
	check_equal(build.level_of(&"garlic_cloud") + build.level_of(&"pickaxe"), 7, "each one counted")
	for card: Build.Card in improved:
		check(card.level > 1, "%s was carried" % card.id)


func test_gold_fills_in_when_all_is_complete() -> void:
	var build := Build.new(3)
	build.improve(100)
	check(build.improve(3).is_empty(), "nothing left")
	var chests := Chests.new()
	check(chests.gold_in(3, 0) >= 3 * Chests.GOLD_INSTEAD + 20, "extra gold")
	check(chests.gold_in(1, 1) < Chests.GOLD_INSTEAD, "normally just a little")


func test_the_light_climbs_and_the_wheels_stop() -> void:
	var show := ChestShow.new(Sounds.new())
	(Engine.get_main_loop() as SceneTree).root.add_child(show)
	var build := Build.new(3)
	build.choose(&"pickaxe")
	for promised: int in [1, 3, 5]:
		var upgrades := build.improve(promised)
		show.begin(promised, upgrades, 40)
		show.set_process(false)
		show._age = ChestShow.SHAKES[0] + 0.3
		check_equal(show._light_now(), ChestShow.LIGHTS[1], "at first always white")
		show._age = ChestShow.CHARGE
		check(show._light_now().is_equal_approx(ChestShow.LIGHTS[promised]), "in the end what is in it")
		show._skip()
		check_near(show._age, ChestShow.complete_at(promised), 0.01, "a tap skips to the upgrades")
		show._age += 0.5
		show._show_moment()
		check_equal(show._title.visible, promised > 1, "a big word for a big chest")
		for number: int in promised:
			var row := show._rows[number]
			check((row.get_meta(&"lines") as Control).visible and (row.get_meta(&"icon") as TextureRect).texture == row.get_meta(&"picture"), "every wheel shows its upgrade")
	show.begin(3, [] as Array[Build.Card], 90)
	show._skip()
	show._show_moment()
	check(not show._title.visible, "only gold")
	show._sounds.free()
	show.free()


func test_the_show_takes_three_to_seven_seconds() -> void:
	check(ChestShow.ends_at(0) > 3.0, "the shortest: %.1f" % ChestShow.ends_at(0))
	check(ChestShow.ends_at(5) <= 7.0, "the longest: %.1f" % ChestShow.ends_at(5))
