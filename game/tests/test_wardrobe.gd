extends TestCase
## Hats and colours for golden petals.

const TRY := "user://test_wardrobe.cfg"


func _begin(petals: int) -> void:
	Memory.file = TRY
	Memory.wipe()
	Memory.petals = petals
	Characters.tried = &""


func _end() -> void:
	Memory.wipe()
	Memory.file = Memory.FILE
	Memory.load_all()


func test_everything_is_there() -> void:
	_begin(0)
	var ids: Array[StringName] = []
	for look: Wardrobe.Look in Wardrobe.hats:
		ids.append(look.id)
		check(Dress.hat_picture(look.id) != null, "a picture of the %s" % look.name)
	for one: Characters.Character in Characters.all:
		check_equal(Wardrobe.colours[one.id].size(), 3, "colours of " + one.name)
		var plain := Dress.picture(one).get_image()
		for look: Wardrobe.Look in Wardrobe.colours[one.id]:
			ids.append(look.id)
			check_equal(look.to.size(), Wardrobe.people[String(one.id)].shades.size(), "every shade of " + look.name)
			var image := Dress.picture(one, "", Wardrobe.Outfit.new(&"", look.id)).get_image()
			check(image.get_size() == plain.get_size() and image.get_data() != plain.get_data(), look.name + " looks different")
		for shade: String in Wardrobe.people[String(one.id)].shades:
			check(_has(plain, Color(shade)), "%s has the shade %s" % [one.name, shade])
	for id: StringName in ids:
		check_equal(ids.count(id), 1, "one of each")
	_end()


func _has(image: Image, colour: Color) -> bool:
	for y: int in image.get_height():
		for x: int in image.get_width():
			if image.get_pixel(x, y).to_rgba32() == colour.to_rgba32():
				return true
	return false


func test_buying_and_wearing() -> void:
	_begin(13)
	var kid := Characters.find(&"kid")
	var party := Wardrobe.hat(&"party")
	check(not Wardrobe.buy(Wardrobe.hat(&"crown")) and Memory.petals == 13, "too expensive")
	check(Wardrobe.buy(party) and Memory.petals == 8 and not Wardrobe.buy(party), "bought once")
	Wardrobe.wear(kid, Wardrobe.Outfit.new(&"party", &"kid_red"))
	check(Wardrobe.worn_by(kid).hat == &"party" and Wardrobe.worn_by(kid).colour == &"", "nobody wears what isn't theirs")
	Memory.load_all()
	check(Memory.petals == 8 and Wardrobe.has(party) and Wardrobe.worn_by(kid).hat == &"party", "it's kept")
	check(Wardrobe.worn_by(Characters.find(&"cook")).hat == &"", "the others don't wear it")
	Memory.looks = {"owned": 3, "worn": [1]}
	check(Wardrobe.worn_by(kid).hat == &"" and not Wardrobe.has(party), "a broken save does no harm")
	Memory.wipe()
	check(not Wardrobe.has(party), "a new save has nothing")
	_end()


func test_the_hats_fit() -> void:
	_begin(0)
	for one: Characters.Character in Characters.all:
		for look: Wardrobe.Look in Wardrobe.hats:
			var frames: Array[String] = [""]
			if one.id == &"nora":
				frames.append_array(["/still_left_0", "/run_left_1", "/run_right_3"] as Array[String])
			for frame: String in frames:
				var plain := Dress.picture(one, frame).get_image()
				var image := Dress.picture(one, frame, Wardrobe.Outfit.new(look.id)).get_image()
				check(image.get_height() >= plain.get_height() - 1 and image.get_height() <= plain.get_height() + 14, "%s with %s" % [one.name, look.name])
	_end()


func test_the_wardrobe() -> void:
	_begin(6)
	var tree := Engine.get_main_loop() as SceneTree
	var field: TestField = load("res://features/menus/game.tscn").instantiate()
	tree.root.add_child(field)
	await tree.process_frame
	var screen := field._characters_screen
	screen.begin()
	var room := screen._wardrobe
	room.begin(Characters.current())
	room._open_since = -9999
	var before := field._hero._worn
	room._tap(Wardrobe.hat(&"crown"), true)
	check(field._hero._worn == before and room._tried.hat == &"crown", "only tried on")
	room._buy()
	check(Memory.petals == 6, "not enough petals")
	room._tap(Wardrobe.hat(&"party"), true)
	room._buy()
	check(Memory.petals == 1 and field._hero._worn != before, "bought and put on")
	check(field._hero._batch._sheet.has(&"kid_left") and field._bar._pictures[CampBar.HEROES].texture == Dress.picture(Characters.current()), "seen everywhere")
	room._tap(null, true)
	check_equal(field._hero._worn, before, "and off again")
	screen.go_back()
	check(screen.visible and not room.visible, "back goes one step")
	screen.go_back()
	check(not screen.visible, "and another")
	field.free()
	_end()
