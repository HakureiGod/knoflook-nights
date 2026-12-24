class_name HintView
extends Control
## Shows a hint above the hero. For walking, a thumb slides to and fro below him.

const FADE_SECONDS := 0.25
const FROM_TOP := 0.24  # of the screen
const THUMB_AT := 0.68
const TEXT_SIZE := 44
const SWINGS_PER_SECOND := 0.55
const HALF_WAY := 110.0
const THUMB := 34.0

var _word := Label.new()
var _hint: StringName = &""
var _seconds: float = 0.0


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_preset(Control.PRESET_FULL_RECT)
	modulate.a = 0.0
	_word.set_anchors_preset(Control.PRESET_TOP_WIDE)
	_word.anchor_top = FROM_TOP
	_word.anchor_bottom = FROM_TOP
	_word.offset_left = 40.0
	_word.offset_right = -40.0
	_word.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_word.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_word.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_word.add_theme_font_size_override("font_size", TEXT_SIZE)
	_word.add_theme_color_override("font_outline_color", Color("18142a"))
	_word.add_theme_constant_override("outline_size", 14)
	add_child(_word)


## hint: one of Hints, or nothing to let the last one fade out. Call it once a frame.
func show_hint(hint: StringName, delta: float) -> void:
	if hint != &"" and hint != _hint:
		_hint = hint
		_seconds = 0.0
		modulate.a = 0.0
		_word.text = Hints.TEXTS[hint]
	modulate.a = move_toward(modulate.a, 0.0 if hint == &"" else 1.0, delta / FADE_SECONDS)
	visible = modulate.a > 0.0
	if not visible:
		_hint = &""
		return
	_seconds += delta
	if _hint == Hints.MOVE:
		queue_redraw()


func _draw() -> void:
	if _hint != Hints.MOVE:
		return
	var middle := Vector2(size.x / 2.0, size.y * THUMB_AT)
	var line := Color(1.0, 1.0, 1.0, 0.35)
	draw_line(middle - Vector2(HALF_WAY, 0.0), middle + Vector2(HALF_WAY, 0.0), line, 6.0)
	for side: float in [-1.0, 1.0]:
		var tip := middle + Vector2(side * (HALF_WAY + THUMB + 24.0), 0.0)
		draw_colored_polygon(PackedVector2Array([tip, tip - Vector2(side * 22.0, 18.0), tip - Vector2(side * 22.0, -18.0)]), Color.WHITE)
	var thumb := middle + Vector2(sin(_seconds * SWINGS_PER_SECOND * TAU) * HALF_WAY, 0.0)
	draw_circle(thumb, THUMB + 6.0, Color("18142a"))
	draw_circle(thumb, THUMB, Color.WHITE)
