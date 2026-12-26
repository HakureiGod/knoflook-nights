class_name GroundBlock
extends Node3D
## One block of a place in 3D: land, banks down to the water, bridges, the water itself, and what stands on it.

const GROUND_SHADER := preload("res://assets/shaders/ground.gdshader")
const WATER_SHADER := preload("res://assets/shaders/water.gdshader")
const METRE := 1.0 / GroundPicture.TILE
const EDGE_DEPTH := GroundPicture.EDGE_HEIGHT * METRE
## At this many squares from the shore the water is at its darkest.
const DEEPEST := 5
const TALLEST := 8.0  # metres that a tree can stick out of the block

var _map: GroundMap
var _area: Rect2i
var _picture: GroundPicture
var _rock: RockMesh
var _tool := SurfaceTool.new()
var _things: SpriteBatch
var _level: float  # metres that the water lies below the ground

## What gives light in it: {picture, foot}.
var lights: Array[Dictionary] = []
var shallows: Image  ## where you can wade, or null


## block: its number, counted in blocks.
func _init(map: GroundMap, block: Vector2i) -> void:
	_map = map
	_area = Rect2i(block * EndlessMap.BLOCK, Vector2i.ONE * EndlessMap.BLOCK)
	_level = GroundPicture.level(map) * METRE


## Made in small parts, one per frame, so walking never stutters. Returns whether there is more to do.
func build(step: int, sheet: SpriteSheet) -> bool:
	if _map.is_underground():
		return _build_mine(step, sheet)
	match step:
		0:
			_map.ground_at(_area.position.x, _area.position.y)  # the map works out this block
		1:
			_map.thing_at(_area.position.x, _area.position.y)
		2:
			_picture = GroundPicture.new(_map, _area)
		3:
			_add_land()
			_picture = null
		4:
			_add_water()
		5:
			_add_things(sheet)
			if _map.has_shallows():
				shallows = WadeMap.of_block(_map, _area)
	return step < 5


func _build_mine(step: int, sheet: SpriteSheet) -> bool:
	match step:
		0:
			_map.ground_at(_area.position.x, _area.position.y)
		1:
			_map.thing_at(_area.position.x, _area.position.y)
		2:
			_rock = RockMesh.new(_map, _area)
		3:
			add_child(_rock.ground())
			var rock := _rock.rock()
			if rock != null:
				add_child(rock)
			_rock = null
		4:
			_add_things(sheet)
	return step < 4


## Again, because something was taken away.
func renew_things(sheet: SpriteSheet) -> void:
	if _things != null:
		_things.queue_free()
		_add_things(sheet)


func _add_things(sheet: SpriteSheet) -> void:
	var items := Scenery.items_in(_map, _area)
	var things := SpriteBatch.new(sheet, maxi(1, items.size()))
	lights = items.filter(func(item: Dictionary) -> bool: return GlowMap.shines(item.picture))
	for item: Dictionary in items:
		things.add(item.picture, item.foot)
	things.custom_aabb = AABB(Vector3(_area.position.x, 0.0, _area.position.y),
		Vector3(_area.size.x, 0.1, _area.size.y)).grow(TALLEST)
	add_child(things)
	_things = things


func _add_land() -> void:
	_tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for row: int in range(_area.position.y, _area.end.y):
		var from := _area.position.x  # land beside each other becomes one long strip
		for column: int in range(_area.position.x, _area.end.x + 1):
			var is_end := column == _area.end.x
			if is_end or _map.is_water(column, row):
				if column > from:
					_flat(Rect2(from, row, column - from, 1.0), _picture.squares(from, row, column - from))
				from = column + 1
			if is_end:
				break
			if _map.is_water(column, row):
				_add_banks(column, row)
			elif _map.is_wet(column, row) and _map.is_water(column, row + 1):
				_wall(Vector2(column, row + 1), Vector2(column + 1, row + 1), EDGE_DEPTH, _picture.bridge_edge())
	var look := ShaderMaterial.new()
	look.shader = GROUND_SHADER
	look.set_shader_parameter("picture", ImageTexture.create_from_image(_picture.image))
	_show(_tool.commit(), look, 0.0)


