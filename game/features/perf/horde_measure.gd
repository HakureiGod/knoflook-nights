class_name HordeMeasure
extends Node
## Measures by itself: every horde size for a while, then a short report to paste in the chat.

signal size_wanted(enemies: int)
signal finished(report: String)

const SIZES: Array[int] = [100, 300, 600]
const SETTLE_SECONDS := 4.0  # the horde first has to arrive; not counted
const COUNT_SECONDS := 8.0

var camera_name := ""  ## for the report
var stats := FrameStats.new()

var _step: int = -1
var _time: float = 0.0
var _lines: PackedStringArray = []


func is_running() -> bool:
	return _step >= 0


func start() -> void:
	_lines.clear()
	_begin(0)


func stop() -> void:
	_step = -1


## Call once a frame, after the frame's numbers are in stats.
func frame(frame_seconds: float) -> void:
	if not is_running():
		return
	var settling := _time < SETTLE_SECONDS
	_time += frame_seconds
	if settling:
		stats.clear()
	elif _time >= SETTLE_SECONDS + COUNT_SECONDS:
		_lines.append("%d slimes: %.0f fps, slowest %.0f ms, slow frames %d of %d\n  ms: %s" % [
			SIZES[_step], stats.fps(), stats.slowest_ms, stats.slow_frames, stats.frames, stats.parts_text()])
		if _step + 1 < SIZES.size():
			_begin(_step + 1)
		else:
			stop()
			finished.emit(_report())


func progress() -> String:
	return "Measuring %d slimes (%d of %d)" % [SIZES[_step], _step + 1, SIZES.size()]


func _begin(step: int) -> void:
	_step = step
	_time = 0.0
	stats.clear()
	size_wanted.emit(SIZES[step])


func _report() -> String:
	var screen := DisplayServer.window_get_size()
	var rate := DisplayServer.screen_get_refresh_rate()
	return "Knoflook Nights %s (%s, %s camera)\n%s, %s\n%d x %d, %s\n%s" % [
		BootScreen.version_text(), "web page" if OS.has_feature("web") else "app", camera_name,
		OS.get_model_name(), RenderingServer.get_video_adapter_name(),
		screen.x, screen.y, "%.0f Hz" % rate if rate > 0.0 else "? Hz", "\n".join(_lines)]
