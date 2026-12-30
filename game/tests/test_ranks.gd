extends TestCase
## Scores for the lists of all players, and the screen that shows them.

const TRY := "user://test_ranks.cfg"
const DAY := 20800


func _begin() -> void:
	Memory.file = "user://test_ranks_memory.cfg"
	Memory.wipe()
	Account.file = TRY
	DirAccess.remove_absolute(TRY)
	Account.load_all()
	Account.is_on = true
	Daily.tried_day = DAY


func _end() -> void:
	Account.is_on = false
	Daily.tried_day = 0
	DirAccess.remove_absolute(TRY)
	Account.load_all()
	Memory.wipe()
	Memory.file = Memory.FILE
	Memory.load_all()


func test_points_of_a_rush() -> void:
	var points := Ranks.rush_points(5, 244.6)
	check_equal([points, Ranks.rush_bosses(points), Ranks.rush_seconds(points)], [499756, 5, 244], "there and back")
	check(Ranks.rush_points(3, 900.0) > Ranks.rush_points(2, 30.0), "more bosses always wins")
	check(Ranks.rush_points(3, 90.0) > Ranks.rush_points(3, 91.0), "and then the time")


func test_scores_wait() -> void:
	_begin()
	Account.has_old = false
	Ranks.add_daily(DAY, 500)
	Ranks.add_daily(DAY, 400)
	check(Account.scores.size() == 1 and int(Account.scores[0].points) == 500, "only the best of a day")
	Ranks.add_daily(DAY, 600)
	Ranks.add_daily(DAY + 1, 100)
	check_equal(Account.scores.size(), 2, "every day has its own")
	check(not Account.has_news(), "without a name nothing is sent")
	Account.choose("Clove")
	Account.confirm("Clove")
	check(Account.has_news(), "with one it is")
	Account.load_all()
	check_equal(int(Ranks.next().points), 600, "also after closing the app")
	var told := Ranks.next()
	Ranks.add_daily(DAY, 900)
	Ranks.has_told(told)
	check_equal(Account.scores.size(), 2, "a better one that came meanwhile still waits")
	Daily.tried_day = DAY + 20
	check(Ranks.next().is_empty(), "after a week it's too late")
	_end()


func test_what_you_did_before() -> void:
	_begin()
	Memory.keep_rush({"bests": {"2": 80.0, "4": 300.0}}, 0)
	Account.add_old()
	check(Account.scores.is_empty(), "not without a name")
	Account.choose("Clove")
	check(Account.scores.size() == 1 and int(Account.scores[0].day) == 0, "your best rush")
	check_equal(int(Account.scores[0].points), 399700, "the one with the most bosses")
	Account.scores.clear()
	Account.add_old()
	check(Account.scores.is_empty(), "only once")
	Account.leave()
	Account.choose("Nora")
	check_equal(Account.scores.size(), 1, "again for a new player")
	_end()


func _night(seconds: float, killed: int, is_hard: bool = false) -> Night:
	return Night.from({"seconds": seconds, "killed": killed, "is_hard": is_hard})


func test_nights() -> void:
	_begin()
	var points := Ranks.night_points(_night(725.4, 1893))
	check_equal([Ranks.night_seconds(points), Ranks.night_killed(points)], [725, 1893], "there and back")
	check(Ranks.night_points(_night(61.0, 0)) > Ranks.night_points(_night(60.9, 5000)), "longer always wins")
	Ranks.add_night(&"mine", _night(300.0, 400, true))
	check_equal([Account.scores[0].list, int(Account.scores[0].day)], ["mine.1", DAY], "in the list of its place")
	var line := Ranks.read_line(Account.scores[0])
	check(line.is_hard and line.look == Wardrobe.key_of(Characters.current()), "a hard one has a mark, beside the look")
	check_equal([1, 2, 3, 4, 11, 12, 21, 113].map(Ranks.ordinal), ["1st", "2nd", "3rd", "4th", "11th", "12th", "21st", "113th"], "places")
	Account.scores.clear()
	Memory.remember_night(_night(500.0, 700), &"nora", &"mine")
	Account.choose("Clove")
	check(Account.scores.size() == 1 and int(Account.scores[0].day) == 0 and Account.scores[0].look.begins_with("nora"), "your best from before, with who played")
	Account.scores.clear()
	Account.add_old()
	check(Account.scores.is_empty(), "only once")
	_end()


