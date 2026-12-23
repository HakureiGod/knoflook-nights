class_name HealthBar
extends Node2D
## A small bar under the hero, in the world's own pixels. Hidden while the health is full.

const SIZE := Vector2(20.0, 3.0)
const BELOW := 3.0  # pixels under the feet
const EDGE := Color("18142a")
const EMPTY := Color("5a2430")
const FULL := Color("7fd45a")
const LOW := Color("e0483e")
const LOW_PART := 0.35  # one more hit is the end

var _camera: Camera3D
var _foot := Vector3.ZERO
var _part: float = 1.0


func _init(camera: Camera3D) -> void:
	_camera = camera


func show_health(foot: Vector3, part: float) -> void:
	_foot = foot
	_part = part
	visible = part < 1.0 and part > 0.0
	queue_redraw()


func _draw() -> void:
	var corner := (_camera.unproject_position(_foot) + Vector2(-SIZE.x / 2.0, BELOW)).round()
	draw_rect(Rect2(corner - Vector2.ONE, SIZE + Vector2.ONE * 2.0), EDGE)
	draw_rect(Rect2(corner, SIZE), EMPTY)
	draw_rect(Rect2(corner, Vector2(maxf(1.0, roundf(SIZE.x * _part)), SIZE.y)), LOW if _part <= LOW_PART else FULL)
