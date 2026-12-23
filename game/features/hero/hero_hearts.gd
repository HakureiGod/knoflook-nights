class_name HeroHearts
extends Node2D
## The hearts pop up over the hero after a hit, so you needn't look away from the fight.

const SECONDS := 1.6
const FADE_SECONDS := 0.4
const ABOVE := 34.0  # pixels above the feet
const STEP := 9.0

var _camera: Camera3D
var _foot := Vector3.ZERO
var _seconds_left: float = 0.0
var _left: int = 0
var _most: int = 0
var _full := HeartRow.picture(true)
var _empty := HeartRow.picture(false)


func _init(camera: Camera3D) -> void:
	_camera = camera
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST


func pop_up(health: Health) -> void:
	_left = health.left
	_most = health.most
	_seconds_left = SECONDS


func follow(foot: Vector3) -> void:
	_foot = foot


func _process(delta: float) -> void:
	if _seconds_left > 0.0:
		_seconds_left -= delta
		queue_redraw()


func _draw() -> void:
	if _seconds_left <= 0.0:
		return
	var strength := Color(1.0, 1.0, 1.0, clampf(_seconds_left / FADE_SECONDS, 0.0, 1.0))
	var start := _camera.unproject_position(_foot) - Vector2(STEP * _most / 2.0, ABOVE)
	for number: int in _most:
		draw_texture(_full if number < _left else _empty, (start + Vector2(STEP * number, 0.0)).round(), strength)
