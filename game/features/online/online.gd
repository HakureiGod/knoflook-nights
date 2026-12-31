class_name Online
extends Node
## Talks to the server, one question at a time. Without internet nothing happens, and it tries again later.

signal settled(result: Result)  ## there is nothing left to tell, or no way to tell it now
signal invited(url: String, word: String)  ## where to sign in with Google, and the words that page shows too; "" when it can't
signal signed_in(how: StringName)  ## see SIGN_INS
signal won  ## there is a letter with a prize, from a friend, or from somebody who wants to be one
signal befriended(result: String)  ## see Friends.RESULTS; JUST_LOOKED when you only looked
signal crowned  ## the number ones of last week are known: see Winners
signal listed(path: String, list: Dictionary)  ## of all players; {} when it couldn't come

const LEAVE := &"leave"
const NAME := &"name"
const SCORE := &"score"
const PRIZES := &"prizes"  # of the weeks that are over
const WHO := &"who"  # another phone may have changed the name

## How a visit to Google went. new: this account has no player yet, so choose a name. other: the player on this phone
## already has another account. none: there was no visit.
const SIGN_INS: Array[StringName] = [&"waiting", &"done", &"new", &"other", &"failed", &"none"]

enum Result {DONE, REFUSED, LATER}

const JUST_LOOKED := "looked"
const LOOKS_EVERY := 600.0  # seconds; for somebody who asks to be friends
const SERVER := "application/config/server"  # the address, in the project settings
const TIMEOUT := 8.0  # seconds

var server: String = ProjectSettings.get_setting(SERVER, "")

var _request := HTTPRequest.new()
var _is_busy: bool = false
var _about: Dictionary = {}  # the question that is on its way: what, key, and the name or the score
var _lists := HTTPRequest.new()  # so looking doesn't wait for telling
var _wanted: String = ""  # the list that is on its way
var _reports := HTTPRequest.new()
var _friends := HTTPRequest.new()
var _friends_key: String = ""  # whose they are
var _friends_at: float = -LOOKS_EVERY  # when it looked for them, in seconds
var _winners := HTTPRequest.new()
var _winners_week: int = 0  # that it asks about
var _google := HTTPRequest.new()
var _google_key: String = ""  # whose visit it is about
var _prizes_week: int = 0  # until when it has asked for them
var _has_looked: bool = false  # who you are, once each time the game starts


func _init() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_request.timeout = TIMEOUT
	_request.request_completed.connect(_hear)
	add_child(_request)
	_lists.timeout = TIMEOUT
	_lists.request_completed.connect(_hear_list)
	add_child(_lists)
	_reports.timeout = TIMEOUT
	add_child(_reports)
	_friends.timeout = TIMEOUT
	_friends.request_completed.connect(_hear_friends)
	add_child(_friends)
	_winners.timeout = TIMEOUT
	_winners.request_completed.connect(_hear_winners)
	add_child(_winners)
	_google.timeout = TIMEOUT
	_google.request_completed.connect(_hear_google)
	add_child(_google)


## Tells the server what it doesn't know yet.
func sync() -> void:
	if _is_busy or not Account.is_on or not is_inside_tree():
		return
	if Account.is_signing_in and not _has_looked and server != "":  # the phone closed the game during the visit
		_has_looked = true
		ask_google()
	var wants_to_know := Account.has_google and not _has_looked
	var has_prizes := Account.has_google and Account.sent != "" and _prizes_week < Ranks.closed_week()
	if not Account.has_news() and not wants_to_know and not has_prizes:
		_settle(Result.DONE)
	elif server == "":
		_settle(Result.LATER)
	elif not Account.gone.is_empty():
		_ask({"what": LEAVE, "key": Account.gone[0]}, HTTPClient.METHOD_DELETE, "/me")
	elif wants_to_know:
		_ask({"what": WHO, "key": Account.key}, HTTPClient.METHOD_GET, "/me")
	elif Account.name != Account.sent:
		_ask({"what": NAME, "key": Account.key, "name": Account.name}, HTTPClient.METHOD_PUT, "/me", {"name": Account.name})
	elif not Ranks.next().is_empty():
		var score := Ranks.next()
		_ask({"what": SCORE, "key": Account.key, "score": score}, HTTPClient.METHOD_PUT, "/me/scores", score)
	else:
		_ask({"what": PRIZES, "key": Account.key, "week": Ranks.closed_week()}, HTTPClient.METHOD_POST, "/me/prizes")


