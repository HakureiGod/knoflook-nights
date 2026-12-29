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


func test_the_screen() -> void:
	_begin()
	var tree := Engine.get_main_loop() as SceneTree
	var online := Online.new()
	online.server = ""
	var screen := ListScreen.new(Sounds.new(), online)
	tree.root.add_child(online)
	tree.root.add_child(screen)
	screen.begin(true)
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
	online._wanted = "rush.1/all"
	online._tell_list("rush.1/all", {"best": [], "you": null, "needs_name": true})
	check(Account.name == "" and Account.needs_name(), "others found the name rude")
	screen._sounds.free()
	screen.free()
	online.free()
	_end()
