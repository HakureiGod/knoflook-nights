extends TestCase
## The village: a place without nights.

const TRY := "user://test_village.cfg"
const FILE := "res://data/places/village.json"

var _tests_before: bool


func _open_game() -> TestField:
	_tests_before = Settings.tests
	Settings.tests = false
	Memory.file = TRY
	Memory.wipe()
	Memory.is_new = false
	Daily.tried_day = 20000
	var tree := Engine.get_main_loop() as SceneTree
	var field: TestField = load("res://features/menus/game.tscn").instantiate()
	tree.root.add_child(field)
	field._sky.free()
	field._menu.open()
	field._menu.show_place(field._place)
	return field


func _close(field: TestField) -> void:
	field.free()
	Daily.tried_day = 0
	Memory.wipe()
	Memory.file = Memory.FILE
	Memory.place = Places.FIRST
	Memory.load_all()
	Settings.tests = _tests_before


func _fly(field: TestField, step: int) -> void:
	field._fly(step)
	for frame: int in 1200:
		if field._journey == null:
			return
		field._process(1.0 / 60.0)
		field._journey._process(1.0 / 60.0)


func _wait(field: TestField, seconds: float) -> void:
	for frame: int in int(seconds * 60.0):
		field._process(1.0 / 60.0)


func test_no_nights_there() -> void:
	check(Places.village not in Places.all, "no list, run or prize is about it")
	check_equal(Places.find(Places.VILLAGE), Places.village, "but it is a place")
	check_equal(Places.beside(Places.FIRST, -1), Places.village, "left of Greenwood")
	check_equal(Places.beside(Places.VILLAGE, 1).id, Places.FIRST, "and back")
	check(Places.beside(Places.VILLAGE, -1) == null, "the last one on that side")


func test_always_the_same() -> void:
	var map := GroundMap.from_file(FILE) as WorldMap
	check(map.errors.is_empty(), "a good recipe")
	var before := ""
	for luck: int in [3, 99]:
		map.begin(luck)
		var now := ""
		for row: int in range(-26, 27):
			for column: int in range(-26, 27):
				now += map.ground_at(column, row) + map.thing_at(column, row)
		check(before == "" or now == before, "whatever the luck")
		before = now
	check(before.contains(GroundMap.WATER), "a pond")


func test_you_can_get_everywhere() -> void:
	var map := GroundMap.from_file(FILE) as WorldMap
	var seen: Dictionary[Vector2i, bool] = {map.start: true}
	var next: Array[Vector2i] = [map.start]
	while not next.is_empty():
		var at: Vector2i = next.pop_back()
		for way: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
			if not seen.has(at + way) and map.can_walk(Vector2(at + way) + Vector2(0.5, 0.5)):
				seen[at + way] = true
				next.append(at + way)
	check(seen.size() > 900 and seen.size() < 2600, "a village with an end: %d squares" % seen.size())
	for stop: Vector3 in map.stops():
		check(seen.has(Vector2i(Vector2(stop.x, stop.y).floor())), "somebody can stand at %s" % stop)
	for one: WorldMap.Built in map.built:
		check(not map.can_walk(one.foot - Vector2(0.0, 0.5)), "you can't walk through the %s" % one.picture)
		check(not map.is_water(one.area.position.x, one.area.position.y), "nor does it stand in the water")


func test_nobody_stays_or_gets_stuck() -> void:
	var map := GroundMap.from_file(FILE) as WorldMap
	var people := Villagers.new()
	people.use(map)
	for who: Characters.Character in Characters.all:
		if not people.all.any(func(one: Villagers.Villager) -> bool: return one.who == who):
			people._come(who)
	var walked: Array[float] = []
	walked.resize(people.all.size())
	walked.fill(0.0)
	for frame: int in 60 * 60 * 2:
		for number: int in people.all.size():
			var before := people.all[number].place
			people._live(people.all[number], Vector2.INF, 1.0 / 60.0)
			walked[number] += before.distance_to(people.all[number].place)
			if frame % 10 == 0 and map.nearest_walkable(people.all[number].place).distance_to(people.all[number].place) > 0.6:
				check(false, "somebody walks through something at %s" % people.all[number].place)
	check(walked.min() > 5.0, "everybody walks: %s" % [walked])
	var one := people.all[0]
	one.goal = one.place + Vector2(0.5, 0.0)
	var place := one.place
	people._live(one, place + Vector2(-1.0, 0.0), 0.1)
	check(one.place == place and not one.looks_right, "they stop for you, and look at you")
	people.free()