func test_the_week() -> void:
	var monday := Time.get_unix_time_from_datetime_string("2026-12-28T00:00:00")
	var before := Ranks.closed_week(monday)
	check_equal(Ranks.closed_week(monday + 12 * 3600 - 1), before, "not before noon")
	check_equal(Ranks.closed_week(monday + 12 * 3600), before + 1, "a week is over")
	check_equal(Ranks.closed_week(monday + 6 * 86400), before + 1, "the whole week long")
	check_equal(before + 1, 2973, "the same number as on the server")
	check_equal([Ranks.week_left(monday), Ranks.week_left(monday + 5.5 * 86400), Ranks.week_left(monday + 7 * 86400 - 60)],
		["7 days", "2 days", "1 hour"], "how long it lasts")
	check_equal([Ranks.name_of("mine.1"), Ranks.name_of("rush.3"), Ranks.name_of("new.1")], ["The Old Mine", "the boss rush", "the best players"], "names")


func test_asking_for_prizes() -> void:
	_begin()
	var online := Online.new()
	online.server = "http://127.0.0.1:9"
	(Engine.get_main_loop() as SceneTree).root.add_child(online)
	online._has_looked = true
	Account.has_old = false
	Account.has_old_nights = false
	Account.choose("Clove")
	Account.confirm("Clove")
	online.sync()
	check(not online._is_busy, "not without Google")
	Account.has_google = true
	online.sync()
	check(online._is_busy and online._about.what == Online.PRIZES, "it asks")
	online._request.cancel_request()
	online._hear(HTTPRequest.RESULT_CANT_CONNECT, 0, [], [])
	check_equal(online._prizes_week, 0, "no internet: later again")
	online._hear(HTTPRequest.RESULT_SUCCESS, 404, [], "{}".to_utf8_buffer())
	check(Account.name == "Clove" and Account.has_google, "an older server doesn't send you away")
	online._prizes_week = 0
	var letters := [0]
	online.won.connect(func() -> void: letters[0] += 1)
	var body := JSON.stringify({"prizes": [{"week": 2970, "list": "mine.1", "place": 2, "petals": 20}]}).to_utf8_buffer()
	online._hear(HTTPRequest.RESULT_SUCCESS, 200, [], body)
	online._hear(HTTPRequest.RESULT_SUCCESS, 200, [], body)
	check(letters[0] == 1 and Mail.letters()[0].petals == 20, "one letter")
	online.sync()
	check(not online._is_busy, "and not again this week")
	online.free()
	_end()


func test_the_screen() -> void:
	_begin()
	var tree := Engine.get_main_loop() as SceneTree
	var online := Online.new()
	online.server = ""
	var screen := ListScreen.new(Sounds.new(), online)
	tree.root.add_child(online)
	tree.root.add_child(screen)
	screen.begin(Ranks.RUSH)
	await tree.process_frame
	await tree.process_frame
	check(screen._list.get_child_count() == 3, "no internet, and a button to try again")
	check_equal(screen._foot.get_child_count(), 2, "it asks for a name")
	Account.choose("Clove")
	Account.scores.clear()
	Account.confirm("Clove")
	screen._turn(1)
	await tree.process_frame
	await tree.process_frame
	check_equal(screen._path, "rush.1/all", "the other tab")
	var best: Array = []
	for number: int in 50:
		best.append({"place": number + 1, "id": "x%d" % number, "name": "Extra", "points": 499000 - number, "look": "nora//" if number > 0 else "somebody/new/1"})
	screen._show_list("rush.1/week", {"best": [], "you": null})
	check_equal(screen._list.get_child_count(), 3, "an answer that came too late")
	screen._show_list("rush.1/all", {"best": best, "you": {"place": 77, "id": "me", "name": "Clove", "points": 1, "look": "garlic_kid//"}})
	check_equal([screen._list.get_child_count(), screen._foot.get_child_count()], [50, 2], "fifty, and you below them")
	screen._show_list("rush.1/all", {"best": best, "you": best[3]})
	check_equal(screen._foot.get_child_count(), 1, "you are among them")
	screen._show_list("rush.1/all", {"best": [], "you": null})
	check_equal(screen._list.get_child_count(), 2, "nobody yet")
	screen.begin(Ranks.night_list(&"mine"))
	Account.scores.clear()
	await tree.process_frame
	await tree.process_frame
	check_equal([screen._title.text, screen._path], ["The Old Mine", "mine.1/week"], "a place")
	screen._show_list("mine.1/week", {"best": [{"place": 1, "id": "x", "name": "Extra", "points": 72500300, "look": "nora///hard", "medal": 2}], "you": null})
	check_equal([screen._list.get_child_count(), screen._foot.get_child_count()], [2, 2], "the prizes, one night, and signing in for them")
	Account.has_google = true
	screen._show_list("mine.1/week", {"best": [], "you": null})
	check_equal(screen._foot.get_child_count(), 1, "you're signed in")
	screen._path = "rush.1/all"
	online._wanted = "rush.1/all"
	online._tell_list("rush.1/all", {"best": [], "you": null, "needs_name": true})
	check(Account.name == "" and Account.needs_name(), "others found the name rude")
	screen._sounds.free()
	screen.free()
	online.free()
	_end()
