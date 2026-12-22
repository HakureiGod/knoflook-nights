class_name TouchStick
extends Control
## A thumb stick that appears wherever you touch. The arrow keys work too, for testing at the PC.

const REACH := 90.0  # from the middle to the edge; about 8 mm on a phone
const DEAD_PART := 0.12  # of the reach: smaller moves are just a trembling thumb
const FULL_PART := 0.5  # from here on it's full speed
const KNOB_PART := 0.42  # the knob's size, compared to the ring
const HERO_ROOM := 60.0  # kept free round the hero, from their middle
const NO_FINGER := -1

const LINE := Color(1.0, 1.0, 1.0, 0.75)
const RING_FILL := Color(0.055, 0.106, 0.11, 0.25)
const KNOB_FILL := Color(1.0, 1.0, 1.0, 0.35)

## Where the hero's middle is on the screen.
var hero_at := Vector2.ZERO
## The size of one game pixel, so the stick is drawn in the same pixels as the world.
var pixel: float = 3.0:
	set(value):
		if not is_equal_approx(value, pixel) or _ring == null:
			pixel = value
			_ring = _disc(REACH, RING_FILL)
			_knob = _disc(REACH * KNOB_PART, KNOB_FILL)

var _finger: int = NO_FINGER
var _middle := Vector2.ZERO
var _thumb := Vector2.ZERO
var _ring: ImageTexture
var _knob: ImageTexture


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
	queue_redraw()


## Past the edge the whole stick comes along, so turning round never takes a long way back.
func drag(to: Vector2) -> void:
	_thumb = to
	var away := _thumb - _middle
	if away.length() > REACH:
		_middle = _thumb - away.normalized() * REACH
	queue_redraw()


func release() -> void:
	_finger = NO_FINGER
	queue_redraw()


## Which way to walk; its length is the speed, 0 to 1.
func direction() -> Vector2:
	if not is_held():
		return Input.get_vector("ui_left", "ui_right", "ui_up", "ui_down")
	var push := (_thumb - _middle) / REACH
	var strength := clampf(inverse_lerp(DEAD_PART, FULL_PART, push.length()), 0.0, 1.0)
	return push.normalized() * strength


## Where the stick is drawn: under the thumb, or beside the hero when that would cover them.
func shown_middle() -> Vector2:
	var away := _middle - hero_at
	var room := REACH + HERO_ROOM
	if away.length() >= room:
		return _middle
	# Straight on the hero: downwards, where the thumb comes from.
	return hero_at + (Vector2.DOWN if away.length() < 1.0 else away.normalized()) * room


func _draw() -> void:
	if not is_held() or _ring == null:
		return
	var middle := shown_middle()
	_draw_disc(_ring, middle)
	_draw_disc(_knob, middle + _thumb - _middle)


func _draw_disc(disc: Texture2D, middle: Vector2) -> void:
	var disc_size := disc.get_size() * pixel
	draw_texture_rect(disc, Rect2(((middle - disc_size / 2.0) / pixel).round() * pixel, disc_size), false)


## A see-through disc with a line of one game pixel round it.
func _disc(radius: float, fill: Color) -> ImageTexture:
	var pixels := maxi(3, roundi(radius / pixel))
	var image := Image.create_empty(pixels * 2 + 1, pixels * 2 + 1, false, Image.FORMAT_RGBA8)
	for y: int in image.get_height():
		for x: int in image.get_width():
			var distance := Vector2(x - pixels, y - pixels).length()
			if distance < pixels - 0.5:
				image.set_pixel(x, y, fill)
			elif distance < pixels + 0.5:
				image.set_pixel(x, y, LINE)
	return ImageTexture.create_from_image(image)
