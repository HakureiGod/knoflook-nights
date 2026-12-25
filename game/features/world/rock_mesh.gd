class_name RockMesh
extends RefCounted
## The inside of a mountain in 3D: a floor, and the rock round it with its faces to you and to the sides. Rock right in
## front of a place where you can walk is low, so it never hides who stands behind it.

const ART := "res://assets/art/mine/"
const TILE := 16.0
const FACES := 3  # squares until the rock begins again
const TOP := Vector2(64.0, 0.0)
const RIM := Vector2(48.0, 0.0)  # a light line, for the edges you look at from above
const RIM_WIDE := 0.13  # metres
const RIM_ABOVE := 0.004
const FLOOR_SQUARES := 8  # as many as the picture of the floor has

static var _rock_look: ShaderMaterial
static var _floor_look: ShaderMaterial

var _map: GroundMap
var _area: Rect2i
var _heights := PackedFloat32Array()  # of the block, and one square round it


func _init(map: GroundMap, area: Rect2i) -> void:
	_map = map
	_area = area
	for row: int in range(area.position.y - 1, area.end.y + 1):
		for column: int in range(area.position.x - 1, area.end.x + 1):
			_heights.append(height_at(map, column, row))


## 0: you can walk here.
static func height_at(map: GroundMap, column: int, row: int) -> float:
	if not map.is_rock(column, row):
		return 0.0
	return Caves.HIGH if map.is_rock(column, row - 1) and map.is_rock(column, row - 2) else Caves.LOW


static func rock_look() -> ShaderMaterial:
	if _rock_look == null:
		_rock_look = _look_of(DungeonView.SHADER, "rock")
	return _rock_look


func rock() -> MeshInstance3D:
	var stone := StoneMesh.new()
	var is_empty := true
	for row: int in range(_area.position.y, _area.end.y):
		for column: int in range(_area.position.x, _area.end.x):
			var high := _height(column, row)
			if high <= 0.0:
				continue
			is_empty = false
			stone.flat(column, row, high, TOP + Vector2(posmod(column, FACES), posmod(row, FACES)) * TILE, Color.WHITE)
			var front := _height(column, row + 1)
			if front < high:
				stone.face_part(Rect2(column, front, 1.0, high - front), row + 1.0, _part(column, high - front), StoneMesh.FRONT_LIGHT)
			var left := _height(column - 1, row)
			if left < high:
				stone.side_part(column, Rect2(row, left, 1.0, high - left), _part(row, high - left), StoneMesh.SIDE_LIGHT)
			var right := _height(column + 1, row)
			if right < high:
				stone.side_part(column + 1.0, Rect2(row, right, 1.0, high - right), _part(row, high - right), StoneMesh.SIDE_LIGHT)
			_add_rims(stone, column, row, high)
	return null if is_empty else _shown(stone.finish(), rock_look())


## Along the sides that have no rock beside them, so you always see where it ends.
func _add_rims(stone: StoneMesh, column: int, row: int, high: float) -> void:
	var y := high + RIM_ABOVE
	if _height(column, row - 1) < high:
		stone.flat_part(Rect2(column, row, 1.0, RIM_WIDE), y, Rect2(RIM, Vector2(16.0, 2.0)), Color.WHITE)
	if _height(column - 1, row) < high:
		stone.flat_part(Rect2(column, row, RIM_WIDE, 1.0), y, Rect2(RIM, Vector2(2.0, 16.0)), Color.WHITE)
	if _height(column + 1, row) < high:
		stone.flat_part(Rect2(column + 1.0 - RIM_WIDE, row, RIM_WIDE, 1.0), y, Rect2(RIM, Vector2(2.0, 16.0)), Color.WHITE)


func ground() -> MeshInstance3D:
	if _floor_look == null:
		_floor_look = _look_of(GroundBlock.GROUND_SHADER, "floor")
	var stone := StoneMesh.new()
	for y: int in range(_area.position.y, _area.end.y, FLOOR_SQUARES):
		for x: int in range(_area.position.x, _area.end.x, FLOOR_SQUARES):
			stone.flat_part(Rect2(x, y, FLOOR_SQUARES, FLOOR_SQUARES), 0.0, Rect2(0.0, 0.0, 128.0, 128.0), Color.WHITE)
	return _shown(stone.finish(), _floor_look)


func _height(column: int, row: int) -> float:
	return _heights[(row - _area.position.y + 1) * (_area.size.x + 2) + column - _area.position.x + 1]


## From the top of the face downwards.
static func _part(along: int, high: float) -> Rect2:
	return Rect2(posmod(along, FACES) * TILE, 0.0, TILE, high * TILE)


static func _look_of(shader: Shader, picture: String) -> ShaderMaterial:
	var look := ShaderMaterial.new()
	look.shader = shader
	look.set_shader_parameter("picture", load(ART + picture + ".png"))
	return look


static func _shown(mesh: Mesh, look: ShaderMaterial) -> MeshInstance3D:
	var shown := MeshInstance3D.new()
	shown.mesh = mesh
	shown.material_override = look
	return shown
