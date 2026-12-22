class_name FrameStats
extends RefCounted
## Counts frames and how long each part of the work takes, over a stretch of time.

var frames: int = 0
var seconds: float = 0.0
var slowest_ms: float = 0.0
var slow_frames: int = 0  ## frames that took longer than a 60 fps frame can, with a little leeway

var _parts: Dictionary = {}  # name to milliseconds in total

const SLOW_MS := 1000.0 / 60.0 * 1.3


func clear() -> void:
	frames = 0
	seconds = 0.0
	slowest_ms = 0.0
	slow_frames = 0
	_parts.clear()


func add_frame(frame_seconds: float) -> void:
	frames += 1
	seconds += frame_seconds
	slowest_ms = maxf(slowest_ms, frame_seconds * 1000.0)
	if frame_seconds * 1000.0 > SLOW_MS:
		slow_frames += 1


func add_part(part: StringName, milliseconds: float) -> void:
	_parts[part] = _parts.get(part, 0.0) + milliseconds


func fps() -> float:
	return frames / seconds if seconds > 0.0 else 0.0


## Milliseconds per frame, on average.
func part_ms(part: StringName) -> float:
	return _parts.get(part, 0.0) / frames if frames > 0 else 0.0


func parts_text() -> String:
	var texts: PackedStringArray = []
	for part: StringName in _parts:
		texts.append("%s %.1f" % [part, part_ms(part)])
	return " · ".join(texts)
