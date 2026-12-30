extends TestCase
## Cloves, levels and the cards.

const HERO := Vector2(20.0, 20.0)


func test_only_near_cloves_come() -> void:
	var cloves := Cloves.new()
	cloves.drop(HERO + Vector2(1.2, 0.0), 3, HERO)
	cloves.drop(HERO + Vector2(5.0, 0.0), 1, HERO)
	var gained := 0
	for tick: int in 45:
		gained += cloves.tick(HERO, 1.0)
	check_equal(gained, 3, "the near one arrived")
	check_equal(cloves.count, 1, "the far one waits")
	for tick: int in 45:
		gained += cloves.tick(HERO, 4.0)
	check_equal(gained, 4, "with enough reach it comes too")


func test_a_clove_catches_a_running_hero() -> void:
	var cloves := Cloves.new()
	var hero := HERO
	cloves.drop(hero + Vector2(-1.5, 0.0), 1, hero)
	var gained := 0
	for tick: int in 60:
		if tick > 10:
			hero.x += Hero.SPEED * 1.24 * Horde.TICK
		gained += cloves.tick(hero, 1.0)
	check_equal(gained, 1, "it's faster than the hero")


func test_too_many_cloves_merge() -> void:
	var cloves := Cloves.new()
	for number: int in Cloves.MOST + 50:
		cloves.drop(HERO + Vector2(5.0 + number * 0.01, 0.0), 1, HERO)
	check_equal(cloves.count, Cloves.MOST, "no more than fit")
	var total := 0
	for i: int in cloves.count:
		total += cloves.worth[i]
	check_equal(total, Cloves.MOST + 50, "nothing is lost")


func test_levels_need_more_and_more() -> void:
	var build := Build.new()
	var first := build.needed()
	check_equal(build.gather(first - 1.0), 0, "not yet")
	check_equal(build.gather(1.0), 1, "a new level")
	check(build.needed() > first, "the next one needs more")
	check_equal(build.gather(build.needed() + build.needed() + 100.0) >= 2, true, "more than one at once")


func test_cards_are_different_and_have_pictures() -> void:
	var build := Build.new(5)
	for round: int in 60:
		var cards := build.offer()
		check(not cards.is_empty() and cards.size() <= Build.CARDS, "one to three cards")
		var seen: Array[StringName] = []
		for card: Build.Card in cards:
			check(card.id not in seen, "%s only once" % card.id)
			seen.append(card.id)
			check(ResourceLoader.exists(LevelCard.ICONS + card.id + ".png"), "%s has a picture" % card.id)
		build.choose(cards[0].id)
	check_equal(build.level_of(&"garlic_cloud"), 8, "the weapon is complete")
	var charms := 0
	for charm: Dictionary in build._charms:
		var id := StringName(charm.id)
		charms += 1 if build.level_of(id) > 0 else 0
		check(build.level_of(id) <= Build.MOST_CHARM_LEVEL, "%s has no more levels than there are" % id)
	check(build.weapons().size() <= Build.WEAPON_SLOTS, "no more than four weapons")
	check_equal(charms, Build.CHARM_SLOTS, "four charms and no more")


func test_every_card_does_something() -> void:
	var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(Build.CHARM_FILE))
	for charm: Dictionary in data.charms + [data.extra]:
		check(charm.boosts in ["damage", "reach", "pace", "pickup", "cloves", "walking", "staying", "lucky", "harm", "push", "walked", "mending", "thorns", "honey", "bosses", "cracked", "again"], "%s boosts something" % charm.id)
	var build := Build.new()
	var before := build.weapon(&"garlic_cloud")
	build.choose(&"garlic_cloud")
	build.choose(&"olive_oil")
	build.choose(&"hot_coals")
	var after := build.weapon(&"garlic_cloud")
	check(after.damage > before.damage and after.reach > before.reach and after.seconds < before.seconds, "a better cloud")
	check_equal(WeaponKind.load_all()[0].damage, before.damage, "the file's own numbers stay the same")


func test_last_levels_are_marked() -> void:
	var build := Build.new()
	for level: int in range(2, 9):
		for card: Build.Card in build._possible():
			if card.id == &"garlic_cloud":
				check_equal(card.is_last, level == 8, "level %d" % level)
		build.choose(&"garlic_cloud")


func test_cloves_sound_higher_when_the_level_is_near() -> void:
	check_near(Sounds.clove_pitch(0.0), 1.0, 0.001, "low at first")
	check(Sounds.clove_pitch(0.99) > Sounds.clove_pitch(0.5), "higher near the end")
	check(Sounds.clove_pitch(5.0) < 4.0, "never too high")


