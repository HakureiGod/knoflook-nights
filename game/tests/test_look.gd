extends TestCase
## The retro screen, the pictures on their sheet, and the light.


func test_game_pixels_are_whole_screen_pixels() -> void:
	check_equal(RetroScreen.pixel_size(Vector2i(1080, 2400)), 5, "a common phone")
	check_equal(RetroScreen.pixel_size(Vector2i(1440, 3200)), 7, "a sharp phone")
	check_equal(RetroScreen.pixel_size(Vector2i(1600, 900)), 3, "a wide window goes by its height")
	check_equal(RetroScreen.pixel_size(Vector2i(100, 100)), 1, "never less than one")


func test_every_thing_has_its_picture_on_the_sheet() -> void:
	var pictures := Scenery.pictures()
	var sheet := SpriteSheet.new(pictures)
	var places: Array[Rect2i] = []
	for picture: StringName in pictures:
		check(pictures[picture] is Texture2D, "%s has a file" % picture)
		var place := sheet.place(picture)
		check_equal(place.size, Vector2i(pictures[picture].get_size()), "%s keeps its size" % picture)
		for other: Rect2i in places:
			check(not place.intersects(other), "%s has its own spot" % picture)
		places.append(place)


func test_light() -> void:
	check_equal(NightLight.color(0.0), Color.WHITE, "daylight leaves colours as drawn")
	check(NightLight.color(1.0).is_equal_approx(NightLight.NIGHT), "the night is Knoflook Idle's blue")
	check(NightLight.color(0.4).r > NightLight.color(0.4).b, "dusk is warm")


func test_outline_goes_round_the_picture() -> void:
	var dot := Image.create_empty(1, 1, false, Image.FORMAT_RGBA8)
	dot.set_pixel(0, 0, Color.BLUE)
	var image := Outline.around(ImageTexture.create_from_image(dot), Color.WHITE).get_image()
	check_equal(image.get_size(), Vector2i(3, 3), "one pixel wider on every side")
	check_equal(image.get_pixel(1, 1), Color.BLUE, "the picture itself is unchanged")
	check_equal(image.get_pixel(1, 0), Color.WHITE, "outline above")
	check_equal(image.get_pixel(0, 0).a, 0.0, "no corners")


func test_half_of_the_trees_are_mirrored() -> void:
	var map := GroundMap.from_file("res://data/places/greenwood.json")
	var trees := 0
	var mirrored := 0
	for item: Dictionary in Scenery.items_in(map, Rect2i(0, 0, 96, 96)):
		trees += int(String(item.picture).begins_with("tree_"))
		mirrored += int(String(item.picture).ends_with(Scenery.MIRRORED))
	check(trees > 100, "%d trees" % trees)
	check_near(float(mirrored) / trees, 0.5, 0.12, "about half")
