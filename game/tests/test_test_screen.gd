extends TestCase
## The screen with everything to try.


func test_a_level_can_go_up_and_down() -> void:
	var one := Build.new()
	var other := Build.new()
	for turn: int in 4:
		one.choose(&"garlic_tea")
	other.set_level(&"garlic_tea", 4)
	check_near(other.boost(&"mending"), one.boost(&"mending"), 0.0001, "as if you chose it four times")
	other.set_level(&"garlic_tea", 0)
	check_near(other.boost(&"mending"), 1.0, 0.0001, "and nothing is left of it")
	other.set_level(&"moonblade", 3)
	check_equal(other.weapon(&"moonblade").damage, 36, "any weapon at any level")


func test_every_button_works_in_every_place() -> void:
	var tests := Settings.tests
	Settings.tests = true
	var tree := Engine.get_main_loop() as SceneTree
	for place: StringName in [&"greenwood", &"mine", &"marsh"]:
		var field: TestField = load("res://features/world/test_field.tscn").instantiate()
		tree.root.add_child(field)
		await tree.process_frame
		field._travel(place)
		field._begin_night()
		await tree.process_frame
		var tools := field._test_tools
		check(not field._is_test_night, "a real night")
		for tab: StringName in TestTools.TABS:
			field._test_screen.begin()
			field._test_screen._show_tab(tab)
			var items := tools.items(tab)
			check(items.size() > 5 and items.size() <= TestScreen.COLUMNS * 6, "%s has %d" % [tab, items.size()])
			for item: TestItem in items:
				if item.name in ["Measure speed", "New night", "To the campfire", "No sound"] or item.name.begins_with("Dungeon"):
					continue
				for way: int in maxi(1, tools.ways(tab).size()):
					tools.use_way(tab, way)
					item.act.call()
			field._test_screen.hide()
		check(field._is_test_night, "it doesn't count any more")
		field.free()
		tree.paused = false
	Settings.tests = tests


func test_the_screen_stops_the_night() -> void:
	var tests := Settings.tests
	Settings.tests = true
	var tree := Engine.get_main_loop() as SceneTree
	var field: TestField = load("res://features/world/test_field.tscn").instantiate()
	tree.root.add_child(field)
	await tree.process_frame
	var button: Button = field.get_node("%TestsButton")
	button.pressed.emit()
	var screen := field._test_screen
	check(tree.paused and screen.visible, "it stands still")
	screen._open_since = -10000
	var sword := func(tile: Button) -> bool: return (tile.get_meta(&"item") as TestItem).name == "Moonblade"
	var tile: Button = screen._grid.get_children().filter(sword)[0]
	tile.pressed.emit()
	check(field._level_up.build.level_of(&"moonblade") == 1 and field._arsenal._weapons.has(&"moonblade"), "the hero has it")
	check_equal((tile.get_node("Badge") as Label).text, "1", "and you see it")
	screen.close()
	check(not tree.paused and not screen.visible, "and on it goes")
	field.free()
	Settings.tests = tests
