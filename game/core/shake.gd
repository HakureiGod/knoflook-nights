class_name Shake
extends RefCounted
## A small shake of the picture that dies away, in whole game pixels so everything stays sharp.

const STEPS_PER_SECOND := 30.0

var _pixels: float = 0.0
var _seconds: float = 0.0
var _left: float = 0.0


## A weaker one never cuts off a stronger one.
func start(pixels: float, seconds: float) -> void:
	if pixels < _strength():
		return
	_pixels = pixels
	_seconds = seconds
	_left = seconds


func stop() -> void:
	_left = 0.0


## Call it once a frame: how far the picture is from its place now.
func tick(delta: float) -> Vector2:
	_left = maxf(0.0, _left - delta)
	var step := floorf(_left * STEPS_PER_SECOND)
	return (Vector2(sin(step * 2.4), cos(step * 3.7)) * _strength()).round()


func _strength() -> float:
	return _pixels * _left / _seconds if _left > 0.0 else 0.0
