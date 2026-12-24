class_name StoneMesh
extends RefCounted
## Puts stone tiles together to one mesh: lying down, standing up, or looking sideways. One tile is one metre.

const SHEET := 128.0  # pixels, on each side
const TILE := 16.0
const FLOOR := Vector2(0.0, 0.0)  # where the tiles are in the picture
const CARPET := Vector2(16.0, 0.0)
const WALL := Vector2(0.0, 16.0)
const HIGH_WALL := Vector2(16.0, 16.0)
const TOP := Vector2(32.0, 16.0)
const ARCH := Vector2(32.0, 32.0)
const SEAM := 0.03  # pixels; keeps the colours of the next tile out
const RUG := Vector2(64.0, 0.0)
const CARPET_HIGH := 0.006  # metres; lower than everything that is drawn on the ground
const RUG_EDGE := 9.0  # pixels; between two edges lies one tile that repeats
const FRONT_LIGHT := Color(1.0, 1.0, 1.0)
const SIDE_LIGHT := Color(0.68, 0.68, 0.74)
const TOP_LIGHT := Color(0.86, 0.86, 0.9)

var _tool := SurfaceTool.new()


func _init() -> void:
	_tool.begin(Mesh.PRIMITIVE_TRIANGLES)


func finish() -> ArrayMesh:
	return _tool.commit()


func flat(x: float, z: float, y: float, tile: Vector2, light: Color) -> void:
	flat_part(Rect2(x, z, 1.0, 1.0), y, Rect2(tile, Vector2(TILE, TILE)), light)


## Lies down: this part of the ground gets this part of the picture.
func flat_part(ground: Rect2, y: float, part: Rect2, light: Color) -> void:
	quad([Vector3(ground.position.x, y, ground.position.y), Vector3(ground.end.x, y, ground.position.y),
		Vector3(ground.end.x, y, ground.end.y), Vector3(ground.position.x, y, ground.end.y)], part, light)


## Stands and looks at the camera.
func face(x: float, z: float, low: float, high: float, tile: Vector2, light: Color) -> void:
	face_part(Rect2(x, low, 1.0, high), z, Rect2(tile, Vector2(TILE, TILE * high)), light)


## wall: from the left, and from the ground up.
func face_part(wall: Rect2, z: float, part: Rect2, light: Color) -> void:
	quad([Vector3(wall.position.x, wall.end.y, z), Vector3(wall.end.x, wall.end.y, z),
		Vector3(wall.end.x, wall.position.y, z), Vector3(wall.position.x, wall.position.y, z)], part, light)


func side(x: float, z: float, low: float, high: float, tile: Vector2, light: Color = SIDE_LIGHT) -> void:
	side_part(x, Rect2(z, low, 1.0, high), Rect2(tile, Vector2(TILE, TILE * high)), light)


## wall: from the back, and from the ground up.
func side_part(x: float, wall: Rect2, part: Rect2, light: Color) -> void:
	quad([Vector3(x, wall.end.y, wall.position.x), Vector3(x, wall.end.y, wall.end.x),
		Vector3(x, wall.position.y, wall.end.x), Vector3(x, wall.position.y, wall.position.x)], part, light)


func quad(corners: Array[Vector3], part: Rect2, light: Color) -> void:
	part = part.grow(-SEAM)
	var points: Array[Vector2] = [part.position, Vector2(part.end.x, part.position.y), part.end,
		Vector2(part.position.x, part.end.y)]
	for corner: int in [0, 1, 2, 0, 2, 3]:
		_tool.set_color(light)
		_tool.set_uv(points[corner] / SHEET)
		_tool.add_vertex(corners[corner])