func test_a_visit() -> void:
	var field := _open_game()
	await field.get_tree().process_frame
	check(not field._visit.view.visible and not field._visit.villagers.visible, "no village in the forest")
	check(field._menu._arrows[-1].has_news, "it's new")
	_fly(field, -1)
	check_equal(field._place, Places.VILLAGE, "in the village")
	check_equal(Memory.place, Places.FIRST, "the game still opens where you play")
	check(not Places.is_news(Places.VILLAGE), "no longer new")
	check(field._visit.view.visible and field._visit.villagers.all.size() >= 1, "the Merchant is always there")
	check_equal(field._menu._play.text, "Visit", "a visit")
	check(not field._menu._trophy.visible and not field._menu._hard.visible and field._menu._next_goal.disabled, "nothing about nights")
	check(not field._camp.is_lit and not field._crowd_view.visible, "only the big fire")
	field._set_out()
	_wait(field, 2.5)
	check(field._visit.is_on and not field._is_in_camp and field._visit.bar.visible, "walking around")
	check(field._waves == null and field._horde.count == 0, "no enemies")
	check(not field.get_node("Margin").visible and not field._arsenal.visible and not field._pointers.visible, "nothing of a night on the screen")
	check(field._hero.place.distance_to(Vector2(0.5, 0.5)) > 2.0, "away from the stump")
	check_equal(Memory.petals, 1, "a petal")
	field._pause()
	field.notification(Node.NOTIFICATION_APPLICATION_PAUSED)
	check(not field.get_tree().paused, "nothing to pause")
	field.notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST)
	check(field._is_in_camp and not field._visit.is_on and not field._visit.bar.visible and field._menu.visible, "the back button goes to the menu")
	check(field._hero.place == Vector2(0.5, 0.5), "on the stump again")
	field._menu._slide.custom_step(2.0)
	field._set_out()
	_wait(field, 1.0)
	check(field._visit.is_on and Memory.petals == 1, "one petal a day")
	field._end_visit()
	field._menu._slide.custom_step(2.0)
	Daily.tried_day += 1
	field._set_out()
	_wait(field, 1.0)
	check_equal(Memory.petals, 2, "and tomorrow another")
	field._end_visit()
	field._menu._slide.custom_step(2.0)
	_fly(field, 1)
	check(field._place == Places.FIRST and not field._visit.view.visible and field._visit.villagers.all.is_empty(), "back in Greenwood")
	check_equal(field._menu._play.text, "Play", "to play")
	field._set_out()
	_wait(field, 1.0)
	check(field._waves != null and field.get_node("Margin").visible and field._arsenal.visible and not field._visit.is_on, "a night like always")
	check(Memory.best == null, "and nothing was counted")
	_close(field)


func test_a_run_from_the_village() -> void:
	var field := _open_game()
	await field.get_tree().process_frame
	_fly(field, -1)
	field._begin_run()
	check(field._place != Places.VILLAGE and field._waves != null and not field._visit.view.visible, "the daily run")
	field._leave()
	check(field._place == Places.VILLAGE and field._visit.view.visible and field._is_in_camp, "and back in the village")
	_close(field)


