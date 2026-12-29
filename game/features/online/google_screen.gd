class_name GoogleScreen
extends Question
## Signing in with Google, in the browser. This screen shows two words that the page in the browser shows too, and
## waits until you come back.

signal closed
signal wants_name  ## signed in, but nobody plays with this account yet

const GREY := Color("c8d3e0")
const ASK_AGAIN := 3.0  # seconds

const WRONG := {
	&"failed": "That didn't work, and nothing has changed. Do you want to try again?",
	&"none": "That didn't work, and nothing has changed. Do you want to try again?",
	&"other": "Your player already belongs to another Google account. Nothing has changed.",
}

var opens: Callable = OS.shell_open  # tests don't go to the browser

var _sounds: Sounds
var _online: Online
var _url: String = ""
var _word: String = ""
var _old_name: String = ""
var _is_away: bool = false  # in the browser
var _since: float = 0.0


func _init(sounds: Sounds, online: Online) -> void:
	super()
	color.a = 0.97
	_sounds = sounds
	_online = online
	_online.invited.connect(_hear_invitation)
	_online.signed_in.connect(_hear)


func begin() -> void:
	_is_away = false
	_url = ""
	_clear()
	_add_line("One moment...", 48, Color.WHITE)
	_add_button("Back", 32, false, close)
	_open()
	_online.invite()


## The phone's back button, or the small button.
func close() -> void:
	_is_away = false
	Account.set_signing_in(false)
	hide()
	closed.emit()


func _process(delta: float) -> void:
	if not visible or not _is_away:
		return
	_since += delta
	if _since >= ASK_AGAIN:
		_since = -Online.TIMEOUT  # until there is an answer
		_online.ask_google()


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_RESUMED or what == NOTIFICATION_APPLICATION_FOCUS_IN:
		_since = ASK_AGAIN  # you're back: look at once


func _hear_invitation(url: String, word: String) -> void:
	if not visible or _is_away or _url != "":
		return
	if not url.begins_with("http"):
		_show_problem("The server doesn't answer. Are you online?")
		return
	_url = url
	_word = word
	_show_word()


func _show_word() -> void:
	_clear()
	_add_line("Sign in with Google", 56, Color.WHITE)
	_add_line("Then your name and scores come along to another phone. The game doesn't see your email address or your real name.", 32, GREY)
	_add_line("The page that opens has to show these words:" if not _is_away else "Waiting for you to sign in. These are your words:", 32, GREY)
	_add_line(_word, 60, LevelCard.GOLD)
	_add_button("Open Google" if not _is_away else "Open it again", 48 if not _is_away else 34, not _is_away, _go)
	_add_button("Back" if not _is_away else "Stop", 32, false, close)
	_open()


func _go() -> void:
	_sounds.play(&"choose")
	_old_name = Account.name
	_is_away = true
	_since = 0.0
	Account.set_signing_in(true)
	opens.call(_url)
	_show_word()


func _hear(how: StringName) -> void:
	if not visible or not _is_away:
		return
	_since = 0.0
	if how == &"waiting":
		return
	_is_away = false
	if how == &"done":
		_show_welcome()
	elif how == &"new" and Account.name == "":
		_sounds.play(&"power")
		hide()
		wants_name.emit()
	elif how == &"new":  # the server hasn't heard the name yet, and gives the account along with it
		Account.sent = ""
		_online.sync()
		_show_welcome()
	else:
		_show_problem(WRONG.get(how, WRONG[&"failed"]), how != &"other")


func _show_welcome() -> void:
	_sounds.play(&"power")
	_clear()
	if _old_name == Account.name:
		_add_line("You're signed in!", 60, LevelCard.GOLD)
		_add_line("Sign in on another phone too, and you're %s there as well." % Account.name, 36, GREY)
	else:
		_add_line("Welcome back,\n%s!" % Account.name, 60, LevelCard.GOLD)
		_add_line("Your best scores from both phones count now." if _old_name != "" else "Your scores are in the lists.", 36, GREY)
	_add_line("Your gold, petals and characters stay on each phone for now.", 30, GREY)
	_add_button("Nice!", 52, true, close)
	_open()


func _show_problem(text: String, can_try: bool = true) -> void:
	_sounds.buzz(30)
	_clear()
	_add_line("Sign in with Google", 56, Color.WHITE)
	_add_line(text, 36, GREY)
	if can_try:
		_add_button("Try again", 48, true, begin)
	_add_button("Back", 32, false, close)
	_open()
