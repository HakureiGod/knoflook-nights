class_name Online
extends Node
## Talks to the server, one question at a time. Without internet nothing happens, and it tries again later.

signal settled(result: Result)  ## there is nothing left to tell, or no way to tell it now
signal listed(path: String, list: Dictionary)  ## of all players; {} when it couldn't come

const LEAVE := &"leave"
const NAME := &"name"
const SCORE := &"score"

enum Result {DONE, REFUSED, LATER}

const SERVER := "application/config/server"  # the address, in the project settings
const TIMEOUT := 8.0  # seconds

var server: String = ProjectSettings.get_setting(SERVER, "")

var _request := HTTPRequest.new()
var _is_busy: bool = false
var _about: Dictionary = {}  # the question that is on its way: what, key, and the name or the score
var _lists := HTTPRequest.new()  # so looking doesn't wait for telling
var _wanted: String = ""  # the list that is on its way
var _reports := HTTPRequest.new()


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


## Tells the server what it doesn't know yet.
func sync() -> void:
	if _is_busy or not Account.is_on or not is_inside_tree():
		return
	if not Account.has_news():
		_settle(Result.DONE)
	elif server == "":
		_settle(Result.LATER)
	elif not Account.gone.is_empty():
		_ask({"what": LEAVE, "key": Account.gone[0]}, HTTPClient.METHOD_DELETE, "/me")
	elif Account.name != Account.sent:
		_ask({"what": NAME, "key": Account.key, "name": Account.name}, HTTPClient.METHOD_PUT, "/me", {"name": Account.name})
	else:
		var score := Ranks.next()
		_ask({"what": SCORE, "key": Account.key, "score": score}, HTTPClient.METHOD_PUT, "/me/scores", score)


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


func _ask(about: Dictionary, method: HTTPClient.Method, path: String, body: Dictionary = {}) -> void:
	_is_busy = true
	_about = about
	if _request.request(server + path, _headers(about.key), method, JSON.stringify(body) if not body.is_empty() else "") != OK:
		_is_busy = false
		_settle(Result.LATER)


static func _headers(key: String) -> PackedStringArray:
	return PackedStringArray(["Authorization: Bearer " + key, "Content-Type: application/json"])


func _hear(result: int, status: int, _headers_back: PackedStringArray, _body: PackedByteArray) -> void:
	_is_busy = false
	var is_mine: bool = _about.key == Account.key  # or else you have left meanwhile
	if result == HTTPRequest.RESULT_SUCCESS and status == 404 and _about.what == SCORE and is_mine:
		Account.is_unknown()
		_settle(Result.LATER)
		return
	if result != HTTPRequest.RESULT_SUCCESS or status not in [200, 422]:
		_settle(Result.LATER)
		return
	match _about.what:
		LEAVE:
			Account.has_forgotten(_about.key)
		SCORE:
			Ranks.has_told(_about.score)  # also when it isn't a possible one: that never changes
		NAME when is_mine and status == 200:
			Account.confirm(_about.name)
		NAME when is_mine:
			Account.refuse(_about.name)
			if Account.was_refused:
				_settle(Result.REFUSED)
				return
	sync()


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
	settled.emit.call_deferred(result)
