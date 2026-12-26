class_name Explored
extends RefCounted
## What the hero knows of this night's world: a drawing of it, one pixel for every square, that fills up wherever they have
## been near. What they haven't seen is see-through; the fog lies there (map_sheet.gdshader).

const SIZE := 300  # squares on each side: the whole world, and enough round it for the small map
const SIGHT := 13.0  # metres
const FIRST_SIGHT := 18.0  # from the fire, so there is something to go to at once
const RAGGED := 3.0  # metres at the end of what you see that are half in the fog
const SQUARES_AT_ONCE := 60  # to draw per frame
const TREES := "owmyed"
const PIECES := [0, 8, 2, 10, 12, 4, 14, 6, 3, 11, 1, 9, 15, 7, 13, 5]  # of a 4 by 4 pattern, which come first
const COLOURS := {
	&"": {".": Color("33704f"), ":": Color("9a7750"), "~": Color("2f69ad"), ",": Color("4a90a0"), "=": Color("c0935a"),
		"^": Color("17382f"), "#": Color("202028"), "tree": Color("1f5040")},
	&"mine": {".": Color("6b5870"), "#": Color("2a2336"), "tree": Color("6b5870")},
	&"marsh": {".": Color("55663f"), ":": Color("8a7058"), "~": Color("23506e"), ",": Color("3f7f80"), "=": Color("b08a5a"),
		"^": Color("23382c"), "#": Color("202028"), "tree": Color("384829")},
}

var picture := Image.create_empty(SIZE, SIZE, false, Image.FORMAT_RGBA8)
var version: int = 0  ## goes up when the picture has changed

var _map: WorldMap
var _corner: Vector2i  # the square of the first pixel
var _seen := PackedByteArray()
var _to_draw: Array[Vector2i] = []  # squares, the nearest last
var _here := Vector2i(1 << 30, 0)
var _colours: Dictionary


func _init(map: WorldMap) -> void:
	_map = map
	_corner = map.start - Vector2i(SIZE, SIZE) / 2
	_seen.resize(SIZE * SIZE)
	_colours = COLOURS[&"mine"] if map.is_underground() else COLOURS.get(map.look, COLOURS[&""])
	look(Vector2(map.start) + Vector2(0.5, 0.5), FIRST_SIGHT)


## Where this place is in the picture.
func pixel_of(place: Vector2) -> Vector2:
	return place - Vector2(_corner)


func middle() -> Vector2:
	return Vector2(_map.start) + Vector2(0.5, 0.5)


func sees(place: Vector2) -> bool:
	var pixel := Vector2i(pixel_of(place).floor())
	return Rect2i(0, 0, SIZE, SIZE).has_point(pixel) and _seen[pixel.y * SIZE + pixel.x] == 1


## Call it as often as you like; it only does something after a step.
func look(hero: Vector2, sight: float = SIGHT) -> void:
	var square := Vector2i(hero.floor())
	if square == _here:
		return
	_here = square
	var middle := square - _corner
	var reach := ceili(sight)
	var news: Array[Vector2i] = []
	for y: int in range(maxi(0, middle.y - reach), mini(SIZE, middle.y + reach + 1)):
		for x: int in range(maxi(0, middle.x - reach), mini(SIZE, middle.x + reach + 1)):
			if _seen[y * SIZE + x] == 1:
				continue
			var into := sight - Vector2(x - middle.x, y - middle.y).length()
			if into <= 0.0 or into / RAGGED * PIECES.size() < PIECES[(y % 4) * 4 + x % 4]:
				continue
			_seen[y * SIZE + x] = 1
			news.append(Vector2i(x, y))
	if news.is_empty():
		return
	news.sort_custom(func(one: Vector2i, other: Vector2i) -> bool:
		return one.distance_squared_to(middle) > other.distance_squared_to(middle))
	_to_draw = news + _to_draw


func is_done() -> bool:
	return _to_draw.is_empty()


## Draws a few more squares of what was seen. Call it every frame, but not while the hero is in a dungeon.
func work() -> void:
	if _to_draw.is_empty():
		return
	if _map.prepare(Rect2(Vector2(_to_draw[-1] + _corner), Vector2.ZERO)):
		return
	for turn: int in mini(SQUARES_AT_ONCE, _to_draw.size()):
		var pixel := _to_draw[-1]
		_to_draw.pop_back()
		picture.set_pixelv(pixel, _colour(pixel + _corner))
	version += 1


func _colour(square: Vector2i) -> Color:
	var ground := _map.ground_at(square.x, square.y)
	if ground == GroundMap.GRASS:
		var thing := _map.thing_at(square.x, square.y)
		if thing != "" and thing in TREES:
			return _colours.tree
	return _colours.get(ground, _colours["."])
