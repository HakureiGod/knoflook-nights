class_name Steering
extends Control
## Drag anywhere to walk that way. Nothing is drawn, so nothing covers the game.
## The arrow keys work too, for testing at the PC.

const REACH := 90.0  # how far a drag counts; about 8 mm on a phone
const DEAD_PART := 0.12  # of the reach: smaller moves are just a trembling thumb
const FULL_PART := 0.5  # from here on it's full speed
const NO_FINGER := -1

var _finger: int = NO_FINGER
var _middle := Vector2.ZERO
var _thumb := Vector2.ZERO


func _notification(what: int) -> void:
	# A call or another app: the phone never tells us that the finger was lifted.
	if what in [NOTIFICATION_APPLICATION_FOCUS_OUT, NOTIFICATION_APPLICATION_PAUSED, NOTIFICATION_WM_WINDOW_FOCUS_OUT]:
		release()


func _unhandled_input(event: InputEvent) -> void:
	var touch := event as InputEventScreenTouch
	if touch != null:
		if touch.pressed and not is_held():
			press(touch.index, touch.position)
		elif not touch.pressed and touch.index == _finger:
			release()
	var moved := event as InputEventScreenDrag
	if moved != null and moved.index == _finger:
		drag(moved.position)


func is_held() -> bool:
	return _finger != NO_FINGER


func press(finger: int, at: Vector2) -> void:
	_finger = finger
	_middle = at
	_thumb = at


## Past the reach the middle comes along, so turning round never takes a long way back.
func drag(to: Vector2) -> void:
	_thumb = to
	var away := _thumb - _middle
	if away.length() > REACH:
		_middle = _thumb - away.normalized() * REACH


func release() -> void:
	_finger = NO_FINGER


## Which way to walk; its length is the speed, 0 to 1.
func direction() -> Vector2:
	if not is_held():
		return Input.get_vector("ui_left", "ui_right", "ui_up", "ui_down")
	var push := (_thumb - _middle) / REACH
	var strength := clampf(inverse_lerp(DEAD_PART, FULL_PART, push.length()), 0.0, 1.0)
	return push.normalized() * strength