func test_other_players() -> void:
	var field := _open_game()
	await field.get_tree().process_frame
	_fly(field, -1)
	field._set_out()
	_wait(field, 2.5)
	var line := field._visit.line
	check(field._visit.others.visible and line.state == VillageLine.State.OFF, "nobody without a server")
	check_equal(VisitBar.words(line), VisitBar.ASLEEP, "and it says so")
	line.state = VillageLine.State.COMING
	line._hear("nonsense")
	check(line.guests.is_empty(), "nonsense does nothing")
	for wrong: String in ['{"in":5}', '{"in":{"n":1}}', '[0,9,1,1]', '[1]', '[0,"a",1,1]', '{"out":7}', '[]']:
		line._hear(wrong)
	line._hear('{"in":{"n":1,"id":"a","name":"Leek","look":"nora/crown/","medal":1,"x":3,"y":2}}')
	line._hear('{"in":{"n":2,"id":"b","name":"Chive","look":"from_later/hat/","medal":0,"x":900,"y":2}}')
	check_equal(line.guests.size(), 2, "two others")
	var leek: Others.Other = field._visit.others.all[1]
	check_equal([leek.who.id, leek.place], [&"nora", Vector2(3.0, 2.0)], "as who, and where")
	check_equal([field._visit.others.all[2].who.id, field._visit.others.all[2].place.x], [Characters.FIRST, VillageLine.FURTHEST], "somebody from a newer game")
	line._hear('[0,1,4,2]')
	_wait(field, 0.15)
	check(leek.place.x > 3.2 and leek.place.x < 3.8 and not leek.is_left and leek.walked > 0.0, "walks there")
	_wait(field, 0.4)
	check(leek.place == Vector2(4.0, 2.0) and leek.walked == 0.0, "and stands still")
	line._hear('[0,1,-9,2]')
	_wait(field, 0.05)
	check_equal(leek.place.x, -9.0, "very far: simply there")
	line._hear('[1,1,0]')
	line._hear('[1,1,99]')
	check_equal(field._visit.others._bubbles[leek].emote, Emotes.WAVE, "waves")
	_wait(field, 3.0)
	check(field._visit.others._bubbles.is_empty(), "for a moment")

	var pixels := Vector2(field._screen.world_size())
	leek.guest.place = field._hero.place + Vector2(2.0, 0.0)
	_wait(field, 0.5)
	var at := field._camera.unproject_position(Vector3(leek.place.x, Others.MIDDLE, leek.place.y)) / pixels * field._screen.size + field._screen.position
	field._visit.tap(at + Vector2(200.0, -200.0))
	check(not field._visit.player_card.visible, "beside everybody")
	field._visit.tap(at)
	check(field._visit.player_card.visible and field._visit.player_card._guest.id == "a", "a card")
	var words := func() -> Array: return field._visit.player_card._list.get_children().filter(func(one: Node) -> bool: return one is Button).map(func(one: Button) -> String: return one.text)
	check_equal(words.call(), ["Ask to be friends", "Hide", "Report name", "Back"], "what you can do")
	field.notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST)
	check(field._visit.is_on and not field._visit.player_card.visible, "back closes the card first")
	field._visit.player_card.begin(leek.guest)
	field._visit.player_card._ask()
	field._visit.player_card._hear("asked")
	check_equal(words.call(), ["Back"], "asked")
	field._visit.player_card.begin(leek.guest)
	field._visit.player_card._hide_them()
	field._visit.player_card.close()
	_wait(field, 0.1)
	check(not leek.batch.visible and field._visit.others.find_at(at / field._screen.size * pixels, field._camera, pixels.y) == null, "hidden")
	Account.load_all()
	check(Account.is_hidden("a"), "also next time")
	field._visit.bar.open_emotes(true)
	check(field._visit.bar._undo.visible, "it can be undone")
	field._visit.bar._undo.pressed.emit()
	_wait(field, 0.1)
	check(leek.batch.visible and not field._visit.bar._undo.visible, "there again")
	field._visit.player_card.begin(leek.guest)
	line._hear('{"out":1}')
	check(not field._visit.player_card.visible and field._visit.others.all.size() == 1, "gone, with the card")
	field._end_visit()
	check(field._visit.others.all.is_empty() and not field._visit.others.visible and line.state == VillageLine.State.OFF, "nobody any more")
	_close(field)


