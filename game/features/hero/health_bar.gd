class_name HealthBar
extends Node2D
## A small bar under the hero, in the world's own pixels. Hidden while the health is full.
## A hit shows at once. New health fills up smoothly, with a light front, and lights up the edge.

const SIZE := Vector2(20.0, 3.0)
const BELOW := 3.0  # pixels under the feet
const EDGE := Color("18142a")
const EMPTY := Color("5a2430")
const FULL := Color("7fd45a")
const LOW := Color("e0483e")
const LOW_PART := 0.35  # one more hit is the end
const NEW := Color("eaffd0")
const LIT_EDGE := Color("fff6c8")
const FILL_SPEED := 9.0  # how quickly it follows
const SURELY := 0.12  # and at least this part per second
const LIT_SECONDS := 0.45

var _camera: Camera3D
var _foot := Vector3.ZERO
var _part: float = 1.0  # what it fills up to
var _shown: float = 1.0
var _lit: float = 0.0  # seconds


func _init(camera: Camera3D) -> void:
	_camera = camera


## Call it once a frame.
func show_health(foot: Vector3, part: float, delta: float) -> void:
	_foot = foot
	_part = part
	_shown = minf(part, _shown + ((part - _shown) * FILL_SPEED + SURELY) * delta)
	_lit = maxf(0.0, _lit - delta)
	visible = part > 0.0 and (_shown < 1.0 or _lit > 0.0)
	queue_redraw()


## Lights up the edge for a moment.
func light_up() -> void:
	_lit = LIT_SECONDS


func _draw() -> void:
	var corner := (_camera.unproject_position(_foot) + Vector2(-SIZE.x / 2.0, BELOW)).round()
	draw_rect(Rect2(corner - Vector2.ONE, SIZE + Vector2.ONE * 2.0), EDGE.lerp(LIT_EDGE, _lit / LIT_SECONDS))
	draw_rect(Rect2(corner, SIZE), EMPTY)
	var wide := maxf(1.0, roundf(SIZE.x * _shown))
	draw_rect(Rect2(corner, Vector2(wide, SIZE.y)), LOW if _shown <= LOW_PART else FULL)
	if _part > _shown + 0.02:
		draw_rect(Rect2(corner + Vector2(wide, 0.0), Vector2(roundf(SIZE.x * _part) - wide, SIZE.y)), NEW)
