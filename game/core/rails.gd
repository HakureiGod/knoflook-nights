class_name Rails
extends RefCounted
## Where rails lie in a mine: at most one line through the middle of a cave, straight on from wall to wall.
## The same mine always has the same rails.

const SHORTEST := 11  # squares
const FURTHEST := 16  # squares from the middle to a wall
const THICK := 2  # squares of rock at least, for a cart to come out of

class Line:
	var from: Vector2  ## the middle of the first square on the floor
	var to: Vector2  ## and of the last
	var goes_down: bool  ## from north to south; otherwise from left to right

	func way() -> Vector2:
		return Vector2.DOWN if goes_down else Vector2.RIGHT

	func length() -> float:
		return from.distance_to(to)

	func squares() -> Rect2i:
		return Rect2i(Vector2i(from.floor()), Vector2i((to - from).round()) + Vector2i.ONE)

	func distance_to(place: Vector2) -> float:
		return Geometry2D.get_closest_point_to_segment(place, from, to).distance_to(place)

var _caves: Caves
var _is_rock: Callable
var _share: float
var _lines: Dictionary[Vector2i, Line] = {}  # null: this cave has none


func _init(caves: Caves, is_rock: Callable, share: float) -> void:
	_caves = caves
	_is_rock = is_rock
	_share = share


func line_in(cell: Vector2i) -> Line:
	if not _lines.has(cell):
		_lines[cell] = _find_line(cell)
	return _lines[cell]


func _find_line(cell: Vector2i) -> Line:
	if cell == Vector2i.ZERO or not _caves.has_cave(cell):  # the hero's fire
		return null
	var luck := _caves.luck_for("rails", cell)
	if luck.randf() >= _share:
		return null
	var goes_down := luck.randf() < 0.4
	var middle := Vector2i(_caves.middle(cell).floor())
	var line := _lay(middle, goes_down)
	return line if line != null else _lay(middle, not goes_down)


func _lay(middle: Vector2i, goes_down: bool) -> Line:
	var step := Vector2i.DOWN if goes_down else Vector2i.RIGHT
	var ends: Array[Vector2i] = []
	for side: Vector2i in [-step, step]:
		var at := middle
		while not _is_rock.call(at.x + side.x, at.y + side.y):
			at += side
			if maxi(absi(at.x - middle.x), absi(at.y - middle.y)) > FURTHEST:
				return null
		for deep: int in range(2, THICK + 1):
			if not _is_rock.call(at.x + side.x * deep, at.y + side.y * deep):
				return null
		ends.append(at)
	if maxi(ends[1].x - ends[0].x, ends[1].y - ends[0].y) + 1 < SHORTEST:
		return null
	var line := Line.new()
	line.from = Vector2(ends[0]) + Vector2(0.5, 0.5)
	line.to = Vector2(ends[1]) + Vector2(0.5, 0.5)
	line.goes_down = goes_down
	return line


## The lines that can touch this part of the mine.
func lines_in(area: Rect2i) -> Array[Line]:
	var found: Array[Line] = []
	var apart := _caves.apart()
	var first := Vector2i((Vector2(area.position) / apart).round()) - Vector2i.ONE
	var last := Vector2i((Vector2(area.end) / apart).round()) + Vector2i.ONE
	for y: int in range(first.y, last.y + 1):
		for x: int in range(first.x, last.x + 1):
			var middle := Vector2i(_caves.middle(Vector2i(x, y)).floor())
			# Only looks at a cave when its line could come this far.
			var across := Rect2i(middle - Vector2i(FURTHEST + 1, 0), Vector2i(FURTHEST * 2 + 3, 1))
			var down := Rect2i(middle - Vector2i(0, FURTHEST + 1), Vector2i(1, FURTHEST * 2 + 3))
			if not across.intersects(area) and not down.intersects(area):
				continue
			var line := line_in(Vector2i(x, y))
			if line != null and line.squares().intersects(area):
				found.append(line)
	return found


func forget_far(from: Vector2, metres: float) -> void:
	for cell: Vector2i in _lines.keys():
		if (Vector2(cell) * _caves.apart()).distance_to(from) > metres:
			_lines.erase(cell)
