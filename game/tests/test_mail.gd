extends TestCase
## Letters, and the gift in some of them.

const TRY := "user://test_mail.cfg"
const DAY := 20800


func _begin(is_new: bool = false) -> void:
	Memory.file = TRY
	Memory.wipe()
	Memory.is_new = is_new
	Memory._keep("nights", "is_new", is_new)
	Daily.is_on = true
	Daily.tried_day = DAY
	Goals.begin_night()
	Daily.refresh()


func _end() -> void:
	Daily.is_on = false
	Daily.tried_day = 0
	Goals.is_trial = false
	Memory.wipe()
	Memory.file = Memory.FILE
	Memory.load_all()
	Goals.begin_night()
	Daily.refresh()


func _finish_today() -> void:
	for goal: Goals.Goal in Daily.today.duplicate():
		Daily.count(goal.counts, goal.need)


func test_a_new_player_has_no_mail() -> void:
	_begin(true)
	Mail.refresh()
	check(Mail.letters().is_empty() and not Mail.is_news(), "nobody knows you")
	Memory.is_new = false
	Mail.refresh()
	check(Mail.letters().is_empty(), "nor is anything news later")
	_end()


func test_news_and_hellos_come_once() -> void:
	_begin()
	Mail.refresh()
	check_equal(Mail.letters().size(), Mail._data.news.size(), "the news")
	Memory.heroes.assign([&"miner"])
	Mail.refresh()
	check_equal(Mail.letters()[0].id, "hello_miner", "the newest on top")
	check(Mail.is_news(), "not read yet")
	for letter: Mail.Letter in Mail.letters():
		Mail.read(letter.id)
	check(not Mail.is_news(), "all read")
	Memory.load_all()
	Mail.refresh()
	check(not Mail.is_news() and Mail.letters().size() == Mail._data.news.size() + 1, "also after closing the app")
	_end()


func test_a_gift_for_a_whole_day() -> void:
	_begin()
	Mail.refresh()
	Goals.is_trial = true
	_finish_today()
	Goals.is_trial = false
	Daily.refresh()
	Mail.refresh()
	check(not Mail.letters()[0].id.begins_with(Mail.DAY), "a test night gives nothing")
	_finish_today()
	Daily.refresh()
	Mail.refresh()
	Mail.refresh()
	var letter := Mail.letters()[0]
	check(letter.id == Mail.DAY + str(DAY) and letter.has_gift(), "a gift")
	check_equal(Mail.letters().size(), Mail._data.news.size() + 1, "only one")
	Mail.read(letter.id)
	check(Mail.is_news(), "the gift is still in it")
	var gold := Memory.gold
	var petals := Memory.petals
	check(Mail.take(letter.id) and not Mail.take(letter.id), "you get it once")
	Memory.load_all()
	check(not Mail.take(letter.id), "also after closing the app")
	check_equal(Memory.gold, gold + letter.gold, "gold")
	check_equal(Memory.petals, petals + letter.petals, "petals")
	Mail.refresh()
	check_equal(Mail.letters().size(), Mail._data.news.size() + 1, "it doesn't come again")
	_end()


func test_old_letters_go_but_not_with_a_gift() -> void:
	_begin()
	for day: int in 25:
		Daily.tried_day = DAY + day
		Daily.refresh()
		_finish_today()
		Mail.refresh()
		if day != 2:
			Mail.take(Mail.DAY + str(DAY + day))
	check_equal(Mail.letters().size(), Mail.MOST, "the last ones")
	check(Mail.letters().any(func(one: Mail.Letter) -> bool: return one.id == Mail.DAY + str(DAY + 2) and one.has_gift()), "and an old gift")
	check(Memory.had_mail.size() < Mail._data.news.size() + 3, "it doesn't remember every day")
	_end()


func test_a_prize_comes_once() -> void:
	_begin()
	Mail.refresh()
	var before := Mail.letters().size()
	var prizes: Array = [{"week": 2971.0, "list": "mine.1", "place": 42.0, "petals": 3.0}, {"week": 2972.0, "list": "rush.1", "place": 1.0, "petals": 30.0}]
	check(Mail.bring(prizes) and not Mail.bring(prizes) and not Mail.bring([null, {}]), "once")
	Memory.load_all()
	check(not Mail.bring(prizes), "also after closing the app")
	check_equal(Mail.letters().size(), before + 2, "a letter for each week")
	check(Mail.letters()[0].petals == 30 and "the boss rush" in Mail.text_of(Mail.letters()[0]), "the newest on top")
	check("42nd" in Mail.text_of(Mail.letters()[1]) and "The Old Mine" in Mail.text_of(Mail.letters()[1]), "which place, and where")
	var petals := Memory.petals
	check(Mail.take("prize_2972") and Memory.petals == petals + 30, "the petals")
	for place: int in [1, 2, 3, 4, 10, 11, 5000]:
		var letter := Mail._write("prize_1", "merchant")
		letter.number = place
		check(not "{" in Mail.title_of(letter) + Mail.text_of(letter), "every place has a text")
	_end()


func test_everybody_has_something_to_say() -> void:
	for who: Characters.Character in Characters.all:
		if who.id == Characters.FIRST or who.is_coming:
			continue
		var letter := Mail._write(Mail.HELLO + String(who.id), String(who.id))
		check(Mail.title_of(letter) != "A wet letter", "a hello from " + who.name)
		letter.id = Mail.DAY + "7"
		check(Mail.title_of(letter) != "A wet letter", "thanks from " + who.name)
	for person: String in Mail._data.people:
		check(ResourceLoader.exists(ShopScreen.ART + Mail.picture_of(Mail._write("", person)) + ".png"), "a picture of " + person)
	check_equal(Mail.title_of(Mail._write("news_gone", "nobody")), "A wet letter", "one that is no longer in the game")


func test_the_screen() -> void:
	_begin()
	_finish_today()
	var tree := Engine.get_main_loop() as SceneTree
	var field: TestField = load("res://features/menus/game.tscn").instantiate()
	tree.root.add_child(field)
	await tree.process_frame
	check(field._menu._mail.visible and field._menu._mail_news.visible, "a button with a dot")
	field._menu.wants_mail.emit()
	var screen := field._mail_screen
	check(screen.visible, "the list")
	check_equal(screen._list.get_child_count(), Mail.letters().size(), "all of them")
	for letter: Mail.Letter in Mail.letters():
		screen._unfold(letter)
		if letter.has_gift():
			screen._take(letter)
		check(screen._over.visible, "it lies open")
		screen.go_back()
	check(screen.visible and not screen._over.visible, "back goes to the list first")
	check(not field._menu._mail_news.visible, "nothing left to read")
	check_equal(field._menu._petals._number.text, str(Memory.petals), "the petals count at once")
	screen.go_back()
	check(not screen.visible, "and then away")
	field.free()
	_end()
