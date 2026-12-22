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
	for round: int in 40:
		var cards := build.offer()
		check(not cards.is_empty() and cards.size() <= Build.CARDS, "one to three cards")
		var seen: Array[StringName] = []
		for card: Build.Card in cards:
			check(card.id not in seen, "%s only once" % card.id)
			seen.append(card.id)
			check(ResourceLoader.exists(LevelCards.ICONS + card.id + ".png"), "%s has a picture" % card.id)
		build.choose(cards[0].id)
	check_equal(build.level_of(&"garlic_cloud"), 6, "the weapon is complete")
	var charms := 0
	for id: StringName in [&"whetstone", &"olive_oil", &"hot_coals", &"lucky_lure", &"herb_pouch", &"lamp_wick"]:
		charms += 1 if build.level_of(id) > 0 else 0
		check(build.level_of(id) <= Build.MOST_CHARM_LEVEL, "%s has at most 3 levels" % id)
	check_equal(charms, Build.CHARM_SLOTS, "four charms and no more")


func test_every_card_does_something() -> void:
	var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(Build.CHARM_FILE))
	for charm: Dictionary in data.charms + [data.extra]:
		check(charm.boosts in ["damage", "reach", "pace", "pickup", "cloves", "walking"], "%s boosts something" % charm.id)
	var build := Build.new()
	var before := build.weapon(&"garlic_cloud")
	build.choose(&"garlic_cloud")
	build.choose(&"olive_oil")
	build.choose(&"hot_coals")
	var after := build.weapon(&"garlic_cloud")
	check(after.damage > before.damage and after.reach > before.reach and after.seconds < before.seconds, "a better cloud")
	check_equal(WeaponKind.load_all()[0].damage, before.damage, "the file's own numbers stay the same")
