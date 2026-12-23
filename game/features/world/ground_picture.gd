class_name GroundPicture
extends RefCounted
## Paints one block of ground into one picture from the tiles of Knoflook Idle: grass, dirt paths with ragged
## edges, and bridges. Under the ground are two strips for the sides: a bank and a bridge's edge.

const TILE := 16
const HALF := 8
const BANK_HEIGHT := 8  # how far the water lies below the ground, in pixels
const EDGE_HEIGHT := 3
const SIDES := EndlessMap.BLOCK * TILE  # where the pictures of the sides begin

const ART := "res://assets/art/ground/"
## How far the grass hangs over a bank, across its 16 pixels.
const GRASS_OVER_BANK: Array[int] = [2, 2, 1, 2, 2, 2, 1, 1, 2, 2, 2, 2, 1, 2, 2, 1]
const UNDER_GRASS: Array[Color] = [Color("23674e"), Color("24523b"), Color("24523b")]

const PLANK := Color("9a6a38")
const PLANK_LIGHT := Color("aa7a44")
const PLANK_GAP := Color("5a3a1a")
const PLANK_EDGE := Color("4a3016")

static var _dirt := _art("dirt")
static var _corners := _art("dirt_corners")
static var _grass := _art("grass")
static var _meadow := _make_meadow()  # a whole block of grass with the sides under it, to begin with

var image: Image

var _map: GroundMap
var _area: Rect2i
var _size: Vector2


## area: the squares to paint, at most a block.
func _init(map: GroundMap, area: Rect2i) -> void:
	_map = map
	_area = area
	image = _meadow.duplicate()
	_size = Vector2(image.get_size())
	for row: int in range(area.position.y, area.end.y):
		for column: int in range(area.position.x, area.end.x):
			if not map.is_path(column, row):
				continue
			if map.is_wet(column, row):
				_paint_planks((Vector2i(column, row) - area.position) * TILE, map.bridge_runs_down(column, row))
			else:
				_paint_dirt(column, row)


## The part of the picture (0 to 1) for some squares beside each other. A hair smaller, so the next square
## never shines through at the edge.
func squares(column: int, row: int, many: int) -> Rect2:
	var part := Rect2(Vector2(Vector2i(column, row) - _area.position) * TILE, Vector2(many, 1) * TILE).grow(-0.01)
	return Rect2(part.position / _size, part.size / _size)


func bank() -> Rect2:
	return Rect2(0.0, SIDES / _size.y, TILE / _size.x, BANK_HEIGHT / _size.y)


func bridge_edge() -> Rect2:
	return Rect2(0.0, (SIDES + BANK_HEIGHT) / _size.y, TILE / _size.x, EDGE_HEIGHT / _size.y)


## A path square in four quarters. Each looks at its neighbours: an edge, an inside corner or the middle.
func _paint_dirt(column: int, row: int) -> void:
	for down: int in 2:
		for right: int in 2:
			var side := _map.is_path(column + right * 2 - 1, row)
			var above := _map.is_path(column, row + down * 2 - 1)
			var across := _map.is_path(column + right * 2 - 1, row + down * 2 - 1)
			var quarter := Vector2i(right, down) * HALF
			var from := _dirt
			var tile := Vector2i(1 if side else right * 2, 1 if above else down * 2)
			if side and above and not across:
				from = _corners
				tile = Vector2i([[0, 3], [1, 2]][right][down], 0)
			# The tiles lie 17 pixels apart: 16 and a gap of 1.
			image.blit_rect(from, Rect2i(tile * (TILE + 1) + quarter, Vector2i(HALF, HALF)),
				(Vector2i(column, row) - _area.position) * TILE + quarter)


## The planks lie across the way you walk.
func _paint_planks(at: Vector2i, runs_down: bool) -> void:
	for along: int in TILE:
		var color := PLANK
		if along % 8 == 7:
			color = PLANK_GAP
		elif ((at.y if runs_down else at.x) + along) / 8 % 3 == 0:
			color = PLANK_LIGHT
		image.fill_rect(Rect2i(at.x, at.y + along, TILE, 1) if runs_down else Rect2i(at.x + along, at.y, 1, TILE), color)


static func _make_meadow() -> Image:
	var meadow := Image.create_empty(SIDES, SIDES + BANK_HEIGHT + EDGE_HEIGHT, false, Image.FORMAT_RGBA8)
	for row: int in SIDES / TILE:
		for column: int in SIDES / TILE:
			meadow.blit_rect(_grass, Rect2i(0, 0, TILE, TILE), Vector2i(column, row) * TILE)
	meadow.blit_rect(_art("bank"), Rect2i(0, 0, TILE, BANK_HEIGHT), Vector2i(0, SIDES))
	for x: int in TILE:
		var hanging := GRASS_OVER_BANK[x]
		meadow.blit_rect(_grass, Rect2i(x, 0, 1, hanging), Vector2i(x, SIDES))
		meadow.set_pixel(x, SIDES + hanging, UNDER_GRASS[x % 3])
	meadow.fill_rect(Rect2i(0, SIDES + BANK_HEIGHT, TILE, EDGE_HEIGHT), PLANK_EDGE)
	return meadow


static func _art(file: String) -> Image:
	var art := (load(ART + file + ".png") as Texture2D).get_image()
	art.convert(Image.FORMAT_RGBA8)
	return art
