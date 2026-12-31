class_name VillageLine
extends Node
## The line to the other players in the village: it tells where you walk and what you show, and hears the same from them.
## Nobody can write anything. When the line breaks it tries again by itself. The server's side is server/src/village.js.

signal changed  ## the state, or how many are here
signal came(guest: Guest)
signal went(number: int)
signal burned(number: int, heat: float)  ## somebody threw a log on the fire; 0: nobody did, but it is this hot
signal kicked(number: int, from: Vector2, speed: Vector2, ago: float)  ## the ball; ago: seconds
signal showed(number: int, emote: int)

enum State {
	OFF,
	COMING,  ## it tries, or waits a moment to try again
	HERE,
	ELSEWHERE,  ## you went there with another phone
}

const WORDS := "knoflook"
const TELLS_EVERY := 0.25  # seconds, while you walk
const NEARLY := 0.05  # metres; less isn't walking
const PING_EVERY := 25.0
const ANSWERS_IN := 10.0  # or else the line is broken
const SILENT := 60.0  # without even an answer to a ping
const TRIES: Array[float] = [2.0, 5.0, 15.0, 30.0, 60.0]  # seconds until the next one
const DOZES_AFTER := 300.0  # who stands still so long makes room, until they move again
const FURTHEST := 40.0  # metres
const FASTEST := 12.0  # metres a second, of the ball
const TWICE := 4001  # what the server says when another phone took over

class Guest:
	var number: int
	var id: String
	var name: String
	var look: String  ## with a hat and a colour, see Wardrobe.key_of
	var medal: int
	var place: Vector2

var state: State = State.OFF
var is_dozing: bool = false
var guests: Dictionary[int, Guest] = {}  ## the others

var you: int = 0  ## your number in this village
var look: String  ## what you wear, for the others

var _server: String
var _line: WebSocketPeer
var _place := Vector2.ZERO
var _told := Vector2.INF
var _tell_left: float = 0.0
var _ping_left: float = 0.0
var _silence: float = 0.0
var _wait: float = 0.0  # until the next try
var _tries: int = 0
var _still: float = 0.0


func _init() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS


## Come to the village. It needs a name that the server knows.
func begin(server: String, new_look: String) -> void:
	stop()
	if server == "" or Account.sent == "" or not Account.is_on:
		return
	_server = server
	look = new_look
	_tries = 0
	_still = 0.0
	is_dozing = false
	_call()


func stop() -> void:
	_hang_up()
	_become(State.OFF)


## Where you are now; call it once a frame.
func walk(place: Vector2, delta: float) -> void:
	_still = 0.0 if not place.is_equal_approx(_place) else _still + delta
	_place = place
	if is_dozing and _still == 0.0:
		_wake()
	elif state == State.HERE and _still >= DOZES_AFTER:
		is_dozing = true
		_hang_up()
		_become(State.COMING)
	_tell_left = maxf(0.0, _tell_left - delta)
	if state == State.HERE and _tell_left <= 0.0 and _told.distance_to(_place) > NEARLY:
		_tell_place()


func show_emote(emote: int) -> void:
	_still = 0.0
	if is_dozing:
		_wake()
	elif state == State.HERE:
		_say([1, emote])


## Everybody hears of it, you too.
func kick(from: Vector2, speed: Vector2) -> void:
	if state == State.HERE:
		_say([3, snappedf(from.x, 0.01), snappedf(from.y, 0.01), snappedf(speed.x, 0.01), snappedf(speed.y, 0.01)])


## A log on the fire. Everybody hears of it, you too.
func throw_log() -> void:
	_still = 0.0
	if is_dozing:
		_wake()
	elif state == State.HERE:
		_say([2])


func _wake() -> void:
	is_dozing = false
	_tries = 0
	_call()


func _process(delta: float) -> void:
	if state in [State.OFF, State.ELSEWHERE] or is_dozing:
		return
	if _line == null:
		_wait -= delta
		if _wait <= 0.0:
			_call()
		return
	_line.poll()
	_silence += delta
	match _line.get_ready_state():
		WebSocketPeer.STATE_OPEN:
			while _line != null and _line.get_available_packet_count() > 0:
				_silence = 0.0
				_hear(_line.get_packet().get_string_from_utf8())
			_ping_left -= delta
			if _ping_left <= 0.0 and _line != null:
				_ping_left = PING_EVERY
				_line.send_text("ping")
			if _silence > (SILENT if state == State.HERE else ANSWERS_IN):
				_lose()
		WebSocketPeer.STATE_CLOSED:
			if _line.get_close_code() == TWICE:
				_hang_up()
				_become(State.ELSEWHERE)
			else:
				_lose()
		_:
			if _silence > ANSWERS_IN:
				_lose()


