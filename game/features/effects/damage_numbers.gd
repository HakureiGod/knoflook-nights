class_name DamageNumbers
extends Node2D
## Numbers that pop up where something is hurt. Drawn flat over the world, in the same pixels.

const DIGITS := preload("res://assets/art/effects/damage_numbers.png")
const ORDER := "1234567890"  # how they stand in the picture
const DIGIT := Vector2(8.0, 10.0)
const STEP := 7.0  # pixels to the next digit: their outlines overlap
const SECONDS := 0.7
const FADE_IN := 0.12  # seconds
const FADE_OUT := 0.3
const RISE := 12.0  # pixels
const HEIGHT := 1.0  # metres above the feet
const MOST := 40  # at once; the oldest makes room

var _camera: Camera3D
var _places: Array[Vector3] = []
var _texts: Array[String] = []
var _ages: Array[float] = []


func _init(camera: Camera3D) -> void:
	_camera = camera
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST


func add(place: Vector2, damage: int) -> void:
	if _ages.size() >= MOST:
		_remove_first()
	_places.append(Vector3(place.x, HEIGHT, place.y))
	_texts.append(str(damage))
	_ages.append(0.0)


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
		var see_through := Color(1.0, 1.0, 1.0, strength(_ages[i]))
		var text := _texts[i]
		var width := STEP * text.length()
		var corner := (_camera.unproject_position(_places[i]) - Vector2(width / 2.0, up + DIGIT.y)).round()
		for number: int in text.length():
			var source := Rect2(Vector2(ORDER.find(text[number]) * DIGIT.x, 0.0), DIGIT)
			draw_texture_rect_region(DIGITS, Rect2(corner + Vector2(number * STEP, 0.0), DIGIT), source, see_through)


func _remove_first() -> void:
	_places.pop_front()
	_texts.pop_front()
	_ages.pop_front()
