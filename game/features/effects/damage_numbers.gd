class_name DamageNumbers
extends Node2D
## Numbers that pop up where something is hurt, or green ones with a plus where the hero is healed. Drawn flat over the world, in the same pixels.

const DIGITS := preload("res://assets/art/effects/damage_numbers.png")
const ORDER := "1234567890"  # how they stand in the picture
const DIGIT := Vector2(8.0, 10.0)
const STEP := 7.0  # pixels to the next digit: their outlines overlap
const SECONDS := 0.7
const FADE_IN := 0.12  # seconds
const FADE_OUT := 0.3
const RISE := 12.0  # pixels
const HEIGHT := 1.0  # metres above the feet
const HEALED_HEIGHT := 2.0  # clear of the hero's face
const HEALED := Color("9af06a")
const DOUBLED := Color("ffd23c")
const DOUBLED_SIZE := 2.0
const PLUS_EDGE := Color("180d1e")
const MOST := 40  # at once; the oldest makes room
const CALM := 10  # up to this many at once, every number shows
const CROWDED := 22  # from here on only the really big ones
const BIG := 1.25  # times the usual damage
const VERY_BIG := 2.0
const USUAL_FOLLOWS := 0.04  # how quickly the usual damage follows the last hits

var _camera: Camera3D
var _places: Array[Vector3] = []
var _texts: Array[String] = []
var _ages: Array[float] = []
var _heals: Array[bool] = []
var _doubles: Array[bool] = []
var _usual: float = 0.0  # damage of the last hits, about


func _init(camera: Camera3D) -> void:
	_camera = camera
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST


func add(place: Vector2, damage: int) -> void:
	_usual = lerpf(_usual, damage, USUAL_FOLLOWS) if _usual > 0.0 else float(damage)
	if is_worth_it(damage, _usual, _ages.size()):
		_add(place, damage, false)


## A lucky hit: bigger and golden.
func add_double(place: Vector2, damage: int) -> void:
	if _ages.size() < CROWDED:
		_add(place, damage, false, true)


## Whether a number shows. The more there are already, the bigger it has to be.
static func is_worth_it(damage: int, usual: float, at_once: int) -> bool:
	if at_once < CALM:
		return true
	return damage >= usual * (BIG if at_once < CROWDED else VERY_BIG)


func add_healing(place: Vector2, health: int) -> void:
	_add(place, health, true)


func _add(place: Vector2, amount: int, heals: bool, is_double: bool = false) -> void:
	if _ages.size() >= MOST:
		_remove_first()
	_places.append(Vector3(place.x, HEALED_HEIGHT if heals else HEIGHT, place.y))
	_texts.append(str(amount))
	_ages.append(0.0)
	_heals.append(heals)
	_doubles.append(is_double)


## How visible a number of this age is, 0 to 1.
static func strength(age: float) -> float:
	return clampf(minf(age / FADE_IN, (SECONDS - age) / FADE_OUT), 0.0, 1.0)


func _process(delta: float) -> void:
	if _ages.is_empty():
		return
	for i: int in _ages.size():
		_ages[i] += delta
	while not _ages.is_empty() and _ages[0] >= SECONDS:  # the oldest is always first
		_remove_first()
	queue_redraw()


func _draw() -> void:
	for i: int in _ages.size():
		var part := _ages[i] / SECONDS
		var up := RISE * (1.0 - (1.0 - part) * (1.0 - part))  # quick at first
		var see_through := Color(HEALED if _heals[i] else DOUBLED if _doubles[i] else Color.WHITE, strength(_ages[i]))
		var text := _texts[i]
		var size := DOUBLED_SIZE if _doubles[i] else 1.0
		var width := STEP * size * text.length()
		var corner := (_camera.unproject_position(_places[i]) - Vector2(width / 2.0, up + DIGIT.y * size)).round()
		if _heals[i]:
			_draw_plus(corner + Vector2(-6.0, 1.0), see_through)
		for number: int in text.length():
			var source := Rect2(Vector2(ORDER.find(text[number]) * DIGIT.x, 0.0), DIGIT)
			draw_texture_rect_region(DIGITS, Rect2(corner + Vector2(number * STEP * size, 0.0), DIGIT * size), source, see_through)


func _draw_plus(corner: Vector2, colour: Color) -> void:
	var edge := Color(PLUS_EDGE, colour.a)
	draw_rect(Rect2(corner + Vector2(2.0, 0.0), Vector2(3.0, 7.0)), edge)
	draw_rect(Rect2(corner + Vector2(0.0, 2.0), Vector2(7.0, 3.0)), edge)
	draw_rect(Rect2(corner + Vector2(3.0, 1.0), Vector2(1.0, 5.0)), colour)
	draw_rect(Rect2(corner + Vector2(1.0, 3.0), Vector2(5.0, 1.0)), colour)


func _remove_first() -> void:
	_places.pop_front()
	_texts.pop_front()
	_ages.pop_front()
	_heals.pop_front()
	_doubles.pop_front()
