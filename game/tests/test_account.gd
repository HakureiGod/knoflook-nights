extends TestCase
## Your name for other players: it's kept on the phone first, and the server hears it when it can.

const TRY := "user://test_account.cfg"
const DONE := HTTPRequest.RESULT_SUCCESS


func _begin() -> void:
	Memory.file = "user://test_account_memory.cfg"
	Memory.wipe()
	Account.file = TRY
	DirAccess.remove_absolute(TRY)
	Account.load_all()
	Account.is_on = true


func _end() -> void:
	Account.is_on = false
	DirAccess.remove_absolute(TRY)
	Account.load_all()
	Memory.wipe()
	Memory.file = Memory.FILE
	Memory.load_all()


func test_names() -> void:
	check_equal(Account.clean("  Sir   Clove "), "Sir Clove", "tidied up")
	check_equal(Account.clean("Zoë"), "Zoë", "with dots")
	for wrong: String in ["", "ab", "...", "a".repeat(15), "<b>x</b>", "a\nbc"]:
		check_equal(Account.clean(wrong), "", "'%s' isn't a name" % wrong)


func test_a_name_waits_for_the_server() -> void:
	_begin()
	check(Account.needs_name() and not Account.has_news(), "nobody yet")
	Account.choose("Clove")
	check(not Account.needs_name() and Account.has_news(), "chosen, not told")
	check_equal(Account.key.length(), Account.KEY_BYTES * 2, "a secret key")
	var key := Account.key
	Account.load_all()
	check(Account.name == "Clove" and Account.key == key and Account.has_news(), "also after closing the app")
	Account.confirm("Clove")
	check(not Account.has_news(), "told")
	Account.choose("Nora")
	check(Account.key == key and Account.has_news(), "another name, the same player")
	Account.refuse("Nora")
	check(Account.name == "Clove" and Account.needs_name() and not Account.has_news(), "refused: the old one is back")
	Account.leave()
	check(Account.name == "" and Account.gone == [key] and not Account.needs_name(), "the server has to forget you, and you aren't asked")
	Account.start_over()
	Account.load_all()
	check(Account.needs_name() and Account.gone == [key], "after deleting the save you are, and the old one still has to go")
	Account.has_forgotten(key)
	check(not Account.has_news(), "gone")
	_end()


func test_answers_of_the_server() -> void:
	_begin()
	var online := Online.new()
	var heard: Array[Online.Result] = []
	online.settled.connect(func(result: Online.Result) -> void: heard.append(result))
	(Engine.get_main_loop() as SceneTree).root.add_child(online)
	online.server = ""
	Account.choose("Clove")
	online._about = {"what": Online.NAME, "key": Account.key, "name": "Clove"}
	for no_answer: Array in [[HTTPRequest.RESULT_CANT_CONNECT, 0], [HTTPRequest.RESULT_TIMEOUT, 0], [DONE, 500], [DONE, 429]]:
		online._hear(no_answer[0], no_answer[1], [], [])
		check(Account.name == "Clove" and Account.has_news(), "it keeps waiting after %s" % [no_answer])
	online._hear(DONE, 422, [], [])
	check(Account.name == "" and Account.needs_name(), "refused")
	Account.choose("Nora")
	online._about = {"what": Online.NAME, "key": "an older key", "name": "Clove"}
	online._hear(DONE, 200, [], [])
	check_equal(Account.sent, "", "an answer about somebody who left")
	online._about = {"what": Online.NAME, "key": Account.key, "name": "Nora"}
	online._hear(DONE, 200, [], [])
	check_equal(Account.sent, "Nora", "the server has it")
	await (Engine.get_main_loop() as SceneTree).process_frame
	check_equal(heard[-1], Online.Result.DONE, "and it's told")
	check(Online.Result.REFUSED in heard and Online.Result.LATER in heard, "the others too")
	online.free()
	_end()


func test_the_game_asks_once() -> void:
	_begin()
	var tree := Engine.get_main_loop() as SceneTree
	var game: TestField = load("res://features/menus/game.tscn").instantiate()
	tree.root.add_child(game)
	game._online.server = ""  # tests never go online
	await tree.process_frame
	var card := game._name_screen
	check(not card.visible, "not during the sky")
	game._sky.free()
	check(card.visible and not game._may_fly(), "then it asks")
	card._field.text = "x"
	card._choose()
	check(card.visible and Account.name == "", "too short")
	card._field.text = "Clove"
	card._choose()
	await tree.process_frame
	await tree.process_frame
	check(not card.visible and Account.name == "Clove", "without internet it waits, and you can play")
	game._settings_screen.begin()
	game._settings_screen.hide()
	game._settings_screen.wants_name.emit()
	check(card.visible and card._field.text == "Clove", "from the settings")
	card.close()
	check(game._settings_screen.visible and Account.name == "Clove", "and back there")
	game._settings_screen.account_deleted.emit()
	check(Account.name == "" and Account.key == "", "deleted")
	game._settings_screen.close()
	game._go_to_camp()
	await tree.process_frame
	await tree.process_frame
	check(not card.visible, "never asked again")
	game.free()
	_end()
