class_name GroundPicture
extends RefCounted
## Paints a place's ground into one picture from the tiles of Knoflook Idle: grass, dirt paths with ragged
## edges, and bridges. Under the ground are two strips for the sides: a bank and a bridge's edge.

const TILE := 16
const HALF := 8
const BANK_HEIGHT := 8  # how far the water lies below the ground, in pixels
const EDGE_HEIGHT := 3

const ART := "res://assets/art/ground/"
## How far the grass hangs over a bank, across its 16 pixels.
const GRASS_OVER_BANK: Array[int] = [2, 2, 1, 2, 2, 2, 1, 1, 2, 2, 2, 2, 1, 2, 2, 1]
const UNDER_GRASS: Array[Color] = [Color("23674e"), Color("24523b"), Color("24523b")]

const PLANK := Color("9a6a38")
const PLANK_LIGHT := Color("aa7a44")
const PLANK_GAP := Color("5a3a1a")
const PLANK_EDGE := Color("4a3016")

var image: Image

var _map: GroundMap
var _size: Vector2
var _dirt := _art("dirt")
var _corners := _art("dirt_corners")
var _grass := _art("grass")


func _init(map: GroundMap) -> void:
	_map = map
	var width := map.columns * TILE
	var height := map.rows * TILE
	image = Image.create_empty(width, height + BANK_HEIGHT + EDGE_HEIGHT, false, Image.FORMAT_RGBA8)
	_size = Vector2(image.get_size())
	for row: int in map.rows:
		for column: int in map.columns:
			var at := Vector2i(column, row) * TILE
			match map.ground_at(column, row):
				GroundMap.PLANKS:
					_paint_planks(at)
				GroundMap.DIRT:
					_paint_dirt(column, row)
				_:
					image.blit_rect(_grass, Rect2i(0, 0, TILE, TILE), at)
	_paint_sides(height)


## The part of the picture (0 to 1) for a square of the map.
func square(column: int, row: int) -> Rect2:
	return Rect2(Vector2(column, row) * TILE / _size, Vector2(TILE, TILE) / _size)


func bank() -> Rect2:
	return Rect2(0.0, _map.rows * TILE / _size.y, TILE / _size.x, BANK_HEIGHT / _size.y)


func bridge_edge() -> Rect2:
	return Rect2(0.0, (_map.rows * TILE + BANK_HEIGHT) / _size.y, TILE / _size.x, EDGE_HEIGHT / _size.y)


## A path square in four quarters. Each looks at its neighbours: an edge, an inside corner or the middle.
func _paint_dirt(column: int, row: int) -> void:
	for down: int in 2:
		for right: int in 2:
			var side := _is_path(column + right * 2 - 1, row)
			var above := _is_path(column, row + down * 2 - 1)
			var across := _is_path(column + right * 2 - 1, row + down * 2 - 1)
			var quarter := Vector2i(right, down) * HALF
			var from := _dirt
			var tile := Vector2i(1 if side else right * 2, 1 if above else down * 2)
			if side and above and not across:
				from = _corners
				tile = Vector2i([[0, 3], [1, 2]][right][down], 0)
			# The tiles lie 17 pixels apart: 16 and a gap of 1.
			image.blit_rect(from, Rect2i(tile * (TILE + 1) + quarter, Vector2i(HALF, HALF)),
				Vector2i(column, row) * TILE + quarter)


## Paths run on under bridges and off the map, so they don't end in a ragged edge there.
func _is_path(column: int, row: int) -> bool:
	if not _map.is_inside(column, row):
		return true
	return _map.ground_at(column, row) in [GroundMap.DIRT, GroundMap.PLANKS]


func _paint_planks(at: Vector2i) -> void:
	for x: int in TILE:
		var color := PLANK
		if x % 8 == 7:
			color = PLANK_GAP
		elif (at.x + x) / 8 % 3 == 0:
			color = PLANK_LIGHT
		image.fill_rect(Rect2i(at.x + x, at.y, 1, TILE), color)


func _paint_sides(top: int) -> void:
	image.blit_rect(_art("bank"), Rect2i(0, 0, TILE, BANK_HEIGHT), Vector2i(0, top))
	for x: int in TILE:
		var hanging := GRASS_OVER_BANK[x]
		image.blit_rect(_grass, Rect2i(x, 0, 1, hanging), Vector2i(x, top))
		image.set_pixel(x, top + hanging, UNDER_GRASS[x % 3])
	image.fill_rect(Rect2i(0, top + BANK_HEIGHT, TILE, EDGE_HEIGHT), PLANK_EDGE)


func _art(file: String) -> Image:
	var art := (load(ART + file + ".png") as Texture2D).get_image()
	art.convert(Image.FORMAT_RGBA8)
	return art
