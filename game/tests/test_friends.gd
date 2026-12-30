extends TestCase
## Friends: the code, who asks you, and the page with all of them.

const TRY := "user://test_friends.cfg"


func _begin() -> void:
	Memory.file = "user://test_friends_memory.cfg"
	Memory.wipe()
	Account.file = TRY
	DirAccess.remove_absolute(TRY)
	Account.load_all()
	Friends.forget()


func _end() -> void:
	Account.is_on = false
	Friends.forget()
	DirAccess.remove_absolute(TRY)
	Account.load_all()
	Memory.wipe()
	Memory.file = Memory.FILE
	Memory.load_all()


func _sent(asked: Array = [], friends: Array = []) -> Dictionary:
	return {"code": "K7M4QX", "friends": friends, "asked": asked, "waiting": [{"id": "w", "name": "Owl"}]}


func test_codes() -> void:
	check_equal(Friends.written("K7M4QX"), "K7M-4QX", "easy to read out loud")
	for text: String in ["K7M4QX", " k7m-4qx ", "K7M 4QX", "My friend code in Knoflook Nights: K7M-4QX", "code:k7m-4qx!"]:
		check_equal(Friends.code_in(text), "K7M4QX", "found in '%s'" % text)
	for text: String in ["", "K7M-4Q", "K7M4QXX", "K7M-4QO", "hello there"]:
		check_equal(Friends.code_in(text), "", "none in '%s'" % text)
	_begin()
	Friends.use(_sent())
	check_equal(Friends.code_in(Friends.message()), "K7M4QX", "what you copy can be pasted")
	_end()


func test_what_the_server_says() -> void:
	_begin()
	Friends.use(_sent([], [{"id": "a", "name": "Nora", "look": "nora/crown/x/hard", "medal": 9, "nights": {"mine.1": 5}}, "nonsense"]))
	var nora := Friends.find("a")
	check_equal([Friends.all.size(), nora.look, nora.medal], [1, "nora/crown/x", 3], "tidied up")
	Friends.use({"friends": 5, "asked": "x"})
	check(Friends.all.is_empty() and Friends.code == "" and Friends.find("a") == null, "nonsense is nobody")
	_end()


func test_a_letter_from_who_asks() -> void:
	_begin()
	Friends.use(_sent([{"id": "a", "name": "Nora"}]))
	check(Mail.show_questions(Friends.asking) and not Mail.show_questions(Friends.asking), "one letter")
	var letter := Mail.letters()[0]
	check_equal([letter.asked_by(), Mail.name_of(letter)], ["a", "Nora"], "from them")
	check("Nora" in Mail.text_of(letter) and not "{" in Mail.text_of(letter), "their name is in it")
	check(ResourceLoader.exists(ShopScreen.ART + Mail.picture_of(letter) + ".png"), "with a picture")
	check(Mail.is_news(), "a red dot")
	check(Mail.show_questions([]) and Mail.letters().is_empty(), "gone when they no longer ask")
	Mail.show_questions(Friends.asking)
	Friends.forget()
	check(Mail.letters().is_empty(), "gone with your account")
	_end()


func test_gifts() -> void:
	_begin()
	var sent := [{"day": 20800, "id": "a-1", "name": "Nora", "look": "nora//", "petals": 1}, {"day": 20801, "id": "b", "name": "Leek", "look": "from_a_newer_game//", "petals": 5000}, {"day": 3}, "nonsense"]
	check(Mail.unpack(sent) and not Mail.unpack(sent), "each of them once")
	var letters := Mail.letters()
	check_equal(letters.map(func(one: Mail.Letter) -> String: return one.given_by()), ["b", "a-1"], "the newest on top")
	check_equal([letters[0].petals, letters[1].petals], [Mail.MOST_PETALS, 1], "never a mountain")
	check_equal([Mail.name_of(letters[1]), Mail.picture_of(letters[1])], ["Nora", Characters.find(&"nora").picture], "who they play as")
	check(ResourceLoader.exists(ShopScreen.ART + Mail.picture_of(letters[0]) + ".png"), "always a picture")
	for number: int in 12:
		letters[0].number = number
		check(Mail.title_of(letters[0]) != "A wet letter" and not "{" in Mail.text_of(letters[0]), "always a text")
	var before := Memory.petals
	check(Mail.take(letters[1].id) and not Mail.take(letters[1].id), "taken out once")
	check_equal(Memory.petals, before + 1, "a petal")
	check(not Mail.unpack(sent), "also after that")
	Mail.unpack([{"day": 20900, "id": "a-1", "name": "Nora", "petals": 1}])
	check_equal(Memory.had_mail.filter(func(one: StringName) -> bool: return one.begins_with(Mail.GIFT)), [&"gift_20900_a-1"], "it forgets the old ones")
	_end()


