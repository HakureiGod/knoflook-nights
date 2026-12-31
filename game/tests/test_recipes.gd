extends TestCase
## The recipe book: what gets in, what it gives and what it shows.

const TRY := "user://test_recipes.cfg"


func _begin() -> void:
	Memory.file = TRY
	Memory.wipe()
	Goals.begin_night()
	Recipes.begin_night()


func _end() -> void:
	Memory.wipe()
	Memory.file = Memory.FILE
	Memory.load_all()
	Goals.begin_night()
	Recipes.begin_night()


func test_every_recipe_has_a_page() -> void:
	_begin()
	check_equal(Recipes.all.size(), 16, "fourteen evolutions and two fusions")
	for recipe: WeaponKind in Recipes.all:
		check(recipe.riddle != "", "%s has a riddle" % recipe.id)
		check(ResourceLoader.exists(LevelCard.ICONS + recipe.id + ".png"), "%s has a picture" % recipe.id)
		var item := Build.name_of_charm(recipe.needs)
		check(recipe.fuses.is_empty() == (item != ""), "%s needs an item or two weapons" % recipe.id)
		check(item == "" or not recipe.riddle.to_lower().contains(item.to_lower()), "and doesn't give it away")
	_end()


func test_a_new_recipe_is_kept_once() -> void:
	_begin()
	check(Recipes.find(&"phoenix") and not Recipes.find(&"phoenix"), "only the first time")
	check_equal(Memory.gold, Recipes.GOLD, "it gave gold")
	Memory.load_all()
	Recipes.begin_night()
	check(Recipes.has(&"phoenix") and not Recipes.find(&"phoenix"), "also after the app was closed")
	check_equal(Memory.gold, Recipes.GOLD, "like the gold")
	for recipe: WeaponKind in Recipes.all:
		check(not Recipes.is_full(), "not full yet")
		if recipe.id != Recipes.all.back().id:
			Recipes.find(recipe.id)
	Recipes.find(Recipes.all.back().id)
	check(Recipes.is_full(), "full")
	_end()


func test_a_test_night_keeps_no_recipe() -> void:
	_begin()
	Goals.is_trial = true
	check(Recipes.find(&"phoenix") and Recipes.has(&"phoenix"), "it can be seen")
	check(Memory.gold == 0 and Memory.recipes.is_empty(), "but isn't kept")
	Goals.begin_night()
	Recipes.begin_night()
	check(not Recipes.has(&"phoenix"), "and is gone afterwards")
	_end()


func test_a_card_only_tells_what_you_know() -> void:
	_begin()
	for is_known: bool in [false, true]:
		var build := Build.new()
		var oil: Array = build._possible().filter(func(card: Build.Card) -> bool: return card.id == &"olive_oil")
		check_equal(oil[0].evolves, &"garlic_cloud", "it's for the garlic")
		check_equal(oil[0].is_recipe_known, is_known, "known: %s" % is_known)
		Recipes.find(&"golden_aioli")
	_end()


func test_the_book_turns_its_pages() -> void:
	_begin()
	var tree := Engine.get_main_loop() as SceneTree
	var book := BookScreen.new(Sounds.new())
	tree.root.add_child(book)
	Recipes.find(&"dragon_skillet")
	book.begin()
	check(book._pages.size() == Recipes.all.size() + 1 and book._pages[0].visible, "the cover first")
	check_equal(Memory.read_recipes, 1, "you have seen it")
	book._turn.custom_step(5.0)
	check_equal(book._pages[roundi(book._at)].recipe.id, &"dragon_skillet", "then the new one")
	var here := roundi(book._at)
	book._held_at = book._at
	book._held_from = 600.0
	book._let_go(300.0)
	book._turn.custom_step(5.0)
	check_equal(roundi(book._at), here + 1, "a swipe to the left turns one page")
	book._held_at = book._at
	book._held_from = 10.0
	book._let_go(12.0)
	book._turn.custom_step(5.0)
	check_equal(roundi(book._at), here, "a tap on the left goes back")
	book._show_at(here + 0.4)
	check(book._fold.visible and book._fold._page == book._pages[here], "the page bends on its way")
	book._show_at(here)
	check(not book._fold.visible and book._pages[here].get_parent() == book._book, "and lies in the book again")
	check_equal(book._book.get_child(book._book.get_child_count() - 1), book._pages[0], "in the same order")
	book._turn_to(Recipes.all.size())
	book._turn.custom_step(5.0)
	book._held_at = book._at
	book._held_from = book.size.x - 5.0
	book._let_go(book.size.x - 5.0)
	book._turn.custom_step(5.0)
	check_equal(roundi(book._at), Recipes.all.size(), "after the last page there is nothing")
	book.close()
	book.begin()
	book._turn.custom_step(5.0)
	check_equal(roundi(book._at), Recipes.all.size(), "it opens where you left it")
	book._sounds.free()
	book.free()
	_end()


func test_an_evolution_in_a_night() -> void:
	_begin()
	var tree := Engine.get_main_loop() as SceneTree
	var field: TestField = load("res://features/menus/game.tscn").instantiate()
	tree.root.add_child(field)
	await tree.process_frame
	field._begin_night()
	var skillet := WeaponKind.find(Recipes.all, &"dragon_skillet")
	field._find_recipe(skillet)
	check(not field._goal_banner.visible, "not before the show is over")
	field._tell_recipe()
	check(field._goal_banner.visible, "a banner")
	field._pause()
	field._pause_screen.wants_recipes.emit()
	check(field._book_screen.visible, "from the pause")
	field._book_screen.close()
	check(field._pause_screen.visible, "and back")
	field._end_pause()
	field._end_night(NightEnd.STOPPED, 0.0)
	check_equal(field._night_end._saved_before, 0, "the gold counts from before the recipe")
	field._go_to_camp()
	field._bar.picked.emit(CampBar.RECIPES)
	check(field._book_screen.visible, "at the campfire")
	field.free()
	tree.paused = false
	_end()