func _call() -> void:
	_hang_up()
	_silence = 0.0
	_ping_left = PING_EVERY
	_line = WebSocketPeer.new()
	_line.supported_protocols = PackedStringArray([WORDS, "key." + Account.key])  # a browser can't send it another way
	if _line.connect_to_url(_server.replace("http", "ws") + "/village?look=" + look) != OK:
		_lose()
		return
	_become(State.COMING)


func _lose() -> void:
	_hang_up()
	_wait = TRIES[mini(_tries, TRIES.size() - 1)] * randf_range(0.8, 1.2)  # not everybody at once
	_tries += 1
	_become(State.COMING)


func _hang_up() -> void:
	if _line != null:
		_line.close()
		_line.poll()  # so the goodbye goes out
		_line = null
	_told = Vector2.INF
	for number: int in guests.keys():
		_say_goodbye(number)


func _become(now: State) -> void:
	state = now
	changed.emit()


## Whether it takes long: no internet, or the server has done enough for today.
func is_asleep() -> bool:
	return state == State.COMING and not is_dozing and _tries >= 2


func _hear(text: String) -> void:
	var said: Variant = JSON.parse_string(text) if text != "pong" else null
	if said is Dictionary:
		if said.get("all") is Array:
			_tries = 0
			you = int(said.get("you", 0))
			burned.emit(0, float(said.get("fire", 0.0)))
			var ball: Variant = said.get("ball")
			if ball is Array and ball.size() == 5 and ball.all(func(one: Variant) -> bool: return one is float):
				kicked.emit(-1, _near(ball[0], ball[1]), _limited(ball[2], ball[3]), ball[4] / 1000.0)
			for one: Variant in said.all:
				_welcome(one)
			_become(State.HERE)
			_tell_place()
		elif said.has("in"):
			_welcome(said["in"])
			changed.emit()
		elif said.has("out"):
			_say_goodbye(int(said.out))
			changed.emit()
	elif said is Array and said.size() >= 3 and said.all(func(one: Variant) -> bool: return one is float):
		if said[0] == 2.0:
			burned.emit(int(said[1]), said[2])
			return
		if said[0] == 3.0:
			if said.size() == 6:
				kicked.emit(int(said[1]), _near(said[2], said[3]), _limited(said[4], said[5]), 0.0)
			return
		var guest: Guest = guests.get(int(said[1]))
		if guest == null:
			return
		if said[0] == 0.0 and said.size() == 4:
			guest.place = _near(said[2], said[3])
		elif said[0] == 1.0:
			showed.emit(guest.number, int(said[2]))


func _welcome(sent: Variant) -> void:
	if not sent is Dictionary or not sent.get("n") is float or not sent.get("x") is float or not sent.get("y") is float:
		return
	var guest := Guest.new()
	guest.number = int(sent.n)
	guest.id = str(sent.get("id", ""))
	guest.name = str(sent.get("name", ""))
	guest.look = str(sent.get("look", ""))
	guest.medal = clampi(int(sent.get("medal", 0)), 0, 3)
	guest.place = _near(sent.x, sent.y)
	_say_goodbye(guest.number)
	guests[guest.number] = guest
	came.emit(guest)


func _say_goodbye(number: int) -> void:
	if guests.erase(number):
		went.emit(number)


static func _near(x: float, y: float) -> Vector2:
	return Vector2(x, y).clampf(-FURTHEST, FURTHEST)


static func _limited(x: float, y: float) -> Vector2:
	return Vector2(x, y).limit_length(FASTEST)


func _tell_place() -> void:
	_told = _place
	_tell_left = TELLS_EVERY
	_say([0, snappedf(_place.x, 0.01), snappedf(_place.y, 0.01)])


func _say(what: Array) -> void:
	if _line == null:
		return
	_line.send_text(JSON.stringify(what))
