class_name GroundPicture
extends RefCounted
## Paints one block of ground into one picture from the tiles of Knoflook Idle, or those of its own place: grass, dirt paths with ragged
## edges, and bridges. Under the ground are two strips for the sides: a bank and a bridge's edge.

const TILE := 16
const HALF := 8
const BANK_HEIGHT := 8  # how far the water lies below the ground, in pixels
const EDGE_HEIGHT := 3
const SIDES := WorldMap.BLOCK * TILE  # where the pictures of the sides begin

const ART := "res://assets/art/%s/"
const USUAL := "ground"
const MARSH_LEVEL := 3  # pixels; in a marsh the water comes nearly to the top
## How far the grass hangs over a bank, across its 16 pixels.
const GRASS_OVER_BANK: Array[int] = [2, 2, 1, 2, 2, 2, 1, 1, 2, 2, 2, 2, 1, 2, 2, 1]
const UNDER_GRASS: Array[Color] = [Color("23674e"), Color("24523b"), Color("24523b")]

const SHADE := Color(0.05, 0.10, 0.13, 0.55)  # the floor of the forest at the edge of the world
const JAGGED: Array[int] = [1, 2, 2, 3, 2, 1, 1, 2, 3, 3, 2, 1, 2, 2, 1, 1]  # pixels that its shade stays off the grass

const PLANK := Color("9a6a38")
const PLANK_LIGHT := Color("aa7a44")
const PLANK_GAP := Color("5a3a1a")
const PLANK_EDGE := Color("4a3016")

static var _tiles: Dictionary[String, Dictionary] = {}  # per folder: dirt, corners, and a meadow to begin with

var image: Image

var _folder: String
var _dirt: Image
var _corners: Image
var _map: GroundMap
var _area: Rect2i
var _size: Vector2


## area: the squares to paint, at most a block.
func _init(map: GroundMap, area: Rect2i) -> void:
	_map = map
	_area = area
	var folder := USUAL if map.look.is_empty() else String(map.look)
	if not _tiles.has(folder):
		_tiles[folder] = {"dirt": _art(folder, "dirt"), "corners": _art(folder, "dirt_corners"), "meadow": _make_meadow(folder)}
	if not map.has_shallows() and not _tiles[folder].has("shaded"):
		_tiles[folder].shaded = _shaded(_tiles[folder].meadow)
	_folder = folder
	_dirt = _tiles[folder].dirt
	_corners = _tiles[folder].corners
	image = _tiles[folder].meadow.duplicate()
	_size = Vector2(image.get_size())
	for row: int in range(area.position.y, area.end.y):
		for column: int in range(area.position.x, area.end.x):
			if map.is_forest(column, row):
				_paint_shade(column, row)
				continue
			if not map.is_path(column, row):
				continue
			if map.is_wet(column, row):
				_paint_planks((Vector2i(column, row) - area.position) * TILE, map.bridge_runs_down(column, row))
			else:
				_paint_dirt(column, row)


## How far the water lies below the ground, in pixels.
static func level(map: GroundMap) -> int:
	return MARSH_LEVEL if map.has_shallows() else BANK_HEIGHT


## The part of the picture (0 to 1) for some squares beside each other. A hair smaller, so the next square
## never shines through at the edge.
func squares(column: int, row: int, many: int) -> Rect2:
	var part := Rect2(Vector2(Vector2i(column, row) - _area.position) * TILE, Vector2(many, 1) * TILE).grow(-0.01)
	return Rect2(part.position / _size, part.size / _size)


func bank() -> Rect2:
	return Rect2(0.0, SIDES / _size.y, TILE / _size.x, level(_map) / _size.y)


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


static func _shaded(meadow: Image) -> Image:
	var shaded: Image = meadow.duplicate()
	var shade := Image.create_empty(meadow.get_width(), meadow.get_height(), false, Image.FORMAT_RGBA8)
	shade.fill(SHADE)
	shaded.blend_rect(shade, Rect2i(Vector2i.ZERO, meadow.get_size()), Vector2i.ZERO)
	return shaded


## Dark, with a jagged edge where the grass begins.
func _paint_shade(column: int, row: int) -> void:
	var at := (Vector2i(column, row) - _area.position) * TILE
	image.blit_rect(_tiles[_folder].shaded, Rect2i(at, Vector2i(TILE, TILE)), at)
	var meadow: Image = _tiles[_folder].meadow
	for side: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
		if _map.is_forest(column + side.x, row + side.y):
			continue
		for along: int in TILE:
			for deep: int in JAGGED[along]:
				var into := deep if side.x + side.y < 0 else TILE - 1 - deep
				var pixel := at + (Vector2i(into, along) if side.x != 0 else Vector2i(along, into))
				image.set_pixelv(pixel, meadow.get_pixelv(pixel))


## The planks lie across the way you walk.
func _paint_planks(at: Vector2i, runs_down: bool) -> void:
	for along: int in TILE:
		var color := PLANK
		if along % 8 == 7:
			color = PLANK_GAP
		elif ((at.y if runs_down else at.x) + along) / 8 % 3 == 0:
			color = PLANK_LIGHT
		image.fill_rect(Rect2i(at.x, at.y + along, TILE, 1) if runs_down else Rect2i(at.x + along, at.y, 1, TILE), color)


static func _make_meadow(folder: String) -> Image:
	var grass := _art(folder, "grass")
	var meadow := Image.create_empty(SIDES, SIDES + BANK_HEIGHT + EDGE_HEIGHT, false, Image.FORMAT_RGBA8)
	for row: int in SIDES / TILE:
		for column: int in SIDES / TILE:
			meadow.blit_rect(grass, Rect2i((Vector2i(column, row) * TILE) % grass.get_size(), Vector2i(TILE, TILE)), Vector2i(column, row) * TILE)
	meadow.blit_rect(_art(folder, "bank"), Rect2i(0, 0, TILE, BANK_HEIGHT), Vector2i(0, SIDES))
	for x: int in TILE:
		var hanging := GRASS_OVER_BANK[x]
		meadow.blit_rect(grass, Rect2i(x, 0, 1, hanging), Vector2i(x, SIDES))
		meadow.set_pixel(x, SIDES + hanging, UNDER_GRASS[x % 3] if folder == USUAL else grass.get_pixel(x, 0).darkened(0.4))
	meadow.fill_rect(Rect2i(0, SIDES + BANK_HEIGHT, TILE, EDGE_HEIGHT), PLANK_EDGE)
	return meadow


static func _art(folder: String, file: String) -> Image:
	var art := (load(ART % folder + file + ".png") as Texture2D).get_image()
	art.convert(Image.FORMAT_RGBA8)
	return art