## Plays the whole show for real: slow motion, standing still, choosing twice, and back to normal.
func test_the_show_always_ends_at_full_speed() -> void:
	var tree := Engine.get_main_loop() as SceneTree
	var field: TestField = load("res://features/world/test_field.tscn").instantiate()
	tree.root.add_child(field)
	for frame: int in 3:  # loading makes the first frames long
		await tree.process_frame
	var level_up := field._level_up
	level_up.gather(ceili(level_up.build.needed() + 9.5))  # two levels at once
	check_equal(level_up.build.level, 3, "two levels")
	check(not tree.paused, "first the build-up")
	await tree.create_timer(0.3, true, false, true).timeout
	check(Engine.time_scale < 0.5, "in slow motion")
	await tree.create_timer(0.5, true, false, true).timeout
	check(tree.paused, "then the game stands still")
	var cards: LevelCards = field.get_node("%LevelCards")
	for level: int in [2, 3]:
		check_equal(cards._title.text, "Level %d" % level, "the right cards")
		cards._open_since = Time.get_ticks_msec()
		cards._choose(cards._list.get_child(0))
		check(cards._is_choosing, "a tap right away doesn't count")
		await tree.create_timer(LevelCards.GUARD_SECONDS + 0.05, true, false, true).timeout
		cards._choose(cards._list.get_child(0))
		await tree.create_timer(0.5, true, false, true).timeout
	check(not tree.paused and not cards.visible, "the game goes on")
	await tree.create_timer(0.4, true, false, true).timeout
	check_near(Engine.time_scale, 1.0, 0.001, "at full speed")
	level_up.gather(1000)
	field.free()
	check(not tree.paused and is_equal_approx(Engine.time_scale, 1.0), "leaving in the middle of it is safe")


func test_cards_show_which_weapons_they_help() -> void:
	var build := Build.new()
	check_equal(_works_with(build, &"whetstone"), [&"garlic_cloud"] as Array[StringName], "only what you carry")
	build.choose(&"pickaxe")
	check_equal(_works_with(build, &"whetstone"), [&"garlic_cloud", &"pickaxe"] as Array[StringName], "both weapons")
	check(_works_with(build, &"lucky_lure").is_empty(), "cloves don't help a weapon")
	check(_works_with(build, &"garlic_cloud").is_empty(), "a weapon's own card doesn't need it")


func _works_with(build: Build, id: StringName) -> Array[StringName]:
	for card: Build.Card in build._possible():
		if card.id == id:
			return card.works_with
	return []


func test_a_banished_card_stays_away() -> void:
	var build := Build.new(4)
	var cards := build.offer()
	var gone := cards[1].id
	var fresh := build.banish(gone, cards)
	check_equal([fresh.size(), fresh[0].id, fresh[2].id], [3, cards[0].id, cards[2].id], "the others keep their place")
	check(fresh[1].id not in cards.map(func(card: Build.Card) -> StringName: return card.id), "with another one between them")
	check_equal(build.banishes, Build.BANISHES - 1, "costs one")
	for turn: int in 60:
		check(not build.offer().any(func(card: Build.Card) -> bool: return card.id == gone), "never again")
	check(not build.improve(20).any(func(card: Build.Card) -> bool: return card.id == gone), "not from a chest either")


func test_banishing_until_nothing_is_left() -> void:
	var build := Build.new(4)
	var cards := build.offer()
	for turn: int in 60:
		var there := cards.filter(func(card: Build.Card) -> bool: return card.level > 0)
		if there.is_empty():
			break
		cards = build.banish(there[0].id, cards)
	check_equal(cards.map(func(card: Build.Card) -> StringName: return card.id), [&"garlic_power"], "only the one that fills in")


func test_the_buttons_under_the_cards() -> void:
	var tree := Engine.get_main_loop() as SceneTree
	var field: TestField = load("res://features/world/test_field.tscn").instantiate()
	tree.root.add_child(field)
	await tree.process_frame
	var level_up := field._level_up
	var cards := level_up._cards
	check_equal([level_up.build.rerolls, level_up.build.skips, level_up.build.banishes], [2, 3, 2], "every night")
	level_up.give(2)
	level_up._begin_choice()
	cards._open_since = -10000
	cards._switch_banishing()
	var first := cards._list.get_child(0) as LevelCard
	var gone := first.id
	check(first._threat.visible and cards._swap.disabled, "a red edge")
	cards._switch_banishing()
	check(not first._threat.visible and not cards._swap.disabled, "changed your mind")
	cards._switch_banishing()
	cards._tap(first)
	await tree.create_timer(0.4).timeout
	check(gone in level_up.build.banished and cards._list.get_child_count() == 3, "one went, one came")
	check(level_up.is_busy() and level_up._to_choose == 2, "and you still choose")
	cards._open_since = -10000
	cards._take_none()
	await tree.create_timer(0.4).timeout
	check_equal([level_up.build.skips, level_up._to_choose, cards.visible], [2, 1, true], "on to the next level")
	cards._open_since = -10000
	cards._take_none()
	await tree.create_timer(0.4).timeout
	check(not level_up.is_busy() and not cards.visible and not tree.paused, "and then back into the night")
	field.free()
	tree.paused = false


func test_what_you_carry_is_on_the_screen() -> void:
	var bar := CarriedBar.new()
	var build := Build.new(1)
	bar.show_build(build)
	check_equal(bar.get_child_count(), Build.WEAPON_SLOTS + Build.CHARM_SLOTS + 1, "a place for everything, and a gap")
	var words := func() -> Array:
		return bar.find_children("*", "Label", true, false).map(func(word: Label) -> String: return word.text)
	check_equal(words.call(), ["1"], "only the first weapon")
	var charm: StringName = build._charms[0].id
	build.set_level(charm, 3)
	build.set_level(Build.START_WEAPON, 2)
	bar.show_build(build)
	check_equal(words.call(), ["2", "3"], "a charm too, and a better weapon")
	var before := bar.get_child(0)
	bar.show_build(build)
	check(bar.get_child(0) == before, "nothing new, nothing made again")
	for part: Control in [bar] + bar.find_children("*", "Control", true, false):
		check(part.mouse_filter == Control.MOUSE_FILTER_IGNORE, "you can steer on it")
	bar.free()