func test_the_pages() -> void:
	_begin()
	var tree := Engine.get_main_loop() as SceneTree
	var field: TestField = load("res://features/menus/game.tscn").instantiate()
	field._online.server = ""
	tree.root.add_child(field)
	await tree.process_frame
	var screen := field._friends_screen
	field._settings_screen.begin()
	field._settings_screen.wants_friends.emit()
	check(screen.visible and screen._field == null, "first a name")
	Account.name = "Clove"
	Account.sent = "Clove"
	Friends.use(_sent([{"id": "a", "name": "Nora"}], [{"id": "b", "name": "Leek", "look": "", "medal": 1, "nights": {"greenwood.1": 90_000_000}}]))
	screen.begin()
	check_equal(screen._list.get_child_count(), 4, "who asks, a friend, a hint, and whom you asked")
	check_equal(screen._add.text, "Paste", "with nothing typed")
	screen._field.text = "k7m-4qx"
	screen._name_button()
	check_equal(screen._add.text, "Add", "with a code")
	screen._field.text = "K7"
	screen._ask()
	check("K7M-4QX" in screen._said.text, "what a code looks like")
	for result: String in Friends.RESULTS:
		screen._hear(result)
		check_equal(screen._said.text, Friends.RESULTS[result], "in words: " + result)
	check(not Friends.find("b").is_given, "nothing given yet")
	Mail.unpack([{"day": 20800, "id": "b", "name": "Leek", "petals": 1}])
	var gift: Mail.Letter = Mail.letters().filter(func(letter: Mail.Letter) -> bool: return letter.given_by() == "b")[0]
	var gave: Array = []
	field._mail_screen.gave.connect(func(id: String) -> void: gave.append(id))
	var words := func() -> Array: return field._mail_screen._lines.find_children("*", "Button", true, false).map(func(one: Button) -> String: return one.text)
	field._mail_screen.begin()
	field._mail_screen._unfold(gift)
	field._mail_screen._take(gift)
	check_equal(words.call(), ["Send one back", "Back"], "one back")
	field._mail_screen._give_back(gift)
	field._mail_screen.hear("given")
	check_equal([gave, words.call()], [["b"], ["Back"]], "sent")
	Friends.find("b").is_given = true
	field._mail_screen._fill_paper(gift)
	check_equal(words.call(), ["Back"], "not twice a day")
	field._mail_screen.hide()
	screen._look_at_friend(Friends.find("b"))
	check(screen._over.visible, "their best nights")
	screen._ask_to_remove(Friends.find("b"))
	screen.go_back()
	check(screen.visible and not screen._over.visible, "back goes to the list first")
	screen.go_back()
	check(not screen.visible and field._settings_screen.visible, "and then to the settings")
	field._settings_screen.hide()

	Mail.show_questions(Friends.asking)
	var mail := field._mail_screen
	mail.begin()
	var answers: Array = []
	mail.answered.connect(func(id: String, is_yes: bool) -> void: answers.append([id, is_yes]))
	for is_yes: bool in [true, false]:
		mail._unfold(Mail.letters().filter(func(letter: Mail.Letter) -> bool: return letter.asked_by() == "a")[0])
		mail._answer(mail._asking if mail._asking != null else Mail.letters().filter(func(letter: Mail.Letter) -> bool: return letter.asked_by() == "a")[0], is_yes)
		mail.hear("friends" if is_yes else "refused")
		check(mail._asking == null and mail._over.visible == is_yes, "told, or simply closed")
	check_equal(answers, [["a", true], ["a", false]], "yes and no")
	field.free()
	_end()