func test_your_own_bubbles() -> void:
	var field := _open_game()
	await field.get_tree().process_frame
	_fly(field, -1)
	field._set_out()
	_wait(field, 2.5)
	field._visit.villagers.all[0].place = field._hero.place + Vector2(1.0, 0.0)
	field._visit.bar.open_emotes(true)
	field._visit.bar._keys[Emotes.DANCE].pressed.emit()
	field._visit.bar._keys[Emotes.WAVE].pressed.emit()
	check_equal(field._visit.others.own.emote, Emotes.DANCE, "not two at once")
	_wait(field, 0.2)
	check(field._hero._lift > 0.1, "dancing")
	_wait(field, 1.0)
	check(field._visit.others._bubbles.size() == 1, "somebody dances along")
	check(field._visit.bar.are_emotes_open(), "for the next one")
	_wait(field, 3.0)
	check(field._visit.others.own == null and field._hero._lift == 0.0, "over")
	field._steering.press(0, Vector2(300.0, 300.0))
	field._steering.drag(Vector2(380.0, 300.0))
	_wait(field, 0.3)
	check(not field._visit.bar.are_emotes_open(), "closed when you walk")
	field._steering.release()
	field._end_visit()
	_close(field)


func test_a_tap() -> void:
	var steering := Steering.new()
	var taps: Array[Vector2] = []
	steering.tapped.connect(func(at: Vector2) -> void: taps.append(at))
	for far: float in [5.0, 80.0]:
		for is_pressed: bool in [true, false]:
			var touch := InputEventScreenTouch.new()
			touch.pressed = is_pressed
			touch.position = Vector2(100.0, 100.0)
			steering._unhandled_input(touch)
			var moved := InputEventScreenDrag.new()
			moved.position = Vector2(100.0 + far, 100.0)
			if is_pressed:
				steering._unhandled_input(moved)
	check_equal(taps.size(), 1, "steering isn't a tap")
	steering.free()


func test_the_look_of_somebody_else() -> void:
	check_equal(Wardrobe.who_in("").id, Characters.FIRST, "nothing at all")
	check_equal(Wardrobe.outfit_in("nora/crown/").hat, &"crown", "a crown")
	check_equal(Wardrobe.outfit_in("nora/nonsense/nonsense").hat, &"", "an unknown hat")
	for who: Characters.Character in Characters.all:
		var pictures := Hero.pictures_in(who, Wardrobe.outfit_in("%s/crown/" % who.id))
		for is_left: bool in [true, false]:
			for walks: bool in [true, false]:
				check(pictures.has(Hero.picture_of(who, is_left, walks, 0.4)), "%s has all pictures" % who.id)


func test_wood_on_the_fire() -> void:
	check_equal([0.0, 4.0, 21.9, 34.0, 40.0].map(VillageView.stage_of), [0, 1, 2, 4, 4], "higher and higher")
	var field := _open_game()
	await field.get_tree().process_frame
	_fly(field, -1)
	field._set_out()
	_wait(field, 2.5)
	var view := field._visit.view
	var button := field._visit.bar._action
	field._hero.place = view.fire + Vector2(0.0, 2.5)
	_wait(field, 0.1)
	check(button.visible and button.text == "Throw wood" and not button.disabled, "by the fire")
	button.pressed.emit()
	_wait(field, 0.1)
	check(button.disabled and view._logs.size() == 1, "one at a time")
	button.pressed.emit()
	check_equal(view._logs.size(), 1, "really")
	_wait(field, 1.0)
	check(view.heat > 0.9 and view.heat <= 1.0 and view._logs.is_empty(), "hotter, also without the others")
	_wait(field, 2.0)
	check(not button.disabled, "another one")

	var line := field._visit.line
	line.you = 5
	line._hear('{"in":{"n":1,"id":"a","name":"Leek","look":"nora/crown/","medal":1,"x":3,"y":4}}')
	line._hear('[2,1,33.9]')
	check(view._logs.size() == 1 and view.heat < 5.0, "somebody else throws")
	_wait(field, 0.8)
	check(view.heat > 33.0 and view.stage() == 3, "as hot as the server says")
	button.pressed.emit()
	line._hear('[2,5,35.0]')
	check_equal(view._logs.size(), 1, "your own isn't there twice")
	_wait(field, 0.8)
	check_equal(view.stage(), VillageView.PEAK, "the highest")
	check(field._goal_banner.visible, "a party")
	view.set_heat(900.0)
	check_equal(view.heat, VillageView.HOTTEST, "never more than that")
	for second: int in 420:
		view.show_village(1.0)
	check(view.heat == 0.0 and view.stage() == 0, "and it burns down again")
	field._end_visit()
	check(not button.visible, "nothing to do any more")
	_close(field)