## The best players, and your own place: "rush.1/all", "rush.1/week" or "daily.1/20800". The last one asked for comes.
func look_at(path: String) -> void:
	_lists.cancel_request()
	_wanted = path
	var headers := _headers(Account.key) if Account.sent != "" else PackedStringArray()
	if server == "" or not Account.is_on or _lists.request(server + "/lists/" + path, headers) != OK:
		_tell_list.call_deferred(path, {})


## That player has a rude name.
func report(id: String) -> void:
	if server != "" and Account.sent != "":
		_reports.cancel_request()
		_reports.request(server + "/reports", _headers(Account.key), HTTPClient.METHOD_POST, JSON.stringify({"id": id}))


## Your friends and your code, and who asks you.
func look_for_friends() -> void:
	_ask_friends(HTTPClient.METHOD_GET)


func add_friend(code: String) -> void:
	_ask_friends(HTTPClient.METHOD_POST, {"code": code})


## Somebody who is in the same village: that needs no code.
func ask_in_village(id: String) -> void:
	_ask_friends(HTTPClient.METHOD_POST, {"id": id})


func answer_friend(id: String, is_yes: bool) -> void:
	_ask_friends(HTTPClient.METHOD_PUT, {"id": id, "yes": is_yes})


func remove_friend(id: String) -> void:
	_ask_friends(HTTPClient.METHOD_DELETE, {"id": id})


## A petal for a friend, or for Friends.ALL of them. It costs nothing, once a day.
func give_petal(id: String) -> void:
	_ask_friends(HTTPClient.METHOD_POST, {"id": id}, "/me/gifts")


func _ask_friends(method: HTTPClient.Method, body: Dictionary = {}, path: String = "/me/friends") -> void:
	_friends.cancel_request()
	_friends_key = Account.key
	_friends_at = Time.get_ticks_msec() / 1000.0
	if server == "" or not Account.is_on or Account.sent == "" \
			or _friends.request(server + path, _headers(Account.key), method, JSON.stringify(body) if not body.is_empty() else "") != OK:
		befriended.emit.call_deferred("")


func _hear_friends(result: int, status: int, _headers_back: PackedStringArray, body: PackedByteArray) -> void:
	if _friends_key != Account.key:
		return
	var sent := _read(body) if result == HTTPRequest.RESULT_SUCCESS and status == 200 else {}
	if not sent.has("code"):
		befriended.emit("")
		return
	Friends.use(sent)
	var gifts: Variant = sent.get("gifts")
	var has_gift := gifts is Array and Mail.unpack(gifts)
	if Mail.show_questions(Friends.asking) or has_gift:
		won.emit()
	befriended.emit(str(sent.get("result", JUST_LOOKED)))


## Who was number one last week, once every week. Also without a name.
func look_for_winners() -> void:
	if server == "" or not Account.is_on or Winners.week == Ranks.closed_week() \
			or _winners.get_http_client_status() != HTTPClient.STATUS_DISCONNECTED:
		return
	_winners_week = Ranks.closed_week()
	_winners.request(server + "/winners")


func _hear_winners(result: int, status: int, _headers_back: PackedStringArray, body: PackedByteArray) -> void:
	var sent := _read(body) if result == HTTPRequest.RESULT_SUCCESS and status == 200 else {}
	if sent.get("winners") is Array:
		Winners.use(sent.winners, _winners_week)
		crowned.emit()


## An address for signing in with Google. It works for ten minutes.
func invite() -> void:
	Account.make_key()
	_google.cancel_request()
	_google_key = Account.key
	if server == "" or _google.request(server + "/google", _headers(Account.key), HTTPClient.METHOD_POST) != OK:
		invited.emit.call_deferred("", "")


