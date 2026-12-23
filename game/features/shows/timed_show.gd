class_name TimedShow
extends ColorRect
## A show over the whole screen while the game stands still. Everything on screen follows from _age, the
## seconds since the start, so skipping is just a jump in time.

signal finished

const GUARD_SECONDS := 0.35  # you are still steering: a tap only counts after this
const CLOSE_SECONDS := 0.15

var _sounds: Sounds
var _age: float = 0.0
var _started: int = 0  # milliseconds
var _is_held: bool = false  # time stands still, for another show in between
var _cues: Array[Dictionary] = []  # at, sound, pitch, buzz
var _stage := Control.new()  # for drawing in square pixels


func _init(sounds: Sounds) -> void:
	_sounds = sounds
	process_mode = Node.PROCESS_MODE_ALWAYS
	hide()
	set_anchors_preset(Control.PRESET_FULL_RECT)
	_stage.set_anchors_preset(Control.PRESET_FULL_RECT)
	_stage.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_stage.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_stage.draw.connect(_draw_stage)
	add_child(_stage)


func stop() -> void:
	_is_held = false
	hide()


func _start(from: float = 0.0) -> void:
	_age = from
	_started = Time.get_ticks_msec()
	_is_held = false
	_cues = _cues.filter(func(cue: Dictionary) -> bool: return cue.at >= from)
	show()
	_show_moment()
	_stage.queue_redraw()


func _add_cue(at: float, sound: StringName, pitch: float, buzz: int) -> void:
	_cues.append({"at": at, "sound": sound, "pitch": pitch, "buzz": buzz})


## The moment it begins to close.
func _end() -> float:
	return 0.0


## Places everything for _age.
func _show_moment() -> void:
	pass


func _draw_stage() -> void:
	pass


## A tap: skip something.
func _skip() -> void:
	pass


func _process(delta: float) -> void:
	if not visible or _is_held:
		return
	_age += delta / Engine.time_scale
	while not _cues.is_empty() and _cues[0].at <= _age:
		var cue: Dictionary = _cues.pop_front()
		_sounds.play(cue.sound, cue.pitch)
		_sounds.buzz(cue.buzz)
	if _age >= _end() + CLOSE_SECONDS:
		hide()
		finished.emit()
		return
	modulate.a = 1.0 - clampf((_age - _end()) / CLOSE_SECONDS, 0.0, 1.0)
	_show_moment()
	_stage.queue_redraw()


func _input(event: InputEvent) -> void:
	var touch := event as InputEventScreenTouch
	if not visible or _is_held or touch == null or not touch.pressed:
		return
	get_viewport().set_input_as_handled()
	if Time.get_ticks_msec() - _started >= GUARD_SECONDS * 1000.0:
		_skip()


## Slowly turning rays of light.
func _draw_rays(middle: Vector2, length: float, light: Color) -> void:
	if length < 1.0:
		return
	for number: int in 10:
		var way := Vector2.from_angle(_age * 0.5 + TAU * number / 10.0)
		_stage.draw_colored_polygon([middle, middle + way.rotated(0.13) * length, middle + way.rotated(-0.13) * length], light)