func test_the_board_and_the_statue() -> void:
	var field := _open_game()
	await field.get_tree().process_frame
	_fly(field, -1)
	field._set_out()
	_wait(field, 2.5)
	var button := field._visit.bar._action
	field._hero.place = field._visit.view.board + Vector2(0.5, 1.0)
	_wait(field, 0.1)
	check_equal(button.text, "The lists", "by the board")
	field._steering._finger = 0
	button.pressed.emit()
	check(field._visit.board_card.visible, "all the lists")
	check_equal(field._steering._finger, -1, "nobody walks on behind it")
	field._visit.board_card.chosen.emit(Ranks.RUSH)
	check(field._list_screen.visible and not field._visit.board_card.visible, "one of them")
	field.notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST)
	check(field._visit.board_card.visible and not field._list_screen.visible and not field._bar.visible, "back to the board")
	field._visit.board_card.wants_friends.emit()
	field.notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST)
	check(field._visit.board_card.visible and not field._settings_screen.visible, "also from your friends")
	field.notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST)
	check(field._visit.is_on and not field._visit.board_card.visible, "and then the village")

	Winners.use([5, {"list": "rush.1", "id": "a", "name": "Leek", "look": "nora/crown//hard"}, {"list": "mine.1", "id": "b", "name": "Chive", "look": "kid//"}], 9)
	check_equal(Winners.all.map(func(one: Winners.Winner) -> String: return one.look), ["nora/crown/", "kid//"], "the best of two lists")
	var first := Winners.today().name
	Daily.tried_day += 1
	check(Winners.today().name != first, "another one every day")
	field._visit.show_winner()
	check_equal(field._visit.name_tags.statue_name, Winners.today().name, "with a name")
	field._hero.place = field._visit.view.statue + Vector2(0.0, 1.0)
	_wait(field, 0.1)
	button.pressed.emit()
	check(field._visit.winners_card.visible, "who they are")
	field.notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST)
	check(field._visit.is_on and not field._visit.winners_card.visible, "closed")
	Winners.forget()
	field._visit.show_winner()
	check_equal(field._visit.name_tags.statue_name, "", "nobody yet")
	field._end_visit()
	_close(field)


func test_statues() -> void:
	var stone := func(colour: Color) -> bool: return colour.a == 0.0 or Color(colour, 1.0) in Dress.STONE + Dress.GOLD
	for who: Characters.Character in Characters.all:
		var image := Dress.stone(who, Wardrobe.outfit_in("%s/crown/" % who.id)).get_image()
		for y: int in image.get_height():
			for x: int in image.get_width():
				if not stone.call(image.get_pixel(x, y)):
					check(false, "%s is all stone" % who.name)
					return


func test_the_ball_rolls_the_same_for_everybody() -> void:
	var map := GroundMap.from_file("res://data/places/village.json") as WorldMap
	check(map.ball_at != Vector2.INF and map.can_walk(map.ball_at), "it lies somewhere")
	var one := Ball.new(map, map.ball_at)
	var two := Ball.new(map, map.ball_at)
	one.kick(map.ball_at, Vector2(5.0, 3.0), 1)
	two.kick(map.ball_at, Vector2(5.0, 3.0), 1)
	for step: int in 300:
		one.tick(1.0 / 60.0)
	for step: int in 100:
		two.tick(3.0 / 60.0)
	check(one.place.distance_to(two.place) < 0.15, "also on a slower phone")
	check(not one.is_rolling() and one.height == 0.0 and one.place.distance_to(map.ball_at) > 2.0, "it stops")
	for step: int in 70:
		one.tick(1.0)
	check_equal(one.place, map.ball_at, "back in its place when nobody plays")

	var goals: Array[int] = [0]
	one.scored.connect(func() -> void: goals[0] += 1)
	one.kick(map.ball_at, Vector2(0.0, -8.0), 1)
	one.tick(3.0)
	check(goals[0] == 1 and one.place == map.ball_at, "a goal")
	one.kick(map.ball_at + Vector2(0.0, -8.0), Vector2(0.0, 9.0), 1)
	one.tick(3.0)
	check_equal(goals[0], 1, "not from behind")
	seed(5)
	for number: int in 300:
		var from := map.nearest_walkable(Vector2(randf_range(-22.0, 22.0), randf_range(-14.0, 20.0)))
		one.kick(from, Vector2.from_angle(randf() * TAU) * 12.0, 1)
		one.tick(6.0)
		if not map.can_walk(one.place):
			check(false, "stuck in something at %s" % one.place)
			return