## How the visit to Google went.
func ask_google() -> void:
	_google.cancel_request()
	_google_key = Account.key
	if server == "" or _google.request(server + "/google", _headers(Account.key)) != OK:
		signed_in.emit.call_deferred(&"waiting")


func _ask(about: Dictionary, method: HTTPClient.Method, path: String, body: Dictionary = {}) -> void:
	_is_busy = true
	_about = about
	if _request.request(server + path, _headers(about.key), method, JSON.stringify(body) if not body.is_empty() else "") != OK:
		_is_busy = false
		_settle(Result.LATER)


static func _headers(key: String) -> PackedStringArray:
	return PackedStringArray(["Authorization: Bearer " + key, "Content-Type: application/json"])


func _hear(result: int, status: int, _headers_back: PackedStringArray, body: PackedByteArray) -> void:
	_is_busy = false
	var is_mine: bool = _about.key == Account.key  # or else you have left meanwhile
	if result == HTTPRequest.RESULT_SUCCESS and status == 404 and _about.what in [SCORE, WHO] and is_mine:
		_has_looked = true
		Account.is_unknown()
		_settle(Result.LATER)
		return
	if _about.what == PRIZES and result == HTTPRequest.RESULT_SUCCESS and is_mine:
		_prizes_week = _about.week  # also when that didn't work: the next time the game starts
	elif result != HTTPRequest.RESULT_SUCCESS or status not in [200, 422]:
		_settle(Result.LATER)
		return
	match _about.what:
		LEAVE:
			Account.has_forgotten(_about.key)
		SCORE:
			Ranks.has_told(_about.score)  # also when it isn't a possible one: that never changes
		NAME when is_mine and status == 200:
			Account.confirm(_about.name)
			Account.use(_about.name, _read(body).get("google", false) == true)
		WHO when is_mine and status == 200:
			_has_looked = true
			Account.use(str(_read(body).get("name", "")), _read(body).get("google", false) == true)
		PRIZES when is_mine:
			var prizes: Variant = _read(body).get("prizes")
			if prizes is Array and Mail.bring(prizes):
				won.emit()
		NAME when is_mine:
			Account.refuse(_about.name)
			if Account.was_refused:
				_settle(Result.REFUSED)
				return
	sync()


func _hear_google(result: int, status: int, _headers_back: PackedStringArray, body: PackedByteArray) -> void:
	if _google_key != Account.key:
		return
	var sent := _read(body) if result == HTTPRequest.RESULT_SUCCESS and status == 200 else {}
	if sent.has("url"):
		invited.emit(str(sent.url), str(sent.get("word", "")))
		return
	if not sent.has("result"):
		invited.emit("", "")
		signed_in.emit(&"waiting")  # no answer; ask again
		return
	var how := StringName(str(sent.result))
	if how == &"done":
		Account.sign_in(str(sent.get("name", "")))
		_has_looked = true
		_prizes_week = 0
	elif how != &"waiting":
		Account.set_signing_in(false)
	signed_in.emit(how if how in SIGN_INS else &"failed")


static func _read(body: PackedByteArray) -> Dictionary:
	var sent: Variant = JSON.parse_string(body.get_string_from_utf8()) if not body.is_empty() else null
	return sent if sent is Dictionary else {}


func _hear_list(result: int, status: int, _headers_back: PackedStringArray, body: PackedByteArray) -> void:
	var list: Variant = JSON.parse_string(body.get_string_from_utf8()) if result == HTTPRequest.RESULT_SUCCESS and status == 200 else null
	_tell_list(_wanted, list if list is Dictionary and list.get("best") is Array else {})


func _tell_list(path: String, list: Dictionary) -> void:
	if path != _wanted:
		return
	if list.get("needs_name", false) and Account.sent != "" and Account.name == Account.sent:
		Account.must_rename()
	listed.emit(path, list)


## Always a little later, so whoever asked can listen first.
func _settle(result: Result) -> void:
	if result == Result.DONE and Account.sent != "" and Time.get_ticks_msec() / 1000.0 - _friends_at >= LOOKS_EVERY \
			and _friends.get_http_client_status() == HTTPClient.STATUS_DISCONNECTED:
		look_for_friends()
	settled.emit.call_deferred(result)
