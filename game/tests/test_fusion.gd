extends TestCase
## Two weapons become one on the Anvil.

const HERO := Vector2(20.0, 20.0)


func _complete(build: Build, weapon: StringName) -> void:
	while build.level_of(weapon) < 6:
		build.choose(weapon)


func test_it_takes_two_complete_weapons_and_frees_a_slot() -> void:
	var build := Build.new()
	_complete(build, &"garlic_cloud")
	check(build.ready_to_fuse().is_empty(), "one is not enough")
	_complete(build, &"frying_pan")
	build.choose(&"pickaxe")
	check_equal(build.ready_to_fuse().size(), 1, "ready, without any charm")
	build.fuse(&"garlic_sizzler")
	check_equal(build.weapons().map(func(one: WeaponKind) -> StringName: return one.id), [&"pickaxe", &"garlic_sizzler"], "two became one")
	check(build.ready_to_fuse().is_empty() and build.is_special(&"garlic_sizzler"), "only once")
	for card: Build.Card in build._possible():
		check(card.id not in [&"garlic_cloud", &"frying_pan"], "%s may come as a card" % card.id)
		check(card.id != &"garlic_sizzler" or card.level == 2, "only its next level")


func test_evolved_weapons_cannot_fuse() -> void:
	var build := Build.new()
	_complete(build, &"garlic_cloud")
	_complete(build, &"frying_pan")
	build.choose(&"olive_oil")
	build.evolve()
	check(build.ready_to_fuse().is_empty(), "it's one or the other")


func test_the_sizzler_hurts_near_and_far() -> void:
	var horde := Horde.new(EnemyKind.load_all(), GroundMap.from_rows(["."]), 7)
	horde.clear()
	for metres: float in [2.5, 6.0, 12.0]:
		horde.add(0, 100000, HERO, Vector2.ZERO)
		var i := horde.count - 1
		horde.x[i] = HERO.x + metres
		horde.z[i] = HERO.y
		horde.old_x[i] = horde.x[i]
		horde.old_z[i] = horde.z[i]
	var build := Build.new()
	_complete(build, &"garlic_cloud")
	_complete(build, &"frying_pan")
	build.fuse(&"garlic_sizzler")
	var sizzler := SizzlingCloud.new()
	sizzler.use(build.weapon(&"garlic_sizzler"))
	for tick: int in 90:
		horde._ticks += 1
		sizzler.tick(horde, HERO)
	check(horde.health[0] < 100000, "in the cloud")
	check(horde.health[1] < 100000, "spat at")
	check_equal(horde.health[2], 100000, "too far")
	sizzler.free()


func test_three_taps_make_one_weapon() -> void:
	var tree := Engine.get_main_loop() as SceneTree
	var sounds := Sounds.new()
	tree.root.add_child(sounds)
	var show := FusionShow.new(sounds)
	tree.root.add_child(show)
	show.begin(Build.new().weapon(&"garlic_sizzler"))
	show._skip()
	check(show._swing_from < 0.0, "not before they lie on the Anvil")
	for blow: int in 3:
		check_equal(show._end(), INF, "it waits for the taps")
		show._age += 0.5
		show._skip()
		show._skip()  # a second finger doesn't count
		show._age += FusionShow.SWING + 0.001
		show._show_moment()
		check_equal(show._blows, blow + 1, "one blow for every tap")
	check(show._end() < INF, "then it's done")
	show.free()
	sounds.free()


func test_a_chest_leaves_weapons_for_the_anvil_alone() -> void:
	var build := Build.new()
	_complete(build, &"garlic_cloud")
	_complete(build, &"frying_pan")
	build.choose(&"olive_oil")
	check(build.evolve([&"garlic_cloud", &"frying_pan"]) == null, "both are kept")
	check_equal(build.ready_to_fuse().size(), 1, "so they can still fuse")
	check(build.evolve() != null, "without the Anvil it evolves")