func test_playing_ball() -> void:
	var field := _open_game()
	await field.get_tree().process_frame
	_fly(field, -1)
	field._set_out()
	_wait(field, 2.5)
	var ball := field._visit.ball
	check(ball != null and field._visit.ball_view.visible, "there is one")
	field._hero.place = ball.home + Vector2(0.0, 0.5)
	field._hero.heading = Vector2.UP
	field._visit._play_ball(0.01)
	check(ball.is_rolling() and ball.speed.y < -5.0, "you walk into it")
	for step: int in 120:
		field._visit._kick_left = 1.0
		field._visit._play_ball(1.0 / 60.0)
	check(field._wave_text.visible and field._wave_text.text == "Goal!", "a goal")
	var line := field._visit.line
	line.you = 5
	line._hear('[3,2,-10,9,4,0]')
	check(ball.kicker == 2 and ball.place == Vector2(-10.0, 9.0), "somebody else kicks it")
	ball.kick(ball.home, Vector2(3.0, 0.0), 5)
	ball.tick(0.2)
	var place := ball.place
	line._hear('[3,5,%f,%f,3,0]' % [ball.home.x, ball.home.y])
	check_equal(ball.place, place, "your own kick doesn't jump back")
	line._hear('[3,2,-10,9,900,0]')
	check(ball.speed.length() <= VillageLine.FASTEST, "never too fast")
	line._hear('[3,2,"a"]')
	line._hear('{"you":5,"all":[],"fire":0,"ball":[-10,9,4,0,1500]}')
	check(ball.place.x > -9.0, "it was rolling before you came")
	field._end_visit()
	_fly(field, 1)
	check(not field._visit.ball_view.visible, "only in the village")
	_close(field)


func test_the_hat_shop() -> void:
	var field := _open_game()
	await field.get_tree().process_frame
	_fly(field, -1)
	field._set_out()
	_wait(field, 2.5)
	field._hero.place = field._visit.view.hats + Vector2(0.0, 1.2)
	_wait(field, 0.1)
	check_equal(field._visit.bar._action.text, "Hat shop", "by the stall")
	field._visit.bar._action.pressed.emit()
	var shop := field._visit.hat_shop
	check(shop.visible and not shop._rows[1].visible, "only hats")
	var hats := shop._hats()
	check(hats.size() == 6 and hats.all(func(look: Wardrobe.Look) -> bool: return look.is_from_village), "only those from here")
	var elsewhere := func(id: StringName) -> bool:
		field._characters_screen._wardrobe.begin(Characters.current())
		var has: bool = field._characters_screen._wardrobe._hats().any(func(look: Wardrobe.Look) -> bool: return look.id == id)
		field._characters_screen._wardrobe.hide()
		return has
	check(not elsewhere.call(&"frog"), "not in the wardrobe")
	Memory.petals = 100
	shop._open_since = -9999
	shop._tap(Wardrobe.hat(&"frog"), true)
	check_equal(Wardrobe.worn_by(Characters.current()).hat, &"", "only tried on")
	shop._buy()
	check(Wardrobe.worn_by(Characters.current()).hat == &"frog" and Memory.petals == 88, "bought and on")
	check(elsewhere.call(&"frog"), "now it's in the wardrobe too")
	field.notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST)
	check(field._visit.is_on and not shop.visible, "back in the village")
	field._end_visit()
	_close(field)
