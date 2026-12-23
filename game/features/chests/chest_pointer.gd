class_name ChestPointer
extends Node2D
## A golden arrow at the edge of the screen for every chest that is out of sight.

const GOLD := Color("ffd541")
const DARK := Color("18142a")
const LENGTH := 9.0
const HALF_WIDTH := 6.0
const NUDGES_PER_SECOND := 1.5
const NUDGE := 3.0  # pixels

var _camera: Camera3D
var _chests: Chests
var _foot := Vector3.ZERO
var _seconds: float = 0.0


func _init(camera: Camera3D) -> void:
	_camera = camera


func use(chests: Chests) -> void:
	_chests = chests


func follow(foot: Vector3) -> void:
	_foot = foot
	visible = not _chests.lying.is_empty()
	if visible:
		queue_redraw()


func _process(delta: float) -> void:
	_seconds += delta


func _draw() -> void:
	var screen := get_viewport_rect().size
	var hero := _camera.unproject_position(_foot)
	for chest: Chests.Chest in _chests.lying:
		var spot := Vector3(chest.place.x, 0.0, chest.place.y)
		if not _camera.is_position_behind(spot) and Rect2(Vector2.ZERO, screen).has_point(_camera.unproject_position(spot)):
			continue
		var way := (spot - _foot).normalized()
		var beside := (_camera.unproject_position(_foot + way) - hero).normalized()
		var nudge := absf(sin(_seconds * PI * NUDGES_PER_SECOND)) * NUDGE
		_draw_arrow(FlockWarning.edge_place(hero, beside, screen) - beside * nudge, beside)


func _draw_arrow(tip: Vector2, way: Vector2) -> void:
	var side := way.orthogonal()
	var back := tip - way * LENGTH
	draw_colored_polygon([tip + way * 2.5, back - way * 1.5 + side * (HALF_WIDTH + 2.0),
		back - way * 1.5 - side * (HALF_WIDTH + 2.0)], DARK)
	draw_colored_polygon([tip, back + side * HALF_WIDTH, back - side * HALF_WIDTH], GOLD)
