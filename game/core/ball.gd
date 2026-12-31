class_name Ball
extends RefCounted
## The ball in the village. Every phone works out by itself how it rolls after a kick, always in the same small steps, so
## it lies in the same place for everybody.

signal scored  ## in the goal
signal bounced

const RADIUS := 0.3  # metres
const TICK := 1.0 / 60.0
const SLOWS := 1.25  # how quickly
const STANDS := 0.2  # metres a second; slower than that it lies still
const FALLS := 14.0  # metres a second, every second
const KEEPS := 0.62  # of its speed after hitting something
const HOPS := 0.55  # of its height
const RISE := 3.4  # metres a second, with a kick
const LONELY := 60.0  # seconds after a kick: then it's in its own place again
const GOAL := &"goal"
const GOAL_HEIGHT := 1.5  # metres

var home := Vector2.INF
var place := Vector2.INF
var speed := Vector2.ZERO  ## metres a second
var height: float = 0.0
var rolled: float = 0.0  ## metres, since it was made
var kicker: int = -1  ## a number in the village; 0: you, on your own

var _map: WorldMap
var _goal := Rect2()
var _rise: float = 0.0
var _since: float = 0.0  # the last kick
var _left: float = 0.0  # of the time, less than a step


func _init(map: WorldMap, new_home: Vector2) -> void:
	_map = map
	home = new_home
	place = home
	for one: WorldMap.Built in map.built:
		if one.picture == GOAL:
			_goal = Rect2(one.area)


func kick(from: Vector2, new_speed: Vector2, who: int) -> void:
	place = from
	speed = new_speed
	height = 0.0
	_rise = RISE * clampf(new_speed.length() / 7.0, 0.0, 1.0)
	_since = 0.0
	_left = 0.0
	kicker = who


func go_home() -> void:
	place = home
	speed = Vector2.ZERO
	height = 0.0
	_rise = 0.0


func tick(delta: float) -> void:
	_left += delta
	while _left >= TICK:
		_left -= TICK
		_step()


func is_rolling() -> bool:
	return speed != Vector2.ZERO


func _step() -> void:
	_since += TICK
	if _since >= LONELY and place != home:
		go_home()
	if height > 0.0 or _rise > 0.0:
		height += _rise * TICK
		_rise -= FALLS * TICK
		if height <= 0.0:
			height = 0.0
			_rise = -_rise * HOPS if _rise < -1.5 else 0.0
	if speed == Vector2.ZERO:
		return
	if _roll(Vector2(speed.x, 0.0)):
		speed.x *= -KEEPS
	if _is_in_goal(place + Vector2(0.0, speed.y * TICK - RADIUS)):
		go_home()
		scored.emit()
		return
	if _roll(Vector2(0.0, speed.y)):
		speed.y *= -KEEPS
	speed *= 1.0 - SLOWS * TICK
	if speed.length() < STANDS:
		speed = Vector2.ZERO


## Returns whether something was in the way.
func _roll(way: Vector2) -> bool:
	if way == Vector2.ZERO:
		return false
	if not _map.can_walk(place + way * TICK + way.normalized() * RADIUS) and _map.can_walk(place):
		bounced.emit()
		return true
	place += way * TICK
	rolled += way.length() * TICK
	return false


## Only from the front.
func _is_in_goal(spot: Vector2) -> bool:
	return speed.y < 0.0 and height < GOAL_HEIGHT and _goal.has_point(spot) and place.y >= _goal.end.y