## The banks of one water square: the ones you can see, so not the one nearest to you.
func _add_banks(column: int, row: int) -> void:
	var left := float(column)
	var back := float(row)
	if not _map.is_wet(column, row - 1):
		_wall(Vector2(left, back), Vector2(left + 1.0, back), _level, _picture.bank())
	if not _map.is_wet(column - 1, row):
		_wall(Vector2(left, back + 1.0), Vector2(left, back), _level, _picture.bank())
	if not _map.is_wet(column + 1, row):
		_wall(Vector2(left + 1.0, back), Vector2(left + 1.0, back + 1.0), _level, _picture.bank())


## Its maps are one square larger on every side, so the colours run on into the next block.
func _add_water() -> void:
	var wet := Rect2i()
	for row: int in range(_area.position.y, _area.end.y):
		for column: int in range(_area.position.x, _area.end.x):
			if _map.is_wet(column, row):
				var here := Rect2i(column, row, 1, 1)
				wet = wet.merge(here) if wet.has_area() else here
	if not wet.has_area():
		return
	var around := wet.grow(1)
	var depth := Image.create_empty(around.size.x, around.size.y, false, Image.FORMAT_RGB8)
	var bridges := Image.create_empty(around.size.x, around.size.y, false, Image.FORMAT_R8)
	for row: int in around.size.y:
		for column: int in around.size.x:
			var square := around.position + Vector2i(column, row)
			var deep := maxi(0, _map.depth_at(square.x, square.y, DEEPEST + 1) - 1) / float(DEEPEST)
			depth.set_pixel(column, row, Color(deep, 1.0 if _map.is_deep(square.x, square.y) else 0.0,
				1.0 if _map.is_wet(square.x, square.y) else 0.0))
			if _map.ground_at(square.x, square.y) == GroundMap.PLANKS:
				bridges.set_pixel(column, row, Color.RED)
	_tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	_flat(Rect2(wet), Rect2())
	var look := ShaderMaterial.new()
	look.shader = WATER_SHADER
	look.set_shader_parameter("depth_map", ImageTexture.create_from_image(depth))
	look.set_shader_parameter("bridge_map", ImageTexture.create_from_image(bridges))
	look.set_shader_parameter("map_corner", Vector2(around.position))
	look.set_shader_parameter("map_size", Vector2(around.size))
	look.set_shader_parameter("is_marsh", _map.has_shallows())
	_show(_tool.commit(), look, -_level)


func _show(mesh: Mesh, look: ShaderMaterial, height: float) -> void:
	var shown := MeshInstance3D.new()
	shown.mesh = mesh
	shown.material_override = look
	shown.position.y = height
	add_child(shown)


func _flat(area: Rect2, part: Rect2) -> void:
	_quad([Vector3(area.position.x, 0.0, area.position.y), Vector3(area.end.x, 0.0, area.position.y),
		Vector3(area.end.x, 0.0, area.end.y), Vector3(area.position.x, 0.0, area.end.y)], part)


func _wall(from: Vector2, to: Vector2, depth: float, part: Rect2) -> void:
	_quad([Vector3(from.x, 0.0, from.y), Vector3(to.x, 0.0, to.y),
		Vector3(to.x, -depth, to.y), Vector3(from.x, -depth, from.y)], part)


## Four corners, clockwise from the top left of the picture's part.
func _quad(corners: Array[Vector3], part: Rect2) -> void:
	var points: Array[Vector2] = [part.position, Vector2(part.end.x, part.position.y),
		part.end, Vector2(part.position.x, part.end.y)]
	for corner: int in [0, 1, 2, 0, 2, 3]:
		_tool.set_uv(points[corner])
		_tool.add_vertex(corners[corner])
