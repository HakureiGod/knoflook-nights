class_name Online
extends Node
## Talks to the server, one question at a time. Without internet nothing happens, and it tries again later.

signal settled(result: Result)  ## there is nothing left to tell, or no way to tell it now

enum Result {DONE, REFUSED, LATER}

const SERVER := "application/config/server"  # the address, in the project settings
const TIMEOUT := 8.0  # seconds

var server: String = ProjectSettings.get_setting(SERVER, "")

var _request := HTTPRequest.new()
var _is_busy: bool = false
var _about: Array = []  # the question that is on its way: method, key and name


func _init() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_request.timeout = TIMEOUT
	_request.request_completed.connect(_hear)
	add_child(_request)


## Tells the server what it doesn't know yet.
func sync() -> void:
	if _is_busy or not Account.is_on or not is_inside_tree():
		return
	if not Account.has_news():
		_settle(Result.DONE)
	elif server == "":
		_settle(Result.LATER)
	elif not Account.gone.is_empty():
		_ask(HTTPClient.METHOD_DELETE, Account.gone[0])
	else:
		_ask(HTTPClient.METHOD_PUT, Account.key, Account.name)


func _ask(method: HTTPClient.Method, key: String, name_to_tell: String = "") -> void:
	var body := "" if name_to_tell == "" else JSON.stringify({"name": name_to_tell})
	var headers := PackedStringArray(["Authorization: Bearer " + key, "Content-Type: application/json"])
	_is_busy = true
	_about = [method, key, name_to_tell]
	if _request.request(server + "/me", headers, method, body) != OK:
		_is_busy = false
		_settle(Result.LATER)


func _hear(result: int, status: int, _headers: PackedStringArray, _body: PackedByteArray) -> void:
	_is_busy = false
	if result != HTTPRequest.RESULT_SUCCESS or status not in [200, 422]:
		_settle(Result.LATER)
		return
	if _about[0] == HTTPClient.METHOD_DELETE:
		Account.has_forgotten(_about[1])
	elif _about[1] == Account.key:  # or else you have left meanwhile
		if status == 422:
			Account.refuse(_about[2])
			if Account.was_refused:
				_settle(Result.REFUSED)
				return
		else:
			Account.confirm(_about[2])
	sync()


## Always a little later, so whoever asked can listen first.
func _settle(result: Result) -> void:
	settled.emit.call_deferred(result)
